from fastapi.testclient import TestClient

from app.main import app
from app.services.ai_matcher import AIDonorMatcher, DonorCandidate

client = TestClient(app)


def test_ai_matcher_fatigue_penalty_and_waves() -> None:
    matcher = AIDonorMatcher()
    candidates = [
        DonorCandidate(
            donor_id=11,
            display_name="Bağışçı #11",
            blood_type="A+",
            distance_km=2.5,
            days_since_last_donation=150,
            response_rate=0.90,
            calls_last_7_days=0,
            exact_blood_match=True,
        ),
        DonorCandidate(
            donor_id=12,
            display_name="Bağışçı #12",
            blood_type="A+",
            distance_km=2.5,
            days_since_last_donation=150,
            response_rate=0.90,
            calls_last_7_days=4,
            exact_blood_match=True,
        ),
        DonorCandidate(
            donor_id=13,
            display_name="Bağışçı #13",
            blood_type="0-",
            distance_km=9.2,
            days_since_last_donation=180,
            response_rate=0.88,
            calls_last_7_days=0,
            exact_blood_match=False,
        ),
    ]

    scored = matcher.score_candidates(candidates, urgency="critical")
    assert len(scored) == 3
    assert scored[0].donor_id == 11
    assert scored[0].wave == 1
    assert scored[0].match_score > next(s for s in scored if s.donor_id == 12).match_score

    wave2 = next(s for s in scored if s.donor_id == 13)
    assert wave2.wave == 2
    assert wave2.eta_minutes >= 20


def test_matches_endpoint_wave_filtering_and_summary() -> None:
    login_resp = client.post(
        "/auth/login",
        json={"email": "hospital@kanbagisi.org", "password": "Hospital1234!"},
    )
    assert login_resp.status_code == 200
    headers = {"Authorization": f"Bearer {login_resp.json()['access_token']}"}

    resp_all = client.get("/requests/1/matches?radius_km=20", headers=headers)
    assert resp_all.status_code == 200
    body = resp_all.json()
    assert "wave_summary" in body
    assert body["wave_summary"]["wave_1_count"] >= 1
    assert body["wave_summary"]["wave_2_count"] >= 1

    resp_w1 = client.get("/requests/1/matches?radius_km=20&wave=1", headers=headers)
    assert resp_w1.status_code == 200
    w1_items = resp_w1.json()["items"]
    assert all(item["wave"] == 1 and item["distance_km"] <= 5.0 for item in w1_items)

    resp_w2 = client.get("/requests/1/matches?radius_km=20&wave=2", headers=headers)
    assert resp_w2.status_code == 200
    w2_items = resp_w2.json()["items"]
    assert all(item["wave"] == 2 and item["distance_km"] > 5.0 for item in w2_items)
