from typing import Any

from fastapi import FastAPI, Request
from fastapi.encoders import jsonable_encoder
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse, PlainTextResponse

from app.core.config import settings
from app.core.monitoring import (
    ObservabilityMiddleware,
    configure_logging,
    init_sentry,
    is_sentry_enabled,
    metrics_collector,
)
from app.routers.auth import router as auth_router
from app.routers.matches import router as matches_router
from app.routers.requests import router as requests_router

configure_logging(settings.LOG_LEVEL)
init_sentry(
    dsn=settings.SENTRY_DSN,
    environment=settings.APP_ENV,
    traces_sample_rate=settings.SENTRY_TRACES_SAMPLE_RATE,
    release=settings.APP_VERSION,
)

app = FastAPI(
    title="Akıllı Kan Bağışı API",
    version=settings.APP_VERSION,
    description="Yapay Zeka Destekli Akıllı Kan Bağışı Uygulaması Backend API",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)
app.add_middleware(ObservabilityMiddleware)

app.include_router(auth_router)
app.include_router(requests_router)
app.include_router(matches_router)


@app.exception_handler(RequestValidationError)
async def turkish_validation_exception_handler(
    request: Request,
    exc: RequestValidationError,
) -> JSONResponse:
    """Pydantic doğrulama hatalarını sade Türkçe özet ve alan detaylarıyla döndürür."""
    return JSONResponse(
        status_code=422,
        content={
            "message": "Girilen bilgilerde doğrulama hatası var. Lütfen alanları kontrol edin.",
            "request_id": getattr(request.state, "request_id", "-"),
            "errors": jsonable_encoder(exc.errors()),
        },
    )


@app.get("/health", tags=["Sistem"])
async def health_check() -> dict[str, Any]:
    """Sunucu sağlık kontrolü."""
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
async def metrics() -> PlainTextResponse:
    """Prometheus uyumlu sistem ve HTTP performans metrikleri."""
    return PlainTextResponse(
        content=metrics_collector.render_prometheus(),
        media_type="text/plain; version=0.0.4; charset=utf-8",
    )
