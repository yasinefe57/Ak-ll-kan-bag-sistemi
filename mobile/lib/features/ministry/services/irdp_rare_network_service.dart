import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/audit_log.dart';
import '../../../core/security/input_sanitizer.dart';
import '../models/irdp_rare_network_models.dart';

/// Uluslararası Nadir Kan Ağı (WHO / IRDP) RBAC yetki ihlali istisnası.
class IrdpAuthorizationException implements Exception {
  const IrdpAuthorizationException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Eskalasyon / onay akışı kural ihlali istisnası.
class IrdpWorkflowException implements Exception {
  const IrdpWorkflowException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// WHO / Uluslararası Nadir Donör Paneli (IRDP) kriyoprezervasyon stok,
/// Hastane→Bakanlık eskalasyon ve sınır ötesi acil talep servisi.
class IrdpRareNetworkService {
  const IrdpRareNetworkService._();

  /// Yalnızca Bakanlık / Ulusal Komuta rolü uluslararası IRDP ağına erişebilir.
  static bool isMinistryRole(String role) {
    final normalized = role.trim().toLowerCase();
    return normalized == 'ministry' || normalized == 'admin';
  }

  /// Hastane / Hekim rolleri yalnızca Bakanlığa eskalasyon bildirimi yapabilir.
  static bool isHospitalOrDoctorRole(String role) {
    final normalized = role.trim().toLowerCase();
    return normalized == 'hospital' || normalized == 'doctor';
  }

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

  static List<RareBloodEscalation> seedEscalations() {
    final now = DateTime.now();
    return [
      RareBloodEscalation(
        id: 'ESC-2026-1001',
        caseCode: 'VAKA-IST-8841',
        phenotype: UltraRarePhenotype.bombayOh,
        unitsNeeded: 2,
        urgency: RareBloodUrgency.critical,
        clinicalJustification:
            'Acil açık kalp cerrahisi öncesi antikor taramasında Bombay (Oh) fenotipi saptandı.',
        hospitalName: 'İstanbul Şehir Hastanesi Transfüzyon Merkezi',
        submittedBy: 'Uzm. Dr. Hematoloji',
        status: RareBloodEscalationStatus.underMinistryReview,
        createdAt: now.subtract(const Duration(minutes: 25)),
        updatedAt: now.subtract(const Duration(minutes: 25)),
      ),
    ];
  }

  static String generateIrdpCode(int sequence) {
    final suffix = (1000 + sequence).toString();
    return 'IRDP-TR-2026-$suffix';
  }

  static String generateEscalationId(int sequence) {
    final suffix = (1000 + sequence).toString();
    return 'ESC-2026-$suffix';
  }
}

class IrdpRareNetworkNotifier extends StateNotifier<IrdpNetworkState> {
  IrdpRareNetworkNotifier(this._ref)
      : super(
          IrdpNetworkState(
            selectedPhenotype: UltraRarePhenotype.bombayOh,
            cryoStocks: IrdpRareNetworkService.seedCryoStocks(),
            requests: const [],
            escalations: IrdpRareNetworkService.seedEscalations(),
            selectedEscalationId: 'ESC-2026-1001',
          ),
        );

  final Ref _ref;

  void _requireMinistryRole({
    required String actorRole,
    required String attemptedAction,
    String? actorName,
  }) {
    if (IrdpRareNetworkService.isMinistryRole(actorRole)) return;
    _ref.read(auditLogProvider.notifier).record(
          action: AuditAction.irdpAccessDenied,
          actorName: actorName ?? 'Yetkisiz Kullanıcı',
          actorRole: actorRole,
          targetId: 'IRDP-RBAC-GUARD',
          detail:
              'Yetkisiz erişim engellendi ($actorRole): $attemptedAction — Yalnızca Bakanlık (MINISTRY) yetkilidir.',
        );
    throw const IrdpAuthorizationException(
      'Uluslararası Nadir Kan Ağı (WHO / IRDP) işlemleri yalnızca Sağlık Bakanlığı (MINISTRY) yetkisiyle yapılabilir.',
    );
  }

  /// Uluslararası kriyoprezervasyon stoklarını sorgular (Sadece MINISTRY).
  List<CryoBankStock> queryInternationalCryoStocks({
    required String actorRole,
    UltraRarePhenotype? phenotype,
    String? actorName,
  }) {
    _requireMinistryRole(
      actorRole: actorRole,
      attemptedAction: 'Uluslararası kriyoprezervasyon stok sorgulama',
      actorName: actorName,
    );
    final target = phenotype ?? state.selectedPhenotype;
    return state.cryoStocks.where((s) => s.phenotype == target).toList();
  }

  void selectPhenotype(
    UltraRarePhenotype phenotype, {
    String actorRole = 'ministry',
  }) {
    _requireMinistryRole(
      actorRole: actorRole,
      attemptedAction: 'Uluslararası fenotip filtresi değiştirme',
    );
    state = IrdpNetworkState(
      selectedPhenotype: phenotype,
      cryoStocks: state.cryoStocks,
      requests: state.requests,
      escalations: state.escalations,
      selectedEscalationId: state.selectedEscalationId,
    );
  }

  /// Bakanlık yetkilisi gelen eskalasyon kuyruğundan bir talebi seçer.
  void selectEscalation(
    String? escalationId, {
    required String actorRole,
  }) {
    _requireMinistryRole(
      actorRole: actorRole,
      attemptedAction: 'Gelen nadir kan eskalasyonu seçimi',
    );
    RareBloodEscalation? matched;
    if (escalationId != null) {
      for (final e in state.escalations) {
        if (e.id == escalationId) {
          matched = e;
          break;
        }
      }
    }
    state = IrdpNetworkState(
      selectedPhenotype: matched?.phenotype ?? state.selectedPhenotype,
      cryoStocks: state.cryoStocks,
      requests: state.requests,
      escalations: state.escalations,
      selectedEscalationId: escalationId,
    );
  }

  /// Hastane / Hekim tarafından Bakanlığa resmi nadir kan eskalasyonu oluşturur.
  RareBloodEscalation submitRareBloodEscalation({
    required UltraRarePhenotype phenotype,
    required int unitsNeeded,
    required RareBloodUrgency urgency,
    required String caseCode,
    required String clinicalJustification,
    required String hospitalName,
    required String actorRole,
    String actorName = 'Hematoloji Uzmanı',
  }) {
    if (!IrdpRareNetworkService.isHospitalOrDoctorRole(actorRole)) {
      throw const IrdpAuthorizationException(
        'Nadir kan eskalasyon bildirimi yalnızca yetkili Hastane / Hekim rolü tarafından oluşturulabilir.',
      );
    }

    final safeCaseCode =
        InputSanitizer.sanitizeText(caseCode, maxLength: 32);
    final safeJustification = InputSanitizer.maskSensitiveInText(
      InputSanitizer.sanitizeText(clinicalJustification, maxLength: 240),
    );
    final safeUnits = unitsNeeded.clamp(1, 10);
    final now = DateTime.now();
    final id = IrdpRareNetworkService.generateEscalationId(
      state.escalations.length + 1,
    );

    final escalation = RareBloodEscalation(
      id: id,
      caseCode: safeCaseCode,
      phenotype: phenotype,
      unitsNeeded: safeUnits,
      urgency: urgency,
      clinicalJustification: safeJustification,
      hospitalName: hospitalName,
      submittedBy: actorName,
      status: RareBloodEscalationStatus.underMinistryReview,
      createdAt: now,
      updatedAt: now,
    );

    state = IrdpNetworkState(
      selectedPhenotype: state.selectedPhenotype,
      cryoStocks: state.cryoStocks,
      requests: state.requests,
      escalations: [escalation, ...state.escalations],
      selectedEscalationId: state.selectedEscalationId ?? escalation.id,
    );

    _ref.read(auditLogProvider.notifier).record(
          action: AuditAction.rareBloodEscalationSubmitted,
          actorName: actorName,
          actorRole: actorRole,
          targetId: id,
          detail:
              '$id • Vaka: $safeCaseCode • ${phenotype.label} ($safeUnits ünite, ${urgency.label}) • $hospitalName',
          timestamp: now,
        );

    return escalation;
  }

  /// Bakanlık: "Ulusal Stokta Yok / Uluslararası Ağa Yönlendir" adımını onaylar.
  RareBloodEscalation approveNationalStockExhausted({
    required String escalationId,
    required String actorRole,
    String actorName = 'Ulusal Komuta Yetkilisi',
  }) {
    _requireMinistryRole(
      actorRole: actorRole,
      attemptedAction: 'Ulusal stok yok / uluslararası ağa yönlendirme onayı',
      actorName: actorName,
    );

    RareBloodEscalation? updatedTarget;
    final now = DateTime.now();
    final updatedEscalations = state.escalations.map((e) {
      if (e.id != escalationId) return e;
      final next = e.copyWith(
        status: e.status == RareBloodEscalationStatus.underMinistryReview
            ? RareBloodEscalationStatus.scanningNationalStock
            : e.status,
        nationalStockExhaustedApproved: true,
        updatedAt: now,
      );
      updatedTarget = next;
      return next;
    }).toList();

    if (updatedTarget == null) {
      throw const IrdpWorkflowException(
        'Seçilen nadir kan eskalasyon kaydı bulunamadı.',
      );
    }

    state = IrdpNetworkState(
      selectedPhenotype: updatedTarget!.phenotype,
      cryoStocks: state.cryoStocks,
      requests: state.requests,
      escalations: updatedEscalations,
      selectedEscalationId: updatedTarget!.id,
    );

    _ref.read(auditLogProvider.notifier).record(
          action: AuditAction.rareBloodEscalationForwardedToIrdp,
          actorName: actorName,
          actorRole: actorRole,
          targetId: updatedTarget!.id,
          detail:
              '${updatedTarget!.id} (Vaka: ${updatedTarget!.caseCode}) • Ulusal stok tarandı (stok yok) → WHO/IRDP uluslararası ağına yönlendirildi.',
          timestamp: now,
        );

    return updatedTarget!;
  }

  /// Bakanlık: Sınır ötesi acil talep oluşturur (Sadece MINISTRY).
  /// Bir eskalasyona bağlıysa önce "Ulusal Stokta Yok / Uluslararası Ağa Yönlendir"
  /// onayının verilmiş olması zorunludur ve eskalasyon durumu otomatik güncellenir.
  IrdpCrossBorderRequest createCrossBorderRequest({
    required CryoBankStock sourceBank,
    required int units,
    required String requestingHospital,
    required String actorRole,
    String? escalationId,
    String actorName = 'Ulusal Komuta Yetkilisi',
  }) {
    _requireMinistryRole(
      actorRole: actorRole,
      attemptedAction: 'WHO/IRDP sınır ötesi acil talep oluşturma',
      actorName: actorName,
    );

    RareBloodEscalation? linkedEscalation;
    if (escalationId != null) {
      for (final e in state.escalations) {
        if (e.id == escalationId) {
          linkedEscalation = e;
          break;
        }
      }
      if (linkedEscalation == null) {
        throw const IrdpWorkflowException(
          'Bağlı eskalasyon kaydı bulunamadı.',
        );
      }
      if (!linkedEscalation.nationalStockExhaustedApproved) {
        throw const IrdpWorkflowException(
          'Sınır ötesi talep başlatmadan önce "Ulusal Stokta Yok / Uluslararası Ağa Yönlendir" adımını onaylamalısınız.',
        );
      }
    }

    final now = DateTime.now();
    final code = IrdpRareNetworkService.generateIrdpCode(
      state.requests.length + 1,
    );
    final targetHospital = linkedEscalation?.hospitalName ?? requestingHospital;
    final req = IrdpCrossBorderRequest(
      irdpCode: code,
      phenotype: sourceBank.phenotype,
      unitsRequested: units,
      requestingHospital: targetHospital,
      sourceBankName: '${sourceBank.centerName} (${sourceBank.country})',
      status: IrdpRequestStatus.submitted,
      createdAt: now,
      escalationId: linkedEscalation?.id,
      caseCode: linkedEscalation?.caseCode,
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

    final updatedEscalations = state.escalations.map((e) {
      if (linkedEscalation != null && e.id == linkedEscalation.id) {
        return e.copyWith(
          status: RareBloodEscalationStatus.internationalProcessInitiated,
          linkedIrdpCode: code,
          updatedAt: now,
        );
      }
      return e;
    }).toList();

    state = IrdpNetworkState(
      selectedPhenotype: state.selectedPhenotype,
      cryoStocks: updatedStocks,
      requests: [req, ...state.requests],
      escalations: updatedEscalations,
      selectedEscalationId: state.selectedEscalationId,
    );

    final casePart =
        linkedEscalation != null ? ' • Vaka: ${linkedEscalation.caseCode}' : '';
    _ref.read(auditLogProvider.notifier).record(
          action: AuditAction.irdpCrossBorderRequested,
          actorName: actorName,
          actorRole: actorRole,
          targetId: code,
          detail:
              '$code$casePart • ${sourceBank.phenotype.label} ($units ünite) • ${sourceBank.centerName} → $targetHospital',
          timestamp: now,
        );

    return req;
  }

  /// Bakanlık: Sınır ötesi talep durumunu ilerletir ve bağlı hastane
  /// eskalasyonunu otomatik olarak "Onaylandı / Sevk Aşamasında" yapar.
  void advanceRequestStatus(
    String irdpCode, {
    String actorRole = 'ministry',
    String actorName = 'Ulusal Komuta Yetkilisi',
  }) {
    _requireMinistryRole(
      actorRole: actorRole,
      attemptedAction: 'IRDP sınır ötesi talep durumu ilerletme',
      actorName: actorName,
    );

    IrdpCrossBorderRequest? updatedReq;
    final now = DateTime.now();
    final updatedRequests = state.requests.map((r) {
      if (r.irdpCode != irdpCode) return r;
      final nextStatus = r.status == IrdpRequestStatus.submitted
          ? IrdpRequestStatus.thawingAndCustoms
          : IrdpRequestStatus.dispatched;
      final next = r.copyWith(status: nextStatus);
      updatedReq = next;
      return next;
    }).toList();

    if (updatedReq == null) return;

    final updatedEscalations = state.escalations.map((e) {
      if (e.linkedIrdpCode == irdpCode ||
          (updatedReq!.escalationId != null &&
              e.id == updatedReq!.escalationId)) {
        return e.copyWith(
          status: RareBloodEscalationStatus.approvedAndDispatched,
          updatedAt: now,
        );
      }
      return e;
    }).toList();

    state = IrdpNetworkState(
      selectedPhenotype: state.selectedPhenotype,
      cryoStocks: state.cryoStocks,
      requests: updatedRequests,
      escalations: updatedEscalations,
      selectedEscalationId: state.selectedEscalationId,
    );

    _ref.read(auditLogProvider.notifier).record(
          action: AuditAction.irdpRequestStatusAdvanced,
          actorName: actorName,
          actorRole: actorRole,
          targetId: irdpCode,
          detail:
              '$irdpCode • Yeni durum: ${updatedReq!.status.label} (${updatedReq!.requestingHospital})',
          timestamp: now,
        );
  }
}

final irdpRareNetworkProvider =
    StateNotifierProvider<IrdpRareNetworkNotifier, IrdpNetworkState>((ref) {
  return IrdpRareNetworkNotifier(ref);
});
