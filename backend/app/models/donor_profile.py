from datetime import date, datetime
from typing import TYPE_CHECKING

from sqlalchemy import Boolean, Date, DateTime, Float, ForeignKey, Index, String, func
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.core.database import Base

if TYPE_CHECKING:
    from app.models.user import User


class DonorProfile(Base):
    """Bağışçı profili, tıbbi uygunluk, konum ve korumalı iletişim bilgileri."""

    __tablename__ = "donor_profiles"
    __table_args__ = (
        Index("ix_donor_profiles_location", "latitude", "longitude"),
        Index(
            "ix_donor_profiles_match_lookup",
            "blood_group",
            "is_eligible",
            "latitude",
            "longitude",
        ),
    )

    id: Mapped[int] = mapped_column(primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), unique=True, nullable=False
    )
    blood_group: Mapped[str] = mapped_column(String(5), index=True, nullable=False)
    gender: Mapped[str] = mapped_column(String(16), nullable=False)
    last_donation_date: Mapped[date | None] = mapped_column(Date, nullable=True)
    is_eligible: Mapped[bool] = mapped_column(Boolean, default=True, index=True, nullable=False)

    latitude: Mapped[float | None] = mapped_column(Float, index=True, nullable=True)
    longitude: Mapped[float | None] = mapped_column(Float, index=True, nullable=True)

    # KVKK veri minimizasyonu: açık telefon ve adres yalnızca onay sonrası paylaşılır
    phone_number: Mapped[str | None] = mapped_column(String(32), nullable=True)
    address: Mapped[str | None] = mapped_column(String(500), nullable=True)

    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), nullable=False
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), onupdate=func.now(), nullable=False
    )

    user: Mapped["User"] = relationship(back_populates="donor_profile")
