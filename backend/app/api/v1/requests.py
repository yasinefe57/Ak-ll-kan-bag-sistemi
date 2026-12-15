from __future__ import annotations

import time
from collections import defaultdict, deque
from typing import Literal

from fastapi import APIRouter, BackgroundTasks, Depends, HTTPException, Request, status
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import AsyncSessionLocal, get_db
from app.models.blood_request import BloodRequest, RequestStatus, UrgencyLevel
from app.models.donor_profile import DonorProfile
from app.models.notification import Notification
from app.services.notifications import NotificationService, URGENCY_BADGES

router = APIRouter(prefix="/requests", tags=["Talepler"])
notification_service = NotificationService()


class SlidingWindowRateLimiter:
    """Talep uç noktaları için hafif bellek içi hız sınırlayıcı."""

    def __init__(self, max_requests: int = 30, window_seconds: int = 60) -> None:
        self.max_requests = max_requests
        self.window_seconds = window_seconds
        self._hits: dict[str, deque[float]] = defaultdict(deque)

    def reset(self) -> None:
        self._hits.clear()

    async def __call__(self, request: Request) -> None:
        client_ip = request.client.host if request.client else "unknown"
        now = time.monotonic()
        bucket = self._hits[client_ip]
        while bucket and now - bucket[0] > self.window_seconds:
            bucket.popleft()
        if len(bucket) >= self.max_requests:
            raise HTTPException(
                status_code=status.HTTP_429_TOO_MANY_REQUESTS,
                detail="Çok fazla istek gönderildi. Lütfen kısa bir süre sonra tekrar deneyin.",
            )
        bucket.append(now)


rate_limiter = SlidingWindowRateLimiter(max_requests=30, window_seconds=60)


class CreateRequestPayload(BaseModel):
    """3 adım kuralına uygun sade acil kan talebi oluşturma şeması."""

    requester_id: int = Field(..., gt=0)
    hospital_name: str = Field(..., min_length=2, max_length=200)
    blood_group: Literal["0-", "0+", "A-", "A+", "B-", "B+", "AB-", "AB+"]
    units_needed: int = Field(default=1, ge=1, le=20)
    urgency_level: UrgencyLevel = Field(default=UrgencyLevel.URGENT)
    latitude: float = Field(..., ge=-90.0, le=90.0)
    longitude: float = Field(..., ge=-180.0, le=180.0)
    notes: str | None = Field(default=None, max_length=500)


class RequestResponse(BaseModel):
    id: int
    hospital_name: str
    blood_group: str
    units_needed: int
    urgency_level: str
    urgency_badge: str
    status: str
    message: str


class UpdateStatusPayload(BaseModel):
    status: Literal["fulfilled", "cancelled"]


class RespondPayload(BaseModel):
    donor_id: int = Field(..., gt=0)
    decision: Literal["accept", "reject"]


class SharedContactInfo(BaseModel):
    """KVKK: Yalnızca bağışçı talebi kabul ettiğinde paylaşılır."""

    phone_number: str | None
    address: str | None


class RespondResult(BaseModel):
    request_id: int
    donor_id: int
    decision: str
    message: str
    contact_info: SharedContactInfo | None = None


class NotificationItem(BaseModel):
    id: int
    request_id: int
    donor_id: int
    title: str
    body: str
    urgency_badge: str
    match_score: float
    status: str
    is_read: bool


async def _dispatch_notifications_bg(request_id: int) -> None:
    """Ana HTTP isteğini bloklamadan arka plan oturumuyla bildirimleri gönderir."""
    async with AsyncSessionLocal() as bg_session:
        await notification_service.dispatch_for_request(bg_session, request_id)


@router.post(
    "",
    response_model=RequestResponse,
    status_code=status.HTTP_201_CREATED,
    dependencies=[Depends(rate_limiter)],
)
async def create_blood_request(
    payload: CreateRequestPayload,
    background_tasks: BackgroundTasks,
    db: AsyncSession = Depends(get_db),
) -> RequestResponse:
    """Yeni acil kan talebi oluşturur ve uygun bağışçılara asenkron bildirim kuyruğa alır."""
    new_req = BloodRequest(
        requester_id=payload.requester_id,
        hospital_name=payload.hospital_name,
        blood_group=payload.blood_group,
        units_needed=payload.units_needed,
        urgency_level=payload.urgency_level,
        status=RequestStatus.OPEN,
        latitude=payload.latitude,
        longitude=payload.longitude,
        notes=payload.notes,
    )
    db.add(new_req)
    await db.commit()
    await db.refresh(new_req)

    background_tasks.add_task(_dispatch_notifications_bg, new_req.id)

    urgency_val = new_req.urgency_level.value
    return RequestResponse(
        id=new_req.id,
        hospital_name=new_req.hospital_name,
        blood_group=new_req.blood_group,
        units_needed=new_req.units_needed,
        urgency_level=urgency_val,
        urgency_badge=URGENCY_BADGES.get(urgency_val, "ACİL"),
        status=new_req.status.value,
        message="Acil kan talebi oluşturuldu ve uygun bağışçılara bildirim kuyruğa alındı.",
    )


@router.patch(
    "/{request_id}/status",
    response_model=RequestResponse,
    dependencies=[Depends(rate_limiter)],
)
async def update_request_status(
    request_id: int,
    payload: UpdateStatusPayload,
    db: AsyncSession = Depends(get_db),
) -> RequestResponse:
    """Talep durumunu günceller (open -> fulfilled / cancelled) ve ek bildirimleri durdurur."""
    req = await db.get(BloodRequest, request_id)
    if req is None:
        raise HTTPException(status_code=404, detail="Kan talebi bulunamadı.")
    if req.status != RequestStatus.OPEN:
        raise HTTPException(
            status_code=400,
            detail="Yalnızca açık durumdaki talepler güncellenebilir.",
        )

    req.status = RequestStatus(payload.status)
    await db.commit()
    await db.refresh(req)

    await notification_service.cancel_pending_for_request(db, req.id)

    urgency_val = req.urgency_level.value
    status_msg = (
        "Kan talebi karşılandı olarak işaretlendi."
        if req.status == RequestStatus.FULFILLED
        else "Kan talebi iptal edildi."
    )
    return RequestResponse(
        id=req.id,
        hospital_name=req.hospital_name,
        blood_group=req.blood_group,
        units_needed=req.units_needed,
        urgency_level=urgency_val,
        urgency_badge=URGENCY_BADGES.get(urgency_val, "ACİL"),
        status=req.status.value,
        message=status_msg,
    )


@router.post(
    "/{request_id}/respond",
    response_model=RespondResult,
    dependencies=[Depends(rate_limiter)],
)
async def respond_to_request(
    request_id: int,
    payload: RespondPayload,
    db: AsyncSession = Depends(get_db),
) -> RespondResult:
    """Bağışçının talebi kabul/ret yanıtını işler. İletişim bilgisi yalnızca kabulde paylaşılır."""
    req = await db.get(BloodRequest, request_id)
    if req is None:
        raise HTTPException(status_code=404, detail="Kan talebi bulunamadı.")
    if req.status != RequestStatus.OPEN:
        raise HTTPException(
            status_code=400,
            detail="Bu kan talebi artık aktif değil.",
        )

    accepted = payload.decision == "accept"
    await notification_service.record_response(db, request_id, payload.donor_id, accepted)

    contact_info: SharedContactInfo | None = None
    if accepted:
        stmt = select(DonorProfile).where(DonorProfile.user_id == payload.donor_id)
        res = await db.execute(stmt)
        profile = res.scalars().first()
        if profile is not None:
            contact_info = SharedContactInfo(
                phone_number=profile.phone_number,
                address=profile.address,
            )
        msg = "Bağış teklifiniz onaylandı. İletişim bilgileriniz hastane ile paylaşıldı."
    else:
        msg = "Talebi reddettiniz. Kişisel bilgileriniz gizli tutuldu."

    return RespondResult(
        request_id=request_id,
        donor_id=payload.donor_id,
        decision=payload.decision,
        message=msg,
        contact_info=contact_info,
    )


@router.get("/notifications/{donor_id}", response_model=list[NotificationItem])
async def list_donor_notifications(
    donor_id: int,
    db: AsyncSession = Depends(get_db),
) -> list[NotificationItem]:
    """Bağışçının bildirim geçmişini listeler."""
    stmt = (
        select(Notification)
        .where(Notification.donor_id == donor_id)
        .order_by(Notification.created_at.desc())
    )
    res = await db.execute(stmt)
    items = res.scalars().all()
    return [
        NotificationItem(
            id=n.id,
            request_id=n.request_id,
            donor_id=n.donor_id,
            title=n.title,
            body=n.body,
            urgency_badge=n.urgency_badge,
            match_score=n.match_score,
            status=n.status.value,
            is_read=n.is_read,
        )
        for n in items
    ]


@router.patch("/notifications/{notification_id}/read", response_model=NotificationItem)
async def mark_notification_read(
    notification_id: int,
    donor_id: int,
    db: AsyncSession = Depends(get_db),
) -> NotificationItem:
    """Bildirimi okundu olarak işaretler."""
    notif = await notification_service.mark_as_read(db, notification_id, donor_id)
    if notif is None:
        raise HTTPException(status_code=404, detail="Bildirim bulunamadı.")
    return NotificationItem(
        id=notif.id,
        request_id=notif.request_id,
        donor_id=notif.donor_id,
        title=notif.title,
        body=notif.body,
        urgency_badge=notif.urgency_badge,
        match_score=notif.match_score,
        status=notif.status.value,
        is_read=notif.is_read,
    )
