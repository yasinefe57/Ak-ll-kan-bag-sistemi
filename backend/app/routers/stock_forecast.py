from __future__ import annotations

from datetime import datetime, timedelta, timezone
from typing import Literal

from fastapi import APIRouter, Depends, Query
from pydantic import BaseModel, Field

from app.core.security import (
    AuthenticatedUser,
    rate_limit_dependency,
    read_rate_limiter,
    require_roles,
)
from app.models.user import UserRole
from app.routers.requests import _record_audit

router = APIRouter(
    prefix="/ministry/stock-forecast",
    tags=["Bakanlık AI Stok Tükenme Tahmini (RBAC)"],
)

ForecastRegionLiteral = Literal[
    "marmara",
    "aegean",
    "mediterranean",
    "central_anatolia",
    "black_sea",
    "eastern_anatolia",
    "southeastern_anatolia",
]

ForecastSeasonLiteral = Literal[
    "standard",
    "winter_outbreak",
    "summer_holiday",
    "ramadan_holiday",
]

PublicNeedLevelLiteral = Literal["Acil İhtiyaç", "Düşük", "Normal"]

CRITICAL_THRESHOLD_PERCENT = 28.0

_REGION_FACTORS: dict[str, tuple[str, float]] = {
    "marmara": ("Marmara", 1.18),
    "aegean": ("Ege", 1.04),
    "mediterranean": ("Akdeniz", 1.10),
    "central_anatolia": ("İç Anadolu", 1.06),
    "black_sea": ("Karadeniz", 0.99),
    "eastern_anatolia": ("Doğu Anadolu", 0.95),
    "southeastern_anatolia": ("Güneydoğu Anadolu", 1.08),
}

_SEASON_FACTORS: dict[str, tuple[str, float]] = {
    "standard": ("Standart Dönem", 1.00),
    "winter_outbreak": ("Kış / Salgın Dönemi", 1.22),
    "summer_holiday": ("Yaz / Tatil Dönemi", 1.15),
    "ramadan_holiday": ("Ramazan / Bayram", 1.28),
}

_REPLENISHMENT_EFFICIENCY: dict[str, float] = {
    "0-": 0.56,
    "A-": 0.62,
    "B-": 0.64,
    "AB-": 0.60,
    "0+": 0.78,
    "A+": 0.80,
    "B+": 0.86,
    "AB+": 0.90,
}

_BASE_STOCKS: list[tuple[str, int, int]] = [
    ("0-", 18, 42),
    ("A-", 24, 34),
    ("B-", 27, 19),
    ("AB-", 38, 12),
    ("0+", 46, 78),
    ("A+", 52, 85),
    ("B+", 68, 44),
    ("AB+", 79, 21),
]


class StockForecastPoint(BaseModel):
    day_offset: int = Field(ge=0, le=14)
    predicted_fill_percent: float = Field(ge=0.0, le=100.0)
    date_label: str


class BloodStockForecastItem(BaseModel):
    blood_group: str
    current_fill_percent: int = Field(ge=0, le=100)
    daily_need_units: int = Field(ge=0)
    daily_net_drain_percent: float
    horizon_days: int = Field(ge=7, le=14)
    days_until_critical: int | None = None
    is_critical_alert: bool
    warning_message: str
    points: list[StockForecastPoint]


class StockForecastResponse(BaseModel):
    horizon_days: int = Field(ge=7, le=14)
    region: ForecastRegionLiteral
    region_label: str
    season: ForecastSeasonLiteral
    season_label: str
    critical_threshold_percent: float = CRITICAL_THRESHOLD_PERCENT
    critical_alert_count: int
    forecasts: list[BloodStockForecastItem]
    generated_at: str


class PublicBloodNeedItem(BaseModel):
    blood_group: str
    status: PublicNeedLevelLiteral


def _compute_forecast_for_group(
    blood_group: str,
    fill_percent: int,
    daily_need_units: int,
    horizon_days: int,
    region_factor: float,
    season_factor: float,
    now_utc: datetime,
) -> BloodStockForecastItem:
    base_drain = 3.2 + (daily_need_units / 16.0)
    adjusted_gross_drain = base_drain * region_factor * season_factor
    efficiency = _REPLENISHMENT_EFFICIENCY.get(blood_group, 0.72)
    incoming_replenishment = base_drain * efficiency
    daily_net_drain = max(0.4, min(9.5, adjusted_gross_drain - incoming_replenishment))

    points: list[StockForecastPoint] = []
    critical_day: int | None = 0 if fill_percent <= CRITICAL_THRESHOLD_PERCENT else None

    for day in range(horizon_days + 1):
        wave_factor = 0.0 if day == 0 else (0.85 if day % 7 in (5, 6) else 0.0)
        raw_percent = fill_percent - (daily_net_drain * day) - wave_factor
        clamped = max(4.0, min(100.0, raw_percent))

        if critical_day is None and clamped <= CRITICAL_THRESHOLD_PERCENT:
            critical_day = day

        dt = now_utc + timedelta(days=day)
        label = "Bugün" if day == 0 else dt.strftime("%d.%m")
        points.append(
            StockForecastPoint(
                day_offset=day,
                predicted_fill_percent=round(clamped, 1),
                date_label=label,
            )
        )

    if critical_day == 0:
        warning = (
            f"{blood_group} stoğu kritik eşik altında (%{fill_percent}) — "
            "acil çağrı ve takviye önerilir."
        )
    elif critical_day is not None:
        warning = (
            f"{blood_group} stoğu {critical_day} gün içinde kritik eşiğin (%28) altına inebilir."
        )
    else:
        warning = (
            f"{blood_group} stoğu önümüzdeki {horizon_days} gün boyunca "
            "kritik eşiğin üzerinde öngörülüyor."
        )

    return BloodStockForecastItem(
        blood_group=blood_group,
        current_fill_percent=fill_percent,
        daily_need_units=daily_need_units,
        daily_net_drain_percent=round(daily_net_drain, 2),
        horizon_days=horizon_days,
        days_until_critical=critical_day,
        is_critical_alert=critical_day is not None,
        warning_message=warning,
        points=points,
    )


@router.get(
    "",
    response_model=StockForecastResponse,
    dependencies=[Depends(rate_limit_dependency(read_rate_limiter, "ministry-stock-forecast"))],
)
async def get_ministry_stock_forecast(
    horizon_days: int = Query(default=7, ge=7, le=14),
    region: ForecastRegionLiteral = Query(default="marmara"),
    season: ForecastSeasonLiteral = Query(default="standard"),
    current_user: AuthenticatedUser = Depends(
        require_roles(UserRole.MINISTRY, UserRole.ADMIN)
    ),
) -> StockForecastResponse:
    """7G/14G AI Stok Tükenme Tahmini verilerini yalnızca MINISTRY (Bakanlık) rolüne döndürür."""
    region_label, region_factor = _REGION_FACTORS[region]
    season_label, season_factor = _SEASON_FACTORS[season]
    now_utc = datetime.now(timezone.utc)

    forecasts = [
        _compute_forecast_for_group(
            blood_group=bg,
            fill_percent=fill,
            daily_need_units=need,
            horizon_days=horizon_days,
            region_factor=region_factor,
            season_factor=season_factor,
            now_utc=now_utc,
        )
        for bg, fill, need in _BASE_STOCKS
    ]
    critical_count = sum(1 for item in forecasts if item.is_critical_alert)

    _record_audit(
        action="AI_STOK_TAHMIN_SORGUSU",
        actor_email=current_user.email,
        actor_role=current_user.role.value,
        target_id=f"{region}:{season}:{horizon_days}g",
        detail=f"Bakanlık AI stok projeksiyonu görüntülendi ({region_label}, {season_label}, {horizon_days}G).",
    )

    return StockForecastResponse(
        horizon_days=horizon_days,
        region=region,
        region_label=region_label,
        season=season,
        season_label=season_label,
        critical_threshold_percent=CRITICAL_THRESHOLD_PERCENT,
        critical_alert_count=critical_count,
        forecasts=forecasts,
        generated_at=now_utc.isoformat(),
    )


@router.get(
    "/public-needs",
    response_model=list[PublicBloodNeedItem],
    dependencies=[Depends(rate_limit_dependency(read_rate_limiter, "public-blood-needs"))],
)
async def get_public_blood_needs() -> list[PublicBloodNeedItem]:
    """Bağışçılar için operasyonel yüzde ve grafik içermeyen sade ihtiyaç seviyeleri."""
    items: list[PublicBloodNeedItem] = []
    for bg, fill, _ in _BASE_STOCKS:
        if fill <= 28:
            level: PublicNeedLevelLiteral = "Acil İhtiyaç"
        elif fill <= 55:
            level = "Düşük"
        else:
            level = "Normal"
        items.append(PublicBloodNeedItem(blood_group=bg, status=level))
    return items
