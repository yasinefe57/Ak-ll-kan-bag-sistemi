import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/siem_zerotrust_models.dart';

class SiemZeroTrustState {
  const SiemZeroTrustState({
    required this.events,
    required this.policies,
    this.stepUpVerifiedAt,
    this.blockedAttempts24h = 142,
  });

  final List<SiemSecurityEvent> events;
  final List<ZeroTrustPolicyRule> policies;
  final DateTime? stepUpVerifiedAt;
  final int blockedAttempts24h;

  int get activeThreatCount =>
      events.where((e) => e.status == SiemEventStatus.active).length;

  int get quarantinedCount =>
      events.where((e) => e.status == SiemEventStatus.quarantined).length;

  int get zeroTrustCompliancePercent {
    if (policies.isEmpty) return 100;
    final compliant = policies.where((p) => p.isCompliant).length;
    return ((compliant / policies.length) * 100).round();
  }

  /// Step-Up doğrulaması son 15 dakika içinde yapılmışsa geçerli sayılır.
  bool get isStepUpValid {
    final verifiedAt = stepUpVerifiedAt;
    if (verifiedAt == null) return false;
    return DateTime.now().difference(verifiedAt).inMinutes < 15;
  }

  SiemZeroTrustState copyWith({
    List<SiemSecurityEvent>? events,
    List<ZeroTrustPolicyRule>? policies,
    DateTime? stepUpVerifiedAt,
    int? blockedAttempts24h,
  }) {
    return SiemZeroTrustState(
      events: events ?? this.events,
      policies: policies ?? this.policies,
      stepUpVerifiedAt: stepUpVerifiedAt ?? this.stepUpVerifiedAt,
      blockedAttempts24h: blockedAttempts24h ?? this.blockedAttempts24h,
    );
  }
}

class SiemZeroTrustNotifier extends StateNotifier<SiemZeroTrustState> {
  SiemZeroTrustNotifier() : super(_buildInitial());

  static SiemZeroTrustState _buildInitial() {
    final now = DateTime.now();
    return SiemZeroTrustState(
      events: [
        SiemSecurityEvent(
          id: 'SIEM-9041',
          category: SiemEventCategory.rbacViolation,
          severity: SiemSeverity.critical,
          status: SiemEventStatus.active,
          sourceIpMasked: '185.**.***.42',
          actorMasked: 'Oturum #USR-***91 (donor)',
          targetModule: '/api/v2/ministry/siem-events',
          summary:
              'Bağışçı rolüyle Bakanlık SIEM uç noktasına yetkisiz erişim denemesi engellendi.',
          detectedAt: now.subtract(const Duration(minutes: 6)),
        ),
        SiemSecurityEvent(
          id: 'SIEM-9038',
          category: SiemEventCategory.bruteForce,
          severity: SiemSeverity.high,
          status: SiemEventStatus.active,
          sourceIpMasked: '91.**.***.108',
          actorMasked: 'Bilinmeyen İstemci',
          targetModule: '/api/v2/auth/edevlet-otp',
          summary:
              'Son 3 dakikada 18 ardışık hatalı SMS OTP denemesi (Rate-Limit tetiklendi).',
          detectedAt: now.subtract(const Duration(minutes: 19)),
        ),
        SiemSecurityEvent(
          id: 'SIEM-9033',
          category: SiemEventCategory.bulkQueryAnomaly,
          severity: SiemSeverity.high,
          status: SiemEventStatus.active,
          sourceIpMasked: '10.**.***.17',
          actorMasked: 'H*** K*** (hospital)',
          targetModule: '/api/v2/hospital/lookback-trace',
          summary:
              'Mesai dışı saatlerde normal ortalamanın 4.2x üzerinde ISBT 128 sorgu hızı.',
          detectedAt: now.subtract(const Duration(minutes: 44)),
        ),
        SiemSecurityEvent(
          id: 'SIEM-9027',
          category: SiemEventCategory.eSignAnomaly,
          severity: SiemSeverity.medium,
          status: SiemEventStatus.quarantined,
          sourceIpMasked: '172.**.***.89',
          actorMasked: 'E*** Y*** (hospital)',
          targetModule: '/api/v2/hemovigilance/esign',
          summary:
              '5070 e-İmza sertifika zaman damgası uyuşmazlığı — oturum karantinaya alındı.',
          detectedAt: now.subtract(const Duration(hours: 2)),
        ),
        SiemSecurityEvent(
          id: 'SIEM-9019',
          category: SiemEventCategory.apiRateAnomaly,
          severity: SiemSeverity.low,
          status: SiemEventStatus.dismissed,
          sourceIpMasked: '192.**.***.12',
          actorMasked: 'Sistem Sağlık Botu',
          targetModule: '/metrics',
          summary: 'Prometheus tarama penceresi kısa süreli eşik aşımı.',
          detectedAt: now.subtract(const Duration(hours: 5)),
        ),
      ],
      policies: const [
        ZeroTrustPolicyRule(
          roleCode: 'donor',
          roleLabel: 'Bağışçı (Donor)',
          allowedScopes: ['Profil', 'Randevu', 'Kanım Nerede?', 'Acil Kart'],
          restrictedScopes: ['Hastane Portalı', 'Lookback/Recall', 'SIEM'],
          requiresStepUpForCritical: true,
          sessionTtlMinutes: 60,
          isCompliant: true,
        ),
        ZeroTrustPolicyRule(
          roleCode: 'patient',
          roleLabel: 'Hasta / Yakını',
          allowedScopes: ['Talep Oluşturma (OTP)', 'Acil Durum Takibi'],
          restrictedScopes: ['Donör PII', 'Lookback/Recall', 'SIEM'],
          requiresStepUpForCritical: true,
          sessionTtlMinutes: 30,
          isCompliant: true,
        ),
        ZeroTrustPolicyRule(
          roleCode: 'hospital',
          roleLabel: 'Hastane / Hekim',
          allowedScopes: ['Protokol İstemi', 'FEFO/ISBT', 'Lookback & Recall'],
          restrictedScopes: ['SIEM Bloklama', 'Ulusal Afet Modu'],
          requiresStepUpForCritical: true,
          sessionTtlMinutes: 20,
          isCompliant: true,
        ),
        ZeroTrustPolicyRule(
          roleCode: 'ministry',
          roleLabel: 'Bakanlık / Komuta',
          allowedScopes: ['Ulusal Komuta', 'Lookback Koordinasyon', 'SIEM & Zero-Trust'],
          restrictedScopes: ['Ham PII Dışa Aktarım (KVKK Maskeli)'],
          requiresStepUpForCritical: true,
          sessionTtlMinutes: 15,
          isCompliant: true,
        ),
      ],
    );
  }

  /// Şüpheli oturumu / IP'yi karantinaya alır.
  bool quarantineEvent(String eventId) {
    var changed = false;
    state = state.copyWith(
      events: [
        for (final e in state.events)
          if (e.id == eventId && e.status != SiemEventStatus.quarantined)
            () {
              changed = true;
              return e.copyWith(status: SiemEventStatus.quarantined);
            }()
          else
            e,
      ],
      blockedAttempts24h:
          changed ? state.blockedAttempts24h + 1 : state.blockedAttempts24h,
    );
    return changed;
  }

  /// Olayı yanlış pozitif olarak kapatır.
  bool dismissEvent(String eventId) {
    var changed = false;
    state = state.copyWith(
      events: [
        for (final e in state.events)
          if (e.id == eventId && e.status == SiemEventStatus.active)
            () {
              changed = true;
              return e.copyWith(status: SiemEventStatus.dismissed);
            }()
          else
            e,
      ],
    );
    return changed;
  }

  /// Zero-Trust Step-Up (6 haneli OTP / e-İmza) doğrulaması.
  bool verifyStepUpCode(String code) {
    final trimmed = code.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(trimmed)) {
      return false;
    }
    state = state.copyWith(stepUpVerifiedAt: DateTime.now());
    return true;
  }

  /// Olayları ciddiyet seviyesine göre filtreler.
  static List<SiemSecurityEvent> filterBySeverity(
    List<SiemSecurityEvent> events,
    SiemSeverity? severity,
  ) {
    if (severity == null) return events;
    return events.where((e) => e.severity == severity).toList(growable: false);
  }
}

final siemZeroTrustProvider =
    StateNotifierProvider<SiemZeroTrustNotifier, SiemZeroTrustState>(
  (ref) => SiemZeroTrustNotifier(),
);
