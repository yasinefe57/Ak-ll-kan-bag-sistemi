from pathlib import Path

from fastapi.testclient import TestClient

from app.main import app
from app.models.blood_request import BloodRequest
from app.models.donor_profile import DonorProfile

client = TestClient(app)


def test_health_endpoint_e2e() -> None:
    response = client.get("/health")
    assert response.status_code == 200
    data = response.json()
    assert data["status"] == "ok"
    assert data["service"] == "akilli-kan-bagisi-api"


def test_database_indexes_present() -> None:
    # Performans denetimi: konum, kan grubu ve durum alanları indekslenmiş olmalı
    br_cols = BloodRequest.__table__.columns
    assert br_cols["blood_group"].index is True
    br_index_names = {idx.name for idx in BloodRequest.__table__.indexes}
    assert "ix_blood_requests_location" in br_index_names

    dp_cols = DonorProfile.__table__.columns
    assert dp_cols["blood_group"].index is True
    assert dp_cols["is_eligible"].index is True
    assert dp_cols["latitude"].index is True
    assert dp_cols["longitude"].index is True
    dp_index_names = {idx.name for idx in DonorProfile.__table__.indexes}
    assert "ix_donor_profiles_location" in dp_index_names


def test_env_and_gitignore_security() -> None:
    # Güvenlik denetimi: .env dosyası .gitignore içinde yer almalı
    repo_root = Path(__file__).resolve().parents[2]
    gitignore = (repo_root / ".gitignore").read_text(encoding="utf-8")
    assert ".env" in gitignore
