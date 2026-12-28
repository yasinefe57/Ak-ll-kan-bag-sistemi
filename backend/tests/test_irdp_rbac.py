from fastapi.testclient import TestClient

from app.core.security import create_access_token
from app.main import app
from app.models.user import UserRole
from app.routers.irdp import reset_irdp_stores
from app.routers.requests import AUDIT_LOG_STORE

client = TestClient(app)


def _auth_header(email: str, role: UserRole) -> dict[str, str]:
    token = create_access_token(subject=email, role=role)
    return {"Authorization": f"Bearer {token}"}


def test_irdp_rbac_blocks_hospital_from_international_stocks_and_requests() -> None:
    reset_irdp_stores()
    hospital_headers = _auth_header("hekim@hastane.gov.tr", UserRole.HOSPITAL)

    # Hastane / Hekim uluslararası stok sorgulayamaz -> 403
    resp_stocks = client.get("/irdp/international-stocks", headers=hospital_headers)
    assert resp_stocks.status_code == 403

    # Hastane / Hekim doğrudan sınır ötesi acil talep oluşturamaz -> 403
    resp_req = client.post(
        "/irdp/cross-border-requests",
        headers=hospital_headers,
        json={
            "source_bank_id": "cryo-ch-01",
            "units": 1,
            "requesting_hospital": "İstanbul Şehir Hastanesi",
        },
    )
    assert resp_req.status_code == 403


def test_rare_blood_escalation_and_ministry_irdp_approval_flow() -> None:
    reset_irdp_stores()
    AUDIT_LOG_STORE.clear()
    hospital_headers = _auth_header("hekim@hastane.gov.tr", UserRole.HOSPITAL)
    ministry_headers = _auth_header("komuta@saglik.gov.tr", UserRole.ADMIN)

    # 1. Hastane hekimi eskalasyon bildirimi oluşturur.
    create_resp = client.post(
        "/irdp/escalations",
        headers=hospital_headers,
        json={
            "phenotype": "bombay_oh",
            "units_needed": 2,
            "urgency": "critical",
            "case_code": "VAKA-2026-7712",
            "clinical_justification": "Acil cerrahi öncesi Bombay (Oh) fenotipi doğrulandı.",
            "hospital_name": "İstanbul Şehir Hastanesi",
        },
    )
    assert create_resp.status_code == 201
    esc = create_resp.json()
    esc_id = esc["id"]
    assert esc["status"] == "under_ministry_review"
    assert esc["status_label"] == "Bakanlık İncelemesinde"

    # 2. Bakanlık ulusal stok yok onayı vermeden eskalasyon için sınır ötesi talep açamaz -> 400
    premature_resp = client.post(
        "/irdp/cross-border-requests",
        headers=ministry_headers,
        json={
            "source_bank_id": "cryo-ch-01",
            "units": 1,
            "requesting_hospital": "İstanbul Şehir Hastanesi",
            "escalation_id": esc_id,
        },
    )
    assert premature_resp.status_code == 400

    # 3. Bakanlık uluslararası stokları sorgulayabilir ve "Ulusal Stokta Yok" onayı verir.
    stocks_resp = client.get(
        "/irdp/international-stocks",
        params={"phenotype": "bombay_oh"},
        headers=ministry_headers,
    )
    assert stocks_resp.status_code == 200
    assert len(stocks_resp.json()) >= 2

    redirect_resp = client.post(
        f"/irdp/escalations/{esc_id}/redirect-international",
        headers=ministry_headers,
    )
    assert redirect_resp.status_code == 200
    assert redirect_resp.json()["national_stock_exhausted_approved"] is True
    assert redirect_resp.json()["status"] == "scanning_national_stock"

    # 4. Bakanlık sınır ötesi acil talebi başlatır.
    cb_resp = client.post(
        "/irdp/cross-border-requests",
        headers=ministry_headers,
        json={
            "source_bank_id": "cryo-ch-01",
            "units": 1,
            "requesting_hospital": "İstanbul Şehir Hastanesi",
            "escalation_id": esc_id,
        },
    )
    assert cb_resp.status_code == 201
    irdp_code = cb_resp.json()["irdp_code"]
    assert irdp_code.startswith("IRDP-TR-2026-")

    # 5. Hastane salt okunur listede güncel durumu otomatik görür.
    hosp_list = client.get("/irdp/escalations", headers=hospital_headers)
    assert hosp_list.status_code == 200
    updated_esc = hosp_list.json()[0]
    assert updated_esc["status"] == "international_process_initiated"
    assert updated_esc["status_label"] == "Uluslararası Süreç Başlatıldı"
    assert updated_esc["linked_irdp_code"] == irdp_code

    # 6. Audit Log tüm aksiyonları rol ve zaman damgasıyla kaydetmiştir.
    audit_resp = client.get("/irdp/audit-logs", headers=ministry_headers)
    assert audit_resp.status_code == 200
    actions = {item["action"] for item in audit_resp.json()}
    assert "NADIR_KAN_ESKALASYON" in actions
    assert "NADIR_KAN_IRDP_YONLENDIRME" in actions
    assert "IRDP_NADIR_KAN_TALEBI" in actions
