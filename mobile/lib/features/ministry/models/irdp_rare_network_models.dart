/// Uluslararası Nadir Kan Ağı (WHO / IRDP Köprüsü), Kriyoprezervasyon ve
/// Bakanlığa Nadir Kan Eskalasyon Bildirimi modelleri.

enum UltraRarePhenotype {
  bombayOh('Bombay Fenotipi (Oh / H-negatif)', 'ISBT-018'),
  rhNull('Rh null ("Altın Kan")', 'ISBT-004-NULL'),
  kiddNull('Jk(a-b-) — Kidd Null', 'ISBT-009-NULL'),
  duffyNull('Fy(a-b-) — Duffy Null', 'ISBT-008-NULL'),
  cellanoNeg('k- (Cellano Negatif)', 'ISBT-006-002'),
  velNeg('Vel Negatif', 'ISBT-034-NULL');

  const UltraRarePhenotype(this.label, this.isbtCode);
  final String label;
  final String isbtCode;
}

/// Hekimin nadir kan eskalasyon bildiriminde seçeceği aciliyet derecesi.
enum RareBloodUrgency {
  critical('Kritik'),
  plannedSurgery('Planlı Ameliyat');

  const RareBloodUrgency(this.label);
  final String label;
}

/// Hastane → Bakanlık nadir kan eskalasyon yaşam döngüsü (Hekim tarafında salt okunur).
enum RareBloodEscalationStatus {
  underMinistryReview('Bakanlık İncelemesinde', 0),
  scanningNationalStock('Ulusal Stok Taranıyor', 1),
  internationalProcessInitiated('Uluslararası Süreç Başlatıldı', 2),
  approvedAndDispatched('Onaylandı / Sevk Aşamasında', 3);

  const RareBloodEscalationStatus(this.label, this.stepIndex);
  final String label;
  final int stepIndex;
}

enum IrdpRequestStatus {
  submitted('IRDP Talebi İletildi'),
  thawingAndCustoms('Çözünme & Gümrük Öncelikli'),
  dispatched('Soğuk Zincirle Sevk Edildi');

  const IrdpRequestStatus(this.label);
  final String label;
}

/// Hekim tarafından Bakanlığa iletilen resmi nadir kan eskalasyon bildirimi.
class RareBloodEscalation {
  const RareBloodEscalation({
    required this.id,
    required this.caseCode,
    required this.phenotype,
    required this.unitsNeeded,
    required this.urgency,
    required this.clinicalJustification,
    required this.hospitalName,
    required this.submittedBy,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.nationalStockExhaustedApproved = false,
    this.linkedIrdpCode,
  });

  final String id;
  final String caseCode;
  final UltraRarePhenotype phenotype;
  final int unitsNeeded;
  final RareBloodUrgency urgency;
  final String clinicalJustification;
  final String hospitalName;
  final String submittedBy;
  final RareBloodEscalationStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool nationalStockExhaustedApproved;
  final String? linkedIrdpCode;

  bool get canInitiateInternational =>
      nationalStockExhaustedApproved &&
      status != RareBloodEscalationStatus.internationalProcessInitiated &&
      status != RareBloodEscalationStatus.approvedAndDispatched;

  RareBloodEscalation copyWith({
    RareBloodEscalationStatus? status,
    DateTime? updatedAt,
    bool? nationalStockExhaustedApproved,
    String? linkedIrdpCode,
  }) {
    return RareBloodEscalation(
      id: id,
      caseCode: caseCode,
      phenotype: phenotype,
      unitsNeeded: unitsNeeded,
      urgency: urgency,
      clinicalJustification: clinicalJustification,
      hospitalName: hospitalName,
      submittedBy: submittedBy,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      nationalStockExhaustedApproved:
          nationalStockExhaustedApproved ?? this.nationalStockExhaustedApproved,
      linkedIrdpCode: linkedIrdpCode ?? this.linkedIrdpCode,
    );
  }
}

class CryoBankStock {
  const CryoBankStock({
    required this.id,
    required this.centerName,
    required this.country,
    required this.phenotype,
    required this.frozenUnits,
    required this.storageTempCelsius,
    required this.thawAndTransitHours,
  });

  final String id;
  final String centerName;
  final String country;
  final UltraRarePhenotype phenotype;
  final int frozenUnits;
  final int storageTempCelsius;
  final int thawAndTransitHours;
}

class IrdpCrossBorderRequest {
  const IrdpCrossBorderRequest({
    required this.irdpCode,
    required this.phenotype,
    required this.unitsRequested,
    required this.requestingHospital,
    required this.sourceBankName,
    required this.status,
    required this.createdAt,
    this.escalationId,
    this.caseCode,
  });

  final String irdpCode;
  final UltraRarePhenotype phenotype;
  final int unitsRequested;
  final String requestingHospital;
  final String sourceBankName;
  final IrdpRequestStatus status;
  final DateTime createdAt;
  final String? escalationId;
  final String? caseCode;

  IrdpCrossBorderRequest copyWith({IrdpRequestStatus? status}) {
    return IrdpCrossBorderRequest(
      irdpCode: irdpCode,
      phenotype: phenotype,
      unitsRequested: unitsRequested,
      requestingHospital: requestingHospital,
      sourceBankName: sourceBankName,
      status: status ?? this.status,
      createdAt: createdAt,
      escalationId: escalationId,
      caseCode: caseCode,
    );
  }
}

class IrdpNetworkState {
  const IrdpNetworkState({
    required this.selectedPhenotype,
    required this.cryoStocks,
    required this.requests,
    required this.escalations,
    this.selectedEscalationId,
  });

  final UltraRarePhenotype selectedPhenotype;
  final List<CryoBankStock> cryoStocks;
  final List<IrdpCrossBorderRequest> requests;
  final List<RareBloodEscalation> escalations;
  final String? selectedEscalationId;

  List<CryoBankStock> get matchingStocks =>
      cryoStocks.where((s) => s.phenotype == selectedPhenotype).toList();

  RareBloodEscalation? get selectedEscalation {
    if (selectedEscalationId == null) return null;
    for (final e in escalations) {
      if (e.id == selectedEscalationId) return e;
    }
    return null;
  }

  int get pendingEscalationCount => escalations
      .where(
        (e) =>
            e.status == RareBloodEscalationStatus.underMinistryReview ||
            e.status == RareBloodEscalationStatus.scanningNationalStock,
      )
      .length;
}
