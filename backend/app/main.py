from typing import Any

from fastapi import Depends, FastAPI, Request
from fastapi.encoders import jsonable_encoder
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse, PlainTextResponse
from starlette.middleware.base import BaseHTTPMiddleware, RequestResponseEndpoint

from app.core.config import settings
from app.core.monitoring import (
    ObservabilityMiddleware,
    configure_logging,
    init_sentry,
    is_sentry_enabled,
    metrics_collector,
)
from app.core.security import AuthenticatedUser, require_roles
from app.models.user import UserRole
from app.routers.auth import router as auth_router
from app.routers.irdp import router as irdp_router
from app.routers.matches import router as matches_router
from app.routers.requests import router as requests_router
from app.routers.stock_forecast import router as stock_forecast_router

settings.validate_production_security()
configure_logging(settings.LOG_LEVEL)
init_sentry(
    dsn=settings.SENTRY_DSN,
    environment=settings.APP_ENV,
    traces_sample_rate=settings.SENTRY_TRACES_SAMPLE_RATE,
    release=settings.APP_VERSION,
)

_is_production = settings.APP_ENV.strip().lower() == "production"

app = FastAPI(
    title="Akıllı Kan Bağışı API",
    version=settings.APP_VERSION,
    description="Yapay Zeka Destekli Akıllı Kan Bağışı Uygulaması Backend API",
    docs_url=None if _is_production else "/docs",
    redoc_url=None if _is_production else "/redoc",
    openapi_url=None if _is_production else "/openapi.json",
)


class SecurityHeadersMiddleware(BaseHTTPMiddleware):
    """Tüm HTTP yanıtlarına OWASP güvenlik başlıklarını ekler."""

    async def dispatch(
        self,
        request: Request,
        call_next: RequestResponseEndpoint,
    ) -> Any:
        response = await call_next(request)
        response.headers["X-Content-Type-Options"] = "nosniff"
        response.headers["X-Frame-Options"] = "DENY"
        response.headers["Referrer-Policy"] = "strict-origin-when-cross-origin"
        response.headers["Permissions-Policy"] = "geolocation=(self), camera=(), microphone=()"
        response.headers["Cross-Origin-Opener-Policy"] = "same-origin"
        response.headers["X-Permitted-Cross-Domain-Policies"] = "none"
        if not request.url.path.startswith(("/docs", "/redoc", "/openapi.json")):
            response.headers["Content-Security-Policy"] = "default-src 'self'; frame-ancestors 'none'"
        if request.url.path.startswith(("/auth", "/requests", "/irdp", "/ministry")):
            response.headers["Cache-Control"] = "no-store"
        if _is_production:
            response.headers["Strict-Transport-Security"] = "max-age=31536000; includeSubDomains"
        return response


app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.CORS_ORIGINS,
    allow_origin_regex=r"https://akilli-kan-bagisi.*\.vercel\.app",
    allow_credentials=False,
    allow_methods=["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"],
    allow_headers=["Authorization", "Content-Type", "X-Request-ID"],
)
app.add_middleware(SecurityHeadersMiddleware)
app.add_middleware(ObservabilityMiddleware)

app.include_router(auth_router)
app.include_router(requests_router)
app.include_router(matches_router)
app.include_router(irdp_router)
app.include_router(stock_forecast_router)


@app.exception_handler(RequestValidationError)
async def turkish_validation_exception_handler(
    request: Request,
    exc: RequestValidationError,
) -> JSONResponse:
    """Pydantic doğrulama hatalarını ham girdi sızdırmadan sade Türkçe özetle döndürür."""
    sanitized_errors = []
    for err in exc.errors():
        cleaned = {k: v for k, v in err.items() if k not in {"input", "ctx"}}
        sanitized_errors.append(cleaned)
    return JSONResponse(
        status_code=422,
        content={
            "message": "Girilen bilgilerde doğrulama hatası var. Lütfen alanları kontrol edin.",
            "request_id": getattr(request.state, "request_id", "-"),
            "errors": jsonable_encoder(sanitized_errors),
        },
    )


@app.get("/health", tags=["Sistem"])
async def health_check() -> dict[str, Any]:
    """Sunucu sağlık kontrolü."""
    if _is_production:
        return {
            "status": "ok",
            "checks": {"api": "ok"},
        }
    return {
        "status": "ok",
        "service": "akilli-kan-bagisi-api",
        "version": settings.APP_VERSION,
        "environment": settings.APP_ENV,
        "uptime_seconds": metrics_collector.uptime_seconds,
        "sentry_enabled": is_sentry_enabled(),
        "checks": {"api": "ok"},
    }


@app.get("/metrics", tags=["Sistem"], response_class=PlainTextResponse)
async def metrics(
    _user: AuthenticatedUser = Depends(require_roles(UserRole.ADMIN)),
) -> PlainTextResponse:
    """Prometheus uyumlu sistem ve HTTP performans metrikleri (yalnızca ADMIN)."""
    return PlainTextResponse(
        content=metrics_collector.render_prometheus(),
        media_type="text/plain; version=0.0.4; charset=utf-8",
    )
