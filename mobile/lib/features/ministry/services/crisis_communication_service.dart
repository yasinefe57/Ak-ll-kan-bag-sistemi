import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/audit_log.dart';
import '../models/crisis_communication_models.dart';

/// Bakanlık Kriz İletişimi & Kamu Spotu Merkezi servisi.
/// İl/bölge, kan grubu ve aciliyet seçimine göre SMS (<=160 karakter),
/// Sosyal Medya (X/Instagram) ve Resmi Basın Bülteni metinleri üretir.
class CrisisCommunicationNotifier
    extends StateNotifier<CrisisCommunicationState> {
  CrisisCommunicationNotifier(this._ref) : super(_initialState());

  final Ref _ref;

  static const List<String> provinces = [
    'Ankara',
    'İstanbul',
    'İzmir',
    'Hatay',
    'Gaziantep',
    'Adana',
    'Diyarbakır',
    'Ulusal (81 İl)',
  ];

  static const List<String> bloodGroups = [
    '0 Rh-',
    '0 Rh+',
    'A Rh-',
    'A Rh+',
    'B Rh-',
    'B Rh+',
    'AB Rh-',
    'AB Rh+',
    'Tüm Kan Grupları',
  ];

  static CrisisCommunicationState _initialState() {
    const province = 'Ankara';
    const bloodGroup = '0 Rh-';
    const urgency = CrisisUrgencyLevel.criticalStock;
    return CrisisCommunicationState(
      selectedProvince: province,
      selectedBloodGroup: bloodGroup,
      selectedUrgency: urgency,
      draft: buildDraft(
        province: province,
        bloodGroup: bloodGroup,
        urgency: urgency,
      ),
      history: const [],
    );
  }

  /// 3 kurumsal kanal metnini deterministik ve standartlara uygun biçimde üretir.
  static CrisisBroadcastDraft buildDraft({
    required String province,
    required String bloodGroup,
    required CrisisUrgencyLevel urgency,
  }) {
    final smsRaw =
        'T.C. SAGLIK BAKANLIGI [${urgency.label.toUpperCase()}]: $province bolgesinde $bloodGroup kan ihtiyacimiz acildir. En yakin Kizilay/Kan Merkezine basvurabilirsiniz.';
    final smsText =
        smsRaw.length <= 160 ? smsRaw : '${smsRaw.substring(0, 157)}...';

    final cleanProvinceTag = province
        .replaceAll(' ', '')
        .replaceAll('(', '')
        .replaceAll(')', '')
        .replaceAll('İ', 'I')
        .replaceAll('ı', 'i')
        .replaceAll('Ş', 'S')
        .replaceAll('ş', 's')
        .replaceAll('Ğ', 'G')
        .replaceAll('ğ', 'g')
        .replaceAll('Ü', 'U')
        .replaceAll('ü', 'u')
        .replaceAll('Ö', 'O')
        .replaceAll('ö', 'o')
        .replaceAll('Ç', 'C')
        .replaceAll('ç', 'c');

    final socialMediaText =
        '🔴 RESMİ ÇAĞRI | ${urgency.label.toUpperCase()}\n'
        '$province bölgesinde $bloodGroup kan grubu için acil bağış desteği gerekmektedir.\n'
        '1 ünite kan, 3 hayata umut olur. En yakın Türk Kızılay veya hastane kan merkezinden hemen randevu alabilirsiniz.\n'
        '#KanVerHayatKurtar #$cleanProvinceTag #SaglikBakanligi #Kizilay';

    final pressReleaseText =
        'T.C. SAĞLIK BAKANLIĞI & TÜRK KIZILAY ORTAK BASIN BÜLTENİ\n'
        'Konu: $province Bölgesi $bloodGroup Kan Grubu ${urgency.label} Duyurusu\n\n'
        'Ulusal Kan Komuta Merkezi verileri doğrultusunda $province bölgesinde $bloodGroup kan grubu stoklarının '
        'güvenli eşik seviyesinde tutulabilmesi amacıyla "${urgency.label}" kapsamında bölgesel bağış seferberliği başlatılmıştır. '
        'Sağlıklı tüm vatandaşlarımızı en yakın kan bağış noktalarına davet eder, kamuoyunun bilgisine saygıyla sunarız.';

    return CrisisBroadcastDraft(
      province: province,
      bloodGroup: bloodGroup,
      urgency: urgency,
      smsText: smsText,
      socialMediaText: socialMediaText,
      pressReleaseText: pressReleaseText,
    );
  }

  void updateSelection({
    String? province,
    String? bloodGroup,
    CrisisUrgencyLevel? urgency,
  }) {
    final nextProvince = province ?? state.selectedProvince;
    final nextBlood = bloodGroup ?? state.selectedBloodGroup;
    final nextUrgency = urgency ?? state.selectedUrgency;
    state = state.copyWith(
      selectedProvince: nextProvince,
      selectedBloodGroup: nextBlood,
      selectedUrgency: nextUrgency,
      draft: buildDraft(
        province: nextProvince,
        bloodGroup: nextBlood,
        urgency: nextUrgency,
      ),
      clearError: true,
    );
  }

  void updateDraftTexts({
    String? smsText,
    String? socialMediaText,
    String? pressReleaseText,
  }) {
    final safeSms = smsText == null
        ? state.draft.smsText
        : (smsText.length <= 160 ? smsText : smsText.substring(0, 160));
    state = state.copyWith(
      draft: state.draft.copyWith(
        smsText: safeSms,
        socialMediaText: socialMediaText,
        pressReleaseText: pressReleaseText,
      ),
      clearError: true,
    );
  }

  /// Tek tıkla yayın simülasyonu başlatır ve Audit Log kaydı ekler (yalnızca `ministry`).
  CrisisBroadcastRecord? simulateBroadcast({
    required String actorRole,
    required String actorName,
  }) {
    if (actorRole != 'ministry') {
      state = state.copyWith(
        lastError:
            'Kriz iletişimi yayını yalnızca Bakanlık Komuta Merkezi rolüne açıktır.',
      );
      return null;
    }

    final now = DateTime.now();
    final provinceFactor = switch (state.selectedProvince) {
      'Ulusal (81 İl)' => 4.0,
      'İstanbul' => 2.2,
      'Ankara' || 'İzmir' => 1.4,
      _ => 1.0,
    };
    final estimatedReach =
        (state.selectedUrgency.baseEstimatedReach * provinceFactor).round();

    final record = CrisisBroadcastRecord(
      id: 'KRZ-${now.millisecondsSinceEpoch.toString().substring(7)}',
      province: state.selectedProvince,
      bloodGroup: state.selectedBloodGroup,
      urgency: state.selectedUrgency,
      estimatedReach: estimatedReach,
      dispatchedAt: now,
      smsText: state.draft.smsText,
      socialMediaText: state.draft.socialMediaText,
      pressReleaseText: state.draft.pressReleaseText,
    );

    state = state.copyWith(
      history: [record, ...state.history].take(15).toList(),
      lastStatusMessage:
          '3 kanallı yayın simülasyonu başlatıldı (${record.id}) • Tahmini erişim: ${_formatNumber(estimatedReach)} kişi.',
      clearError: true,
    );

    _ref.read(auditLogProvider.notifier).record(
          action: AuditAction.crisisBroadcastSimulated,
          actorName: actorName,
          actorRole: actorRole,
          targetId: record.id,
          detail:
              '${record.province} / ${record.bloodGroup} / ${record.urgency.label} (SMS + Sosyal Medya + Basın Bülteni, ~${record.estimatedReach} erişim)',
        );

    return record;
  }

  static String _formatNumber(int value) {
    final s = value.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      final revIndex = s.length - i;
      buf.write(s[i]);
      if (revIndex > 1 && revIndex % 3 == 1) {
        buf.write('.');
      }
    }
    return buf.toString();
  }
}

final crisisCommunicationProvider = StateNotifierProvider<
    CrisisCommunicationNotifier, CrisisCommunicationState>((ref) {
  return CrisisCommunicationNotifier(ref);
});
