from fastapi import FastAPI

from app.api.v1.requests import router as requests_router
from app.routers.matches import router as matches_router

app = FastAPI(
    title="Akıllı Kan Bağışı API",
    version="0.1.0",
    description="Yapay Zeka Destekli Akıllı Kan Bağışı Uygulaması Backend API",
)

app.include_router(requests_router)
app.include_router(matches_router)


@app.get("/health", tags=["Sistem"])
async def health_check() -> dict[str, str]:
    """Sunucu sağlık kontrolü."""
    return {"status": "ok", "service": "akilli-kan-bagisi-api"}
