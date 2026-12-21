import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/qr_code_box.dart';
import '../services/offline_emergency_card_store.dart';

/// İnternet erişimi olmadan dahi tam ekran açılabilen
/// QR Kodlu Çevrimdışı Acil Sağlık & Donör Kartı (ICE).
class OfflineEmergencyCardPage extends StatelessWidget {
  const OfflineEmergencyCardPage({
    super.key,
    required this.card,
  });

  final OfflineEmergencyCardData card;

  String _formatDateTime(DateTime dt) {
    final dd = dt.day.toString().padLeft(2, '0');
    final mo = dt.month.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$dd.$mo.${dt.year} $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final qrPayload = card.toQrPayload();

    return Scaffold(
      backgroundColor: const Color(0xFF1F070D),
      appBar: AppBar(
        backgroundColor: const Color(0xFF3A0914),
        foregroundColor: Colors.white,
        title: const Text(
          'Acil Sağlık & Donör Kartı (ICE)',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Container(
                key: const Key('offline_ready_badge'),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFF15803D),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.offline_pin, color: Colors.white, size: 15),
                    SizedBox(width: 5),
                    Text(
                      'Çevrimdışı Hazır',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x44000000),
                      blurRadius: 28,
                      offset: Offset(0, 12),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Üst Kimlik & Kan Grubu Şeridi
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFC8102E), Color(0xFF6B0B1D)],
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Center(
                              child: Text(
                                card.bloodGroup,
                                style: const TextStyle(
                                  color: AppTheme.primaryRed,
                                  fontSize: 26,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'ACİL DURUM SAĞLIK & DONÖR KARTI',
                                  style: TextStyle(
                                    color: Color(0xFFFFD5DC),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  card.fullName,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 21,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Nadir Alt Grup: ${card.rareSubgroupLabel}',
                                  style: const TextStyle(
                                    color: Color(0xFFFFE4E8),
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // QR Kod & Doğrulama Özeti
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFAF7F9),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: AppTheme.borderLight),
                            ),
                            child: Column(
                              children: [
                                QrCodeBox(
                                  key: const Key('offline_card_qr_box'),
                                  data: qrPayload,
                                  size: 168,
                                ),
                                const SizedBox(height: 10),
                                const Text(
                                  'Sağlık Ekipleri İçin Yapılandırılmış Acil QR Kodu',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5,
                                    color: AppTheme.darkNavy,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Son yerel kayıt: ${_formatDateTime(card.updatedAt)}',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppTheme.slateMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Acil Durum Yakını (ICE)
                          _sectionTile(
                            icon: Icons.contact_phone_outlined,
                            title: 'Acil Durumda Aranacak Kişi (ICE)',
                            value: card.hasEmergencyContact
                                ? '${card.emergencyContactName}\n${card.emergencyContactPhone}'
                                : 'Kayıtlı acil durum yakını bulunmuyor',
                            highlight: true,
                          ),
                          const SizedBox(height: 10),
                          _sectionTile(
                            icon: Icons.warning_amber_outlined,
                            title: 'Bilinen Alerjiler',
                            value: card.allergies,
                          ),
                          const SizedBox(height: 10),
                          _sectionTile(
                            icon: Icons.monitor_heart_outlined,
                            title: 'Kronik Hastalıklar',
                            value: card.chronicConditionsSummary,
                          ),
                          const SizedBox(height: 10),
                          _sectionTile(
                            icon: Icons.medication_outlined,
                            title: 'Düzenli Kullanılan İlaçlar',
                            value: card.regularMedications,
                          ),
                          if (card.medicalNotes.trim().isNotEmpty) ...[
                            const SizedBox(height: 10),
                            _sectionTile(
                              icon: Icons.notes_outlined,
                              title: 'Ek Tıbbi Notlar',
                              value: card.medicalNotes,
                            ),
                          ],
                          const SizedBox(height: 16),
                          OutlinedButton.icon(
                            onPressed: () async {
                              await Clipboard.setData(
                                ClipboardData(text: qrPayload),
                              );
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    backgroundColor: AppTheme.successGreen,
                                    content: Text(
                                      'Acil sağlık kartı QR özeti panoya kopyalandı.',
                                    ),
                                  ),
                                );
                              }
                            },
                            icon: const Icon(Icons.copy_outlined, size: 18),
                            label: const Text('Yapılandırılmış QR Özetini Kopyala'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionTile({
    required IconData icon,
    required String title,
    required String value,
    bool highlight = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: highlight ? const Color(0xFFFFF5F6) : const Color(0xFFFAF8FB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: highlight ? const Color(0xFFF5B7BF) : const Color(0xFFEAE2E7),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 20,
            color: highlight ? AppTheme.primaryRed : AppTheme.darkNavy,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.slateMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.darkNavy,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
