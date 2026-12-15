from __future__ import annotations

import math
from dataclasses import dataclass
from typing import Iterable, TypeVar

EARTH_RADIUS_KM = 6371.0088

T = TypeVar("T")


@dataclass(frozen=True)
class BoundingBox:
    """Coğrafi ön filtreleme için enlem/boylam sınır kutusu."""

    min_lat: float
    max_lat: float
    min_lon: float
    max_lon: float

    def contains(self, lat: float, lon: float) -> bool:
        """Verilen koordinatın sınır kutusu içinde olup olmadığını döndürür."""
        return self.min_lat <= lat <= self.max_lat and self.min_lon <= lon <= self.max_lon


def calculate_bounding_box(lat: float, lon: float, radius_km: float) -> BoundingBox:
    """Merkez koordinat ve yarıçapa göre Bounding-Box sınırlarını hesaplar."""
    if radius_km < 0:
        raise ValueError("radius_km negatif olamaz")

    lat_delta = math.degrees(radius_km / EARTH_RADIUS_KM)
    cos_lat = math.cos(math.radians(lat))
    if abs(cos_lat) < 1e-9:
        lon_delta = 180.0
    else:
        lon_delta = math.degrees(radius_km / (EARTH_RADIUS_KM * cos_lat))

    return BoundingBox(
        min_lat=max(-90.0, lat - lat_delta),
        max_lat=min(90.0, lat + lat_delta),
        min_lon=max(-180.0, lon - lon_delta),
        max_lon=min(180.0, lon + lon_delta),
    )


def haversine_distance_km(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
    """İki coğrafi nokta arasındaki kuş uçuşu mesafeyi (km) Haversine formülüyle hesaplar."""
    phi1 = math.radians(lat1)
    phi2 = math.radians(lat2)
    d_phi = math.radians(lat2 - lat1)
    d_lambda = math.radians(lon2 - lon1)

    a = (
        math.sin(d_phi / 2.0) ** 2
        + math.cos(phi1) * math.cos(phi2) * math.sin(d_lambda / 2.0) ** 2
    )
    c = 2.0 * math.atan2(math.sqrt(a), math.sqrt(1.0 - a))
    return EARTH_RADIUS_KM * c


def filter_by_bounding_box_and_radius(
    items: Iterable[T],
    center_lat: float,
    center_lon: float,
    radius_km: float,
    get_coords: callable,
) -> list[tuple[T, float]]:
    """
    Önce Bounding-Box ile hızlı ön filtreleme yapar, ardından yalnızca kutu içindeki
    kayıtlar için Haversine mesafesini hesaplayarak yarıçap içindekileri döndürür.
    """
    bbox = calculate_bounding_box(center_lat, center_lon, radius_km)
    results: list[tuple[T, float]] = []

    for item in items:
        lat, lon = get_coords(item)
        if not bbox.contains(lat, lon):
            continue
        distance_km = haversine_distance_km(center_lat, center_lon, lat, lon)
        if distance_km <= radius_km:
            results.append((item, round(distance_km, 2)))

    return results
