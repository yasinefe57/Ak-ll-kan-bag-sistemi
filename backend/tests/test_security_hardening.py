from __future__ import annotations

import pytest
from fastapi.testclient import TestClient

from app.core.config import Settings
from app.core.security import account_lockout, auth_rate_limiter, request_rate_limiter
from app.main import app

client = TestClient(app)


@pytest.fixture(autouse=True)
def _reset_limits() -> None:
    auth_rate_limiter.reset()
    request_rate_limiter.reset()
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
