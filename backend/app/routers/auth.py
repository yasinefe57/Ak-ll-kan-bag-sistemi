from __future__ import annotations

from dataclasses import dataclass

from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel, Field, field_validator

from app.core.config import settings
from app.core.security import (
    AuthenticatedUser,
    account_lockout,
    auth_rate_limiter,
    create_access_token,
    get_current_user,
    hash_password,
    rate_limit_dependency,
    read_rate_limiter,
    sanitize_text_input,
    verify_password,
)
from app.models.user import UserRole

router = APIRouter(prefix="/auth", tags=["Kimlik Doğrulama"])


@dataclass
class _StoredUser:
    email: str
    full_name: str
    role: UserRole
    password_hash: str
    blood_group: str | None = None


# Bellek içi kullanıcı deposu (test ve hızlı prototip için; prod ortamında DB oturumuna bağlanır)
_USERS: dict[str, _StoredUser] = {}


def seed_default_users() -> None:
    """Varsayılan rol hesaplarını yalnızca geliştirme/test ortamında oluşturur."""
    if settings.APP_ENV.strip().lower() == "production":
        return
    defaults = [
        ("donor@kanbagisi.org", "Örnek Bağışçı", UserRole.DONOR, "Donor1234!", "0-"),
        ("hospital@kanbagisi.org", "İstanbul Şehir Hastanesi", UserRole.HOSPITAL, "Hospital1234!", None),
        ("admin@kanbagisi.org", "Sistem Yöneticisi", UserRole.ADMIN, "Admin1234!", None),
        ("patient@kanbagisi.org", "Örnek Hasta", UserRole.PATIENT, "Patient1234!", "A+"),
    ]
    for email, full_name, role, raw_pwd, blood_group in defaults:
        if email not in _USERS:
            _USERS[email] = _StoredUser(
                email=email,
                full_name=full_name,
                role=role,
                password_hash=hash_password(raw_pwd),
                blood_group=blood_group,
            )


seed_default_users()

_VALID_BLOOD_GROUPS = {"0+", "0-", "A+", "A-", "B+", "B-", "AB+", "AB-"}


class RegisterRequest(BaseModel):
    email: str = Field(..., min_length=5, max_length=255)
    password: str = Field(..., min_length=8, max_length=128)
    full_name: str = Field(..., min_length=2, max_length=150)
    role: UserRole = UserRole.DONOR
    blood_group: str | None = Field(default=None, max_length=5)

    @field_validator("email")
    @classmethod
    def validate_email(cls, v: str) -> str:
        normalized = v.strip().lower()
        if "@" not in normalized or "." not in normalized.split("@")[-1]:
            raise ValueError("Geçerli bir e-posta adresi giriniz.")
        return normalized

    @field_validator("full_name")
    @classmethod
    def validate_full_name(cls, v: str) -> str:
        return sanitize_text_input(v, field_name="Ad Soyad")

    @field_validator("password")
    @classmethod
    def validate_password_strength(cls, v: str) -> str:
        has_upper = any(c.isupper() for c in v)
        has_lower = any(c.islower() for c in v)
        has_digit = any(c.isdigit() for c in v)
        if not (has_upper and has_lower and has_digit):
            raise ValueError(
                "Parola en az 1 büyük harf, 1 küçük harf ve 1 rakam içermelidir."
            )
        return v

    @field_validator("role")
    @classmethod
    def disallow_privileged_self_register(cls, v: UserRole) -> UserRole:
        if v in {UserRole.ADMIN, UserRole.HOSPITAL}:
            raise ValueError(
                "Hastane ve yönetici rolleri doğrudan kayıt ile seçilemez."
            )
        return v

    @field_validator("blood_group")
    @classmethod
    def validate_blood_group(cls, v: str | None) -> str | None:
        if v is None or v.strip() == "":
            return None
        normalized = v.strip().upper().replace("O", "0")
        if normalized not in _VALID_BLOOD_GROUPS:
            raise ValueError("Geçerli bir kan grubu seçiniz (ör. A+, 0-).")
        return normalized


class UserPublicResponse(BaseModel):
    email: str
    full_name: str
    role: UserRole
    blood_group: str | None = None


class LoginRequest(BaseModel):
    email: str = Field(..., min_length=5, max_length=255)
    password: str = Field(..., min_length=1, max_length=128)


class TokenResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"
    role: UserRole
    full_name: str | None = None
    blood_group: str | None = None


@router.post(
    "/register",
    response_model=UserPublicResponse,
    status_code=status.HTTP_201_CREATED,
    dependencies=[Depends(rate_limit_dependency(auth_rate_limiter, "auth_register"))],
)
async def register(payload: RegisterRequest) -> UserPublicResponse:
    if payload.email in _USERS:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Bu e-posta adresi ile kayıtlı bir kullanıcı zaten mevcut.",
        )

    user = _StoredUser(
        email=payload.email,
        full_name=payload.full_name.strip(),
        role=payload.role,
        password_hash=hash_password(payload.password),
        blood_group=payload.blood_group,
    )
    _USERS[payload.email] = user
    return UserPublicResponse(
        email=user.email,
        full_name=user.full_name,
        role=user.role,
        blood_group=user.blood_group,
    )


@router.post(
    "/login",
    response_model=TokenResponse,
    dependencies=[Depends(rate_limit_dependency(auth_rate_limiter, "auth_login"))],
)
async def login(payload: LoginRequest) -> TokenResponse:
    email = payload.email.strip().lower()
    account_lockout.check_locked(email)
    user = _USERS.get(email)
    if user is None or not verify_password(payload.password, user.password_hash):
        account_lockout.record_failure(email)
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="E-posta veya parola hatalı.",
        )

    account_lockout.record_success(email)
    token = create_access_token(subject=user.email, role=user.role)
    return TokenResponse(
        access_token=token,
        role=user.role,
        full_name=user.full_name,
        blood_group=user.blood_group,
    )


@router.get(
    "/me",
    response_model=UserPublicResponse,
    dependencies=[Depends(rate_limit_dependency(read_rate_limiter, "auth_me"))],
)
async def me(current_user: AuthenticatedUser = Depends(get_current_user)) -> UserPublicResponse:
    user = _USERS.get(current_user.email)
    if user is None:
        return UserPublicResponse(
            email=current_user.email,
            full_name=current_user.email,
            role=current_user.role,
        )
    return UserPublicResponse(
        email=user.email,
        full_name=user.full_name,
        role=user.role,
        blood_group=user.blood_group,
    )
