import json
import logging
import time
import uuid
from collections.abc import Callable

from fastapi import FastAPI, Request, Response

from app.api.v1.requests import router as requests_router
from app.routers.matches import router as matches_router

logger = logging.getLogger("akilli_kan_bagisi")
if not logger.handlers:
    handler = logging.StreamHandler()
    logger.addHandler(handler)
logger.setLevel(logging.INFO)

_START_TIME = time.monotonic()
_REQUEST_COUNT = 0

app = FastAPI(
    title="Akıllı Kan Bağışı API",
    version="0.1.0",
    description="Yapay Zeka Destekli Akıllı Kan Bağışı Uygulaması Backend API",
)


@app.middleware("http")
async def request_id_and_json_logging_middleware(
    request: Request, call_next: Callable
) -> Response:
    """Her isteğe Request ID ekler ve yapılandırılmış JSON log üretir."""
    global _REQUEST_COUNT
    _REQUEST_COUNT += 1
    request_id = request.headers.get("X-Request-ID") or str(uuid.uuid4())
    start = time.perf_counter()
    response = await call_next(request)
    duration_ms = round((time.perf_counter() - start) * 1000, 2)
    response.headers["X-Request-ID"] = request_id
    logger.info(
        json.dumps(
            {
                "event": "http_request",
                "request_id": request_id,
                "method": request.method,
                "path": request.url.path,
                "status_code": response.status_code,
                "duration_ms": duration_ms,
            }
        )
    )
    return response


app.include_router(requests_router)
app.include_router(matches_router)


@app.get("/health", tags=["Sistem"])
async def health_check() -> dict[str, str]:
    """Sunucu sağlık kontrolü."""
    return {"status": "ok", "service": "akilli-kan-bagisi-api"}


@app.get("/metrics", tags=["Sistem"])
async def metrics() -> dict[str, float | int | str]:
    """Temel sistem ve istek metrikleri."""
    return {
        "service": "akilli-kan-bagisi-api",
        "uptime_seconds": round(time.monotonic() - _START_TIME, 2),
        "total_requests": _REQUEST_COUNT,
    }
