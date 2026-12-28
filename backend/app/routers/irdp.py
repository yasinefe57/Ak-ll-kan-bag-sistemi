from __future__ import annotations

from datetime import datetime, timezone
from typing import Literal, Optional

from fastapi import APIRouter, Depends, HTTPException, Query, status
from pydantic import BaseModel, Field, field_validator

from app.core.security import (
    AuthenticatedUser,
    rate_limit_dependency,
    read_rate_limiter,
    request_rate_limiter,
    require_roles,
    sanitize_text_input,
    sensitive_action_rate_limiter,
)
from app.models.user import UserRole
from app.routers.requests import AUDIT_LOG_STORE, _record_audit

router = APIRouter(prefix="/irdp", tags=["Uluslararası Nadir Kan Ağı (WHO / IRDP)"])

UltraRarePhenotypeLiteral = Literal[
    "bombay_oh",
    "rh_null",
    "kidd_null",
    "duffy_null",
    "cellano_neg",
    "vel_neg",
]

RareBloodUrgencyLiteral = Literal["critical", "planned_surgery"]

EscalationStatusLiteral = Literal[
    "under_ministry_review",
    "scanning_national_stock",
    "international_process_initiated",
    "approved_and_dispatched",
]

PHENOTYPE_LABELS: dict[str, tuple[str, str]] = {
    "bombay_oh": ("Bombay Fenotipi (Oh / H-negatif)", "ISBT-018"),
    "rh_null": ('Rh null ("Altın Kan")', "ISBT-004-NULL"),
    "kidd_null": ("Jk(a-b-) — Kidd Null", "ISBT-009-NULL"),
    "duffy_null": ("Fy(a-b-) — Duffy Null", "ISBT-008-NULL"),
    "cellano_neg": ("k- (Cellano Negatif)", "ISBT-006-002"),
    "vel_neg": ("Vel Negatif", "ISBT-034-NULL"),
}

ESCALATION_STATUS_LABELS: dict[str, str] = {
    "under_ministry_review": "Bakanlık İncelemesinde",
    "scanning_national_stock": "Ulusal Stok Taranıyor",
    "international_process_initiated": "Uluslararası Süreç Başlatıldı",
    "approved_and_dispatched": "Onaylandı / Sevk Aşamasında",
}


class CryoBankStockRecord(BaseModel):
    id: str
    center_name: str
    country: str
    phenotype: UltraRarePhenotypeLiteral
    phenotype_label: str
    isbt_code: str
    frozen_units: int
    storage_temp_celsius: int
    thaw_and_transit_hours: int


class RareBloodEscalationCreate(BaseModel):
    phenotype: UltraRarePhenotypeLiteral
    units_needed: int = Field(ge=1, le=10)
    urgency: RareBloodUrgencyLiteral
    case_code: str = Field(min_length=6, max_length=32)
    clinical_justification: str = Field(min_length=10, max_length=240)
    hospital_name: str = Field(min_length=3, max_length=150)

    @field_validator("case_code", "clinical_justification", "hospital_name")
    @classmethod
    def _sanitize(cls, value: str) -> str:
        return sanitize_text_input(value, field_name="eskalasyon")


class RareBloodEscalationRecord(BaseModel):
    id: str
    case_code: str
    phenotype: UltraRarePhenotypeLiteral
    phenotype_label: str
    units_needed: int
    urgency: RareBloodUrgencyLiteral
    clinical_justification: str
    hospital_name: str
    submitted_by_email: str
    status: EscalationStatusLiteral
    status_label: str
    national_stock_exhausted_approved: bool = False
    linked_irdp_code: Optional[str] = None
    created_at: str
    updated_at: str


class CrossBorderRequestCreate(BaseModel):
    source_bank_id: str = Field(min_length=3, max_length=64)
    units: int = Field(default=1, ge=1, le=10)
    requesting_hospital: str = Field(min_length=3, max_length=150)
    escalation_id: Optional[str] = Field(default=None, max_length=64)

    @field_validator("source_bank_id", "requesting_hospital")
    @classmethod
    def _sanitize(cls, value: str) -> str:
        return sanitize_text_input(value, field_name="sınır ötesi talep")


class CrossBorderRequestRecord(BaseModel):
    irdp_code: str
    phenotype: UltraRarePhenotypeLiteral
    phenotype_label: str
    units_requested: int
    requesting_hospital: str
    source_bank_name: str
    status: Literal["submitted", "thawing_and_customs", "dispatched"]
    escalation_id: Optional[str] = None
    created_at: str


def _seed_cryo_stocks() -> list[CryoBankStockRecord]:
    raw = [
        ("cryo-ch-01", "Swiss Transfusion SRC (Bern)", "İsviçre", "bombay_oh", 6, -80, 14),
        (
            "cryo-uk-02",
            "NHSBT International Rare Donor Panel (Bristol)",
            "Birleşik Krallık",
            "bombay_oh",
            9,
            -196,
            16,
        ),
        (
            "cryo-jp-03",
            "Japanese Red Cross Central Cryo Bank (Tokyo)",
            "Japonya",
            "rh_null",
            3,
            -196,
            22,
        ),
        ("cryo-nl-04", "Sanquin Bank of Frozen Blood (Amsterdam)", "Hollanda", "rh_null", 4, -80, 13),
        (
            "cryo-de-05",
            "DRK Blutspendedienst Baden-Württemberg (Ulm)",
            "Almanya",
            "kidd_null",
            11,
            -80,
            11,
        ),
        (
            "cryo-uk-06",
            "NHSBT IBGRL Reference Cryo Lab (Filton)",
            "Birleşik Krallık",
            "duffy_null",
            8,
            -80,
            15,
        ),
        (
            "cryo-ch-07",
            "Interregional Blood Transfusion SRC (Lausanne)",
            "İsviçre",
            "cellano_neg",
            7,
            -80,
            12,
        ),
        (
            "cryo-nl-08",
            "Sanquin Reference Cryo Vault (Amsterdam)",
            "Hollanda",
            "vel_neg",
            5,
            -196,
            14,
        ),
    ]
    result: list[CryoBankStockRecord] = []
    for bank_id, name, country, pheno, units, temp, hours in raw:
        label, isbt = PHENOTYPE_LABELS[pheno]
        result.append(
            CryoBankStockRecord(
                id=bank_id,
                center_name=name,
                country=country,
                phenotype=pheno,  # type: ignore[arg-type]
                phenotype_label=label,
                isbt_code=isbt,
                frozen_units=units,
                storage_temp_celsius=temp,
                thaw_and_transit_hours=hours,
            )
        )
    return result


CRYO_STOCK_STORE: list[CryoBankStockRecord] = _seed_cryo_stocks()
ESCALATION_STORE: list[RareBloodEscalationRecord] = []
CROSS_BORDER_REQUEST_STORE: list[CrossBorderRequestRecord] = []


def reset_irdp_stores() -> None:
    """Test ortamı için bellek içi IRDP depolarını sıfırlar."""
    CRYO_STOCK_STORE[:] = _seed_cryo_stocks()
    ESCALATION_STORE.clear()
    CROSS_BORDER_REQUEST_STORE.clear()


@router.post(
    "/escalations",
    response_model=RareBloodEscalationRecord,
    status_code=status.HTTP_201_CREATED,
    dependencies=[Depends(rate_limit_dependency(request_rate_limiter, "irdp-escalation-create"))],
)
async def create_rare_blood_escalation(
    payload: RareBloodEscalationCreate,
    current_user: AuthenticatedUser = Depends(require_roles(UserRole.HOSPITAL)),
) -> RareBloodEscalationRecord:
    """Hastane / Hekim tarafından Bakanlığa nadir kan eskalasyon bildirimi oluşturur."""
    now_iso = datetime.now(timezone.utc).isoformat()
    esc_id = f"ESC-2026-{1000 + len(ESCALATION_STORE) + 1}"
    pheno_label, _ = PHENOTYPE_LABELS[payload.phenotype]
    record = RareBloodEscalationRecord(
        id=esc_id,
        case_code=payload.case_code,
        phenotype=payload.phenotype,
        phenotype_label=pheno_label,
        units_needed=payload.units_needed,
        urgency=payload.urgency,
        clinical_justification=payload.clinical_justification,
        hospital_name=payload.hospital_name,
        submitted_by_email=current_user.email,
        status="under_ministry_review",
        status_label=ESCALATION_STATUS_LABELS["under_ministry_review"],
        created_at=now_iso,
        updated_at=now_iso,
    )
    ESCALATION_STORE.insert(0, record)

    _record_audit(
        action="NADIR_KAN_ESKALASYON",
        actor_email=current_user.email,
        actor_role=current_user.role.value,
        target_id=esc_id,
        detail=(
            f"{esc_id} • Vaka: {payload.case_code} • {pheno_label} "
            f"({payload.units_needed} ünite, {payload.urgency}) • {payload.hospital_name}"
        ),
    )
    return record


@router.get(
    "/escalations",
    response_model=list[RareBloodEscalationRecord],
    dependencies=[Depends(rate_limit_dependency(read_rate_limiter, "irdp-escalation-list"))],
)
async def list_rare_blood_escalations(
    current_user: AuthenticatedUser = Depends(require_roles(UserRole.HOSPITAL, UserRole.ADMIN)),
) -> list[RareBloodEscalationRecord]:
    """Hastaneler kendi eskalasyonlarını salt okunur izler; Bakanlık (ADMIN) tüm kuyruğu görür."""
    if current_user.role == UserRole.ADMIN:
        return list(ESCALATION_STORE)
    return [e for e in ESCALATION_STORE if e.submitted_by_email == current_user.email]


@router.post(
    "/escalations/{escalation_id}/redirect-international",
    response_model=RareBloodEscalationRecord,
    dependencies=[Depends(rate_limit_dependency(sensitive_action_rate_limiter, "irdp-redirect"))],
)
async def approve_national_stock_exhausted(
    escalation_id: str,
    current_user: AuthenticatedUser = Depends(require_roles(UserRole.ADMIN)),
) -> RareBloodEscalationRecord:
    """Bakanlık: 'Ulusal Stokta Yok / Uluslararası Ağa Yönlendir' onayını verir (Sadece MINISTRY/ADMIN)."""
    for idx, esc in enumerate(ESCALATION_STORE):
        if esc.id == escalation_id:
            now_iso = datetime.now(timezone.utc).isoformat()
            next_status: EscalationStatusLiteral = (
                "scanning_national_stock"
                if esc.status == "under_ministry_review"
                else esc.status
            )
            updated = esc.model_copy(
                update={
                    "status": next_status,
                    "status_label": ESCALATION_STATUS_LABELS[next_status],
                    "national_stock_exhausted_approved": True,
                    "updated_at": now_iso,
                }
            )
            ESCALATION_STORE[idx] = updated
            _record_audit(
                action="NADIR_KAN_IRDP_YONLENDIRME",
                actor_email=current_user.email,
                actor_role=current_user.role.value,
                target_id=escalation_id,
                detail=(
                    f"{escalation_id} (Vaka: {esc.case_code}) • Ulusal stokta yok onayı verildi → "
                    "WHO/IRDP uluslararası ağına yönlendirildi."
                ),
            )
            return updated

    raise HTTPException(
        status_code=status.HTTP_404_NOT_FOUND,
        detail="Nadir kan eskalasyon kaydı bulunamadı.",
    )


@router.get(
    "/international-stocks",
    response_model=list[CryoBankStockRecord],
    dependencies=[Depends(rate_limit_dependency(read_rate_limiter, "irdp-stocks"))],
)
async def query_international_cryo_stocks(
    phenotype: Optional[UltraRarePhenotypeLiteral] = Query(default=None),
    _current_user: AuthenticatedUser = Depends(require_roles(UserRole.ADMIN)),
) -> list[CryoBankStockRecord]:
    """WHO / IRDP uluslararası kriyoprezervasyon stoklarını sorgular (Sadece MINISTRY/ADMIN)."""
    if phenotype is None:
        return list(CRYO_STOCK_STORE)
    return [s for s in CRYO_STOCK_STORE if s.phenotype == phenotype]


@router.post(
    "/cross-border-requests",
    response_model=CrossBorderRequestRecord,
    status_code=status.HTTP_201_CREATED,
    dependencies=[
        Depends(rate_limit_dependency(sensitive_action_rate_limiter, "irdp-cross-border"))
    ],
)
async def create_cross_border_request(
    payload: CrossBorderRequestCreate,
    current_user: AuthenticatedUser = Depends(require_roles(UserRole.ADMIN)),
) -> CrossBorderRequestRecord:
    """WHO / IRDP sınır ötesi acil kan talebi oluşturur (Sadece MINISTRY/ADMIN)."""
    bank_idx: Optional[int] = None
    for idx, bank in enumerate(CRYO_STOCK_STORE):
        if bank.id == payload.source_bank_id:
            bank_idx = idx
            break
    if bank_idx is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Uluslararası kriyoprezervasyon merkezi bulunamadı.",
        )

    bank = CRYO_STOCK_STORE[bank_idx]
    if bank.frozen_units < payload.units:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Seçilen uluslararası merkezde yeterli dondurulmuş ünite bulunmuyor.",
        )

    esc_idx: Optional[int] = None
    if payload.escalation_id is not None:
        for idx, esc in enumerate(ESCALATION_STORE):
            if esc.id == payload.escalation_id:
                esc_idx = idx
                break
        if esc_idx is None:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Bağlı eskalasyon kaydı bulunamadı.",
            )
        if not ESCALATION_STORE[esc_idx].national_stock_exhausted_approved:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail=(
                    'Sınır ötesi talep başlatmadan önce "Ulusal Stokta Yok / Uluslararası Ağa '
                    'Yönlendir" adımını onaylamalısınız.'
                ),
            )

    now_iso = datetime.now(timezone.utc).isoformat()
    irdp_code = f"IRDP-TR-2026-{1000 + len(CROSS_BORDER_REQUEST_STORE) + 1}"
    target_hospital = (
        ESCALATION_STORE[esc_idx].hospital_name
        if esc_idx is not None
        else payload.requesting_hospital
    )

    CRYO_STOCK_STORE[bank_idx] = bank.model_copy(
        update={"frozen_units": bank.frozen_units - payload.units}
    )

    record = CrossBorderRequestRecord(
        irdp_code=irdp_code,
        phenotype=bank.phenotype,
        phenotype_label=bank.phenotype_label,
        units_requested=payload.units,
        requesting_hospital=target_hospital,
        source_bank_name=f"{bank.center_name} ({bank.country})",
        status="submitted",
        escalation_id=payload.escalation_id,
        created_at=now_iso,
    )
    CROSS_BORDER_REQUEST_STORE.insert(0, record)

    if esc_idx is not None:
        esc = ESCALATION_STORE[esc_idx]
        ESCALATION_STORE[esc_idx] = esc.model_copy(
            update={
                "status": "international_process_initiated",
                "status_label": ESCALATION_STATUS_LABELS["international_process_initiated"],
                "linked_irdp_code": irdp_code,
                "updated_at": now_iso,
            }
        )

    _record_audit(
        action="IRDP_NADIR_KAN_TALEBI",
        actor_email=current_user.email,
        actor_role=current_user.role.value,
        target_id=irdp_code,
        detail=(
            f"{irdp_code} • {bank.phenotype_label} ({payload.units} ünite) • "
            f"{bank.center_name} → {target_hospital}"
        ),
    )
    return record


@router.get(
    "/audit-logs",
    dependencies=[Depends(rate_limit_dependency(read_rate_limiter, "irdp-audit-logs"))],
)
async def list_irdp_audit_logs(
    _current_user: AuthenticatedUser = Depends(require_roles(UserRole.HOSPITAL, UserRole.ADMIN)),
) -> list[dict[str, object]]:
    """Nadir kan eskalasyon ve IRDP denetim günlüğü kayıtlarını döner."""
    irdp_actions = {
        "NADIR_KAN_ESKALASYON",
        "NADIR_KAN_IRDP_YONLENDIRME",
        "IRDP_NADIR_KAN_TALEBI",
    }
    return [entry for entry in AUDIT_LOG_STORE if entry.get("action") in irdp_actions]
