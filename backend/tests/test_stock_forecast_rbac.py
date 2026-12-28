from fastapi.testclient import TestClient

from app.core.security import create_access_token
from app.main import app
from app.models.user import UserRole

client = TestClient(app)


def _auth_header(email: str, role: UserRole) -> dict[str, str]:
    token = create_access_token(subject=email, role=role)
    return {"Authorization": f"Bearer {token}"}


def test_stock_forecast_blocks_unauthenticated_and_non_ministry_roles() -> None:
    # Kimlik doğrulamasız erişim -> 401
    unauth = client.get("/ministry/stock-forecast")
    assert unauth.status_code == 401

    # Bağışçı, Hasta ve Hastane rolleri erişemez -> 403
    for email, role in [
        ("bagisci@ornek.com", UserRole.DONOR),
        ("hasta@ornek.com", UserRole.PATIENT),
        ("hekim@hastane.gov.tr", UserRole.HOSPITAL),
    ]:
        resp = client.get(
            "/ministry/stock-forecast",
            headers=_auth_header(email, role),
        )
        assert resp.status_code == 403, f"{role.value} rolü 403 dönmeliydi"


def test_stock_forecast_allows_ministry_and_returns_projections() -> None:
    for email, role in [
        ("bakanlik@saglik.gov.tr", UserRole.MINISTRY),
        ("komuta@saglik.gov.tr", UserRole.ADMIN),
    ]:
        resp = client.get(
            "/ministry/stock-forecast",
            params={
                "horizon_days": 14,
                "region": "marmara",
                "season": "ramadan_holiday",
            },
            headers=_auth_header(email, role),
        )
        assert resp.status_code == 200
        data = resp.json()
        assert data["horizon_days"] == 14
        assert data["critical_threshold_percent"] == 28.0
        assert len(data["forecasts"]) == 8
        zero_neg = next(f for f in data["forecasts"] if f["blood_group"] == "0-")
        assert zero_neg["days_until_critical"] == 0
        assert "acil çağrı ve takviye önerilir" in zero_neg["warning_message"]
        assert len(zero_neg["points"]) == 15  # 0..14


def test_public_blood_needs_exposes_only_qualitative_levels() -> None:
    resp = client.get("/ministry/stock-forecast/public-needs")
    assert resp.status_code == 200
    items = resp.json()
    assert len(items) == 8
    allowed = {"Acil İhtiyaç", "Düşük", "Normal"}
    for item in items:
        assert set(item.keys()) == {"blood_group", "status"}
        assert item["status"] in allowed
