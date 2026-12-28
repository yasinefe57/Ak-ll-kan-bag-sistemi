import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/privacy_masker.dart';
import '../models/lookback_recall_models.dart';

class LookbackRecallNotifier extends StateNotifier<List<LookbackDonorCase>> {
  LookbackRecallNotifier([this._ref]) : super(_buildInitialCases());

  final Ref? _ref;

  static List<LookbackDonorCase> _buildInitialCases() {
    final now = DateTime.now();
    return [
      LookbackDonorCase(
        caseId: 'LBK-2026-014',
        donorMaskedCode: 'DNR-****-8421',
        donorMaskedName: 'K*** T***',
        bloodGroup: '0-',
        riskType: LookbackRiskType.hbv,
        detectedAt: now.subtract(const Duration(minutes: 28)),
        components: [
          LookbackComponentRecord(
            isbtCode: 'TR-IST-2026-991041',
            componentType: BloodComponentType.erythrocyte,
            donationDate: now.subtract(const Duration(days: 19)),
            locationName: 'İstanbul Şehir Hst. Kan Bankası',
            status: ComponentTraceStatus.inStock,
          ),
          LookbackComponentRecord(
            isbtCode: 'TR-IST-2026-991042',
            componentType: BloodComponentType.platelet,
            donationDate: now.subtract(const Duration(days: 19)),
            locationName: 'Ankara Bilkent Şehir Hst.',
            status: ComponentTraceStatus.transfused,
            recipientMaskedProtocol: 'PRT-***-4418',
            recipientDepartment: 'Hematoloji Servisi',
            attendingPhysicianMasked: 'Dr. S*** B***',
          ),
          LookbackComponentRecord(
            isbtCode: 'TR-IST-2026-991043',
            componentType: BloodComponentType.plasma,
            donationDate: now.subtract(const Duration(days: 19)),
            locationName: 'Bursa Çekirge Devlet Hst.',
            status: ComponentTraceStatus.transferred,
          ),
          LookbackComponentRecord(
            isbtCode: 'TR-IST-2026-991044',
            componentType: BloodComponentType.erythrocyte,
            donationDate: now.subtract(const Duration(days: 112)),
            locationName: 'İstanbul Marmara BKM',
            status: ComponentTraceStatus.disposed,
          ),
        ],
      ),
      LookbackDonorCase(
        caseId: 'LBK-2026-011',
        donorMaskedCode: 'DNR-****-5190',
        donorMaskedName: 'E*** A***',
        bloodGroup: 'A+',
        riskType: LookbackRiskType.hcv,
        detectedAt: now.subtract(const Duration(hours: 3)),
        components: [
          LookbackComponentRecord(
            isbtCode: 'TR-ANK-2026-774120',
            componentType: BloodComponentType.plasma,
            donationDate: now.subtract(const Duration(days: 42)),
            locationName: 'İzmir Ege Üni. Transfüzyon Merkezi',
            status: ComponentTraceStatus.inStock,
          ),
          LookbackComponentRecord(
            isbtCode: 'TR-ANK-2026-774121',
            componentType: BloodComponentType.erythrocyte,
            donationDate: now.subtract(const Duration(days: 42)),
            locationName: 'Ankara Şehir Hst. KVC',
            status: ComponentTraceStatus.transfused,
            recipientMaskedProtocol: 'PRT-***-7820',
            recipientDepartment: 'Kalp ve Damar Cerrahisi',
            attendingPhysicianMasked: 'Dr. M*** Ö***',
          ),
          LookbackComponentRecord(
            isbtCode: 'TR-ANK-2026-774122',
            componentType: BloodComponentType.cryoprecipitate,
            donationDate: now.subtract(const Duration(days: 42)),
            locationName: 'Ankara Merkez BKM',
            status: ComponentTraceStatus.inStock,
          ),
        ],
      ),
      LookbackDonorCase(
        caseId: 'LBK-2026-009',
        donorMaskedCode: 'DNR-****-3307',
        donorMaskedName: 'N*** D***',
        bloodGroup: 'B+',
        riskType: LookbackRiskType.bacterialContamination,
        detectedAt: now.subtract(const Duration(hours: 6)),
        components: [
          LookbackComponentRecord(
            isbtCode: 'TR-IZM-2026-550318',
            componentType: BloodComponentType.platelet,
            donationDate: now.subtract(const Duration(days: 4)),
            locationName: 'İzmir Tepecik EAH',
            status: ComponentTraceStatus.transferred,
          ),
          LookbackComponentRecord(
            isbtCode: 'TR-IZM-2026-550319',
            componentType: BloodComponentType.plasma,
            donationDate: now.subtract(const Duration(days: 4)),
            locationName: 'İzmir Bölge Kan Merkezi',
            status: ComponentTraceStatus.inStock,
          ),
        ],
      ),
    ];
  }

  /// Donör kodu, ISBT 128 kodu veya risk türüne göre vakaları filtreler.
  static List<LookbackDonorCase> filterCases(
    List<LookbackDonorCase> cases,
    String query,
  ) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return cases;
    return cases.where((c) {
      if (c.caseId.toLowerCase().contains(q)) return true;
      if (c.donorMaskedCode.toLowerCase().contains(q)) return true;
      if (c.bloodGroup.toLowerCase().contains(q)) return true;
      if (c.riskType.label.toLowerCase().contains(q)) return true;
      return c.components.any(
        (comp) =>
            comp.isbtCode.toLowerCase().contains(q) ||
            comp.locationName.toLowerCase().contains(q),
      );
    }).toList(growable: false);
  }

  /// Tek tıkla Acil Geri Çağırma (Recall) başlatır:
  /// - Stokta ve Transferdeki tüm bileşenleri Karantinaya kilitler.
  /// - Transfüze edilmiş tüm alıcı kayıtlarına acil Lookback bildirimi işaretler.
  LookbackRecallResult initiateRecall(
    String caseId, {
    required String actorName,
  }) {
    var quarantined = 0;
    var alertsSent = 0;
    final now = DateTime.now();

    state = [
      for (final c in state)
        if (c.caseId == caseId)
          c.copyWith(
            recallInitiated: true,
            recallTimestamp: now,
            initiatedByMasked: PrivacyMasker.maskName(actorName),
            components: [
              for (final comp in c.components)
                if (comp.status == ComponentTraceStatus.inStock ||
                    comp.status == ComponentTraceStatus.transferred)
                  () {
                    quarantined++;
                    return comp.copyWith(
                      status: ComponentTraceStatus.quarantined,
                    );
                  }()
                else if (comp.status == ComponentTraceStatus.transfused)
                  () {
                    alertsSent++;
                    return comp.copyWith(lookbackAlertSent: true);
                  }()
                else
                  comp,
            ],
          )
        else
          c,
    ];

    return LookbackRecallResult(
      caseId: caseId,
      quarantinedCount: quarantined,
      recipientAlertsSent: alertsSent,
    );
  }

  /// Tekil bir bileşeni manuel olarak karantinaya alır.
  bool quarantineComponent(String caseId, String isbtCode) {
    var updated = false;
    state = [
      for (final c in state)
        if (c.caseId == caseId)
          c.copyWith(
            components: [
              for (final comp in c.components)
                if (comp.isbtCode == isbtCode &&
                    (comp.status == ComponentTraceStatus.inStock ||
                        comp.status == ComponentTraceStatus.transferred))
                  () {
                    updated = true;
                    return comp.copyWith(
                      status: ComponentTraceStatus.quarantined,
                    );
                  }()
                else
                  comp,
            ],
          )
        else
          c,
    ];
    return updated;
  }
  /// Donörü geçici veya kalıcı olarak bağıştan men eder (Deferral).
  /// `quarantineAllUnits` seçiliyse stokta/transferde bekleyen tüm üniteleri de
  /// tek tıkla karantinaya alır ve Donör Portalı senkronizasyonunu tetikler.
  DonorDeferralActionResult? deferDonor({
    required String caseId,
    required DonorDeferralType type,
    required String reason,
    required String actorName,
    int temporaryMonths = 6,
    bool quarantineAllUnits = true,
  }) {
    final targetCase = state.where((c) => c.caseId == caseId).firstOrNull;
    if (targetCase == null) return null;

    final now = DateTime.now();
    final until = type == DonorDeferralType.temporary
        ? DateTime(now.year, now.month + temporaryMonths, now.day)
        : null;

    final record = DonorDeferralRecord(
      caseId: caseId,
      donorMaskedCode: targetCase.donorMaskedCode,
      donorMaskedName: targetCase.donorMaskedName,
      type: type,
      reason: reason.trim().isEmpty ? targetCase.riskType.label : reason.trim(),
      deferredAt: now,
      deferredByMasked: PrivacyMasker.maskName(actorName),
      deferredUntil: until,
    );

    var quarantinedUnits = 0;
    state = [
      for (final c in state)
        if (c.caseId == caseId)
          c.copyWith(
            donorDeferral: record,
            components: quarantineAllUnits
                ? [
                    for (final comp in c.components)
                      if (comp.status == ComponentTraceStatus.inStock ||
                          comp.status == ComponentTraceStatus.transferred)
                        () {
                          quarantinedUnits++;
                          return comp.copyWith(
                            status: ComponentTraceStatus.quarantined,
                          );
                        }()
                      else
                        comp,
                  ]
                : c.components,
          )
        else
          c,
    ];

    // Portallar arası senkronizasyon: aktif donör portalı profiline yansıt
    _ref?.read(activeDonorDeferralProvider.notifier).state = record;

    return DonorDeferralActionResult(
      record: record,
      quarantinedUnitsCount: quarantinedUnits,
    );
  }
}

/// Portallar arası senkronize aktif donör karantina / bağış engeli durumu.
/// Lookback ekranından donör askıya alındığında Donör Portalı, Acil Talepler ve
/// Randevu akışı anlık olarak kilitlenir.
final activeDonorDeferralProvider =
    StateProvider<DonorDeferralRecord?>((ref) => null);

final lookbackRecallProvider =
    StateNotifierProvider<LookbackRecallNotifier, List<LookbackDonorCase>>(
  (ref) => LookbackRecallNotifier(ref),
);
