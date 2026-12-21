from __future__ import annotations

from dataclasses import dataclass
from typing import Sequence

import numpy as np
import pandas as pd
from sklearn.linear_model import LogisticRegression
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import StandardScaler

MIN_DONATION_INTERVAL_DAYS = 90

URGENCY_LEVEL_MAP: dict[str, int] = {
    "low": 1,
    "medium": 2,
    "high": 3,
    "critical": 3,
}


@dataclass(frozen=True)
class DonorCandidate:
    """Eşleştirme için bağışçı aday verisi (KVKK gereği açık telefon/adres içermez)."""

    donor_id: int
    display_name: str
    blood_type: str
    distance_km: float
    days_since_last_donation: int
    response_rate: float
    is_available: bool = True
    calls_last_7_days: int = 0
    exact_blood_match: bool = True


@dataclass(frozen=True)
class ScoredDonorMatch:
    """Skorlanmış bağışçı eşleşme sonucu."""

    donor_id: int
    display_name: str
    blood_type: str
    distance_km: float
    match_score: float
    days_since_last_donation: int
    response_rate: float
    eta_minutes: int = 5
    wave: int = 1
    calls_last_7_days: int = 0


class AIDonorMatcher:
    """
    Scikit-learn, NumPy ve Pandas tabanlı çok kriterli bağışçı skorlama motoru.
    Özellikler:
      - distance_km: Talep merkezine uzaklık (daha düşük = daha iyi)
      - days_since_last_donation: Son bağıştan geçen gün sayısı (daha yüksek = daha iyi)
      - response_rate: Geçmiş bağış yanıt oranı [0.0, 1.0] (daha yüksek = daha iyi)
      - urgency_level: Talebin aciliyet seviyesi [1, 3]
    """

    FEATURE_COLUMNS = [
        "distance_km",
        "days_since_last_donation",
        "response_rate",
        "urgency_level",
    ]

    def __init__(self) -> None:
        self._pipeline = self._build_and_fit_model()

    @staticmethod
    def _build_and_fit_model() -> Pipeline:
        # Klinik/operasyonel öncelikleri yansıtan sentetik referans eğitim seti
        rng = np.random.default_rng(42)
        n_samples = 400
        distances = rng.uniform(0.5, 50.0, n_samples)
        days_since = rng.integers(90, 365, n_samples)
        response_rates = rng.uniform(0.1, 1.0, n_samples)
        urgency = rng.integers(1, 4, n_samples)

        # Uygunluk skoru için referans bileşik fayda fonksiyonu
        utility = (
            -0.08 * distances
            + 0.006 * days_since
            + 3.2 * response_rates
            + 0.25 * urgency
        )
        threshold = np.median(utility)
        labels = (utility >= threshold).astype(int)

        train_df = pd.DataFrame(
            {
                "distance_km": distances,
                "days_since_last_donation": days_since,
                "response_rate": response_rates,
                "urgency_level": urgency,
            }
        )

        pipeline = Pipeline(
            [
                ("scaler", StandardScaler()),
                ("classifier", LogisticRegression(random_state=42)),
            ]
        )
        pipeline.fit(train_df, labels)
        return pipeline

    @staticmethod
    def is_medically_eligible(candidate: DonorCandidate) -> bool:
        """Bağışçının tıbbi bekleme süresini ve uygunluk durumunu kontrol eder."""
        return (
            candidate.is_available
            and candidate.days_since_last_donation >= MIN_DONATION_INTERVAL_DAYS
        )

    def score_candidates(
        self,
        candidates: Sequence[DonorCandidate],
        urgency: str = "high",
    ) -> list[ScoredDonorMatch]:
        """
        Tıbbi olarak uygun bağışçıları 0-100 arası uygunluk skoruna göre sıralar.
        """
        eligible = [c for c in candidates if self.is_medically_eligible(c)]
        if not eligible:
            return []

        urgency_value = URGENCY_LEVEL_MAP.get(urgency.lower(), 2)
        feature_df = pd.DataFrame(
            [
                {
                    "distance_km": c.distance_km,
                    "days_since_last_donation": c.days_since_last_donation,
                    "response_rate": float(np.clip(c.response_rate, 0.0, 1.0)),
                    "urgency_level": urgency_value,
                }
                for c in eligible
            ],
            columns=self.FEATURE_COLUMNS,
        )

        probabilities = self._pipeline.predict_proba(feature_df)[:, 1]
        base_scores = probabilities * 100.0

        scored: list[ScoredDonorMatch] = []
        for c, raw_score in zip(eligible, base_scores):
            fatigue_penalty = min(15.0, max(0, c.calls_last_7_days) * 3.0)
            blood_adjustment = 2.5 if c.exact_blood_match else -3.5
            final_score = round(
                float(np.clip(raw_score - fatigue_penalty + blood_adjustment, 0.0, 100.0)),
                2,
            )
            eta_minutes = max(3, int(round(c.distance_km * 3.0 + 2.0)))
            wave = 1 if c.distance_km <= 5.0 else 2
            scored.append(
                ScoredDonorMatch(
                    donor_id=c.donor_id,
                    display_name=c.display_name,
                    blood_type=c.blood_type,
                    distance_km=round(c.distance_km, 2),
                    match_score=final_score,
                    days_since_last_donation=c.days_since_last_donation,
                    response_rate=round(c.response_rate, 2),
                    eta_minutes=eta_minutes,
                    wave=wave,
                    calls_last_7_days=c.calls_last_7_days,
                )
            )

        scored.sort(key=lambda m: (-m.match_score, m.distance_km))
        return scored
