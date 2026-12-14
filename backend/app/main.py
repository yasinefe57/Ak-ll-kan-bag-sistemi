from fastapi import FastAPI

app = FastAPI(
    title="Akıllı Kan Bağışı API",
    version="0.1.0",
    description="Yapay Zeka Destekli Akıllı Kan Bağışı Uygulaması Backend API",
)


@app.get("/health", tags=["Sistem"])
async def health_check() -> dict[str, str]:
    """Sunucu sağlık kontrolü."""
    return {"status": "ok", "service": "akilli-kan-bagisi-api"}
