from fastapi import FastAPI

from app.core.config import settings

app = FastAPI(
    title=settings.APP_NAME,
    version="0.1.0",
    description="Yapay Zeka Destekli Akıllı Kan Bağışı Uygulaması Backend API",
    debug=settings.DEBUG,
)


@app.get("/health", tags=["Sistem"])
async def health_check() -> dict[str, str]:
    """Sunucu sağlık kontrolü."""
    return {
        "status": "ok",
        "service": "akilli-kan-bagisi-api",
        "environment": settings.APP_ENV,
    }
