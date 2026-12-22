import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/audit_log.dart';
import '../models/irdp_rare_network_models.dart';

/// WHO / Uluslararası Nadir Donör Paneli (IRDP) kriyoprezervasyon stok ve
/// sınır ötesi acil talep servisi.
class IrdpRareNetworkService {
  const IrdpRareNetworkService._();

  static List<CryoBankStock> seedCryoStocks() => const [
        CryoBankStock(
          id: 'cryo-ch-01',
          centerName: 'Swiss Transfusion SRC (Bern)',
          country: 'İsviçre',
          phenotype: UltraRarePhenotype.bombayOh,
          frozenUnits: 6,
          storageTempCelsius: -80,
          thawAndTransitHours: 14,
        ),
        CryoBankStock(
          id: 'cryo-uk-02',
          centerName: 'NHSBT International Rare Donor Panel (Bristol)',
          country: 'Birleşik Krallık',
          phenotype: UltraRarePhenotype.bombayOh,
          frozenUnits: 9,
          storageTempCelsius: -196,
          thawAndTransitHours: 16,
        ),
        CryoBankStock(
          id: 'cryo-jp-03',
          centerName: 'Japanese Red Cross Central Cryo Bank (Tokyo)',
          country: 'Japonya',
          phenotype: UltraRarePhenotype.rhNull,
          frozenUnits: 3,
          storageTempCelsius: -196,
          thawAndTransitHours: 22,
        ),
        CryoBankStock(
          id: 'cryo-nl-04',
          centerName: 'Sanquin Bank of Frozen Blood (Amsterdam)',
          country: 'Hollanda',
          phenotype: UltraRarePhenotype.rhNull,
          frozenUnits: 4,
          storageTempCelsius: -80,
          thawAndTransitHours: 13,
        ),
        CryoBankStock(
          id: 'cryo-de-05',
          centerName: 'DRK Blutspendedienst Baden-Württemberg (Ulm)',
          country: 'Almanya',
          phenotype: UltraRarePhenotype.kiddNull,
          frozenUnits: 11,
          storageTempCelsius: -80,
          thawAndTransitHours: 11,
        ),
        CryoBankStock(
          id: 'cryo-uk-06',
          centerName: 'NHSBT IBGRL Reference Cryo Lab (Filton)',
          country: 'Birleşik Krallık',
          phenotype: UltraRarePhenotype.duffyNull,
          frozenUnits: 8,
          storageTempCelsius: -80,
          thawAndTransitHours: 15,
        ),
        CryoBankStock(
          id: 'cryo-ch-07',
          centerName: 'Interregional Blood Transfusion SRC (Lausanne)',
          country: 'İsviçre',
          phenotype: UltraRarePhenotype.cellanoNeg,
          frozenUnits: 7,
          storageTempCelsius: -80,
          thawAndTransitHours: 12,
        ),
        CryoBankStock(
          id: 'cryo-nl-08',
          centerName: 'Sanquin Reference Cryo Vault (Amsterdam)',
          country: 'Hollanda',
          phenotype: UltraRarePhenotype.velNeg,
          frozenUnits: 5,
          storageTempCelsius: -196,
          thawAndTransitHours: 14,
        ),
      ];

  static String generateIrdpCode(int sequence) {
    final suffix = (1000 + sequence).toString();
    return 'IRDP-TR-2026-$suffix';
  }
}

class IrdpRareNetworkNotifier extends StateNotifier<IrdpNetworkState> {
  IrdpRareNetworkNotifier(this._ref)
      : super(
          IrdpNetworkState(
            selectedPhenotype: UltraRarePhenotype.bombayOh,
            cryoStocks: IrdpRareNetworkService.seedCryoStocks(),
            requests: const [],
          ),
        );

  final Ref _ref;

  void selectPhenotype(UltraRarePhenotype phenotype) {
    state = IrdpNetworkState(
      selectedPhenotype: phenotype,
      cryoStocks: state.cryoStocks,
      requests: state.requests,
    );
  }

  IrdpCrossBorderRequest createCrossBorderRequest({
    required CryoBankStock sourceBank,
    required int units,
    required String requestingHospital,
    required String actorRole,
  }) {
    final code = IrdpRareNetworkService.generateIrdpCode(
      state.requests.length + 1,
    );
    final req = IrdpCrossBorderRequest(
      irdpCode: code,
      phenotype: sourceBank.phenotype,
      unitsRequested: units,
      requestingHospital: requestingHospital,
      sourceBankName: '${sourceBank.centerName} (${sourceBank.country})',
      status: IrdpRequestStatus.submitted,
      createdAt: DateTime.now(),
    );

    final updatedStocks = state.cryoStocks.map((s) {
      if (s.id == sourceBank.id) {
        final next = s.frozenUnits - units;
        return CryoBankStock(
          id: s.id,
          centerName: s.centerName,
          country: s.country,
          phenotype: s.phenotype,
          frozenUnits: next < 0 ? 0 : next,
          storageTempCelsius: s.storageTempCelsius,
          thawAndTransitHours: s.thawAndTransitHours,
        );
      }
      return s;
    }).toList();

    state = IrdpNetworkState(
      selectedPhenotype: state.selectedPhenotype,
      cryoStocks: updatedStocks,
      requests: [req, ...state.requests],
    );

    _ref.read(auditLogProvider.notifier).record(
          action: AuditAction.irdpCrossBorderRequested,
          actorName: actorRole == 'ministry'
              ? 'Ulusal Komuta Yetkilisi'
              : 'Hematoloji Uzmanı',
          actorRole: actorRole,
          targetId: code,
          detail:
              '$code • ${sourceBank.phenotype.label} ($units ünite) • ${sourceBank.centerName}',
        );

    return req;
  }

  void advanceRequestStatus(String irdpCode) {
    final updated = state.requests.map((r) {
      if (r.irdpCode != irdpCode) return r;
      final nextStatus = r.status == IrdpRequestStatus.submitted
          ? IrdpRequestStatus.thawingAndCustoms
          : IrdpRequestStatus.dispatched;
      return r.copyWith(status: nextStatus);
    }).toList();

    state = IrdpNetworkState(
      selectedPhenotype: state.selectedPhenotype,
      cryoStocks: state.cryoStocks,
      requests: updated,
    );
  }
}

final irdpRareNetworkProvider =
    StateNotifierProvider<IrdpRareNetworkNotifier, IrdpNetworkState>((ref) {
  return IrdpRareNetworkNotifier(ref);
});
