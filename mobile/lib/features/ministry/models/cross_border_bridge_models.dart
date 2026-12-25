/// Faz V2-16: Sınır Ötesi Afet ve Kan Köprüsü (Global Dayanışma) modelleri.
/// KVKK gereği uluslararası paylaşımlarda yalnızca anonim ünite/seroloji kodları kullanılır.
enum PartnerNetwork {
  neighboringCountries('Komşu Ülkeler'),
  europeanUnion('Avrupa Birliği (AB)'),
  organizationOfTurkicStates('Türk Devletleri Teşkilatı (TDT)');

  const PartnerNetwork(this.label);

  final String label;
}

enum BridgeExchangeDirection {
  incomingRequest('Talep (Takviye İstemi)'),
  outgoingOffer('Teklif (Destek Gönderimi)');

  const BridgeExchangeDirection(this.label);

  final String label;
}

enum CustomsClearanceStatus {
  preparing('Hazırlanıyor', 1),
  approvedCorridor('Onaylandı - Diplomatik/Sağlık Koridoru', 2),
  borderCleared('Sınır Geçişi Tamamlandı', 3);

  const CustomsClearanceStatus(this.label, this.step);

  final String label;
  final int step;

  CustomsClearanceStatus get next {
    switch (this) {
      case CustomsClearanceStatus.preparing:
        return CustomsClearanceStatus.approvedCorridor;
      case CustomsClearanceStatus.approvedCorridor:
        return CustomsClearanceStatus.borderCleared;
      case CustomsClearanceStatus.borderCleared:
        return CustomsClearanceStatus.borderCleared;
    }
  }
}

class JointStockPartner {
  const JointStockPartner({
    required this.countryName,
    required this.network,
    required this.availableBloodUnits,
    required this.availablePlasmaUnits,
    required this.priorityBloodGroups,
    required this.corridorStatus,
  });

  final String countryName;
  final PartnerNetwork network;
  final int availableBloodUnits;
  final int availablePlasmaUnits;
  final List<String> priorityBloodGroups;
  final String corridorStatus;
}

class CrossBorderTransfer {
  const CrossBorderTransfer({
    required this.id,
    required this.anonymousUnitCode,
    required this.partnerCountry,
    required this.network,
    required this.direction,
    required this.productType,
    required this.bloodGroup,
    required this.units,
    required this.customsStatus,
    required this.coldChainTempC,
    required this.transportMode,
    required this.etaText,
    required this.createdAt,
  });

  final String id;
  final String anonymousUnitCode;
  final String partnerCountry;
  final PartnerNetwork network;
  final BridgeExchangeDirection direction;
  final String productType;
  final String bloodGroup;
  final int units;
  final CustomsClearanceStatus customsStatus;
  final double coldChainTempC;
  final String transportMode;
  final String etaText;
  final DateTime createdAt;

  bool get isColdChainSafe {
    if (productType == 'Plazma') {
      return coldChainTempC <= -18.0;
    }
    return coldChainTempC >= 2.0 && coldChainTempC <= 6.0;
  }

  CrossBorderTransfer copyWith({
    CustomsClearanceStatus? customsStatus,
    String? etaText,
  }) {
    return CrossBorderTransfer(
      id: id,
      anonymousUnitCode: anonymousUnitCode,
      partnerCountry: partnerCountry,
      network: network,
      direction: direction,
      productType: productType,
      bloodGroup: bloodGroup,
      units: units,
      customsStatus: customsStatus ?? this.customsStatus,
      coldChainTempC: coldChainTempC,
      transportMode: transportMode,
      etaText: etaText ?? this.etaText,
      createdAt: createdAt,
    );
  }
}

class CrossBorderBridgeState {
  const CrossBorderBridgeState({
    required this.jointStocks,
    required this.transfers,
    this.selectedNetwork,
    this.lastStatusMessage,
    this.lastError,
  });

  final List<JointStockPartner> jointStocks;
  final List<CrossBorderTransfer> transfers;
  final PartnerNetwork? selectedNetwork;
  final String? lastStatusMessage;
  final String? lastError;

  List<JointStockPartner> get filteredStocks {
    if (selectedNetwork == null) return jointStocks;
    return jointStocks.where((s) => s.network == selectedNetwork).toList();
  }

  CrossBorderBridgeState copyWith({
    List<JointStockPartner>? jointStocks,
    List<CrossBorderTransfer>? transfers,
    PartnerNetwork? selectedNetwork,
    bool clearNetworkFilter = false,
    String? lastStatusMessage,
    String? lastError,
    bool clearError = false,
  }) {
    return CrossBorderBridgeState(
      jointStocks: jointStocks ?? this.jointStocks,
      transfers: transfers ?? this.transfers,
      selectedNetwork: clearNetworkFilter
          ? null
          : (selectedNetwork ?? this.selectedNetwork),
      lastStatusMessage: lastStatusMessage ?? this.lastStatusMessage,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }
}
