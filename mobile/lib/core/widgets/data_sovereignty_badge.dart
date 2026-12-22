import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Yerli Veri Merkezi (Türkiye), KVKK, ISO 27001 ve Sağlık Bakanlığı
/// Bilgi Güvenliği Politikaları uyumluluk durumunu gösteren kurumsal rozet.
class DataSovereigntyBadge extends StatelessWidget {
  const DataSovereigntyBadge({super.key});

  void _showAuditDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.verified_user_rounded, color: AppTheme.successGreen),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Veri Egemenliği & Güvenlik Denetim Özeti',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _AuditRow(
              title: 'Yerli Veri Merkezi (Türkiye)',
              detail: 'Tier-III Ankara & İstanbul Yedekli Altyapı • Aktif',
            ),
            _AuditRow(
              title: '6698 Sayılı KVKK Uyumluluğu',
              detail: 'Otomatik PII Maskeleme, Veri Minimizasyonu & Audit Log',
            ),
            _AuditRow(
              title: 'ISO/IEC 27001:2022',
              detail: 'AES-256 / TLS 1.3 Şifreleme & RBAC Yetki İzolasyonu',
            ),
            _AuditRow(
              title: 'Sağlık Bakanlığı Bilgi Güvenliği Politikaları',
              detail: 'e-Nabız / MHRS / 112 ASOS Entegrasyon Güvenlik Kapısı',
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Kapat'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: const Key('data_sovereignty_badge'),
      borderRadius: BorderRadius.circular(16),
      onTap: () => _showAuditDialog(context),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFECFDF3),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFBBF7D0)),
        ),
        child: const Row(
          children: [
            Icon(
              Icons.shield_rounded,
              color: AppTheme.successGreen,
              size: 24,
            ),
            SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Veri Egemenliği & Güvenlik Denetim Özeti',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                      color: AppTheme.darkNavy,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Yerli Veri Merkezi (TR) • KVKK • ISO 27001 • Sağlık Bakanlığı Uyumlu',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.successGreen,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.info_outline_rounded,
              color: AppTheme.successGreen,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

class _AuditRow extends StatelessWidget {
  const _AuditRow({
    required this.title,
    required this.detail,
  });

  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.check_circle,
            color: AppTheme.successGreen,
            size: 16,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                  ),
                ),
                Text(
                  detail,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppTheme.slateMuted,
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
