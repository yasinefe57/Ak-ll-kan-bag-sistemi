from functools import lru_cache
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    """Uygulama yapılandırma ayarları (.env üzerinden okunur)."""

    APP_NAME: str = "AkilliKanBagisi"
    APP_VERSION: str = "1.0.0"
    APP_ENV: str = "development"
    DEBUG: bool = False
    API_V1_PREFIX: str = "/api/v1"
    LOG_LEVEL: str = "INFO"

    DATABASE_URL: str = "sqlite+aiosqlite:///./kan_bagisi.db"

    JWT_SECRET_KEY: str = "change-me-in-env"
    JWT_ALGORITHM: str = "HS256"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 60

    CORS_ORIGINS: list[str] = [
        "http://localhost:3000",
        "http://127.0.0.1:3000",
        "http://localhost:8080",
        "http://127.0.0.1:8080",
    ]
    ENABLE_SIMULATED_OTP: bool = True

    SENTRY_DSN: str = ""
    SENTRY_TRACES_SAMPLE_RATE: float = 0.2

    model_config = SettingsConfigDict(
        env_file=(".env", "../.env"),
        env_file_encoding="utf-8",
        extra="ignore",
    )

    def validate_production_security(self) -> None:
        """Üretim ortamında zayıf veya varsayılan gizli anahtarlarla başlatmayı engeller."""
        if self.APP_ENV.strip().lower() != "production":
            return
        weak_prefixes = ("change-me", "buraya-", "secret", "test")
        key = self.JWT_SECRET_KEY.strip()
        if len(key) < 32 or key.lower().startswith(weak_prefixes):
            raise RuntimeError(
                "Güvenlik Hatası: Üretim ortamında (APP_ENV=production) JWT_SECRET_KEY "
                "en az 32 karakterli güçlü bir rastgele değer olmalıdır."
            )


@lru_cache
def get_settings() -> Settings:
    """Önbellekli ayar nesnesi döndürür."""
    return Settings()


settings = get_settings()
