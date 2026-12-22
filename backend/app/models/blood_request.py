from datetime import datetime
from enum import Enum
from typing import TYPE_CHECKING

from sqlalchemy import (
    Boolean,
    DateTime,
    Enum as SQLEnum,
    Float,
    ForeignKey,
    Index,
    Integer,
    String,
    Text,
    func,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.core.database import Base

if TYPE_CHECKING:
    from app.models.donation import Donation
    from app.models.user import User


class RequestStatus(str, Enum):
    PENDING_HOSPITAL_APPROVAL = "pending_hospital_approval"
    OPEN = "open"
    FULFILLED = "fulfilled"
    CANCELLED = "cancelled"
    REJECTED = "rejected"
    ARCHIVED_EXPIRED = "archived_expired"
    HIDDEN_SUSPICIOUS = "hidden_suspicious"


class UrgencyLevel(str, Enum):
    NORMAL = "normal"
    URGENT = "urgent"
    CRITICAL = "critical"


class BloodRequest(Base):
    """Acil veya planlı kan bağışı talepleri (iki aşamalı hastane onayı ve anti-spam destekli)."""

    __tablename__ = "blood_requests"
    __table_args__ = (
        Index("ix_blood_requests_location", "latitude", "longitude"),
        Index(
            "ix_blood_requests_active_lookup",
            "status",
            "blood_group",
            "latitude",
            "longitude",
        ),
    )

    id: Mapped[int] = mapped_column(primary_key=True, autoincrement=True)
    requester_id: Mapped[int] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True
    )
    hospital_name: Mapped[str] = mapped_column(String(200), nullable=False)
    department: Mapped[str] = mapped_column(
        String(120), default="Acil Servis (Kırmızı Alan)", nullable=False
    )
    protocol_no: Mapped[str] = mapped_column(
        String(64), default="", index=True, nullable=False
    )
    blood_group: Mapped[str] = mapped_column(String(5), index=True, nullable=False)
    units_needed: Mapped[int] = mapped_column(Integer, default=1, nullable=False)
    urgency_level: Mapped[UrgencyLevel] = mapped_column(
        SQLEnum(UrgencyLevel, values_callable=lambda x: [e.value for e in x]),
        default=UrgencyLevel.URGENT,
        nullable=False,
    )
    status: Mapped[RequestStatus] = mapped_column(
        SQLEnum(RequestStatus, values_callable=lambda x: [e.value for e in x]),
        default=RequestStatus.PENDING_HOSPITAL_APPROVAL,
        nullable=False,
        index=True,
    )
    sms_otp_verified: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    report_count: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    latitude: Mapped[float] = mapped_column(Float, index=True, nullable=False)
    longitude: Mapped[float] = mapped_column(Float, index=True, nullable=False)
    notes: Mapped[str | None] = mapped_column(Text, nullable=True)

    last_renewed_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), nullable=False
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), nullable=False
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), onupdate=func.now(), nullable=False
    )

    requester: Mapped["User"] = relationship(back_populates="blood_requests")
    donations: Mapped[list["Donation"]] = relationship(back_populates="request")
