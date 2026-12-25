import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/audit_log.dart';
import '../../../core/security/privacy_masker.dart';
import '../models/ambassador_models.dart';

/// Gönüllü Kan Elçisi (Muhtar / Üniversite Kulübü / STK Temsilcisi) etki ve davet servisi.
class AmbassadorNotifier extends StateNotifier<AmbassadorState> {
  AmbassadorNotifier(this._ref) : super(_initialState());

  final Ref _ref;

  static AmbassadorState _initialState() {
    final now = DateTime.now();
    return AmbassadorState(
      profile: AmbassadorProfile(
        id: 'amb-ank-01',
        organizationName: 'Çankaya Bahçelievler Mahalle Muhtarlığı',
        representativeMaskedName: PrivacyMasker.maskName('Mehmet Kaya'),
        type: AmbassadorType.muhtarlik,
        city: 'Ankara',
        district: 'Çankaya',
        monthlyTargetUnits: 60,
        collectedUnits: 38,
        inviteCode: 'ELCI-ANK-2026',
        inviteUrl: 'https://kanbagisi.saglik.gov.tr/davet/ELCI-ANK-2026',
        recentImpacts: [
          AmbassadorAnonymousImpact(
            anonymousRefCode: 'ANM-2026-4102',
            bloodGroup: '0-',
            units: 1,
            recordedAt: now.subtract(const Duration(hours: 3)),
          ),
          AmbassadorAnonymousImpact(
            anonymousRefCode: 'ANM-2026-4098',
            bloodGroup: 'A+',
            units: 2,
            recordedAt: now.subtract(const Duration(hours: 9)),
          ),
          AmbassadorAnonymousImpact(
            anonymousRefCode: 'ANM-2026-4081',
            bloodGroup: 'B+',
            units: 1,
            recordedAt: now.subtract(const Duration(days: 1)),
          ),
        ],
      ),
    );
  }

  /// Elçi profil tipini günceller (Muhtarlık / Üniversite Kulübü / STK).
  void switchAmbassadorType(AmbassadorType type) {
    final orgName = switch (type) {
      AmbassadorType.muhtarlik => 'Çankaya Bahçelievler Mahalle Muhtarlığı',
      AmbassadorType.universiteKulubu => 'ODTÜ Sosyal Sorumluluk & Kan Kulübü',
      AmbassadorType.stkTemsilcisi => 'Anadolu Gönüllü Hayat Derneği (STK)',
    };
    state = state.copyWith(
      profile: state.profile.copyWith(
        type: type,
        organizationName: orgName,
      ),
      lastStatusMessage: '${type.label} elçi profili aktif edildi.',
      clearError: true,
    );
  }

  /// Aylık bağış hedefini günceller.
  bool updateMonthlyTarget(int targetUnits) {
    if (targetUnits < 5 || targetUnits > 5000) {
      state = state.copyWith(
        lastError: 'Aylık hedef 5 ile 5000 ünite arasında olmalıdır.',
      );
      return false;
    }
    state = state.copyWith(
      profile: state.profile.copyWith(monthlyTargetUnits: targetUnits),
      lastStatusMessage: 'Aylık bağış hedefi $targetUnits ünite olarak güncellendi.',
      clearError: true,
    );
    return true;
  }

  /// Benzersiz özel davet kodu ve davet linki üretir, Audit Log'a yazar.
  String generateInviteLink({String? cityCode}) {
    final nextSeq = state.linkGenerationCount + 1;
    final prefix = (cityCode ?? _cityTag(state.profile.city)).toUpperCase();
    final typeTag = switch (state.profile.type) {
      AmbassadorType.muhtarlik => 'MHT',
      AmbassadorType.universiteKulubu => 'UNI',
      AmbassadorType.stkTemsilcisi => 'STK',
    };
    final code = 'ELCI-$prefix-$typeTag-2026-${nextSeq.toString().padLeft(2, '0')}';
    final url = 'https://kanbagisi.saglik.gov.tr/davet/$code';

    state = state.copyWith(
      profile: state.profile.copyWith(
        inviteCode: code,
        inviteUrl: url,
      ),
      linkGenerationCount: nextSeq,
      lastStatusMessage: 'Yeni davet kodu ($code) ve paylaşım linki üretildi.',
      clearError: true,
    );

    _ref.read(auditLogProvider.notifier).record(
          action: AuditAction.ambassadorInviteGenerated,
          actorName: state.profile.organizationName,
          actorRole: 'ambassador',
          targetId: code,
          detail: '${state.profile.type.label} için özel davet linki oluşturuldu.',
        );

    return url;
  }

  /// Özel davet koduyla tamamlanan anonim bağışı etki sayaçlarına işler.
  /// KVKK gereği donör adı/telefonu alınmaz; yalnızca anonim kod ve ünite eklenir.
  bool recordDonationWithInviteCode({
    required String inviteCode,
    String bloodGroup = '0+',
    int units = 1,
  }) {
    final normalized = inviteCode.trim().toUpperCase();
    if (normalized.isEmpty ||
        normalized != state.profile.inviteCode.toUpperCase()) {
      state = state.copyWith(
        lastError: 'Davet kodu eşleşmedi: $inviteCode',
      );
      return false;
    }
    if (units <= 0 || units > 20) {
      state = state.copyWith(
        lastError: 'Geçerli ünite miktarı 1–20 arasında olmalıdır.',
      );
      return false;
    }

    final now = DateTime.now();
    final refCode =
        'ANM-2026-${(4100 + state.profile.collectedUnits + units).toString()}';
    final impact = AmbassadorAnonymousImpact(
      anonymousRefCode: refCode,
      bloodGroup: bloodGroup,
      units: units,
      recordedAt: now,
    );

    final updatedCollected = state.profile.collectedUnits + units;
    state = state.copyWith(
      profile: state.profile.copyWith(
        collectedUnits: updatedCollected,
        recentImpacts: [impact, ...state.profile.recentImpacts].take(8).toList(),
      ),
      lastStatusMessage:
          '+$units ünite anonim bağış işlendi (+${units * 3} hayat kurtarıldı).',
      clearError: true,
    );
    return true;
  }

  String _cityTag(String city) {
    final cleaned = city
        .toUpperCase()
        .replaceAll('İ', 'I')
        .replaceAll('Ş', 'S')
        .replaceAll('Ğ', 'G')
        .replaceAll('Ü', 'U')
        .replaceAll('Ö', 'O')
        .replaceAll('Ç', 'C')
        .replaceAll(RegExp(r'[^A-Z]'), '');
    if (cleaned.length >= 3) return cleaned.substring(0, 3);
    return cleaned.isEmpty ? 'TRK' : cleaned;
  }
}

final ambassadorProvider =
    StateNotifierProvider<AmbassadorNotifier, AmbassadorState>((ref) {
  return AmbassadorNotifier(ref);
});
