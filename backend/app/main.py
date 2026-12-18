from fastapi import FastAPI, Request
from fastapi.encoders import jsonable_encoder
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse

from app.routers.auth import router as auth_router
from app.routers.matches import router as matches_router
from app.routers.requests import router as requests_router

app = FastAPI(
    title="Akıllı Kan Bağışı API",
    version="1.0.0",
    description="Yapay Zeka Destekli Akıllı Kan Bağışı Uygulaması Backend API",
)

app.include_router(auth_router)
app.include_router(requests_router)
app.include_router(matches_router)


@app.exception_handler(RequestValidationError)
async def turkish_validation_exception_handler(
    _request: Request,
    exc: RequestValidationError,
) -> JSONResponse:
    """Pydantic doğrulama hatalarını sade Türkçe özet ve alan detaylarıyla döndürür."""
    return JSONResponse(
        status_code=422,
        content={
            "message": "Girilen bilgilerde doğrulama hatası var. Lütfen alanları kontrol edin.",
            "errors": jsonable_encoder(exc.errors()),
        },
    )


@app.get("/health", tags=["Sistem"])
async def health_check() -> dict[str, str]:
    """Sunucu sağlık kontrolü."""
    return {"status": "ok", "service": "akilli-kan-bagisi-api", "version": "1.0.0"}
