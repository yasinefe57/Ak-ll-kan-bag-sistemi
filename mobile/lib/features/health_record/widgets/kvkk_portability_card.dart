import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/audit_log.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/file_exporter.dart';
import '../../auth/providers/auth_provider.dart';
import '../../donor/providers/donor_provider.dart';
import '../providers/health_record_provider.dart';
import '../services/kvkk_portability_service.dart';

/// KVKK Madde 11 kapsamında Veri Taşınabilirliği (JSON/PDF) ve
/// Hesap Dondurma / Silme Talebi yönetim kartı.
class KvkkPortabilityCard extends ConsumerWidget {
  const KvkkPortabilityCard({super.key});

  Future<void> _exportData(
    BuildContext context,
    WidgetRef ref, {
    required bool isPdf,
  }) async {
    final user = ref.read(authProvider).user;
    final donorState = ref.read(donorDashboardProvider);
    final healthState = ref.read(healthRecordProvider);

    final fullName = user?.fullName ?? donorState.profile?.donorName ?? 'Bağışçı';
    final bloodGroup =
        user?.bloodGroup ?? donorState.profile?.bloodGroup ?? '0-';
    final totalDonations = donorState.profile?.totalDonations ?? 0;

    final bytes = isPdf
        ? KvkkPortabilityService.buildPdfBytes(
            fullName: fullName,
            bloodGroup: bloodGroup,
            totalDonations: totalDonations,
            emergencyCard: healthState.emergencyCard,
            history: donorState.history,
          )
        : KvkkPortabilityService.buildJsonBytes(
            fullName: fullName,
            bloodGroup: bloodGroup,
            totalDonations: totalDonations,
            emergencyCard: healthState.emergencyCard,
            history: donorState.history,
            serologyTests: healthState.serologyTests,
          );

    final msg = await exportPlatformFile(
      fileName: isPdf ? 'KVKK-Verilerim.pdf' : 'KVKK-Verilerim.json',
      bytes: bytes,
      label: isPdf ? 'KVKK PDF Raporu' : 'KVKK JSON Veri Paketi',
    );

    ref.read(auditLogProvider.notifier).record(
          action: AuditAction.kvkkDataExported,
          actorName: fullName,
          actorRole: user?.role.apiValue ?? 'donor',
          targetId: isPdf ? 'KVKK-PDF' : 'KVKK-JSON',
          detail: 'Kullanıcı tüm sağlık ve bağış geçmişini ${isPdf ? "PDF" : "JSON"} olarak indirdi.',
        );

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.successGreen,
          content: Text(msg),
        ),
      );
    }
  }

  Future<void> _confirmAccountAction(
    BuildContext context,
    WidgetRef ref, {
    required bool isDelete,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          isDelete
              ? 'Hesap ve Veri Silme Talebi'
              : 'Hesabı Geçici Olarak Dondur',
        ),
        content: Text(
          isDelete
              ? '6698 sayılı KVKK kapsamında kişisel sağlık ve bağış kayıtlarınızın anonimleştirilerek silinmesi için talep oluşturulacaktır. Bu işlem hemovijilans yasal saklama süreleri saklı kalmak üzere işleme alınır. Onaylıyor musunuz?'
              : 'Hesabınız dondurulduğunda acil çağrı ve bildirim almayacaksınız. İstediğiniz zaman tekrar giriş yaparak aktifleştirebilirsiniz. Onaylıyor musunuz?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Vazgeç'),
          ),
          ElevatedButton(
            key: Key(isDelete
                ? 'kvkk_confirm_delete_btn'
                : 'kvkk_confirm_freeze_btn'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(isDelete ? 'Silme Talebi Oluştur' : 'Hesabı Dondur'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    final user = ref.read(authProvider).user;
    ref.read(auditLogProvider.notifier).record(
          action: isDelete
              ? AuditAction.accountDeleteRequested
              : AuditAction.accountFreezeRequested,
          actorName: user?.fullName ?? 'Bağışçı',
          actorRole: user?.role.apiValue ?? 'donor',
          targetId: user?.email ?? 'usr-self',
          detail: isDelete
              ? 'KVKK Madde 11 hesap ve veri silme talebi kaydedildi.'
              : 'Hesap geçici dondurma talebi kaydedildi.',
        );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.darkNavy,
        content: Text(
          isDelete
              ? 'KVKK veri silme talebiniz oluşturuldu ve denetim günlüğüne işlendi.'
              : 'Hesap dondurma talebiniz alındı. Bildirimler duraklatıldı.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      key: const Key('kvkk_portability_card'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.privacy_tip_outlined, color: AppTheme.primaryRed),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'KVKK Veri Taşınabilirliği & Hesap Hakları',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              '6698 sayılı KVKK kapsamında tüm sağlık ve bağış geçmişinizi tek tıkla indirebilir veya hesabınızı yönetebilirsiniz.',
              style: TextStyle(fontSize: 12, color: AppTheme.slateMuted),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton.icon(
                  key: const Key('kvkk_export_json_btn'),
                  onPressed: () => _exportData(context, ref, isPdf: false),
                  icon: const Icon(Icons.data_object, size: 18),
                  label: const Text('JSON İndir'),
                ),
                OutlinedButton.icon(
                  key: const Key('kvkk_export_pdf_btn'),
                  onPressed: () => _exportData(context, ref, isPdf: true),
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                  label: const Text('PDF İndir'),
                ),
              ],
            ),
            const Divider(height: 22),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                TextButton.icon(
                  key: const Key('kvkk_freeze_account_btn'),
                  onPressed: () =>
                      _confirmAccountAction(context, ref, isDelete: false),
                  icon: const Icon(Icons.pause_circle_outline, size: 18),
                  label: const Text('Hesabı Dondur'),
                ),
                TextButton.icon(
                  key: const Key('kvkk_delete_account_btn'),
                  onPressed: () =>
                      _confirmAccountAction(context, ref, isDelete: true),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.primaryRedDark,
                  ),
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Hesabı / Verileri Silme Talebi'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
