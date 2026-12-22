import 'dart:convert';
import 'dart:typed_data';

import '../../../core/utils/pdf_report_builder.dart';
import '../../donor/models/donor_models.dart';
import '../models/health_record_models.dart';

/// KVKK Madde 11 kapsamında kullanıcının tüm bağış ve sağlık verilerini
/// JSON ve PDF formatında dışa aktaran Veri Taşınabilirliği servisi.
class KvkkPortabilityService {
  KvkkPortabilityService._();

  static Uint8List buildJsonBytes({
    required String fullName,
    required String bloodGroup,
    required int totalDonations,
    required EmergencyHealthCard emergencyCard,
    required List<DonationHistoryItem> history,
    required List<SerologyTestItem> serologyTests,
  }) {
    final payload = <String, dynamic>{
      'kvkk_notice': '6698 Sayili KVKK Madde 11 Veri Tasinabilirligi Ciktisi',
      'exported_at': DateTime.now().toIso8601String(),
      'profile': {
        'full_name': fullName,
        'blood_group': bloodGroup,
        'total_donations': totalDonations,
      },
      'emergency_card': {
        'allergies': emergencyCard.allergies,
        'regular_medications': emergencyCard.regularMedications,
        'emergency_contact_name': emergencyCard.emergencyContactName,
        'emergency_contact_phone': emergencyCard.emergencyContactPhone,
        'medical_notes': emergencyCard.medicalNotes,
      },
      'donation_history': [
        for (final h in history)
          {
            'id': h.id,
            'hospital': h.hospitalName,
            'area': h.approximateArea,
            'blood_group': h.bloodGroup,
            'donated_at': h.donatedAt.toIso8601String(),
            'units': h.units,
          },
      ],
      'serology_tests': [
        for (final s in serologyTests)
          {
            'test': s.testName,
            'result': s.result,
            'is_safe': s.isSafe,
          },
      ],
    };

    const encoder = JsonEncoder.withIndent('  ');
    return Uint8List.fromList(utf8.encode(encoder.convert(payload)));
  }

  static Uint8List buildPdfBytes({
    required String fullName,
    required String bloodGroup,
    required int totalDonations,
    required EmergencyHealthCard emergencyCard,
    required List<DonationHistoryItem> history,
  }) {
    final now = DateTime.now();
    final dt =
        '${now.day.toString().padLeft(2, '0')}.${now.month.toString().padLeft(2, '0')}.${now.year}';
    final lines = <String>[
      'Belge Turu        : KVKK Madde 11 Veri Tasinabilirligi Raporu',
      'Olusturma Tarihi  : $dt',
      'Ad Soyad          : $fullName',
      'Kan Grubu         : $bloodGroup',
      'Toplam Bagis      : $totalDonations Unite',
      'Alerjiler         : ${emergencyCard.allergies}',
      'Duzenli Ilaclar   : ${emergencyCard.regularMedications}',
      'Acil Iletisim     : ${emergencyCard.emergencyContactName}',
      '------------------------------------------------------------------------',
      'BAGIS GECMISI OZETI:',
      for (final h in history.take(10))
        '  - ${h.donatedAt.day.toString().padLeft(2, '0')}.${h.donatedAt.month.toString().padLeft(2, '0')}.${h.donatedAt.year} | ${h.hospitalName} (${h.bloodGroup})',
    ];

    return OfficialPdfBuilder.buildDocument(
      header: 'AKILLI KAN BAGISI — KVKK KISISEL VERI RAPORU',
      title: 'KISISEL SAGLIK VE BAGIS GECMISI DISA AKTARIMI',
      lines: lines,
    );
  }
}
