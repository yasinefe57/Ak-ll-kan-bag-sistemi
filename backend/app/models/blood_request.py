from datetime import datetime
from enum import Enum

from sqlalchemy import DateTime, Enum as SQLEnum, Float, ForeignKey, Index, Integer, String, Text, func
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.core.database import Base


class RequestStatus(str, Enum):
    OPEN = "open"
    FULFILLED = "fulfilled"
    CANCELLED = "cancelled"


class UrgencyLevel(str, Enum):
    NORMAL = "normal"
    URGENT = "urgent"
    CRITICAL = "critical"


class BloodRequest(Base):
    """Acil veya planlı kan bağışı talepleri."""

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
    blood_group: Mapped[str] = mapped_column(String(5), index=True, nullable=False)
    units_needed: Mapped[int] = mapped_column(Integer, default=1, nullable=False)
    urgency_level: Mapped[UrgencyLevel] = mapped_column(
        SQLEnum(UrgencyLevel, values_callable=lambda x: [e.value for e in x]),
        default=UrgencyLevel.URGENT,
        nullable=False,
    )
    status: Mapped[RequestStatus] = mapped_column(
        SQLEnum(RequestStatus, values_callable=lambda x: [e.value for e in x]),
        default=RequestStatus.OPEN,
        nullable=False,
        index=True,
    )
    latitude: Mapped[float] = mapped_column(Float, index=True, nullable=False)
    longitude: Mapped[float] = mapped_column(Float, index=True, nullable=False)
    notes: Mapped[str | None] = mapped_column(Text, nullable=True)

    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), nullable=False
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), onupdate=func.now(), nullable=False
    )

    requester: Mapped["User"] = relationship(back_populates="blood_requests")
    donations: Mapped[list["Donation"]] = relationship(back_populates="request")
