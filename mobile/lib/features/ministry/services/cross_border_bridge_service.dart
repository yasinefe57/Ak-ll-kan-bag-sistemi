import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/audit_log.dart';
import '../models/cross_border_bridge_models.dart';

/// Sınır Ötesi Afet ve Kan Köprüsü (Komşu Ülkeler / AB / TDT) koordinasyon servisi.
class CrossBorderBridgeNotifier extends StateNotifier<CrossBorderBridgeState> {
  CrossBorderBridgeNotifier(this._ref) : super(_initialState());

  final Ref _ref;

  static CrossBorderBridgeState _initialState() {
    final now = DateTime.now();
    return CrossBorderBridgeState(
      jointStocks: const [
        JointStockPartner(
          countryName: 'Azerbaycan (Bakü Ulusal Kan Merkezi)',
          network: PartnerNetwork.organizationOfTurkicStates,
          availableBloodUnits: 420,
          availablePlasmaUnits: 680,
          priorityBloodGroups: ['0 Rh-', '0 Rh+', 'A Rh-'],
          corridorStatus: '7/24 Hava Sağlık Koridoru Aktif',
        ),
        JointStockPartner(
          countryName: 'Almanya (DRK / AB Sivil Koruma Ağı)',
          network: PartnerNetwork.europeanUnion,
          availableBloodUnits: 750,
          availablePlasmaUnits: 1120,
          priorityBloodGroups: ['0 Rh-', 'AB Rh-', 'B Rh-'],
          corridorStatus: 'AB RescEU Hızlı Gümrük Protokolü',
        ),
        JointStockPartner(
          countryName: 'Yunanistan & Gürcistan (Komşu Sınır Ağı)',
          network: PartnerNetwork.neighboringCountries,
          availableBloodUnits: 290,
          availablePlasmaUnits: 340,
          priorityBloodGroups: ['0 Rh-', 'A Rh+'],
          corridorStatus: 'Kara & Helikopter Acil Geçiş Hazır',
        ),
        JointStockPartner(
          countryName: 'Kazakistan & Özbekistan (TDT Ortak Havuz)',
          network: PartnerNetwork.organizationOfTurkicStates,
          availableBloodUnits: 510,
          availablePlasmaUnits: 890,
          priorityBloodGroups: ['0 Rh-', 'B Rh+', 'AB Rh+'],
          corridorStatus: 'TDT Afet Sağlık Köprüsü Aktif',
        ),
      ],
      transfers: [
        CrossBorderTransfer(
          id: 'CB-2026-101',
          anonymousUnitCode: 'ISBT-TDT-SERO-8841',
          partnerCountry: 'Azerbaycan',
          network: PartnerNetwork.organizationOfTurkicStates,
          direction: BridgeExchangeDirection.incomingRequest,
          productType: 'Eritrosit',
          bloodGroup: '0 Rh-',
          units: 40,
          customsStatus: CustomsClearanceStatus.approvedCorridor,
          coldChainTempC: 2.4,
          transportMode: 'Hava Sağlık Koridoru (Kargo Uçağı)',
          etaText: '2 saat 15 dk',
          createdAt: now.subtract(const Duration(hours: 2)),
        ),
        CrossBorderTransfer(
          id: 'CB-2026-102',
          anonymousUnitCode: 'ISBT-EU-PLZ-3319',
          partnerCountry: 'Almanya',
          network: PartnerNetwork.europeanUnion,
          direction: BridgeExchangeDirection.outgoingOffer,
          productType: 'Plazma',
          bloodGroup: 'AB Rh-',
          units: 60,
          customsStatus: CustomsClearanceStatus.preparing,
          coldChainTempC: -25.0,
          transportMode: 'Soğuk Zincir Diplomatik Hava Nakli',
          etaText: '4 saat 40 dk',
          createdAt: now.subtract(const Duration(hours: 1)),
        ),
      ],
    );
  }

  void setNetworkFilter(PartnerNetwork? network) {
    state = state.copyWith(
      selectedNetwork: network,
      clearNetworkFilter: network == null,
      clearError: true,
    );
  }

  /// Yeni sınır ötesi kan/plazma talebi veya teklifi oluşturur (yalnızca `ministry`).
  CrossBorderTransfer? createBridgeTransfer({
    required String actorRole,
    required String actorName,
    required PartnerNetwork network,
    required String partnerCountry,
    required BridgeExchangeDirection direction,
    required String productType,
    required String bloodGroup,
    required int units,
    String transportMode = 'Hava Sağlık Koridoru',
  }) {
    if (actorRole != 'ministry') {
      state = state.copyWith(
        lastError:
            'Sınır Ötesi Kan Köprüsü işlemleri yalnızca Bakanlık Komuta Merkezi rolüne açıktır.',
      );
      return null;
    }
    if (partnerCountry.trim().length < 2 || units <= 0 || units > 2000) {
      state = state.copyWith(
        lastError: 'Geçerli partner ülke ve ünite sayısı (1–2000) giriniz.',
      );
      return null;
    }

    final now = DateTime.now();
    final seq = 103 + state.transfers.length;
    final id = 'CB-2026-$seq';
    // KVKK: Hasta/donör PII yok; yalnızca anonim seroloji/ünite kodu
    final netTag = switch (network) {
      PartnerNetwork.neighboringCountries => 'NBR',
      PartnerNetwork.europeanUnion => 'EU',
      PartnerNetwork.organizationOfTurkicStates => 'TDT',
    };
    final anonCode = 'ISBT-$netTag-SERO-${4000 + seq}';
    final tempC = productType == 'Plazma' ? -25.0 : 2.4;
    final eta = transportMode.contains('Hava') ? '3 saat 10 dk' : '5 saat 30 dk';

    final transfer = CrossBorderTransfer(
      id: id,
      anonymousUnitCode: anonCode,
      partnerCountry: partnerCountry.trim(),
      network: network,
      direction: direction,
      productType: productType,
      bloodGroup: bloodGroup,
      units: units,
      customsStatus: CustomsClearanceStatus.preparing,
      coldChainTempC: tempC,
      transportMode: transportMode,
      etaText: eta,
      createdAt: now,
    );

    state = state.copyWith(
      transfers: [transfer, ...state.transfers],
      lastStatusMessage:
          '${transfer.partnerCountry} (${transfer.network.label}) ile ${transfer.units} ünite ${transfer.bloodGroup} ${transfer.productType} ${transfer.direction.label} oluşturuldu ($anonCode).',
      clearError: true,
    );

    _ref.read(auditLogProvider.notifier).record(
          action: AuditAction.crossBorderBridgeCreated,
          actorName: actorName,
          actorRole: actorRole,
          targetId: id,
          detail:
              '${transfer.partnerCountry} • ${transfer.direction.label} • ${transfer.units} ünite ${transfer.bloodGroup} ${transfer.productType} ($anonCode)',
        );

    return transfer;
  }

  /// Gümrük hızlı geçiş evrak durumunu bir sonraki aşamaya ilerletir.
  bool advanceCustomsStatus({
    required String actorRole,
    required String actorName,
    required String transferId,
  }) {
    if (actorRole != 'ministry') {
      state = state.copyWith(
        lastError: 'Gümrük hızlı geçiş onayı yalnızca Bakanlık rolüne açıktır.',
      );
      return false;
    }

    final idx = state.transfers.indexWhere((t) => t.id == transferId);
    if (idx == -1) return false;
    final current = state.transfers[idx];
    final nextStatus = current.customsStatus.next;
    final nextEta = nextStatus == CustomsClearanceStatus.borderCleared
        ? 'Teslim Edildi / Sınır Geçildi'
        : current.etaText;

    final updated = current.copyWith(
      customsStatus: nextStatus,
      etaText: nextEta,
    );

    final nextList = [...state.transfers];
    nextList[idx] = updated;

    state = state.copyWith(
      transfers: nextList,
      lastStatusMessage:
          '${updated.id} gümrük hızlı geçiş durumu: "${nextStatus.label}".',
      clearError: true,
    );

    _ref.read(auditLogProvider.notifier).record(
          action: AuditAction.crossBorderCustomsAdvanced,
          actorName: actorName,
          actorRole: actorRole,
          targetId: updated.id,
          detail:
              '${updated.anonymousUnitCode} • Yeni Gümrük Durumu: ${nextStatus.label}',
        );

    return true;
  }
}

final crossBorderBridgeProvider = StateNotifierProvider<
    CrossBorderBridgeNotifier, CrossBorderBridgeState>((ref) {
  return CrossBorderBridgeNotifier(ref);
});
