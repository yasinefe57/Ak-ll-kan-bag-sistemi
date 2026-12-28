from __future__ import annotations

import base64
import hashlib
import hmac
import json
import re
import secrets
import time
from collections import defaultdict, deque
from dataclasses import dataclass
from typing import Callable

from fastapi import Depends, HTTPException, Request, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer

from app.core.config import settings
from app.models.user import UserRole

try:
    import bcrypt as _bcrypt
except ImportError:  # pragma: no cover - local test env fallback
    _bcrypt = None

try:
    import jwt as _pyjwt
except ImportError:  # pragma: no cover - local test env fallback
    _pyjwt = None


bearer_scheme = HTTPBearer(auto_error=False)


def _b64url_encode(data: bytes) -> str:
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode("ascii")


def _b64url_decode(data: str) -> bytes:
    padding = "=" * (-len(data) % 4)
    return base64.urlsafe_b64decode(data + padding)


def hash_password(plain_password: str) -> str:
    """Parolayı bcrypt (veya yerel ortamda PBKDF2-HMAC-SHA256) ile güvenli hash'ler."""
    if _bcrypt is not None:
        return _bcrypt.hashpw(plain_password.encode("utf-8"), _bcrypt.gensalt()).decode("utf-8")

    salt = secrets.token_hex(16)
    digest = hashlib.pbkdf2_hmac(
        "sha256",
        plain_password.encode("utf-8"),
        salt.encode("utf-8"),
        120_000,
    ).hex()
    return f"pbkdf2_sha256${salt}${digest}"


def verify_password(plain_password: str, password_hash: str) -> bool:
    """Düz metin parolayı saklanan hash ile sabit zamanlı olarak doğrular."""
    if password_hash.startswith("$2") and _bcrypt is not None:
        return _bcrypt.checkpw(plain_password.encode("utf-8"), password_hash.encode("utf-8"))

    if password_hash.startswith("pbkdf2_sha256$"):
        parts = password_hash.split("$")
        if len(parts) != 3:
            return False
        _, salt, expected_hex = parts
        actual_hex = hashlib.pbkdf2_hmac(
            "sha256",
            plain_password.encode("utf-8"),
            salt.encode("utf-8"),
            120_000,
        ).hex()
        return hmac.compare_digest(actual_hex, expected_hex)

    return False


def create_access_token(
    subject: str,
    role: UserRole,
    expires_minutes: int | None = None,
) -> str:
    """HS256 imzalı JWT erişim anahtarı üretir."""
    ttl = expires_minutes if expires_minutes is not None else settings.ACCESS_TOKEN_EXPIRE_MINUTES
    now = int(time.time())
    payload = {
        "sub": subject,
        "role": role.value,
        "iat": now,
        "exp": now + ttl * 60,
    }
    if _pyjwt is not None:
        return _pyjwt.encode(payload, settings.JWT_SECRET_KEY, algorithm=settings.JWT_ALGORITHM)

    header = {"alg": settings.JWT_ALGORITHM, "typ": "JWT"}
    header_b64 = _b64url_encode(json.dumps(header, separators=(",", ":")).encode("utf-8"))
    payload_b64 = _b64url_encode(json.dumps(payload, separators=(",", ":")).encode("utf-8"))
    signing_input = f"{header_b64}.{payload_b64}".encode("ascii")
    signature = hmac.new(
        settings.JWT_SECRET_KEY.encode("utf-8"),
        signing_input,
        hashlib.sha256,
    ).digest()
    return f"{header_b64}.{payload_b64}.{_b64url_encode(signature)}"


def decode_access_token(token: str) -> dict:
    """JWT token'ı doğrular ve payload'ını döndürür."""
    try:
        if _pyjwt is not None:
            return _pyjwt.decode(
                token,
                settings.JWT_SECRET_KEY,
                algorithms=[settings.JWT_ALGORITHM],
            )

        parts = token.split(".")
        if len(parts) != 3:
            raise ValueError("Geçersiz token biçimi")
        header_b64, payload_b64, sig_b64 = parts
        signing_input = f"{header_b64}.{payload_b64}".encode("ascii")
        expected_sig = hmac.new(
            settings.JWT_SECRET_KEY.encode("utf-8"),
            signing_input,
            hashlib.sha256,
        ).digest()
        actual_sig = _b64url_decode(sig_b64)
        if not hmac.compare_digest(expected_sig, actual_sig):
            raise ValueError("Token imzası geçersiz")

        payload = json.loads(_b64url_decode(payload_b64).decode("utf-8"))
        if int(payload.get("exp", 0)) < int(time.time()):
            raise ValueError("Token süresi dolmuş")
        return payload
    except Exception as exc:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Oturum geçersiz veya süresi dolmuş. Lütfen tekrar giriş yapın.",
        ) from exc


@dataclass(frozen=True)
class AuthenticatedUser:
    email: str
    role: UserRole


def get_current_user(
    credentials: HTTPAuthorizationCredentials | None = Depends(bearer_scheme),
) -> AuthenticatedUser:
    if credentials is None or credentials.scheme.lower() != "bearer":
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Kimlik doğrulama gerekli.",
        )
    payload = decode_access_token(credentials.credentials)
    email = payload.get("sub")
    role_raw = payload.get("role")
    try:
        role = UserRole(role_raw)
    except Exception as exc:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Geçersiz kullanıcı rolü.",
        ) from exc
    if not email:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Kimlik bilgisi eksik.",
        )
    return AuthenticatedUser(email=str(email), role=role)


def require_roles(*allowed_roles: UserRole) -> Callable[..., AuthenticatedUser]:
    """RBAC rol kontrol bağımlılığı."""

    def _checker(user: AuthenticatedUser = Depends(get_current_user)) -> AuthenticatedUser:
        if user.role not in allowed_roles:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Bu işlem için yetkiniz bulunmamaktadır.",
            )
        return user

    return _checker


_DANGEROUS_HTML_RE = re.compile(
    r"<\s*/?\s*(script|iframe|object|embed|svg|style|img|form)\b|javascript:|on\w+\s*=",
    re.IGNORECASE,
)
_CONTROL_CHAR_RE = re.compile(r"[\x00-\x08\x0b\x0c\x0e-\x1f\x7f]")
_TCKN_RE = re.compile(r"\b[1-9]\d{10}\b")
_TR_PHONE_RE = re.compile(r"(?:\+?90\s*|0)?5\d{2}[\s-]?\d{3}[\s-]?\d{2}[\s-]?\d{2}\b")


def sanitize_text_input(raw: str, *, field_name: str = "alan") -> str:
    """Kullanıcı metin girdilerini XSS/enjeksiyon ve kontrol karakterlerine karşı doğrular."""
    cleaned = _CONTROL_CHAR_RE.sub("", raw).strip()
    if _DANGEROUS_HTML_RE.search(cleaned) or "<" in cleaned or ">" in cleaned:
        raise ValueError(
            f"{field_name} alanında geçersiz karakter veya HTML/betik ifadesi kullanılamaz."
        )
    return cleaned


def mask_sensitive_text(text: str) -> str:
    """Log veya denetim metinlerindeki T.C. Kimlik ve telefon numaralarını KVKK uyumlu maskeler."""
    masked = _TCKN_RE.sub(lambda m: f"{m.group(0)[:2]}*******{m.group(0)[-2:]}", text)
    masked = _TR_PHONE_RE.sub("05** *** ** **", masked)
    return masked


def mask_email(raw_email: str) -> str:
    """KVKK uyumlu e-posta maskelemesi: 'ahmet@ornek.com' -> 'a***@ornek.com'."""
    cleaned = raw_email.strip()
    if "@" not in cleaned:
        return "***"
    local, domain = cleaned.split("@", 1)
    if not local:
        return f"***@{domain}"
    return f"{local[0]}***@{domain}"


class SlidingWindowRateLimiter:
    """Bellek içi kayan pencere (sliding-window) hız sınırlayıcı."""

    def __init__(
        self,
        max_requests: int = 30,
        window_seconds: int = 60,
        max_keys: int = 10_000,
    ) -> None:
        self.max_requests = max_requests
        self.window_seconds = window_seconds
        self.max_keys = max_keys
        self._hits: dict[str, deque[float]] = defaultdict(deque)

    def reset(self) -> None:
        self._hits.clear()

    def _prune_stale_keys(self, cutoff: float) -> None:
        stale = [k for k, q in self._hits.items() if not q or q[-1] <= cutoff]
        for k in stale:
            del self._hits[k]
        if len(self._hits) >= self.max_keys:
            # En eski anahtarı çıkararak bellek taşmasını önle
            oldest_key = next(iter(self._hits), None)
            if oldest_key is not None:
                del self._hits[oldest_key]

    def check(self, key: str) -> None:
        now = time.monotonic()
        cutoff = now - self.window_seconds
        if len(self._hits) >= self.max_keys and key not in self._hits:
            self._prune_stale_keys(cutoff)
        bucket = self._hits[key]
        while bucket and bucket[0] <= cutoff:
            bucket.popleft()
        if len(bucket) >= self.max_requests:
            raise HTTPException(
                status_code=status.HTTP_429_TOO_MANY_REQUESTS,
                detail="Çok fazla istek gönderildi. Lütfen kısa süre sonra tekrar deneyin.",
                headers={"Retry-After": str(self.window_seconds)},
            )
        bucket.append(now)


class AccountLockoutTracker:
    """Hesap bazlı brute-force koruması (hatalı giriş kilitlemesi, sınırlı bellekli)."""

    def __init__(
        self,
        max_failures: int = 5,
        lockout_seconds: int = 900,
        max_keys: int = 10_000,
    ) -> None:
        self.max_failures = max_failures
        self.lockout_seconds = lockout_seconds
        self.max_keys = max_keys
        self._failures: dict[str, deque[float]] = defaultdict(deque)
        self._locked_until: dict[str, float] = {}

    def reset(self) -> None:
        self._failures.clear()
        self._locked_until.clear()

    def _prune_expired(self, now: float) -> None:
        cutoff = now - self.lockout_seconds
        expired_locks = [k for k, until in self._locked_until.items() if until <= now]
        for k in expired_locks:
            del self._locked_until[k]
        stale_failures = [
            k for k, q in self._failures.items() if not q or q[-1] <= cutoff
        ]
        for k in stale_failures:
            del self._failures[k]
        if len(self._failures) >= self.max_keys:
            oldest = next(iter(self._failures), None)
            if oldest is not None:
                del self._failures[oldest]
                self._locked_until.pop(oldest, None)

    def check_locked(self, account_key: str) -> None:
        now = time.monotonic()
        locked_until = self._locked_until.get(account_key)
        if locked_until is None:
            return
        if now < locked_until:
            remaining = max(1, int(locked_until - now))
            raise HTTPException(
                status_code=status.HTTP_429_TOO_MANY_REQUESTS,
                detail="Çok fazla hatalı giriş denemesi. Hesap geçici olarak kilitlendi.",
                headers={"Retry-After": str(remaining)},
            )
        del self._locked_until[account_key]
        self._failures.pop(account_key, None)

    def record_failure(self, account_key: str) -> None:
        now = time.monotonic()
        if len(self._failures) >= self.max_keys and account_key not in self._failures:
            self._prune_expired(now)
        cutoff = now - self.lockout_seconds
        bucket = self._failures[account_key]
        while bucket and bucket[0] <= cutoff:
            bucket.popleft()
        bucket.append(now)
        if len(bucket) >= self.max_failures:
            self._locked_until[account_key] = now + self.lockout_seconds

    def record_success(self, account_key: str) -> None:
        self._failures.pop(account_key, None)
        self._locked_until.pop(account_key, None)


auth_rate_limiter = SlidingWindowRateLimiter(max_requests=10, window_seconds=60)
request_rate_limiter = SlidingWindowRateLimiter(max_requests=30, window_seconds=60)
read_rate_limiter = SlidingWindowRateLimiter(max_requests=60, window_seconds=60)
sensitive_action_rate_limiter = SlidingWindowRateLimiter(max_requests=20, window_seconds=60)
account_lockout = AccountLockoutTracker(max_failures=5, lockout_seconds=900)


def rate_limit_dependency(limiter: SlidingWindowRateLimiter, scope: str) -> Callable[[Request], None]:
    def _dep(request: Request) -> None:
        client_host = request.client.host if request.client else "unknown"
        limiter.check(f"{scope}:{client_host}")

    return _dep
