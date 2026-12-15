from fastapi.testclient import TestClient

from app.main import app

client = TestClient(app)


def test_request_id_header_and_metrics_endpoint() -> None:
    resp = client.get("/metrics")
    assert resp.status_code == 200
    assert "X-Request-ID" in resp.headers
    data = resp.json()
    assert data["service"] == "akilli-kan-bagisi-api"
    assert isinstance(data["uptime_seconds"], (int, float))
    assert data["total_requests"] >= 1
