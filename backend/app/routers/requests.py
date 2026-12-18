from __future__ import annotations

from typing import Literal, Optional

from fastapi import APIRouter, BackgroundTasks, Depends, HTTPException, status
from pydantic import BaseModel, Field

from app.core.security import (
    AuthenticatedUser,
    rate_limit_dependency,
    request_rate_limiter,
    require_roles,
)
from app.models.user import UserRole
from app.routers.matches import (
    BLOOD_COMPATIBILITY,
    SAMPLE_DONORS,
    SAMPLE_REQUESTS,
    BloodRequestRecord,
    _matcher,
)
from app.services.ai_matcher import DonorCandidate
from app.services.geo import filter_by_bounding_box_and_radius
from app.services.notifications import notification_dispatcher

router = APIRouter(prefix="/requests", tags=["Acil Kan Talepleri"])

BloodGroupLiteral = Literal["0-", "0+", "A-", "A+", "B-", "B+", "AB-", "AB+"]
UrgencyLiteral = Literal["normal", "urgent", "critical"]

# KVKK onay kaydı: (request_id, donor_id) -> onaylandı mı
DONOR_CONSENT_STORE: dict[tuple[int, int], bool] = {}


class CreateBloodRequestPayload(BaseModel):
    blood_type: BloodGroupLiteral
    urgency: UrgencyLiteral = "critical"
    units_needed: int = Field(default=1, ge=1, le=10)
    hospital_name: str = Field(..., min_length=3, max_length=200)
    latitude: float = Field(..., ge=-90.0, le=90.0)
    longitude: float = Field(..., ge=-180.0, le=180.0)
    radius_km: float = Field(default=15.0, ge=1.0, le=100.0)


class CreateBloodRequestResponse(BaseModel):
    request_id: int
    blood_type: str
    urgency: str
    hospital_name: str
    matched_donor_count: int
    notification_queued: bool
    message: str


class DonorRespondPayload(BaseModel):
    donor_id: int = Field(..., ge=1)
    accept: bool


class DonorContactPayload(BaseModel):
    donor_id: int
    display_name: str
    phone_number: str
    address: str


class DonorRespondResponse(BaseModel):
    request_id: int
    donor_id: int
    status: Literal["accepted", "declined"]
    contact_shared: bool
    contact: Optional[DonorContactPayload] = None
    message: str


@router.post(
    "",
    response_model=CreateBloodRequestResponse,
    status_code=status.HTTP_201_CREATED,
    dependencies=[Depends(rate_limit_dependency(request_rate_limiter, "create_request"))],
)
async def create_blood_request(
    payload: CreateBloodRequestPayload,
    background_tasks: BackgroundTasks,
    _user: AuthenticatedUser = Depends(
        require_roles(UserRole.DONOR, UserRole.PATIENT, UserRole.HOSPITAL, UserRole.ADMIN)
    ),
) -> CreateBloodRequestResponse:
    """Acil kan talebi oluşturur, uyumlu bağışçıları AI ile eşleştirir ve asenkron bildirim kuyruğuna ekler."""
    next_id = max(SAMPLE_REQUESTS.keys(), default=0) + 1
    record = BloodRequestRecord(
        request_id=next_id,
        blood_type=payload.blood_type,
        urgency=payload.urgency,
        latitude=payload.latitude,
        longitude=payload.longitude,
        hospital_name=payload.hospital_name.strip(),
    )
    SAMPLE_REQUESTS[next_id] = record

    compatible_groups = BLOOD_COMPATIBILITY.get(record.blood_type, {record.blood_type})
    blood_filtered = [d for d in SAMPLE_DONORS if d.blood_type in compatible_groups]
    nearby = filter_by_bounding_box_and_radius(
        items=blood_filtered,
        center_lat=record.latitude,
        center_lon=record.longitude,
        radius_km=payload.radius_km,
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
        )
        for donor, distance_km in nearby
    ]
    scored = _matcher.score_candidates(candidates, urgency=record.urgency)
    donor_ids = [m.donor_id for m in scored]

    notification_queued = len(donor_ids) > 0
    if notification_queued:
        background_tasks.add_task(
            notification_dispatcher.dispatch_emergency_alert,
            request_id=next_id,
            donor_ids=donor_ids,
            blood_type=record.blood_type,
            urgency=record.urgency,
            hospital_name=record.hospital_name,
        )

    return CreateBloodRequestResponse(
        request_id=next_id,
        blood_type=record.blood_type,
        urgency=record.urgency,
        hospital_name=record.hospital_name,
        matched_donor_count=len(donor_ids),
        notification_queued=notification_queued,
        message="Acil kan talebiniz oluşturuldu ve uygun bağışçılara bildirim kuyruğuna alındı.",
    )


@router.post(
    "/{request_id}/respond",
    response_model=DonorRespondResponse,
    dependencies=[Depends(rate_limit_dependency(request_rate_limiter, "donor_respond"))],
)
async def respond_to_request(
    request_id: int,
    payload: DonorRespondPayload,
    _user: AuthenticatedUser = Depends(require_roles(UserRole.DONOR)),
) -> DonorRespondResponse:
    """Bağışçının acil çağrıyı kabul/ret etmesi (KVKK: iletişim yalnızca kabulde paylaşılır)."""
    if request_id not in SAMPLE_REQUESTS:
        raise HTTPException(status_code=404, detail="Kan talebi bulunamadı.")

    donor = next((d for d in SAMPLE_DONORS if d.donor_id == payload.donor_id), None)
    if donor is None:
        raise HTTPException(status_code=404, detail="Bağışçı kaydı bulunamadı.")

    DONOR_CONSENT_STORE[(request_id, donor.donor_id)] = payload.accept

    if payload.accept:
        return DonorRespondResponse(
            request_id=request_id,
            donor_id=donor.donor_id,
            status="accepted",
            contact_shared=True,
            contact=DonorContactPayload(
                donor_id=donor.donor_id,
                display_name=donor.display_name,
                phone_number=donor.phone_number,
                address=donor.address,
            ),
            message="Çağrıyı kabul ettiniz. İletişim bilgileriniz hastane ile güvenli şekilde paylaşıldı.",
        )

    return DonorRespondResponse(
        request_id=request_id,
        donor_id=donor.donor_id,
        status="declined",
        contact_shared=False,
        contact=None,
        message="Çağrı reddedildi. İletişim bilgileriniz gizli tutulmaya devam ediyor.",
    )


@router.get(
    "/{request_id}/donor-contact/{donor_id}",
    response_model=DonorContactPayload,
)
async def get_approved_donor_contact(
    request_id: int,
    donor_id: int,
    _user: AuthenticatedUser = Depends(require_roles(UserRole.HOSPITAL, UserRole.ADMIN)),
) -> DonorContactPayload:
    """Hastane/Admin rolü için yalnızca bağışçı onayı varsa açık iletişim bilgisini döndürür."""
    if request_id not in SAMPLE_REQUESTS:
        raise HTTPException(status_code=404, detail="Kan talebi bulunamadı.")

    if not DONOR_CONSENT_STORE.get((request_id, donor_id), False):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="KVKK gereği bağışçı onayı olmadan iletişim bilgilerine erişilemez.",
        )

    donor = next((d for d in SAMPLE_DONORS if d.donor_id == donor_id), None)
    if donor is None:
        raise HTTPException(status_code=404, detail="Bağışçı kaydı bulunamadı.")

    return DonorContactPayload(
        donor_id=donor.donor_id,
        display_name=donor.display_name,
        phone_number=donor.phone_number,
        address=donor.address,
    )
