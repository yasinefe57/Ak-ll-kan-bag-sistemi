import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/audit_log.dart';
import '../../../core/security/privacy_masker.dart';
import '../models/cold_chain_models.dart';

class ColdChainState {
  const ColdChainState({
    required this.units,
    this.alerts = const [],
  });

  final List<ColdChainTransferUnit> units;
  final List<ColdChainAlert> alerts;

  List<ColdChainAlert> get activeAlerts =>
      alerts.where((a) => !a.isResolved).toList();

  int get activeBreachCount =>
      units.where((u) => u.hasActiveAlarm).length;

  ColdChainState copyWith({
    List<ColdChainTransferUnit>? units,
    List<ColdChainAlert>? alerts,
  }) {
    return ColdChainState(
      units: units ?? this.units,
      alerts: alerts ?? this.alerts,
    );
  }
}

class ColdChainNotifier extends StateNotifier<ColdChainState> {
  ColdChainNotifier(this._ref) : super(_initialState());

  final Ref _ref;

  static ColdChainState _initialState() {
    final now = DateTime.now();
    return ColdChainState(
      units: [
        ColdChainTransferUnit(
          id: 'cc-unit-1',
          unitBarcode: 'ISBT-TR-2026-4821',
          bloodGroup: '0-',
          componentName: 'Eritrosit Süspansiyonu',
          originCenter: 'Kızılay Marmara Bölge Kan Merkezi',
          destinationHospital: 'İstanbul Tıp Fakültesi Hastanesi',
          vehicleCode: '34 KZL-SZ 04',
          samples: [
            ColdChainSample(
              timestamp: now.subtract(const Duration(minutes: 50)),
              temperatureC: 3.8,
            ),
            ColdChainSample(
              timestamp: now.subtract(const Duration(minutes: 40)),
              temperatureC: 4.0,
            ),
            ColdChainSample(
              timestamp: now.subtract(const Duration(minutes: 30)),
              temperatureC: 4.3,
            ),
            ColdChainSample(
              timestamp: now.subtract(const Duration(minutes: 20)),
              temperatureC: 4.1,
            ),
            ColdChainSample(
              timestamp: now.subtract(const Duration(minutes: 10)),
              temperatureC: 4.4,
            ),
            ColdChainSample(
              timestamp: now,
              temperatureC: 4.2,
            ),
          ],
        ),
        ColdChainTransferUnit(
          id: 'cc-unit-2',
          unitBarcode: 'ISBT-TR-2026-5109',
          bloodGroup: 'A-',
          componentName: 'Eritrosit Süspansiyonu',
          originCenter: 'Kızılay Orta Anadolu Bölge Kan Merkezi',
          destinationHospital: 'Ankara Şehir Hastanesi',
          vehicleCode: '06 KZL-SZ 12',
          samples: [
            ColdChainSample(
              timestamp: now.subtract(const Duration(minutes: 40)),
              temperatureC: 3.5,
            ),
            ColdChainSample(
              timestamp: now.subtract(const Duration(minutes: 30)),
              temperatureC: 3.9,
            ),
            ColdChainSample(
              timestamp: now.subtract(const Duration(minutes: 20)),
              temperatureC: 4.5,
            ),
            ColdChainSample(
              timestamp: now.subtract(const Duration(minutes: 10)),
              temperatureC: 4.8,
            ),
            ColdChainSample(
              timestamp: now,
              temperatureC: 4.6,
            ),
          ],
        ),
      ],
    );
  }

  /// Yeni sıcaklık ölçümü kaydeder. 2.0–6.0°C dışına çıkarsa otomatik alarm üretir
  /// ve olayı Audit Log'a kaydeder.
  ColdChainAlert? recordTemperatureSample({
    required String unitId,
    required double temperatureC,
    DateTime? timestamp,
  }) {
    final now = timestamp ?? DateTime.now();
    ColdChainAlert? createdAlert;

    final updatedUnits = <ColdChainTransferUnit>[];
    for (final unit in state.units) {
      if (unit.id != unitId) {
        updatedUnits.add(unit);
        continue;
      }
      final nextSamples = [
        ...unit.samples.length >= 12 ? unit.samples.sublist(1) : unit.samples,
        ColdChainSample(timestamp: now, temperatureC: temperatureC),
      ];
      final outOfRange =
          temperatureC < unit.minSafeC || temperatureC > unit.maxSafeC;
      final updated = unit.copyWith(
        samples: nextSamples,
        breachAcknowledged: !outOfRange,
      );
      updatedUnits.add(updated);

      if (outOfRange) {
        final direction = temperatureC > unit.maxSafeC ? 'ÜST SINIR' : 'ALT SINIR';
        final msg =
            '${unit.unitBarcode} (${unit.bloodGroup}) transferinde $direction ihlali: '
            '${temperatureC.toStringAsFixed(1)}°C (Hedef: 2.0–6.0°C) • ${unit.destinationHospital}';
        createdAlert = ColdChainAlert(
          id: 'cca-${now.microsecondsSinceEpoch}',
          unitId: unit.id,
          unitBarcode: unit.unitBarcode,
          destinationHospital: unit.destinationHospital,
          temperatureC: temperatureC,
          triggeredAt: now,
          message: msg,
        );

        _ref.read(auditLogProvider.notifier).record(
              action: AuditAction.coldChainBreachAlert,
              actorName: 'Soğuk Zincir Telemetri',
              actorRole: 'system',
              targetId: unit.unitBarcode,
              detail: msg,
              timestamp: now,
            );
      }
    }

    state = state.copyWith(
      units: updatedUnits,
      alerts: createdAlert != null ? [createdAlert, ...state.alerts] : state.alerts,
    );
    return createdAlert;
  }

  /// Demo/test için sınır aşımı simülasyonu tetikler.
  ColdChainAlert? simulateBreach(
    String unitId, {
    bool highTemp = true,
  }) {
    return recordTemperatureSample(
      unitId: unitId,
      temperatureC: highTemp ? 7.4 : 1.2,
    );
  }

  /// İhlale müdahale edildiğinde sıcaklığı güvenli banda (4.0°C) döndürür.
  void stabilizeUnit(String unitId) {
    final now = DateTime.now();
    final updatedUnits = [
      for (final unit in state.units)
        if (unit.id == unitId)
          unit.copyWith(
            samples: [
              ...unit.samples.length >= 12
                  ? unit.samples.sublist(1)
                  : unit.samples,
              ColdChainSample(timestamp: now, temperatureC: 4.0),
            ],
            breachAcknowledged: true,
          )
        else
          unit,
    ];
    final updatedAlerts = [
      for (final alert in state.alerts)
        if (alert.unitId == unitId) alert.copyWith(isResolved: true) else alert,
    ];
    state = state.copyWith(units: updatedUnits, alerts: updatedAlerts);
  }
}

final coldChainProvider =
    StateNotifierProvider<ColdChainNotifier, ColdChainState>((ref) {
  return ColdChainNotifier(ref);
});

/// Bağış sonrası 24 saatlik yan etki / tıbbi güvenlik bildirimi durumu.
class PostDonationSafetyState {
  const PostDonationSafetyState({
    this.reports = const [],
    this.simulatedRecentDonationAt,
  });

  final List<PostDonationReport> reports;

  /// Demo/test sırasında 24 saatlik takip penceresini aktif etmek için opsiyonel zaman damgası.
  final DateTime? simulatedRecentDonationAt;

  int get unreviewedCount =>
      reports.where((r) => !r.reviewedByHospital && !r.isWellnessOnly).length;

  PostDonationSafetyState copyWith({
    List<PostDonationReport>? reports,
    DateTime? simulatedRecentDonationAt,
    bool clearSimulatedDonation = false,
  }) {
    return PostDonationSafetyState(
      reports: reports ?? this.reports,
      simulatedRecentDonationAt: clearSimulatedDonation
          ? null
          : (simulatedRecentDonationAt ?? this.simulatedRecentDonationAt),
    );
  }
}

class PostDonationSafetyNotifier extends StateNotifier<PostDonationSafetyState> {
  PostDonationSafetyNotifier(this._ref) : super(const PostDonationSafetyState());

  final Ref _ref;

  /// Son bağıştan itibaren 24 saatlik pencerenin aktif olup olmadığını kontrol eder.
  static bool isWithin24Hours(DateTime? donatedAt, {DateTime? now}) {
    if (donatedAt == null) return false;
    final current = now ?? DateTime.now();
    final diff = current.difference(donatedAt);
    return !diff.isNegative && diff < const Duration(hours: 24);
  }

  /// 24 saatlik pencerenin bitmesine kalan süreyi döndürür.
  static Duration remainingWindow(DateTime donatedAt, {DateTime? now}) {
    final current = now ?? DateTime.now();
    final end = donatedAt.add(const Duration(hours: 24));
    final diff = end.difference(current);
    return diff.isNegative ? Duration.zero : diff;
  }

  /// Seçilen semptom ve şiddete göre yönlendirici Türkçe tıbbi rehber üretir.
  static String generateGuidance({
    required List<PostDonationSymptom> symptoms,
    required PostDonationSeverity severity,
  }) {
    if (symptoms.length == 1 &&
        symptoms.first == PostDonationSymptom.feelingGood) {
      return 'Kendinizi iyi hissetmenize sevindik! İlk 24 saatte bol sıvı tüketmeye, ağır egzersizden kaçınmaya devam edin.';
    }
    if (severity == PostDonationSeverity.urgent ||
        symptoms.contains(PostDonationSymptom.nauseaFaint)) {
      return 'ACİL TAVSİYE: Hemen uzanın ve ayaklarınızı kalp seviyesinden yukarı kaldırın. Şikayetler 15 dakika içinde geçmezse 112 Acil veya en yakın acil servise başvurun. Tıbbi ekibimiz bilgilendirildi.';
    }
    if (symptoms.contains(PostDonationSymptom.bruising) ||
        symptoms.contains(PostDonationSymptom.needlePain)) {
      return 'İğne bölgesine ilk 24 saatte 10–15 dakika soğuk kompres uygulayın ve bu kolla ağır eşya kaldırmayın. Ağrı veya şişlik artarsa kan merkezi hekimine danışın.';
    }
    return 'Oturun veya uzanın, 2 bardak su/ayran için ve 20 dakika dinlenin. Belirtiler sürerse tıbbi ekibimiz sizinle iletişime geçecektir.';
  }

  /// Demo amaçlı son bağışı 2 saat önceye ayarlar (24s pencereyi gösterir).
  void activateDemo24hWindow({DateTime? donatedAt}) {
    state = state.copyWith(
      simulatedRecentDonationAt:
          donatedAt ?? DateTime.now().subtract(const Duration(hours: 2)),
    );
  }

  /// Bağış sonrası durum/yan etki bildirimi gönderir, tıbbi ekibe iletir ve Audit Log yazar.
  PostDonationReport submitReport({
    required String donationId,
    required String donorName,
    required String bloodGroup,
    required List<PostDonationSymptom> symptoms,
    required PostDonationSeverity severity,
    String note = '',
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    final effectiveSymptoms = symptoms.isEmpty
        ? const [PostDonationSymptom.feelingGood]
        : symptoms;
    final guidance = generateGuidance(
      symptoms: effectiveSymptoms,
      severity: severity,
    );
    final report = PostDonationReport(
      id: 'pdr-${current.microsecondsSinceEpoch}',
      donationId: donationId,
      donorNameMasked: PrivacyMasker.maskName(donorName),
      bloodGroup: bloodGroup,
      symptoms: effectiveSymptoms,
      severity: severity,
      note: note.trim(),
      reportedAt: current,
      medicalGuidance: guidance,
    );

    state = state.copyWith(reports: [report, ...state.reports]);

    _ref.read(auditLogProvider.notifier).record(
          action: AuditAction.postDonationSideEffectReported,
          actorName: donorName,
          actorRole: 'donor',
          targetId: donationId,
          detail:
              'Bağış sonrası 24s bildirim (${severity.label}): ${effectiveSymptoms.map((s) => s.label).join(", ")}',
          timestamp: current,
        );

    return report;
  }

  void markReviewed(String reportId) {
    state = state.copyWith(
      reports: [
        for (final r in state.reports)
          if (r.id == reportId) r.copyWith(reviewedByHospital: true) else r,
      ],
    );
  }
}

final postDonationSafetyProvider =
    StateNotifierProvider<PostDonationSafetyNotifier, PostDonationSafetyState>(
        (ref) {
  return PostDonationSafetyNotifier(ref);
});
