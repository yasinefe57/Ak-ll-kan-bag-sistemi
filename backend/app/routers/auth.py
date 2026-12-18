from __future__ import annotations

from dataclasses import dataclass

from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel, Field, field_validator

from app.core.security import (
    AuthenticatedUser,
    auth_rate_limiter,
    create_access_token,
    get_current_user,
    hash_password,
    rate_limit_dependency,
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


# Bellek içi kullanıcı deposu (test ve hızlı prototip için; prod ortamında DB oturumuna bağlanır)
_USERS: dict[str, _StoredUser] = {}


def seed_default_users() -> None:
    """Varsayılan rol hesaplarını yalnızca eksikse oluşturur."""
    defaults = [
        ("donor@kanbagisi.org", "Örnek Bağışçı", UserRole.DONOR, "Donor1234!"),
        ("hospital@kanbagisi.org", "İstanbul Şehir Hastanesi", UserRole.HOSPITAL, "Hospital1234!"),
        ("admin@kanbagisi.org", "Sistem Yöneticisi", UserRole.ADMIN, "Admin1234!"),
        ("patient@kanbagisi.org", "Örnek Hasta", UserRole.PATIENT, "Patient1234!"),
    ]
    for email, full_name, role, raw_pwd in defaults:
        if email not in _USERS:
            _USERS[email] = _StoredUser(
                email=email,
                full_name=full_name,
                role=role,
                password_hash=hash_password(raw_pwd),
            )


seed_default_users()


class RegisterRequest(BaseModel):
    email: str = Field(..., min_length=5, max_length=255)
    password: str = Field(..., min_length=8, max_length=128)
    full_name: str = Field(..., min_length=2, max_length=150)
    role: UserRole = UserRole.DONOR

    @field_validator("email")
    @classmethod
    def validate_email(cls, v: str) -> str:
        normalized = v.strip().lower()
        if "@" not in normalized or "." not in normalized.split("@")[-1]:
            raise ValueError("Geçerli bir e-posta adresi giriniz.")
        return normalized

    @field_validator("role")
    @classmethod
    def disallow_self_admin(cls, v: UserRole) -> UserRole:
        if v == UserRole.ADMIN:
            raise ValueError("Yönetici rolü doğrudan kayıt ile seçilemez.")
        return v


class UserPublicResponse(BaseModel):
    email: str
    full_name: str
    role: UserRole


class LoginRequest(BaseModel):
    email: str = Field(..., min_length=5, max_length=255)
    password: str = Field(..., min_length=1, max_length=128)


class TokenResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"
    role: UserRole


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
    )
    _USERS[payload.email] = user
    return UserPublicResponse(email=user.email, full_name=user.full_name, role=user.role)


@router.post(
    "/login",
    response_model=TokenResponse,
    dependencies=[Depends(rate_limit_dependency(auth_rate_limiter, "auth_login"))],
)
async def login(payload: LoginRequest) -> TokenResponse:
    email = payload.email.strip().lower()
    user = _USERS.get(email)
    if user is None or not verify_password(payload.password, user.password_hash):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="E-posta veya parola hatalı.",
        )

    token = create_access_token(subject=user.email, role=user.role)
    return TokenResponse(access_token=token, role=user.role)


@router.get("/me", response_model=UserPublicResponse)
async def me(current_user: AuthenticatedUser = Depends(get_current_user)) -> UserPublicResponse:
    user = _USERS.get(current_user.email)
    if user is None:
        return UserPublicResponse(
            email=current_user.email,
            full_name=current_user.email,
            role=current_user.role,
        )
    return UserPublicResponse(email=user.email, full_name=user.full_name, role=user.role)
