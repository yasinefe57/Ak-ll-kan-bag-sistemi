from __future__ import annotations

import pytest
from fastapi.testclient import TestClient

from app.core.config import Settings
from app.core.security import (
    AccountLockoutTracker,
    account_lockout,
    auth_rate_limiter,
    mask_sensitive_text,
    read_rate_limiter,
    request_rate_limiter,
    sensitive_action_rate_limiter,
)
from app.main import app

client = TestClient(app)


@pytest.fixture(autouse=True)
def _reset_limits() -> None:
    auth_rate_limiter.reset()
    request_rate_limiter.reset()
    read_rate_limiter.reset()
    sensitive_action_rate_limiter.reset()
    account_lockout.reset()


def _login(email: str, password: str) -> str:
    resp = client.post("/auth/login", json={"email": email, "password": password})
    assert resp.status_code == 200, resp.text
    return resp.json()["access_token"]


def test_security_headers_present_on_responses() -> None:
    resp = client.get("/health")
    assert resp.status_code == 200
    assert resp.headers.get("X-Content-Type-Options") == "nosniff"
    assert resp.headers.get("X-Frame-Options") == "DENY"
    assert resp.headers.get("Referrer-Policy") == "strict-origin-when-cross-origin"
    assert "Content-Security-Policy" in resp.headers


def test_register_rejects_hospital_and_weak_passwords() -> None:
    hosp = client.post(
        "/auth/register",
        json={
            "email": "fake.hospital@kanbagisi.org",
            "password": "Password123!",
            "full_name": "Sahte Hastane",
            "role": "hospital",
        },
    )
    assert hosp.status_code == 422

    weak = client.post(
        "/auth/register",
        json={
            "email": "weak.user@kanbagisi.org",
            "password": "password123",  # büyük harf yok
            "full_name": "Zayıf Parola",
            "role": "donor",
        },
    )
    assert weak.status_code == 422
    # Doğrulama hatası ham parola girdisini geri yansıtmamalıdır
    assert "password123" not in weak.text


def test_account_lockout_after_repeated_failures() -> None:
    for _ in range(5):
        r = client.post(
            "/auth/login",
            json={"email": "donor@kanbagisi.org", "password": "WrongPassword1!"},
        )
        assert r.status_code == 401

    locked = client.post(
        "/auth/login",
        json={"email": "donor@kanbagisi.org", "password": "Donor1234!"},
    )
    assert locked.status_code == 429
    assert "kilitlendi" in locked.json()["detail"].lower()


def test_matches_and_metrics_require_authorized_roles() -> None:
    assert client.get("/requests/1/matches").status_code == 401
    assert client.get("/metrics").status_code == 401

    donor_token = _login("donor@kanbagisi.org", "Donor1234!")
    assert (
        client.get(
            "/requests/1/matches",
            headers={"Authorization": f"Bearer {donor_token}"},
        ).status_code
        == 403
    )
    assert (
        client.get(
            "/metrics",
            headers={"Authorization": f"Bearer {donor_token}"},
        ).status_code
        == 403
    )

    admin_token = _login("admin@kanbagisi.org", "Admin1234!")
    assert (
        client.get(
            "/metrics",
            headers={"Authorization": f"Bearer {admin_token}"},
        ).status_code
        == 200
    )


def test_production_config_rejects_weak_jwt_secret() -> None:
    prod_weak = Settings(APP_ENV="production", JWT_SECRET_KEY="change-me-in-env")
    with pytest.raises(RuntimeError):
        prod_weak.validate_production_security()

    prod_ok = Settings(
        APP_ENV="production",
        JWT_SECRET_KEY="A_Very_Strong_Random_Secret_Key_With_More_Than_32_Chars!",
    )
    prod_ok.validate_production_security()


def test_xss_input_rejected_on_register_and_blood_request() -> None:
    xss_register = client.post(
        "/auth/register",
        json={
            "email": "xss.test@kanbagisi.org",
            "password": "Password123!",
            "full_name": "<script>alert(1)</script>",
            "role": "donor",
        },
    )
    assert xss_register.status_code == 422

    hospital_token = _login("hospital@kanbagisi.org", "Hospital1234!")
    xss_request = client.post(
        "/requests",
        headers={"Authorization": f"Bearer {hospital_token}"},
        json={
            "blood_type": "0-",
            "urgency": "critical",
            "units_needed": 1,
            "hospital_name": "<img src=x onerror=alert(1)>",
            "latitude": 41.01,
            "longitude": 28.97,
        },
    )
    assert xss_request.status_code == 422


def test_lockout_tracker_bounds_memory_and_masks_sensitive_text() -> None:
    tracker = AccountLockoutTracker(max_failures=3, lockout_seconds=60, max_keys=5)
    for idx in range(12):
        tracker.record_failure(f"flood{idx}@example.com")
    assert len(tracker._failures) <= 5

    masked = mask_sensitive_text("Hasta TCKN 12345678901 tel 0532 123 45 67")
    assert "12345678901" not in masked
    assert "0532 123 45 67" not in masked
    assert "12*******01" in masked


def test_additional_security_headers_and_read_rate_limit() -> None:
    resp = client.get("/health")
    assert resp.headers.get("Cross-Origin-Opener-Policy") == "same-origin"
    assert resp.headers.get("X-Permitted-Cross-Domain-Policies") == "none"

    token = _login("donor@kanbagisi.org", "Donor1234!")
    headers = {"Authorization": f"Bearer {token}"}
    read_rate_limiter.max_requests = 2
    try:
        assert client.get("/auth/me", headers=headers).status_code == 200
        assert client.get("/auth/me", headers=headers).status_code == 200
        assert client.get("/auth/me", headers=headers).status_code == 429
    finally:
        read_rate_limiter.max_requests = 60
        read_rate_limiter.reset()
