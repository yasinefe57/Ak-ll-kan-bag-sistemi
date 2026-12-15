from datetime import date, timedelta
import asyncio

import pytest
from fastapi.testclient import TestClient
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine

from app.api.v1 import requests as requests_module
from app.core.database import Base, get_db
from app.main import app
from app.models.donor_profile import DonorProfile
from app.models.notification import NotificationStatus
from app.models.user import User, UserRole
from app.services.notifications import FCMPayload, NotificationService


@pytest.fixture
def test_db_setup(monkeypatch):
    engine = create_async_engine("sqlite+aiosqlite:///:memory:", echo=False)
    session_factory = async_sessionmaker(engine, class_=AsyncSession, expire_on_commit=False)

    async def init_models():
        async with engine.begin() as conn:
            await conn.run_sync(Base.metadata.create_all)

    asyncio.run(init_models())

    async def override_get_db():
        async with session_factory() as session:
            yield session

    app.dependency_overrides[get_db] = override_get_db
    monkeypatch.setattr(requests_module, "AsyncSessionLocal", session_factory)
    requests_module.rate_limiter.reset()

    yield session_factory

    app.dependency_overrides.clear()
    asyncio.run(engine.dispose())


def _seed_users_and_donors(session_factory):
    async def _seed():
        async with session_factory() as db:
            hospital = User(
                id=1,
                email="hastane@test.com",
                password_hash="hash",
                full_name="Ankara Şehir Hastanesi",
                role=UserRole.HOSPITAL,
            )
            eligible_donor = User(
                id=2,
                email="uygun@test.com",
                password_hash="hash",
                full_name="Ali Uygun",
                role=UserRole.DONOR,
            )
            waiting_donor = User(
                id=3,
                email="bekleyen@test.com",
                password_hash="hash",
                full_name="Ayşe Bekleyen",
                role=UserRole.DONOR,
            )
            ineligible_donor = User(
                id=4,
                email="uygunsuz@test.com",
                password_hash="hash",
                full_name="Mehmet Uygunsuz",
                role=UserRole.DONOR,
            )
            db.add_all([hospital, eligible_donor, waiting_donor, ineligible_donor])
            await db.flush()

            today = date.today()
            db.add_all(
                [
                    DonorProfile(
                        user_id=2,
                        blood_group="0-",
                        gender="male",
                        last_donation_date=today - timedelta(days=100),
                        is_eligible=True,
                        latitude=39.9208,
                        longitude=32.8541,
                        phone_number="+905551112233",
                        address="Çankaya, Ankara",
                    ),
                    DonorProfile(
                        user_id=3,
                        blood_group="A+",
                        gender="female",
                        last_donation_date=today - timedelta(days=100),  # Kadın için 120 gün dolmamış
                        is_eligible=True,
                        latitude=39.9210,
                        longitude=32.8545,
                        phone_number="+905554445566",
                        address="Yenimahalle, Ankara",
                    ),
                    DonorProfile(
                        user_id=4,
                        blood_group="A+",
                        gender="male",
                        last_donation_date=today - timedelta(days=200),
                        is_eligible=False,  # Tıbbi olarak uygun değil
                        latitude=39.9215,
                        longitude=32.8550,
                        phone_number="+905557778899",
                        address="Keçiören, Ankara",
                    ),
                ]
            )
            await db.commit()

    asyncio.run(_seed())


def test_create_request_and_async_notification_filtering(test_db_setup):
    _seed_users_and_donors(test_db_setup)
    sent_payloads: list[FCMPayload] = []

    async def fake_fcm(payload: FCMPayload) -> str:
        sent_payloads.append(payload)
        return f"fcm-{payload.donor_id}"

    requests_module.notification_service = NotificationService(fcm_sender=fake_fcm)
    client = TestClient(app)

    resp = client.post(
        "/requests",
        json={
            "requester_id": 1,
            "hospital_name": "Ankara Şehir Hastanesi",
            "blood_group": "A+",
            "units_needed": 2,
            "urgency_level": "critical",
            "latitude": 39.9208,
            "longitude": 32.8541,
        },
    )
    assert resp.status_code == 201
    data = resp.json()
    assert data["status"] == "open"
    assert data["urgency_badge"] == "KRİTİK ACİL"

    # Yalnızca uygun ve bekleme süresi dolmuş bağışçıya (donor_id=2) bildirim gitmeli
    assert len(sent_payloads) == 1
    assert sent_payloads[0].donor_id == 2
    assert sent_payloads[0].urgency_badge == "KRİTİK ACİL"


def test_respond_kvkk_contact_sharing_and_rejection(test_db_setup):
    _seed_users_and_donors(test_db_setup)
    requests_module.notification_service = NotificationService()
    client = TestClient(app)

    create_resp = client.post(
        "/requests",
        json={
            "requester_id": 1,
            "hospital_name": "Ankara Şehir Hastanesi",
            "blood_group": "A+",
            "units_needed": 1,
            "urgency_level": "urgent",
            "latitude": 39.9208,
            "longitude": 32.8541,
        },
    )
    req_id = create_resp.json()["id"]

    # Reddetme durumunda iletişim bilgisi paylaşılmaz
    reject_resp = client.post(
        f"/requests/{req_id}/respond",
        json={"donor_id": 2, "decision": "reject"},
    )
    assert reject_resp.status_code == 200
    assert reject_resp.json()["contact_info"] is None

    # Kabul durumunda iletişim bilgisi paylaşılır
    accept_resp = client.post(
        f"/requests/{req_id}/respond",
        json={"donor_id": 2, "decision": "accept"},
    )
    assert accept_resp.status_code == 200
    contact = accept_resp.json()["contact_info"]
    assert contact["phone_number"] == "+905551112233"
    assert contact["address"] == "Çankaya, Ankara"

    # Bildirim geçmişi okundu ve kabul edildi olarak güncellenmiş olmalı
    hist_resp = client.get("/requests/notifications/2")
    assert hist_resp.status_code == 200
    items = hist_resp.json()
    assert len(items) == 1
    assert items[0]["status"] == NotificationStatus.ACCEPTED.value
    assert items[0]["is_read"] is True


def test_status_close_stops_notifications(test_db_setup):
    _seed_users_and_donors(test_db_setup)
    requests_module.notification_service = NotificationService()
    client = TestClient(app)

    create_resp = client.post(
        "/requests",
        json={
            "requester_id": 1,
            "hospital_name": "Ankara Şehir Hastanesi",
            "blood_group": "0-",
            "units_needed": 1,
            "urgency_level": "normal",
            "latitude": 39.9208,
            "longitude": 32.8541,
        },
    )
    req_id = create_resp.json()["id"]

    close_resp = client.patch(
        f"/requests/{req_id}/status",
        json={"status": "fulfilled"},
    )
    assert close_resp.status_code == 200
    assert close_resp.json()["status"] == "fulfilled"

    # Kapatılan talebe tekrar yanıt verilemez
    respond_resp = client.post(
        f"/requests/{req_id}/respond",
        json={"donor_id": 2, "decision": "accept"},
    )
    assert respond_resp.status_code == 400


def test_rate_limiter_blocks_excess_requests(test_db_setup):
    _seed_users_and_donors(test_db_setup)
    requests_module.rate_limiter.max_requests = 2
    requests_module.rate_limiter.reset()
    client = TestClient(app)

    payload = {
        "requester_id": 1,
        "hospital_name": "Test Hastanesi",
        "blood_group": "A+",
        "units_needed": 1,
        "urgency_level": "urgent",
        "latitude": 39.92,
        "longitude": 32.85,
    }
    assert client.post("/requests", json=payload).status_code == 201
    assert client.post("/requests", json=payload).status_code == 201
    assert client.post("/requests", json=payload).status_code == 429
    requests_module.rate_limiter.max_requests = 30
