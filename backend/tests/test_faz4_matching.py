from fastapi.testclient import TestClient

from app.main import app
from app.services.ai_matcher import AIDonorMatcher, DonorCandidate
from app.services.geo import (
    calculate_bounding_box,
    filter_by_bounding_box_and_radius,
    haversine_distance_km,
)

client = TestClient(app)


def test_haversine_and_bounding_box() -> None:
    # İstanbul (41.0082, 28.9784) -> Kadıköy (~4.5 km)
    dist = haversine_distance_km(41.0082, 28.9784, 40.9910, 29.0270)
    assert 3.5 < dist < 5.5

    bbox = calculate_bounding_box(41.0082, 28.9784, 10.0)
    assert bbox.contains(41.0082, 28.9784)
    assert not bbox.contains(39.9334, 32.8597)  # Ankara

    points = [
        ("yakin", 41.0150, 28.9850),
        ("uzak", 39.9334, 32.8597),
    ]
    filtered = filter_by_bounding_box_and_radius(
        items=points,
        center_lat=41.0082,
        center_lon=28.9784,
        radius_km=10.0,
        get_coords=lambda p: (p[1], p[2]),
    )
    assert len(filtered) == 1
    assert filtered[0][0][0] == "yakin"


def test_ai_matcher_scoring_and_eligibility() -> None:
    matcher = AIDonorMatcher()
    candidates = [
        DonorCandidate(
            donor_id=1,
            display_name="En Uygun",
            blood_type="A+",
            distance_km=1.2,
            days_since_last_donation=180,
            response_rate=0.95,
        ),
        DonorCandidate(
            donor_id=2,
            display_name="Uzak ve Düşük Yanıt",
            blood_type="A+",
            distance_km=25.0,
            days_since_last_donation=95,
            response_rate=0.25,
        ),
        DonorCandidate(
            donor_id=3,
            display_name="Bekleme Süresinde",
            blood_type="A+",
            distance_km=0.5,
            days_since_last_donation=30,
            response_rate=1.0,
        ),
    ]

    scored = matcher.score_candidates(candidates, urgency="critical")
    assert len(scored) == 2
    assert scored[0].donor_id == 1
    assert 0.0 <= scored[0].match_score <= 100.0
    assert scored[0].match_score > scored[1].match_score


def _hospital_headers() -> dict[str, str]:
    resp = client.post(
        "/auth/login",
        json={"email": "hospital@kanbagisi.org", "password": "Hospital1234!"},
    )
    assert resp.status_code == 200, resp.text
    return {"Authorization": f"Bearer {resp.json()['access_token']}"}


def test_get_request_matches_pagination_and_kvkk() -> None:
    response = client.get(
        "/requests/1/matches?radius_km=20&page=1&page_size=2",
        headers=_hospital_headers(),
    )
    assert response.status_code == 200
    data = response.json()

    assert data["request_id"] == 1
    assert data["total_matches"] == 3
    assert data["total_pages"] == 2
    assert len(data["items"]) == 2
    assert data["empty_state"] is None

    first_item = data["items"][0]
    assert "phone_number" not in first_item
    assert "address" not in first_item
    assert first_item["distance_label"].endswith("km")
    assert first_item["score_label"].endswith("Uygun")


def test_get_request_matches_empty_state_and_404() -> None:
    headers = _hospital_headers()
    empty_resp = client.get("/requests/2/matches?radius_km=5", headers=headers)
    assert empty_resp.status_code == 200
    empty_data = empty_resp.json()
    assert empty_data["total_matches"] == 0
    assert empty_data["items"] == []
    assert empty_data["empty_state"] is not None
    assert empty_data["empty_state"]["suggested_radius_km"] == 10.0

    not_found = client.get("/requests/999/matches", headers=headers)
    assert not_found.status_code == 404
