import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/audit_log.dart';
import '../../../core/security/privacy_masker.dart';
import '../models/blood_request_model.dart';
import '../models/live_share_models.dart';

/// Hastane onaylı talepler için dinamik paylaşım linki & otomatik kapanma motoru.
class LiveShareNotifier extends StateNotifier<Map<String, LiveShareCardData>> {
  LiveShareNotifier(this._ref) : super(const {});

  final Ref _ref;

  /// Hastane onaylı bir talep için dinamik paylaşım kartı oluşturur veya getirir.
  /// Yalnızca `verifiedInstitutional` talepler paylaşılabilir.
  LiveShareCardData getOrCreateCard(BloodRequestItem item) {
    if (item.verificationStatus !=
        RequestVerificationStatus.verifiedInstitutional) {
      throw StateError(
        'Yalnızca hastane onaylı (Doğrulanmış Kurumsal Talep) çağrılar için canlı paylaşım kartı üretilebilir.',
      );
    }

    final existing = state[item.id];
    if (existing != null) return existing;

    final shortCode = item.id.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();
    final shareCode =
        'ACIL-${shortCode.length >= 6 ? shortCode.substring(0, 6) : shortCode.padRight(6, '0')}';
    final initialFound = item.unitsNeeded > 1 ? item.unitsNeeded - 1 : 0;

    final card = LiveShareCardData(
      requestId: item.id,
      shareCode: shareCode,
      shareUrl: 'https://kanbagisi.saglik.gov.tr/acil/$shareCode',
      bloodGroup: item.bloodGroup,
      hospitalName: item.hospitalName,
      department: item.department,
      approximateArea: item.approximateArea,
      unitsNeeded: item.unitsNeeded,
      unitsFound: initialFound,
      status: initialFound >= item.unitsNeeded
          ? LiveShareStatus.fulfilled
          : LiveShareStatus.active,
      relativeContactVisible: initialFound < item.unitsNeeded,
      locationDetailVisible: initialFound < item.unitsNeeded,
      maskedContactPhone: initialFound < item.unitsNeeded
          ? PrivacyMasker.maskPhone('05324567842')
          : null,
      maskedContactName: initialFound < item.unitsNeeded
          ? PrivacyMasker.maskName('Mehmet Demir')
          : null,
      closedAt: initialFound >= item.unitsNeeded ? DateTime.now() : null,
    );

    state = {...state, item.id: card};
    _ref.read(auditLogProvider.notifier).record(
      action: AuditAction.liveShareCardGenerated,
      actorName: 'Sistem',
      actorRole: 'system',
      targetId: item.id,
      detail: 'Dinamik paylaşım kartı üretildi: ${card.shareCode}',
    );
    return card;
  }

  /// Bağışçı/hastane onayı ile bulunan ünite sayısını 1 artırır.
  /// Hedeflenen ünite sayısına ulaşıldığı saniye talep otomatik kapanır ve
  /// hasta yakınının iletişim & konum bilgileri KVKK gereği gizlenir.
  LiveShareCardData recordUnitFound(String requestId) {
    final current = state[requestId];
    if (current == null) {
      throw StateError('Paylaşım kartı bulunamadı: $requestId');
    }
    if (current.isFulfilled) return current;

    final nextFound = current.unitsFound + 1;
    final fulfilled = nextFound >= current.unitsNeeded;

    final updated = current.copyWith(
      unitsFound: nextFound,
      status: fulfilled ? LiveShareStatus.fulfilled : LiveShareStatus.active,
      relativeContactVisible: !fulfilled,
      locationDetailVisible: !fulfilled,
      clearContactPhone: fulfilled,
      clearContactName: fulfilled,
      closedAt: fulfilled ? DateTime.now() : null,
    );

    state = {...state, requestId: updated};

    _ref.read(auditLogProvider.notifier).record(
      action: fulfilled
          ? AuditAction.liveShareAutoClosed
          : AuditAction.liveShareCardGenerated,
      actorName: 'Sistem',
      actorRole: 'system',
      targetId: requestId,
      detail: fulfilled
          ? 'Hedef ünite tamamlandı (${updated.unitsFound}/${updated.unitsNeeded}). Talep kapatıldı, iletişim/konum gizlendi.'
          : 'Bulunan ünite güncellendi: ${updated.unitsFound}/${updated.unitsNeeded}',
    );
    return updated;
  }
}

final liveShareProvider =
    StateNotifierProvider<LiveShareNotifier, Map<String, LiveShareCardData>>(
  (ref) => LiveShareNotifier(ref),
);
