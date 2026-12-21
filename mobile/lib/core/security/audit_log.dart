import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'privacy_masker.dart';

/// Güvenlik ve anti-spam süreçlerinde kaydedilen denetim aksiyonları.
enum AuditAction {
  requestSubmittedPending('TALEP_ACILDI_PENDING', 'Talep Onaya Gönderildi'),
  smsOtpVerified('SMS_OTP_DOGRULANDI', '6 Haneli SMS OTP Doğrulandı'),
  requestBlockedAntiSpam('ANTI_SPAM_ENGELI', 'Anti-Spam / Limit Engeli'),
  requestApprovedInstitutional('HASTANE_ONAYI', 'Hastane Onayladı ve Yayınladı'),
  requestRejectedHospital('HASTANE_RETTI', 'Hastane Talebi Reddetti'),
  requestRenewedTtl('TTL_YENILENDI', '24 Saat TTL Yenilendi'),
  requestAutoArchivedTtl('TTL_OTO_ARSIV', '24 Saat TTL Doldu — Otomatik Arşiv'),
  requestReportedSuspicious('SUPHELI_BILDIRIM', 'Şüpheli Talep Bildirildi'),
  requestAutoHiddenSpam('OTO_GIZLENDI_3_RAPOR', '3 Rapor — Otomatik Gizlendi'),
  coldChainBreachAlert(
    'SOGUK_ZINCIR_IHLALI',
    'Soğuk Zincir Sıcaklık İhlali (2–6°C Dışı)',
  ),
  postDonationSideEffectReported(
    'YAN_ETKI_BILDIRIMI',
    'Bağış Sonrası 24s Yan Etki Bildirimi',
  ),
  mobileBusRequested(
    'KAN_OTOBUSU_TALEBI',
    'Kurumsal Mobil Kan Otobüsü Talebi',
  ),
  mobileBusApproved(
    'KAN_OTOBUSU_ONAYLANDI',
    'Mobil Kan Otobüsü Talebi Onaylandı',
  ),
  mobileBusPlanned(
    'KAN_OTOBUSU_PLANLANDI',
    'Mobil Kan Otobüsü Rotaya Planlandı',
  ),
  mobileBusRejected(
    'KAN_OTOBUSU_REDDEDILDI',
    'Mobil Kan Otobüsü Talebi Reddedildi',
  );

  const AuditAction(this.code, this.label);

  final String code;
  final String label;
}

/// Değiştirilemez (immutable) denetim günlüğü kaydı.
class AuditLogEntry {
  const AuditLogEntry({
    required this.id,
    required this.timestamp,
    required this.action,
    required this.actorLabel,
    required this.actorRole,
    required this.targetId,
    required this.detail,
  });

  final String id;
  final DateTime timestamp;
  final AuditAction action;
  final String actorLabel;
  final String actorRole;
  final String targetId;
  final String detail;
}

/// Tüm doğrulama, hastane onay/ret, TTL ve şüpheli bildirim aksiyonlarını
/// KVKK maskeli olarak kaydeden Audit Log yöneticisi.
class AuditLogNotifier extends StateNotifier<List<AuditLogEntry>> {
  AuditLogNotifier() : super(const []);

  void record({
    required AuditAction action,
    required String actorName,
    required String actorRole,
    required String targetId,
    required String detail,
    DateTime? timestamp,
  }) {
    final now = timestamp ?? DateTime.now();
    final maskedActor = actorRole == 'system'
        ? 'Sistem (Otomatik)'
        : PrivacyMasker.maskName(actorName);
    final entry = AuditLogEntry(
      id: 'aud-${now.microsecondsSinceEpoch}-${state.length + 1}',
      timestamp: now,
      action: action,
      actorLabel: maskedActor,
      actorRole: actorRole,
      targetId: targetId,
      detail: detail,
    );
    state = [entry, ...state];
  }

  void clear() {
    state = const [];
  }
}

final auditLogProvider =
    StateNotifierProvider<AuditLogNotifier, List<AuditLogEntry>>((ref) {
  return AuditLogNotifier();
});
