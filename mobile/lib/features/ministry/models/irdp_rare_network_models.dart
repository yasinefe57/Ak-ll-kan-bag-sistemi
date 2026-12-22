/// Uluslararası Nadir Kan Ağı (WHO / IRDP Köprüsü) ve Kriyoprezervasyon modelleri.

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

enum IrdpRequestStatus {
  submitted('IRDP Talebi İletildi'),
  thawingAndCustoms('Çözünme & Gümrük Öncelikli'),
  dispatched('Soğuk Zincirle Sevk Edildi');

  const IrdpRequestStatus(this.label);
  final String label;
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
  });

  final String irdpCode;
  final UltraRarePhenotype phenotype;
  final int unitsRequested;
  final String requestingHospital;
  final String sourceBankName;
  final IrdpRequestStatus status;
  final DateTime createdAt;

  IrdpCrossBorderRequest copyWith({IrdpRequestStatus? status}) {
    return IrdpCrossBorderRequest(
      irdpCode: irdpCode,
      phenotype: phenotype,
      unitsRequested: unitsRequested,
      requestingHospital: requestingHospital,
      sourceBankName: sourceBankName,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }
}

class IrdpNetworkState {
  const IrdpNetworkState({
    required this.selectedPhenotype,
    required this.cryoStocks,
    required this.requests,
  });

  final UltraRarePhenotype selectedPhenotype;
  final List<CryoBankStock> cryoStocks;
  final List<IrdpCrossBorderRequest> requests;

  List<CryoBankStock> get matchingStocks =>
      cryoStocks.where((s) => s.phenotype == selectedPhenotype).toList();
}
