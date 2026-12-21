from __future__ import annotations

from datetime import datetime, timedelta, timezone

import pytest
from fastapi.testclient import TestClient

from app.core.security import auth_rate_limiter, request_rate_limiter
from app.main import app
from app.routers.matches import SAMPLE_REQUESTS
from app.routers.requests import AUDIT_LOG_STORE, SIMULATED_SMS_OTP
from app.services.notifications import notification_dispatcher

client = TestClient(app)


@pytest.fixture(autouse=True)
def _reset_state() -> None:
    auth_rate_limiter.reset()
    request_rate_limiter.reset()
    notification_dispatcher.clear()
    AUDIT_LOG_STORE.clear()
    # Keep only initial seeded requests 1 & 2
    for key in list(SAMPLE_REQUESTS.keys()):
        if key > 2:
            del SAMPLE_REQUESTS[key]
    for rec in SAMPLE_REQUESTS.values():
        rec.verification_status = "verified_institutional"
        rec.verified_badge = "Doğrulanmış Kurumsal Talep"
        rec.report_count = 0
        rec.reported_by.clear()
        rec.last_renewed_at = datetime.now(timezone.utc)


def _login(email: str, password: str) -> str:
    resp = client.post("/auth/login", json={"email": email, "password": password})
    assert resp.status_code == 200, resp.text
    return resp.json()["access_token"]


def test_two_stage_hospital_approval_and_edevlet_sms_otp_gates() -> None:
    donor_token = _login("donor@kanbagisi.org", "Donor1234!")
    hospital_token = _login("hospital@kanbagisi.org", "Hospital1234!")

    base_payload = {
        "blood_type": "0-",
        "urgency": "critical",
        "units_needed": 2,
        "hospital_name": "İstanbul Şehir Hastanesi",
        "department": "Acil Servis (Kırmızı Alan)",
        "protocol_no": "PRT-2026-8801",
        "latitude": 41.0082,
        "longitude": 28.9784,
    }

    # 1. e-Devlet doğrulaması olmadan engellenir (403)
    unverified = client.post(
        "/requests",
        headers={"Authorization": f"Bearer {donor_token}"},
        json={**base_payload, "edevlet_verified": False, "sms_otp_code": SIMULATED_SMS_OTP},
    )
    assert unverified.status_code == 403

    # 2. Geçersiz 6 haneli SMS OTP engellenir (400)
    bad_otp = client.post(
        "/requests",
        headers={"Authorization": f"Bearer {donor_token}"},
        json={**base_payload, "edevlet_verified": True, "sms_otp_code": "111111"},
    )
    assert bad_otp.status_code == 400

    # 3. Geçerli e-Devlet + SMS OTP + Protokol/Bölüm -> Pending (yayına girmez)
    created = client.post(
        "/requests",
        headers={"Authorization": f"Bearer {donor_token}"},
        json={**base_payload, "edevlet_verified": True, "sms_otp_code": SIMULATED_SMS_OTP},
    )
    assert created.status_code == 201, created.text
    body = created.json()
    req_id = body["request_id"]
    assert body["verification_status"] == "pending_hospital_approval"
    assert body["verified_badge"] is None
    assert body["notification_queued"] is False

    # 4. Aynı kullanıcı 2. aktif talebi açamaz (409)
    second_active = client.post(
        "/requests",
        headers={"Authorization": f"Bearer {donor_token}"},
        json={
            **base_payload,
            "protocol_no": "PRT-2026-8802",
            "edevlet_verified": True,
            "sms_otp_code": SIMULATED_SMS_OTP,
        },
    )
    assert second_active.status_code == 409

    # 5. Hastane talebi onaylar -> Doğrulanmış Kurumsal Talep rozetiyle yayına alınır
    review = client.post(
        f"/requests/{req_id}/review",
        headers={"Authorization": f"Bearer {hospital_token}"},
        json={"approve": True, "radius_km": 20.0},
    )
    assert review.status_code == 200, review.text
    rev_body = review.json()
    assert rev_body["verification_status"] == "verified_institutional"
    assert rev_body["verified_badge"] == "Doğrulanmış Kurumsal Talep"
    assert rev_body["notification_queued"] is True


def test_ttl_auto_archive_and_three_reports_auto_hide_with_audit_log() -> None:
    donor_token = _login("donor@kanbagisi.org", "Donor1234!")
    hospital_token = _login("hospital@kanbagisi.org", "Hospital1234!")
    admin_token = _login("admin@kanbagisi.org", "Admin1234!")

    # 24 saat TTL testi: Talep 1'i 25 saat öncesine çek ve arşivle
    SAMPLE_REQUESTS[1].last_renewed_at = datetime.now(timezone.utc) - timedelta(hours=25)
    archive_resp = client.post(
        "/requests/archive-expired",
        headers={"Authorization": f"Bearer {hospital_token}"},
    )
    assert archive_resp.status_code == 200
    assert 1 in archive_resp.json()["archived_request_ids"]
    assert SAMPLE_REQUESTS[1].verification_status == "archived_expired"

    # 3 şüpheli bildirim -> otomatik gizleme (Talep 2 üzerinde)
    r1 = client.post(
        "/requests/2/report",
        headers={"Authorization": f"Bearer {donor_token}"},
    )
    assert r1.status_code == 200
    assert r1.json()["report_count"] == 1
    assert r1.json()["auto_hidden"] is False

    # Aynı kullanıcı tekrar bildiremez (409)
    dup = client.post(
        "/requests/2/report",
        headers={"Authorization": f"Bearer {donor_token}"},
    )
    assert dup.status_code == 409

    r2 = client.post(
        "/requests/2/report",
        headers={"Authorization": f"Bearer {hospital_token}"},
    )
    assert r2.status_code == 200
    assert r2.json()["report_count"] == 2
    assert r2.json()["auto_hidden"] is False

    r3 = client.post(
        "/requests/2/report",
        headers={"Authorization": f"Bearer {admin_token}"},
    )
    assert r3.status_code == 200
    assert r3.json()["report_count"] == 3
    assert r3.json()["auto_hidden"] is True
    assert r3.json()["verification_status"] == "hidden_suspicious"

    # Audit Log kayıtları doğrulanır
    audit_resp = client.get(
        "/requests/audit-logs",
        headers={"Authorization": f"Bearer {hospital_token}"},
    )
    assert audit_resp.status_code == 200
    actions = {item["action"] for item in audit_resp.json()["items"]}
    assert "TTL_OTO_ARSIV" in actions
    assert "SUPHELI_BILDIRIM" in actions
    assert "OTO_GIZLENDI_3_RAPOR" in actions
