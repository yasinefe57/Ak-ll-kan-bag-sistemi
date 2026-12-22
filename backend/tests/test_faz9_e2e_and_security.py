from __future__ import annotations

from pathlib import Path

import pytest
from fastapi.testclient import TestClient

from app.core.security import (
    account_lockout,
    auth_rate_limiter,
    hash_password,
    request_rate_limiter,
    verify_password,
)
from app.main import app
from app.models.blood_request import BloodRequest
from app.models.donation import Donation
from app.models.donor_profile import DonorProfile
from app.models.user import User
from app.routers.requests import DONOR_CONSENT_STORE
from app.services.notifications import notification_dispatcher

client = TestClient(app)
REPO_ROOT = Path(__file__).resolve().parents[2]


@pytest.fixture(autouse=True)
def _reset_runtime_state() -> None:
    auth_rate_limiter.reset()
    request_rate_limiter.reset()
    account_lockout.reset()
    notification_dispatcher.clear()
    DONOR_CONSENT_STORE.clear()


def _login(email: str, password: str) -> str:
    resp = client.post("/auth/login", json={"email": email, "password": password})
    assert resp.status_code == 200, resp.text
    return resp.json()["access_token"]


def test_health_endpoint_returns_production_version() -> None:
    resp = client.get("/health")
    assert resp.status_code == 200
    body = resp.json()
    assert body["status"] == "ok"
    assert body["version"] == "1.0.0"


def test_password_hashing_and_verification() -> None:
    hashed = hash_password("GucluParola123!")
    assert hashed != "GucluParola123!"
    assert verify_password("GucluParola123!", hashed) is True
    assert verify_password("YanlisParola", hashed) is False


def test_auth_register_login_and_rbac_enforcement() -> None:
    # Self-registration as admin must be rejected by Pydantic validation
    bad_role = client.post(
        "/auth/register",
        json={
            "email": "attacker@kanbagisi.org",
            "password": "Password123!",
            "full_name": "Saldırgan",
            "role": "admin",
        },
    )
    assert bad_role.status_code == 422
    assert "doğrulama hatası" in bad_role.json()["message"].lower()

    # Valid donor registration
    reg = client.post(
        "/auth/register",
        json={
            "email": "yeni.bagisci@kanbagisi.org",
            "password": "Password123!",
            "full_name": "Yeni Bağışçı",
            "role": "donor",
        },
    )
    assert reg.status_code in (201, 409)

    donor_token = _login("donor@kanbagisi.org", "Donor1234!")
    me_resp = client.get("/auth/me", headers={"Authorization": f"Bearer {donor_token}"})
    assert me_resp.status_code == 200
    assert me_resp.json()["role"] == "donor"

    # Unauthenticated access must fail with 401
    unauth = client.get("/auth/me")
    assert unauth.status_code == 401

    # Donor cannot access hospital-only contact endpoint (403 Forbidden)
    forbidden = client.get(
        "/requests/1/donor-contact/101",
        headers={"Authorization": f"Bearer {donor_token}"},
    )
    assert forbidden.status_code == 403


def test_pydantic_validation_turkish_error_messages() -> None:
    hospital_token = _login("hospital@kanbagisi.org", "Hospital1234!")
    resp = client.post(
        "/requests",
        headers={"Authorization": f"Bearer {hospital_token}"},
        json={
            "blood_type": "INVALID",
            "urgency": "critical",
            "units_needed": 99,
            "hospital_name": "X",
            "latitude": 150.0,
            "longitude": 28.9,
        },
    )
    assert resp.status_code == 422
    body = resp.json()
    assert "doğrulama hatası" in body["message"].lower()
    assert len(body["errors"]) >= 3


def test_rate_limiting_returns_429_on_burst() -> None:
    auth_rate_limiter.reset()
    original_max = auth_rate_limiter.max_requests
    auth_rate_limiter.max_requests = 3
    try:
        for _ in range(3):
            r = client.post(
                "/auth/login",
                json={"email": "donor@kanbagisi.org", "password": "wrong"},
            )
            assert r.status_code == 401

        blocked = client.post(
            "/auth/login",
            json={"email": "donor@kanbagisi.org", "password": "wrong"},
        )
        assert blocked.status_code == 429
        assert "Retry-After" in blocked.headers
        assert "çok fazla istek" in blocked.json()["detail"].lower()
    finally:
        auth_rate_limiter.max_requests = original_max
        auth_rate_limiter.reset()


def test_e2e_emergency_request_ai_matching_async_notification_and_kvkk() -> None:
    hospital_token = _login("hospital@kanbagisi.org", "Hospital1234!")
    donor_token = _login("donor@kanbagisi.org", "Donor1234!")

    # 1. Hastane acil kan talebi oluşturur
    create_resp = client.post(
        "/requests",
        headers={"Authorization": f"Bearer {hospital_token}"},
        json={
            "blood_type": "A+",
            "urgency": "critical",
            "units_needed": 2,
            "hospital_name": "İstanbul Tıp Fakültesi Hastanesi",
            "latitude": 41.0082,
            "longitude": 28.9784,
            "radius_km": 20.0,
        },
    )
    assert create_resp.status_code == 201, create_resp.text
    created = create_resp.json()
    req_id = created["request_id"]
    assert created["matched_donor_count"] >= 2
    assert created["notification_queued"] is True

    # 2. Asenkron bildirim kuyruğu düşük gecikmeyle tetiklenmiştir
    assert len(notification_dispatcher.records) == 1
    dispatch_record = notification_dispatcher.records[0]
    assert dispatch_record.request_id == req_id
    assert dispatch_record.dispatch_latency_ms < 500.0
    assert 101 in dispatch_record.donor_ids

    # 3. Eşleşme listesinde KVKK gereği açık telefon ve adres bulunmaz (yalnızca yetkili roller erişebilir)
    matches_resp = client.get(
        f"/requests/{req_id}/matches?radius_km=20&page=1&page_size=5",
        headers={"Authorization": f"Bearer {hospital_token}"},
    )
    assert matches_resp.status_code == 200
    items = matches_resp.json()["items"]
    assert len(items) >= 2
    for item in items:
        assert "phone_number" not in item
        assert "address" not in item

    # 4. Bağışçı onayı olmadan hastane bile açık iletişime erişemez (KVKK)
    before_consent = client.get(
        f"/requests/{req_id}/donor-contact/101",
        headers={"Authorization": f"Bearer {hospital_token}"},
    )
    assert before_consent.status_code == 403
    assert "kvkk" in before_consent.json()["detail"].lower()

    # 5. Bağışçı çağrıyı reddederse iletişim yine gizli kalır (IDOR: kendi donor_id=101)
    decline_resp = client.post(
        f"/requests/{req_id}/respond",
        headers={"Authorization": f"Bearer {donor_token}"},
        json={"donor_id": 101, "accept": False},
    )
    assert decline_resp.status_code == 200
    assert decline_resp.json()["contact_shared"] is False
    assert decline_resp.json()["contact"] is None

    # IDOR koruması: Bağışçı başka bir bağışçının (102) adına yanıt veremez
    idor_resp = client.post(
        f"/requests/{req_id}/respond",
        headers={"Authorization": f"Bearer {donor_token}"},
        json={"donor_id": 102, "accept": True},
    )
    assert idor_resp.status_code == 403

    # 6. Bağışçı çağrıyı kabul edince iletişim yalnızca yetkili hastane ile paylaşılır
    accept_resp = client.post(
        f"/requests/{req_id}/respond",
        headers={"Authorization": f"Bearer {donor_token}"},
        json={"donor_id": 101, "accept": True},
    )
    assert accept_resp.status_code == 200
    assert accept_resp.json()["contact_shared"] is True
    assert accept_resp.json()["contact"]["phone_number"].startswith("+90")

    after_consent = client.get(
        f"/requests/{req_id}/donor-contact/101",
        headers={"Authorization": f"Bearer {hospital_token}"},
    )
    assert after_consent.status_code == 200
    assert after_consent.json()["donor_id"] == 101
    assert after_consent.json()["phone_number"].startswith("+90")


def test_database_indexes_cover_location_blood_group_and_status() -> None:
    donor_indexes = {idx.name: [c.name for c in idx.columns] for idx in DonorProfile.__table__.indexes}
    request_indexes = {idx.name: [c.name for c in idx.columns] for idx in BloodRequest.__table__.indexes}
    user_indexes = {idx.name: [c.name for c in idx.columns] for idx in User.__table__.indexes}
    donation_indexes = {idx.name: [c.name for c in idx.columns] for idx in Donation.__table__.indexes}

    # Konum + kan grubu + uygunluk composite indeksi
    assert "ix_donor_profiles_location" in donor_indexes
    assert donor_indexes["ix_donor_profiles_match_lookup"] == [
        "blood_group",
        "is_eligible",
        "latitude",
        "longitude",
    ]

    # Durum + kan grubu + konum composite indeksi
    assert "ix_blood_requests_location" in request_indexes
    assert request_indexes["ix_blood_requests_active_lookup"] == [
        "status",
        "blood_group",
        "latitude",
        "longitude",
    ]

    # Kullanıcı ve bağış indeksleri
    assert any(cols == ["email"] for cols in user_indexes.values())
    assert any(cols == ["role"] for cols in user_indexes.values())
    assert any(cols == ["verification_status"] for cols in donation_indexes.values())


def test_env_and_secret_hygiene() -> None:
    gitignore = (REPO_ROOT / ".gitignore").read_text(encoding="utf-8")
    assert ".env" in gitignore

    env_example = (REPO_ROOT / ".env.example").read_text(encoding="utf-8")
    assert "JWT_SECRET_KEY=" in env_example
    assert "DATABASE_URL=" in env_example
    # Gerçek .env dosyası git reposuna eklenmemiş olmalıdır
    assert not (REPO_ROOT / ".env").exists() or ".env" in gitignore
