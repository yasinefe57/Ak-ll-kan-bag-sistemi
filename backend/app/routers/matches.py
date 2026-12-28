from __future__ import annotations

from datetime import datetime, timezone
import math
from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, Query
from pydantic import BaseModel, Field

from app.core.security import (
    AuthenticatedUser,
    rate_limit_dependency,
    read_rate_limiter,
    require_roles,
)
from app.models.user import UserRole
from app.services.ai_matcher import AIDonorMatcher, DonorCandidate
from app.services.geo import filter_by_bounding_box_and_radius

router = APIRouter(prefix="/requests", tags=["Eşleştirme"])
_matcher = AIDonorMatcher()

# Kan grubu uyumluluk haritası (alıcı -> uyumlu bağışçı grupları)
BLOOD_COMPATIBILITY: dict[str, set[str]] = {
    "0-": {"0-"},
    "0+": {"0-", "0+"},
    "A-": {"0-", "A-"},
    "A+": {"0-", "0+", "A-", "A+"},
    "B-": {"0-", "B-"},
    "B+": {"0-", "0+", "B-", "B+"},
    "AB-": {"0-", "A-", "B-", "AB-"},
    "AB+": {"0-", "0+", "A-", "A+", "B-", "B+", "AB-", "AB+"},
}


class DonorRecord(BaseModel):
    """Dahili bağışçı kaydı (KVKK gereği açık telefon/adres dışarıya verilmez)."""

    donor_id: int
    display_name: str
    blood_type: str
    latitude: float
    longitude: float
    days_since_last_donation: int
    response_rate: float
    is_available: bool = True
    calls_last_7_days: int = 0
    email: str = Field(default="", exclude=True)
    phone_number: str = Field(default="+905550000000", exclude=True)
    address: str = Field(default="Gizli Adres", exclude=True)


class BloodRequestRecord(BaseModel):
    request_id: int
    blood_type: str
    urgency: str
    latitude: float
    longitude: float
    hospital_name: str
    department: str = "Acil Servis (Kırmızı Alan)"
    protocol_no: str = ""
    requester_email: str = "hospital@kanbagisi.org"
    verification_status: str = "verified_institutional"
    verified_badge: Optional[str] = "Doğrulanmış Kurumsal Talep"
    sms_otp_verified: bool = True
    created_at: datetime = Field(default_factory=lambda: datetime.now(timezone.utc))
    last_renewed_at: datetime = Field(default_factory=lambda: datetime.now(timezone.utc))
    report_count: int = 0
    reported_by: list[str] = Field(default_factory=list)
    rejection_reason: Optional[str] = None


class DonorMatchItem(BaseModel):
    """Mobil kart bileşenleri için hafif ve KVKK uyumlu eşleşme öğesi."""

    donor_id: int
    display_name: str
    blood_type: str
    distance_km: float
    distance_label: str
    eta_minutes: int
    wave: int
    wave_label: str
    calls_last_7_days: int
    match_score: float
    score_label: str


class WaveSummary(BaseModel):
    wave_1_count: int
    wave_2_count: int
    active_wave: int


class EmptyStateInfo(BaseModel):
    title: str
    message: str
    suggested_radius_km: float


class PaginatedMatchesResponse(BaseModel):
    request_id: int
    blood_type: str
    urgency: str
    radius_km: float
    page: int
    page_size: int
    total_matches: int
    total_pages: int
    items: list[DonorMatchItem]
    wave_summary: WaveSummary
    empty_state: Optional[EmptyStateInfo] = None


# Örnek bellek içi veri deposu (gerçek DB oturumuyla değiştirilebilir)
SAMPLE_REQUESTS: dict[int, BloodRequestRecord] = {
    1: BloodRequestRecord(
        request_id=1,
        blood_type="A+",
        urgency="critical",
        latitude=41.0082,
        longitude=28.9784,
        hospital_name="İstanbul Eğitim ve Araştırma Hastanesi",
    ),
    2: BloodRequestRecord(
        request_id=2,
        blood_type="0-",
        urgency="high",
        latitude=39.9334,
        longitude=32.8597,
        hospital_name="Ankara Şehir Hastanesi",
    ),
}

SAMPLE_DONORS: list[DonorRecord] = [
    DonorRecord(
        donor_id=101,
        display_name="Bağışçı #101",
        blood_type="A+",
        latitude=41.0150,
        longitude=28.9850,
        days_since_last_donation=140,
        response_rate=0.95,
        email="donor@kanbagisi.org",
    ),
    DonorRecord(
        donor_id=102,
        display_name="Bağışçı #102",
        blood_type="0-",
        latitude=41.0320,
        longitude=29.0100,
        days_since_last_donation=110,
        response_rate=0.88,
        email="donor102@kanbagisi.org",
    ),
    DonorRecord(
        donor_id=103,
        display_name="Bağışçı #103",
        blood_type="A-",
        latitude=41.0900,
        longitude=29.0600,
        days_since_last_donation=200,
        response_rate=0.60,
        email="donor103@kanbagisi.org",
    ),
    DonorRecord(
        donor_id=104,
        display_name="Bağışçı #104",
        blood_type="A+",
        latitude=41.0100,
        longitude=28.9800,
        days_since_last_donation=45,  # 90 günden az -> tıbbi olarak uygun değil
        response_rate=0.99,
        email="donor104@kanbagisi.org",
    ),
    DonorRecord(
        donor_id=105,
        display_name="Bağışçı #105",
        blood_type="B+",  # A+ ile uyumsuz
        latitude=41.0120,
        longitude=28.9790,
        days_since_last_donation=150,
        response_rate=0.92,
        email="donor105@kanbagisi.org",
    ),
]


@router.get(
    "/{request_id}/matches",
    response_model=PaginatedMatchesResponse,
    dependencies=[Depends(rate_limit_dependency(read_rate_limiter, "get_matches"))],
)
async def get_request_matches(
    request_id: int,
    radius_km: float = Query(default=15.0, ge=1.0, le=100.0),
    wave: Optional[int] = Query(default=None, ge=1, le=2),
    page: int = Query(default=1, ge=1),
    page_size: int = Query(default=10, ge=1, le=50),
    _user: AuthenticatedUser = Depends(require_roles(UserRole.HOSPITAL, UserRole.ADMIN)),
) -> PaginatedMatchesResponse:
    """
    Acil kan talebi için Bounding-Box + Haversine ile yakın bağışçıları filtreler,
    Scikit-learn tabanlı AI skorlama ve kademeli dalga (1. Dalga 0-5 km, 2. Dalga 5-15 km)
    planlamasıyla sıralar ve sayfalı olarak döndürür.
    """
    req = SAMPLE_REQUESTS.get(request_id)
    if req is None:
        raise HTTPException(status_code=404, detail="Kan talebi bulunamadı.")

    compatible_groups = BLOOD_COMPATIBILITY.get(req.blood_type, {req.blood_type})
    blood_filtered = [d for d in SAMPLE_DONORS if d.blood_type in compatible_groups]

    nearby = filter_by_bounding_box_and_radius(
        items=blood_filtered,
        center_lat=req.latitude,
        center_lon=req.longitude,
        radius_km=radius_km,
        get_coords=lambda d: (d.latitude, d.longitude),
    )

    candidates = [
        DonorCandidate(
            donor_id=donor.donor_id,
            display_name=donor.display_name,
            blood_type=donor.blood_type,
            distance_km=distance_km,
            days_since_last_donation=donor.days_since_last_donation,
            response_rate=donor.response_rate,
            is_available=donor.is_available,
            calls_last_7_days=donor.calls_last_7_days,
            exact_blood_match=(donor.blood_type == req.blood_type),
        )
        for donor, distance_km in nearby
    ]

    all_scored = _matcher.score_candidates(candidates, urgency=req.urgency)
    wave_1_count = sum(1 for m in all_scored if m.wave == 1)
    wave_2_count = sum(1 for m in all_scored if m.wave == 2)

    scored = [m for m in all_scored if wave is None or m.wave == wave]
    total_matches = len(scored)
    total_pages = math.ceil(total_matches / page_size) if total_matches > 0 else 0

    start = (page - 1) * page_size
    end = start + page_size
    page_items = [
        DonorMatchItem(
            donor_id=m.donor_id,
            display_name=m.display_name,
            blood_type=m.blood_type,
            distance_km=m.distance_km,
            distance_label=f"{m.distance_km:.1f} km",
            eta_minutes=m.eta_minutes,
            wave=m.wave,
            wave_label="1. Dalga (0–5 km)" if m.wave == 1 else "2. Dalga (5–15 km)",
            calls_last_7_days=m.calls_last_7_days,
            match_score=m.match_score,
            score_label=f"%{round(m.match_score)} Uygun",
        )
        for m in scored[start:end]
    ]

    empty_state = None
    if total_matches == 0:
        suggested = min(100.0, round(radius_km * 2.0, 1))
        empty_state = EmptyStateInfo(
            title="Yakınınızda uygun bağışçı bulunamadı",
            message=(
                f"{radius_km:.0f} km yarıçapında uygun bağışçı bulunamadı. "
                f"Arama yarıçapını {suggested:.0f} km'ye genişletmeyi deneyebilirsiniz."
            ),
            suggested_radius_km=suggested,
        )

    return PaginatedMatchesResponse(
        request_id=req.request_id,
        blood_type=req.blood_type,
        urgency=req.urgency,
        radius_km=radius_km,
        page=page,
        page_size=page_size,
        total_matches=total_matches,
        total_pages=total_pages,
        items=page_items,
        wave_summary=WaveSummary(
            wave_1_count=wave_1_count,
            wave_2_count=wave_2_count,
            active_wave=wave or (1 if wave_1_count > 0 else 2),
        ),
        empty_state=empty_state,
    )
