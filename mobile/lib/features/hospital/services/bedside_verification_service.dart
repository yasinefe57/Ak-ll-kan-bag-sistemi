import '../../hemovigilance/services/isbt128_service.dart';
import '../models/hospital_models.dart';

/// Hasta Başı Çift Barkod Doğrulama (Bedside Verification) sonucu.
class BedsideVerificationResult {
  const BedsideVerificationResult({
    required this.isApproved,
    required this.title,
    required this.reason,
    this.isProtocolMismatch = false,
    this.isBloodGroupMismatch = false,
    this.isAntibodyBlocked = false,
    this.detectedBagBloodGroup,
  });

  final bool isApproved;
  final String title;
  final String reason;
  final bool isProtocolMismatch;
  final bool isBloodGroupMismatch;
  final bool isAntibodyBlocked;
  final String? detectedBagBloodGroup;
}

/// Transfüzyon öncesi 2 adımlı hasta bilekliği + ISBT 128 kan torbası doğrulama motoru.
class BedsideVerificationService {
  BedsideVerificationService._();

  static BedsideVerificationResult verify({
    required HospitalBloodOrder order,
    required String wristbandCode,
    required String bagBarcode,
    String? bagBloodGroupOverride,
  }) {
    final cleanWrist = wristbandCode.trim().toUpperCase();
    final cleanOrderProtocol = order.protocolNo.trim().toUpperCase();

    if (cleanWrist.isEmpty || cleanWrist != cleanOrderProtocol) {
      return BedsideVerificationResult(
        isApproved: false,
        title: 'HASTA BİLEKLİĞİ UYUŞMAZLIĞI — TRANSFÜZYONU DURDURUN!',
        reason:
            'Okutulan bileklik ($cleanWrist) ile aktif istem protokolü ($cleanOrderProtocol) eşleşmiyor.',
        isProtocolMismatch: true,
      );
    }

    if (order.hasAntibodyConflict) {
      return BedsideVerificationResult(
        isApproved: false,
        title: 'ANTİKOR UYUMSUZLUĞU — TRANSFÜZYONU DURDURUN!',
        reason:
            'Hastada ${order.conflictingAntigens.join(', ')} antikoru mevcut; torba antijen etiketi (${order.unitAntigenTags.join(', ')}) ile uyumsuz.',
        isAntibodyBlocked: true,
      );
    }

    final cleanBag = bagBarcode.trim();
    if (cleanBag.isEmpty) {
      return const BedsideVerificationResult(
        isApproved: false,
        title: 'TORBA BARKODU EKSİK — TRANSFÜZYONU DURDURUN!',
        reason: 'Kan torbası ISBT 128 barkodu okutulmadan transfüzyon başlatılamaz.',
        isBloodGroupMismatch: true,
      );
    }

    String? detectedGroup = bagBloodGroupOverride?.trim().toUpperCase();
    if (detectedGroup == null && cleanBag.contains('=%')) {
      final parsed = Isbt128Service.validate(cleanBag);
      if (!parsed.isValid) {
        return BedsideVerificationResult(
          isApproved: false,
          title: 'GEÇERSİZ ISBT 128 BARKOD — TRANSFÜZYONU DURDURUN!',
          reason: parsed.message,
          isBloodGroupMismatch: true,
        );
      }
      detectedGroup = parsed.detectedBloodGroup?.toUpperCase();
    }

    final expectedGroup = order.bloodGroup.trim().toUpperCase();
    if (detectedGroup != null &&
        detectedGroup.isNotEmpty &&
        detectedGroup != expectedGroup) {
      return BedsideVerificationResult(
        isApproved: false,
        title: 'KAN GRUBU UYUŞMAZLIĞI — TRANSFÜZYONU DURDURUN!',
        reason:
            'Hasta grubu $expectedGroup iken torba grubu $detectedGroup olarak okundu. Akut hemolitik reaksiyon riski!',
        isBloodGroupMismatch: true,
        detectedBagBloodGroup: detectedGroup,
      );
    }

    final expectedBag = order.unitBarcode.trim().toUpperCase();
    if (!cleanBag.contains('=%') &&
        cleanBag.toUpperCase() != expectedBag &&
        detectedGroup == null) {
      return BedsideVerificationResult(
        isApproved: false,
        title: 'TORBA BARKODU EŞLEŞMEDİ — TRANSFÜZYONU DURDURUN!',
        reason:
            'Okutulan torba ($cleanBag), isteme atanmış ünite ($expectedBag) ile eşleşmiyor.',
        isBloodGroupMismatch: true,
      );
    }

    return BedsideVerificationResult(
      isApproved: true,
      title: 'Hasta Başı Çift Doğrulama Onaylandı',
      reason:
          '${order.patientMaskedName} ($cleanOrderProtocol) ve ${order.bloodGroup} ünite doğrulandı. Transfüzyon güvenle başlatılabilir.',
      detectedBagBloodGroup: detectedGroup ?? expectedGroup,
    );
  }
}
