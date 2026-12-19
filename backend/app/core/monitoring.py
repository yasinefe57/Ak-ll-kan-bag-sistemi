from __future__ import annotations

import json
import logging
import re
import threading
import time
import uuid
from collections import defaultdict, deque
from contextvars import ContextVar
from datetime import datetime, timezone
from typing import Any

from fastapi import Request
from fastapi.responses import JSONResponse, Response
from starlette.middleware.base import BaseHTTPMiddleware, RequestResponseEndpoint

request_id_var: ContextVar[str] = ContextVar("request_id", default="-")

_SAFE_REQUEST_ID_RE = re.compile(r"^[A-Za-z0-9._-]{1,64}$")


def sanitize_request_id(raw_value: str | None) -> str:
    """Gelen X-Request-ID değerini doğrular, geçersizse yeni UUID üretir."""
    if raw_value and _SAFE_REQUEST_ID_RE.match(raw_value.strip()):
        return raw_value.strip()
    return uuid.uuid4().hex


class JsonLogFormatter(logging.Formatter):
    """FastAPI ve servis loglarını KVKK uyumlu yapılandırılmış JSON formatında üretir."""

    def format(self, record: logging.LogRecord) -> str:
        payload: dict[str, Any] = {
            "timestamp": datetime.now(timezone.utc).isoformat(),
            "level": record.levelname,
            "logger": record.name,
            "request_id": getattr(record, "request_id", None) or request_id_var.get("-"),
            "message": record.getMessage(),
        }
        for field in ("method", "path", "status_code", "duration_ms", "client_ip", "error_type"):
            value = getattr(record, field, None)
            if value is not None:
                payload[field] = value
        if record.exc_info and record.exc_info[0] is not None:
            payload["exception"] = record.exc_info[0].__name__
        return json.dumps(payload, ensure_ascii=False)


def configure_logging(level: str = "INFO") -> logging.Logger:
    """Uygulama için JSON loglayıcıyı yapılandırır."""
    logger = logging.getLogger("akilli_kan_bagisi")
    numeric_level = getattr(logging, level.upper(), logging.INFO)
    logger.setLevel(numeric_level)
    if not any(isinstance(h.formatter, JsonLogFormatter) for h in logger.handlers):
        handler = logging.StreamHandler()
        handler.setFormatter(JsonLogFormatter())
        logger.addHandler(handler)
    logger.propagate = False
    return logger


class MetricsCollector:
    """Prometheus uyumlu hafif in-memory HTTP ve sistem metrik toplayıcısı."""

    def __init__(self) -> None:
        self._lock = threading.Lock()
        self._started_at = time.monotonic()
        self._total_requests = 0
        self._errors_4xx = 0
        self._errors_5xx = 0
        self._duration_ms_sum = 0.0
        self._route_counts: dict[tuple[str, str, int], int] = defaultdict(int)
        self._recent_errors: deque[dict[str, Any]] = deque(maxlen=100)

    def record_request(
        self,
        method: str,
        path: str,
        status_code: int,
        duration_ms: float,
    ) -> None:
        with self._lock:
            self._total_requests += 1
            self._duration_ms_sum += duration_ms
            if 400 <= status_code < 500:
                self._errors_4xx += 1
            elif status_code >= 500:
                self._errors_5xx += 1
            self._route_counts[(method, path, status_code)] += 1

    def record_exception(self, request_id: str, path: str, error_type: str) -> None:
        with self._lock:
            self._recent_errors.append(
                {
                    "timestamp": datetime.now(timezone.utc).isoformat(),
                    "request_id": request_id,
                    "path": path,
                    "error_type": error_type,
                }
            )

    @property
    def uptime_seconds(self) -> float:
        return round(time.monotonic() - self._started_at, 3)

    def snapshot(self) -> dict[str, Any]:
        with self._lock:
            avg_ms = (
                round(self._duration_ms_sum / self._total_requests, 3)
                if self._total_requests > 0
                else 0.0
            )
            return {
                "uptime_seconds": self.uptime_seconds,
                "total_requests": self._total_requests,
                "errors_4xx": self._errors_4xx,
                "errors_5xx": self._errors_5xx,
                "avg_duration_ms": avg_ms,
                "recent_error_count": len(self._recent_errors),
            }

    def render_prometheus(self) -> str:
        with self._lock:
            lines = [
                "# HELP akb_process_uptime_seconds Application process uptime in seconds.",
                "# TYPE akb_process_uptime_seconds gauge",
                f"akb_process_uptime_seconds {self.uptime_seconds}",
                "# HELP akb_http_requests_total Total number of HTTP requests processed.",
                "# TYPE akb_http_requests_total counter",
                f"akb_http_requests_total {self._total_requests}",
                "# HELP akb_http_errors_4xx_total Total number of 4xx HTTP responses.",
                "# TYPE akb_http_errors_4xx_total counter",
                f"akb_http_errors_4xx_total {self._errors_4xx}",
                "# HELP akb_http_errors_5xx_total Total number of 5xx HTTP responses.",
                "# TYPE akb_http_errors_5xx_total counter",
                f"akb_http_errors_5xx_total {self._errors_5xx}",
                "# HELP akb_http_request_duration_ms_sum Cumulative HTTP request duration in ms.",
                "# TYPE akb_http_request_duration_ms_sum counter",
                f"akb_http_request_duration_ms_sum {round(self._duration_ms_sum, 3)}",
                "# HELP akb_http_requests_by_route_total HTTP requests grouped by method, path, status.",
                "# TYPE akb_http_requests_by_route_total counter",
            ]
            for (method, path, status_code), count in sorted(self._route_counts.items()):
                safe_path = path.replace('"', '\\"')
                lines.append(
                    f'akb_http_requests_by_route_total{{method="{method}",path="{safe_path}",status="{status_code}"}} {count}'
                )
            lines.append("")
            return "\n".join(lines)

    def reset(self) -> None:
        with self._lock:
            self._total_requests = 0
            self._errors_4xx = 0
            self._errors_5xx = 0
            self._duration_ms_sum = 0.0
            self._route_counts.clear()
            self._recent_errors.clear()


metrics_collector = MetricsCollector()
_sentry_enabled = False


def init_sentry(
    dsn: str | None,
    environment: str,
    traces_sample_rate: float = 0.2,
    release: str = "1.0.0",
) -> bool:
    """SENTRY_DSN tanımlıysa Sentry hata takibini güvenli şekilde başlatır."""
    global _sentry_enabled
    logger = logging.getLogger("akilli_kan_bagisi")
    if not dsn or not dsn.strip():
        _sentry_enabled = False
        return False
    try:
        import sentry_sdk  # type: ignore[import-not-found]
        from sentry_sdk.integrations.fastapi import FastApiIntegration  # type: ignore[import-not-found]

        sentry_sdk.init(
            dsn=dsn.strip(),
            environment=environment,
            release=release,
            traces_sample_rate=traces_sample_rate,
            send_default_pii=False,
            integrations=[FastApiIntegration()],
        )
        _sentry_enabled = True
        logger.info("Sentry hata takibi etkinleştirildi.")
        return True
    except ImportError:
        _sentry_enabled = False
        logger.warning(
            "SENTRY_DSN tanımlı ancak 'sentry-sdk' paketi kurulu değil; yerel hata takibi aktif."
        )
        return False


def is_sentry_enabled() -> bool:
    return _sentry_enabled


def capture_exception_safe(exc: Exception) -> None:
    """Sentry etkinse istisnayı Sentry'ye iletir; değilse sessizce geçer."""
    if not _sentry_enabled:
        return
    try:
        import sentry_sdk  # type: ignore[import-not-found]

        sentry_sdk.capture_exception(exc)
    except Exception:
        pass


class ObservabilityMiddleware(BaseHTTPMiddleware):
    """Her HTTP isteği için Request ID, yapılandırılmış JSON log ve metrik toplar."""

    async def dispatch(
        self,
        request: Request,
        call_next: RequestResponseEndpoint,
    ) -> Response:
        req_id = sanitize_request_id(request.headers.get("X-Request-ID"))
        token = request_id_var.set(req_id)
        request.state.request_id = req_id
        started = time.perf_counter()
        logger = logging.getLogger("akilli_kan_bagisi")
        client_ip = request.client.host if request.client else "unknown"

        try:
            response = await call_next(request)
            duration_ms = round((time.perf_counter() - started) * 1000.0, 2)
            metrics_collector.record_request(
                method=request.method,
                path=request.url.path,
                status_code=response.status_code,
                duration_ms=duration_ms,
            )
            response.headers["X-Request-ID"] = req_id
            response.headers["X-Process-Time-Ms"] = str(duration_ms)
            logger.info(
                "HTTP isteği tamamlandı",
                extra={
                    "request_id": req_id,
                    "method": request.method,
                    "path": request.url.path,
                    "status_code": response.status_code,
                    "duration_ms": duration_ms,
                    "client_ip": client_ip,
                },
            )
            return response
        except Exception as exc:
            duration_ms = round((time.perf_counter() - started) * 1000.0, 2)
            metrics_collector.record_request(
                method=request.method,
                path=request.url.path,
                status_code=500,
                duration_ms=duration_ms,
            )
            metrics_collector.record_exception(
                request_id=req_id,
                path=request.url.path,
                error_type=type(exc).__name__,
            )
            capture_exception_safe(exc)
            logger.error(
                "Beklenmeyen sunucu hatası",
                extra={
                    "request_id": req_id,
                    "method": request.method,
                    "path": request.url.path,
                    "status_code": 500,
                    "duration_ms": duration_ms,
                    "client_ip": client_ip,
                    "error_type": type(exc).__name__,
                },
                exc_info=True,
            )
            return JSONResponse(
                status_code=500,
                headers={
                    "X-Request-ID": req_id,
                    "X-Process-Time-Ms": str(duration_ms),
                },
                content={
                    "message": "Sunucuda beklenmeyen bir hata oluştu. Lütfen daha sonra tekrar deneyin.",
                    "request_id": req_id,
                },
            )
        finally:
            request_id_var.reset(token)
