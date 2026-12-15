from __future__ import annotations

from dataclasses import dataclass
from datetime import date, datetime, timezone
from typing import Callable, Awaitable

from sqlalchemy import select, update
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.blood_request import BloodRequest, RequestStatus, UrgencyLevel
from app.models.donor_profile import DonorProfile
from app.models.notification import Notification, NotificationStatus
from app.services.ai_matcher import AIDonorMatcher, DonorCandidate
from app.services.geo import haversine_distance_km

URGENCY_BADGES: dict[str, str] = {
    UrgencyLevel.CRITICAL.value: "KRİTİK ACİL",
    UrgencyLevel.URGENT.value: "ACİL",
    UrgencyLevel.NORMAL.value: "NORMAL",
}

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


@dataclass
class FCMPayload:
    """Mobil bildirim kartı ve aciliyet rozetiyle uyumlu FCM veri paketi."""

    request_id: int
    donor_id: int
    title: str
    body: str
    urgency_level: str
    urgency_badge: str
    blood_group: str
    hospital_name: str
    units_needed: int
    match_score: float


FCMSender = Callable[[FCMPayload], Awaitable[str | None]]


async def default_fcm_sender(payload: FCMPayload) -> str | None:
    """Varsayılan asenkron FCM gönderici (gerçek ortamda firebase-admin ile değiştirilir)."""
    return f"fcm-sim-{payload.request_id}-{payload.donor_id}"


def is_waiting_period_complete(gender: str, last_donation_date: date | None, today: date | None = None) -> bool:
    """Erkekler için 90 gün, kadınlar için 120 gün bekleme süresini kontrol eder."""
    if last_donation_date is None:
        return True
    ref_date = today or date.today()
    days_passed = (ref_date - last_donation_date).days
    normalized = gender.strip().lower()
    required_days = 120 if normalized in {"female", "kadın", "kadin", "f"} else 90
    return days_passed >= required_days


class NotificationService:
    """Acil kan talepleri için asenkron bildirim ve geçmiş yönetim servisi."""

    def __init__(self, fcm_sender: FCMSender | None = None) -> None:
        self._fcm_sender = fcm_sender or default_fcm_sender
        self._matcher = AIDonorMatcher()

    async def dispatch_for_request(
        self,
        db: AsyncSession,
        request_id: int,
        max_donors: int = 10,
        radius_km: float = 25.0,
    ) -> list[Notification]:
        """Talep açıkken tıbbi uygunluğu ve bekleme süresi tamamlanmış en yüksek skorlu bağışçılara bildirim gönderir."""
        req = await db.get(BloodRequest, request_id)
        if req is None or req.status != RequestStatus.OPEN:
            return []

        compatible_groups = BLOOD_COMPATIBILITY.get(req.blood_group, {req.blood_group})
        stmt = select(DonorProfile).where(
            DonorProfile.is_eligible.is_(True),
            DonorProfile.blood_group.in_(compatible_groups),
            DonorProfile.latitude.is_not(None),
            DonorProfile.longitude.is_not(None),
        )
        result = await db.execute(stmt)
        profiles = result.scalars().all()

        today = date.today()
        candidates: list[DonorCandidate] = []
        profile_by_user_id: dict[int, DonorProfile] = {}
        for profile in profiles:
            if not is_waiting_period_complete(profile.gender, profile.last_donation_date, today):
                continue
            dist_km = haversine_distance_km(req.latitude, req.longitude, profile.latitude, profile.longitude)
            if dist_km > radius_km:
                continue
            days_since = (today - profile.last_donation_date).days if profile.last_donation_date else 365
            candidates.append(
                DonorCandidate(
                    donor_id=profile.user_id,
                    display_name=f"Bağışçı #{profile.user_id}",
                    blood_type=profile.blood_group,
                    distance_km=dist_km,
                    days_since_last_donation=days_since,
                    response_rate=0.85,
                )
            )
            profile_by_user_id[profile.user_id] = profile

        scored_matches = self._matcher.score_candidates(candidates, urgency=req.urgency_level.value)
        selected = [(profile_by_user_id[m.donor_id], m.match_score) for m in scored_matches[:max_donors]]

        urgency_val = req.urgency_level.value
        badge = URGENCY_BADGES.get(urgency_val, "ACİL")
        notifications: list[Notification] = []

        for profile, score in selected:
            # Talep bu arada kapatıldıysa ek bildirim gönderimini durdur
            await db.refresh(req)
            if req.status != RequestStatus.OPEN:
                break

            title = f"[{badge}] {req.blood_group} Kan İhtiyacı"
            body = f"{req.hospital_name} için {req.units_needed} ünite {req.blood_group} kan bağışı gerekiyor."
            payload = FCMPayload(
                request_id=req.id,
                donor_id=profile.user_id,
                title=title,
                body=body,
                urgency_level=urgency_val,
                urgency_badge=badge,
                blood_group=req.blood_group,
                hospital_name=req.hospital_name,
                units_needed=req.units_needed,
                match_score=round(score, 3),
            )
            fcm_id = await self._fcm_sender(payload)
            notif = Notification(
                request_id=req.id,
                donor_id=profile.user_id,
                title=title,
                body=body,
                urgency_badge=badge,
                match_score=round(score, 3),
                status=NotificationStatus.SENT,
                fcm_message_id=fcm_id,
            )
            db.add(notif)
            notifications.append(notif)

        await db.commit()
        for notif in notifications:
            await db.refresh(notif)
        return notifications

    async def cancel_pending_for_request(self, db: AsyncSession, request_id: int) -> int:
        """Talep kapatıldığında bekleyen/gönderilmiş bildirimleri iptal eder."""
        stmt = (
            update(Notification)
            .where(
                Notification.request_id == request_id,
                Notification.status.in_([NotificationStatus.PENDING, NotificationStatus.SENT]),
            )
            .values(status=NotificationStatus.CANCELLED)
        )
        res = await db.execute(stmt)
        await db.commit()
        return res.rowcount or 0

    async def mark_as_read(self, db: AsyncSession, notification_id: int, donor_id: int) -> Notification | None:
        """Bildirimi okundu olarak işaretler."""
        notif = await db.get(Notification, notification_id)
        if notif is None or notif.donor_id != donor_id:
            return None
        notif.is_read = True
        if notif.status == NotificationStatus.SENT:
            notif.status = NotificationStatus.READ
        await db.commit()
        await db.refresh(notif)
        return notif

    async def record_response(
        self, db: AsyncSession, request_id: int, donor_id: int, accepted: bool
    ) -> Notification | None:
        """Bağışçının talebe verdiği kabul/ret yanıtını bildirim geçmişine işler."""
        stmt = select(Notification).where(
            Notification.request_id == request_id,
            Notification.donor_id == donor_id,
        )
        result = await db.execute(stmt)
        notif = result.scalars().first()
        if notif is None:
            return None
        notif.is_read = True
        notif.status = NotificationStatus.ACCEPTED if accepted else NotificationStatus.REJECTED
        notif.responded_at = datetime.now(timezone.utc)
        await db.commit()
        await db.refresh(notif)
        return notif
