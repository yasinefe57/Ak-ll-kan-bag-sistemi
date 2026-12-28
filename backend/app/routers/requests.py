from __future__ import annotations

from collections import deque
from datetime import datetime, timedelta, timezone
import secrets
from typing import Literal, Optional

from fastapi import APIRouter, BackgroundTasks, Depends, HTTPException, status
from pydantic import BaseModel, Field, field_validator

from app.core.config import settings
from app.core.security import (
    AuthenticatedUser,
    mask_email,
    mask_sensitive_text,
    rate_limit_dependency,
    read_rate_limiter,
    request_rate_limiter,
    require_roles,
    sanitize_text_input,
    sensitive_action_rate_limiter,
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

SIMULATED_SMS_OTP = "482916"
MAX_SUSPICIOUS_REPORTS = 3
TTL_HOURS = 24
COOLDOWN_HOURS = 24

# KVKK onay kaydı: (request_id, donor_id) -> onaylandı mı
DONOR_CONSENT_STORE: dict[tuple[int, int], bool] = {}

# Güvenlik ve Anti-Spam Denetim Günlüğü (Audit Log) — sınırlı bellek tamponu
AUDIT_LOG_STORE: deque[dict[str, object]] = deque(maxlen=1000)

# Üretim ortamında dinamik 6 haneli OTP deposu: email -> (kod, son_gecerlilik)
_DYNAMIC_OTP_STORE: dict[str, tuple[str, datetime]] = {}


def _is_simulated_otp_allowed() -> bool:
    return (
        settings.APP_ENV.strip().lower() != "production"
        and settings.ENABLE_SIMULATED_OTP
    )


def _verify_sms_otp(user_email: str, code: str | None) -> bool:
    if not code:
        return False
    if _is_simulated_otp_allowed() and secrets.compare_digest(code, SIMULATED_SMS_OTP):
        return True
    stored = _DYNAMIC_OTP_STORE.get(user_email.lower())
    if not stored:
        return False
    expected_code, expires_at = stored
    if datetime.now(timezone.utc) > expires_at:
        _DYNAMIC_OTP_STORE.pop(user_email.lower(), None)
        return False
    if secrets.compare_digest(code, expected_code):
        _DYNAMIC_OTP_STORE.pop(user_email.lower(), None)
        return True
    return False


def _record_audit(
    *,
    action: str,
    actor_email: str,
    actor_role: str,
    target_id: str,
    detail: str,
) -> dict[str, object]:
    masked_actor = actor_email if actor_email == "system" else mask_email(actor_email)
    entry: dict[str, object] = {
        "timestamp": datetime.now(timezone.utc).isoformat(),
        "action": action,
        "actor_email": masked_actor,
        "actor_role": actor_role,
        "target_id": target_id,
        "detail": mask_sensitive_text(detail),
    }
    AUDIT_LOG_STORE.appendleft(entry)
    return entry


def _archive_expired_records(now: Optional[datetime] = None) -> list[int]:
    check_time = now or datetime.now(timezone.utc)
    archived_ids: list[int] = []
    for req_id, record in SAMPLE_REQUESTS.items():
        if record.verification_status in {
            "pending_hospital_approval",
            "verified_institutional",
        } and (check_time - record.last_renewed_at) >= timedelta(hours=TTL_HOURS):
            record.verification_status = "archived_expired"
            record.verified_badge = None
            archived_ids.append(req_id)
            _record_audit(
                action="TTL_OTO_ARSIV",
                actor_email="system",
                actor_role="system",
                target_id=str(req_id),
                detail="24 saat içinde hastane tarafından yenilenmediği için otomatik arşivlendi (TTL).",
            )
    return archived_ids


def _match_and_dispatch(
    record: BloodRequestRecord,
    radius_km: float,
    background_tasks: BackgroundTasks,
) -> tuple[int, bool]:
    compatible_groups = BLOOD_COMPATIBILITY.get(record.blood_type, {record.blood_type})
    blood_filtered = [d for d in SAMPLE_DONORS if d.blood_type in compatible_groups]
    nearby = filter_by_bounding_box_and_radius(
        items=blood_filtered,
        center_lat=record.latitude,
        center_lon=record.longitude,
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
        )
        for donor, distance_km in nearby
    ]
    scored = _matcher.score_candidates(candidates, urgency=record.urgency)
    donor_ids = [m.donor_id for m in scored]

    notification_queued = len(donor_ids) > 0
    if notification_queued:
        background_tasks.add_task(
            notification_dispatcher.dispatch_emergency_alert,
            request_id=record.request_id,
            donor_ids=donor_ids,
            blood_type=record.blood_type,
            urgency=record.urgency,
            hospital_name=record.hospital_name,
        )
    return len(donor_ids), notification_queued


class CreateBloodRequestPayload(BaseModel):
    blood_type: BloodGroupLiteral
    urgency: UrgencyLiteral = "critical"
    units_needed: int = Field(default=1, ge=1, le=10)
    hospital_name: str = Field(..., min_length=3, max_length=200)
    department: Optional[str] = Field(default=None, min_length=2, max_length=120)
    protocol_no: Optional[str] = Field(default=None, min_length=6, max_length=64)
    edevlet_verified: bool = False
    sms_otp_code: Optional[str] = Field(default=None, pattern=r"^\d{6}$")
    latitude: float = Field(..., ge=-90.0, le=90.0)
    longitude: float = Field(..., ge=-180.0, le=180.0)
    radius_km: float = Field(default=15.0, ge=1.0, le=100.0)

    @field_validator("hospital_name")
    @classmethod
    def sanitize_hospital_name(cls, v: str) -> str:
        return sanitize_text_input(v, field_name="Hastane Adı")

    @field_validator("department")
    @classmethod
    def sanitize_department(cls, v: Optional[str]) -> Optional[str]:
        if v is None:
            return None
        return sanitize_text_input(v, field_name="Bölüm")

    @field_validator("protocol_no")
    @classmethod
    def sanitize_protocol(cls, v: Optional[str]) -> Optional[str]:
        if v is None:
            return None
        return sanitize_text_input(v, field_name="Protokol No")


class CreateBloodRequestResponse(BaseModel):
    request_id: int
    blood_type: str
    urgency: str
    hospital_name: str
    department: str
    protocol_no: str
    verification_status: str
    verified_badge: Optional[str] = None
    matched_donor_count: int
    notification_queued: bool
    message: str


class ReviewRequestPayload(BaseModel):
    approve: bool
    rejection_reason: Optional[str] = Field(default=None, max_length=240)
    radius_km: float = Field(default=15.0, ge=1.0, le=100.0)

    @field_validator("rejection_reason")
    @classmethod
    def sanitize_rejection_reason(cls, v: Optional[str]) -> Optional[str]:
        if v is None:
            return None
        return sanitize_text_input(v, field_name="Ret Gerekçesi")


class ReviewRequestResponse(BaseModel):
    request_id: int
    verification_status: str
    verified_badge: Optional[str] = None
    matched_donor_count: int
    notification_queued: bool
    message: str


class ReportSuspiciousResponse(BaseModel):
    request_id: int
    report_count: int
    auto_hidden: bool
    verification_status: str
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
    user: AuthenticatedUser = Depends(
        require_roles(UserRole.DONOR, UserRole.PATIENT, UserRole.HOSPITAL, UserRole.ADMIN)
    ),
) -> CreateBloodRequestResponse:
    """
    Acil kan talebi oluşturur.
    - Vatandaş/hasta yakını talepleri: e-Devlet + 6 haneli SMS OTP + Bölüm & Protokol No
      zorunludur; 1 aktif talep ve 24s cooldown uygulanır; doğrudan yayına girmez,
      'pending_hospital_approval' (Hastane Onayı Bekliyor) durumuna düşer.
    - Hastane/Admin talepleri: Doğrudan 'verified_institutional' olarak yayına alınır.
    """
    now = datetime.now(timezone.utc)
    _archive_expired_records(now=now)

    is_institutional = user.role in {UserRole.HOSPITAL, UserRole.ADMIN}
    protocol = (payload.protocol_no or "").strip().upper()
    department = (payload.department or "Acil Servis (Kırmızı Alan)").strip()
    otp_verified = is_institutional

    if not is_institutional:
        if not payload.edevlet_verified:
            _record_audit(
                action="ANTI_SPAM_ENGELI",
                actor_email=user.email,
                actor_role=user.role.value,
                target_id=protocol or "N/A",
                detail="e-Devlet/e-Nabız doğrulaması olmadan talep açma denemesi engellendi.",
            )
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Sadece e-Devlet/e-Nabız (simülasyon) ile doğrulanmış hesaplar acil kan talebi açabilir.",
            )

        otp_verified = _verify_sms_otp(user.email, payload.sms_otp_code)
        if not otp_verified:
            _record_audit(
                action="ANTI_SPAM_ENGELI",
                actor_email=user.email,
                actor_role=user.role.value,
                target_id=protocol or "N/A",
                detail="6 haneli SMS OTP doğrulaması başarısız olduğu için talep engellendi.",
            )
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Talep onayı için geçerli 6 haneli SMS OTP kodu zorunludur.",
            )

        if not payload.department or len(protocol) < 6:
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                detail="Talep formunda Hastane Adı, Bölüm ve Hasta Protokol/Barkod Numarası zorunludur.",
            )

        # Kullanıcı başına maks. 1 aktif acil talep kuralı
        active_by_user = any(
            r.requester_email.lower() == user.email.lower()
            and r.verification_status in {"pending_hospital_approval", "verified_institutional"}
            for r in SAMPLE_REQUESTS.values()
        )
        if active_by_user:
            _record_audit(
                action="ANTI_SPAM_ENGELI",
                actor_email=user.email,
                actor_role=user.role.value,
                target_id=protocol,
                detail="Kullanıcı başına 1 aktif acil talep sınırı aşıldı.",
            )
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="Kullanıcı başına en fazla 1 aktif acil kan talebi açılabilir.",
            )

        # Aynı kullanıcı için 24 saat cooldown
        recent_user = any(
            r.requester_email.lower() == user.email.lower()
            and (now - r.created_at) < timedelta(hours=COOLDOWN_HOURS)
            for r in SAMPLE_REQUESTS.values()
        )
        if recent_user:
            _record_audit(
                action="ANTI_SPAM_ENGELI",
                actor_email=user.email,
                actor_role=user.role.value,
                target_id=protocol,
                detail="Aynı kullanıcı için 24 saat bekleme süresi (cooldown) aktif.",
            )
            raise HTTPException(
                status_code=status.HTTP_429_TOO_MANY_REQUESTS,
                detail="Aynı kullanıcı 24 saat içinde yeni bir acil talep açamaz (cooldown).",
            )

        # Aynı protokol numarası için 24 saat cooldown
        recent_protocol = any(
            r.protocol_no.upper() == protocol
            and (now - r.created_at) < timedelta(hours=COOLDOWN_HOURS)
            for r in SAMPLE_REQUESTS.values()
        )
        if recent_protocol:
            _record_audit(
                action="ANTI_SPAM_ENGELI",
                actor_email=user.email,
                actor_role=user.role.value,
                target_id=protocol,
                detail="Aynı hasta protokol numarası için 24 saat bekleme süresi (cooldown) aktif.",
            )
            raise HTTPException(
                status_code=status.HTTP_429_TOO_MANY_REQUESTS,
                detail="Aynı hasta protokol/barkod numarası için 24 saat bekleme süresi (cooldown) uygulanır.",
            )

    next_id = max(SAMPLE_REQUESTS.keys(), default=0) + 1
    verification_status = (
        "verified_institutional" if is_institutional else "pending_hospital_approval"
    )
    verified_badge = "Doğrulanmış Kurumsal Talep" if is_institutional else None

    record = BloodRequestRecord(
        request_id=next_id,
        blood_type=payload.blood_type,
        urgency=payload.urgency,
        latitude=payload.latitude,
        longitude=payload.longitude,
        hospital_name=payload.hospital_name.strip(),
        department=department,
        protocol_no=protocol,
        requester_email=user.email,
        verification_status=verification_status,
        verified_badge=verified_badge,
        sms_otp_verified=otp_verified,
        created_at=now,
        last_renewed_at=now,
    )
    SAMPLE_REQUESTS[next_id] = record

    if is_institutional:
        matched_count, notification_queued = _match_and_dispatch(
            record, payload.radius_km, background_tasks
        )
        _record_audit(
            action="HASTANE_ONAYI",
            actor_email=user.email,
            actor_role=user.role.value,
            target_id=str(next_id),
            detail=f"Kurumsal {record.blood_type} talebi doğrudan yayına alındı.",
        )
        msg = "Acil kan talebiniz oluşturuldu ve uygun bağışçılara bildirim kuyruğuna alındı."
    else:
        matched_count, notification_queued = 0, False
        _record_audit(
            action="TALEP_ACILDI_PENDING",
            actor_email=user.email,
            actor_role=user.role.value,
            target_id=str(next_id),
            detail=f"Vatandaş talebi ({protocol}) SMS OTP ile doğrulandı — Hastane Onayı Bekliyor (Pending).",
        )
        msg = "Talebiniz alındı ve Hastane Onayı Bekliyor (Pending) kuyruğuna iletildi."

    return CreateBloodRequestResponse(
        request_id=next_id,
        blood_type=record.blood_type,
        urgency=record.urgency,
        hospital_name=record.hospital_name,
        department=record.department,
        protocol_no=record.protocol_no,
        verification_status=record.verification_status,
        verified_badge=record.verified_badge,
        matched_donor_count=matched_count,
        notification_queued=notification_queued,
        message=msg,
    )


@router.post(
    "/{request_id}/review",
    response_model=ReviewRequestResponse,
    dependencies=[Depends(rate_limit_dependency(sensitive_action_rate_limiter, "review_request"))],
)
async def review_pending_request(
    request_id: int,
    payload: ReviewRequestPayload,
    background_tasks: BackgroundTasks,
    user: AuthenticatedUser = Depends(require_roles(UserRole.HOSPITAL, UserRole.ADMIN)),
) -> ReviewRequestResponse:
    """Hastane/Hekim onayı veya reddi: Onaylanan talep 'Doğrulanmış Kurumsal Talep' rozetiyle yayına alınır."""
    record = SAMPLE_REQUESTS.get(request_id)
    if record is None:
        raise HTTPException(status_code=404, detail="Kan talebi bulunamadı.")

    now = datetime.now(timezone.utc)
    if payload.approve:
        record.verification_status = "verified_institutional"
        record.verified_badge = "Doğrulanmış Kurumsal Talep"
        record.last_renewed_at = now
        matched_count, notification_queued = _match_and_dispatch(
            record, payload.radius_km, background_tasks
        )
        _record_audit(
            action="HASTANE_ONAYI",
            actor_email=user.email,
            actor_role=user.role.value,
            target_id=str(request_id),
            detail="Talep hastane tarafından onaylandı ve Doğrulanmış Kurumsal Talep rozetiyle yayına alındı.",
        )
        return ReviewRequestResponse(
            request_id=request_id,
            verification_status=record.verification_status,
            verified_badge=record.verified_badge,
            matched_donor_count=matched_count,
            notification_queued=notification_queued,
            message="Talep onaylandı ve Doğrulanmış Kurumsal Talep rozetiyle yayına alındı.",
        )

    record.verification_status = "rejected"
    record.verified_badge = None
    record.rejection_reason = payload.rejection_reason or "Protokol/barkod doğrulanamadı."
    _record_audit(
        action="HASTANE_RETTI",
        actor_email=user.email,
        actor_role=user.role.value,
        target_id=str(request_id),
        detail=f"Talep reddedildi: {record.rejection_reason}",
    )
    return ReviewRequestResponse(
        request_id=request_id,
        verification_status=record.verification_status,
        verified_badge=None,
        matched_donor_count=0,
        notification_queued=False,
        message="Talep hastane tarafından reddedildi.",
    )


@router.post(
    "/{request_id}/renew",
    dependencies=[Depends(rate_limit_dependency(sensitive_action_rate_limiter, "renew_request"))],
)
async def renew_request_ttl(
    request_id: int,
    user: AuthenticatedUser = Depends(require_roles(UserRole.HOSPITAL, UserRole.ADMIN)),
) -> dict[str, object]:
    """Hastane tarafından talebin 24 saatlik TTL süresini yeniler."""
    record = SAMPLE_REQUESTS.get(request_id)
    if record is None:
        raise HTTPException(status_code=404, detail="Kan talebi bulunamadı.")

    record.last_renewed_at = datetime.now(timezone.utc)
    _record_audit(
        action="TTL_YENILENDI",
        actor_email=user.email,
        actor_role=user.role.value,
        target_id=str(request_id),
        detail="Talebin 24 saatlik TTL süresi hastane tarafından yenilendi.",
    )
    return {
        "request_id": request_id,
        "last_renewed_at": record.last_renewed_at.isoformat(),
        "message": "Talebin 24 saatlik yayın süresi (TTL) yenilendi.",
    }


@router.post(
    "/archive-expired",
    dependencies=[Depends(rate_limit_dependency(sensitive_action_rate_limiter, "archive_expired"))],
)
async def archive_expired_requests_endpoint(
    _user: AuthenticatedUser = Depends(require_roles(UserRole.HOSPITAL, UserRole.ADMIN)),
) -> dict[str, object]:
    """24 saat içinde hastane tarafından yenilenmeyen talepleri otomatik arşivler."""
    archived_ids = _archive_expired_records()
    return {
        "archived_request_ids": archived_ids,
        "archived_count": len(archived_ids),
    }


@router.post(
    "/{request_id}/report",
    response_model=ReportSuspiciousResponse,
    dependencies=[Depends(rate_limit_dependency(sensitive_action_rate_limiter, "report_suspicious"))],
)
async def report_suspicious_request(
    request_id: int,
    user: AuthenticatedUser = Depends(
        require_roles(UserRole.DONOR, UserRole.HOSPITAL, UserRole.ADMIN)
    ),
) -> ReportSuspiciousResponse:
    """Şüpheli talep bildirimi: 3 rapora ulaşan talep otomatik olarak gizlenir ve Audit Log'a yazılır."""
    record = SAMPLE_REQUESTS.get(request_id)
    if record is None:
        raise HTTPException(status_code=404, detail="Kan talebi bulunamadı.")

    reporter = user.email.lower()
    if reporter in record.reported_by:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Bu talebi daha önce şüpheli olarak bildirdiniz.",
        )

    record.reported_by.append(reporter)
    record.report_count += 1
    auto_hidden = record.report_count >= MAX_SUSPICIOUS_REPORTS

    _record_audit(
        action="SUPHELI_BILDIRIM",
        actor_email=user.email,
        actor_role=user.role.value,
        target_id=str(request_id),
        detail=f"Şüpheli talep bildirimi ({record.report_count}/{MAX_SUSPICIOUS_REPORTS}).",
    )

    if auto_hidden:
        record.verification_status = "hidden_suspicious"
        record.verified_badge = None
        _record_audit(
            action="OTO_GIZLENDI_3_RAPOR",
            actor_email="system",
            actor_role="system",
            target_id=str(request_id),
            detail="3 şüpheli bildirim eşiğine ulaştığı için talep otomatik gizlendi.",
        )

    return ReportSuspiciousResponse(
        request_id=request_id,
        report_count=record.report_count,
        auto_hidden=auto_hidden,
        verification_status=record.verification_status,
        message=(
            "Talep 3 şüpheli bildirime ulaştığı için otomatik gizlendi."
            if auto_hidden
            else f"Şüpheli talep bildirildi ({record.report_count}/{MAX_SUSPICIOUS_REPORTS})."
        ),
    )


@router.get(
    "/audit-logs",
    dependencies=[Depends(rate_limit_dependency(read_rate_limiter, "audit_logs"))],
)
async def get_audit_logs(
    _user: AuthenticatedUser = Depends(require_roles(UserRole.HOSPITAL, UserRole.ADMIN)),
) -> dict[str, object]:
    """Güvenlik ve anti-spam denetim günlüğü kayıtlarını döndürür."""
    items = list(AUDIT_LOG_STORE)[:50]
    return {
        "total": len(AUDIT_LOG_STORE),
        "items": items,
    }


@router.post(
    "/{request_id}/respond",
    response_model=DonorRespondResponse,
    dependencies=[Depends(rate_limit_dependency(request_rate_limiter, "donor_respond"))],
)
async def respond_to_request(
    request_id: int,
    payload: DonorRespondPayload,
    user: AuthenticatedUser = Depends(require_roles(UserRole.DONOR)),
) -> DonorRespondResponse:
    """Bağışçının acil çağrıyı kabul/ret etmesi (IDOR korumalı + KVKK onay kaydı)."""
    if request_id not in SAMPLE_REQUESTS:
        raise HTTPException(status_code=404, detail="Kan talebi bulunamadı.")

    donor = next((d for d in SAMPLE_DONORS if d.donor_id == payload.donor_id), None)
    if donor is None:
        raise HTTPException(status_code=404, detail="Bağışçı kaydı bulunamadı.")

    if donor.email.lower() != user.email.lower():
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Yalnızca kendi bağışçı kaydınız adına yanıt verebilirsiniz.",
        )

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
    dependencies=[Depends(rate_limit_dependency(sensitive_action_rate_limiter, "donor_contact"))],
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
