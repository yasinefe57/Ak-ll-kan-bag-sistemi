import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../models/ambassador_models.dart';
import '../services/ambassador_service.dart';

/// Faz V2-16: Gönüllü Kan Elçisi (Muhtar / Kulüp / STK Temsilcisi) Paneli.
/// Kampanyalar sayfası içinde lazy-loaded olarak yüklenir; Riverpod `select` kullanır.
class AmbassadorPanel extends ConsumerWidget {
  const AmbassadorPanel({
    super.key,
    this.actorRole = 'donor',
  });

  final String actorRole;

  bool get _hasAccess => actorRole == 'donor' || actorRole == 'ambassador';

  Future<void> _openTargetEditModal(
    BuildContext context,
    WidgetRef ref,
    int currentTarget,
  ) async {
    final ctrl = TextEditingController(text: '$currentTarget');
    final saved = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Aylık Bağış Hedefini Düzenle'),
        content: TextField(
          key: const Key('ambassador_target_input'),
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Aylık Hedef (Ünite)',
            hintText: 'Örn. 100',
            prefixIcon: Icon(Icons.flag_outlined),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Vazgeç'),
          ),
          ElevatedButton(
            key: const Key('ambassador_target_save_btn'),
            onPressed: () {
              final parsed = int.tryParse(ctrl.text.trim());
              Navigator.of(ctx).pop(parsed);
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
    ctrl.dispose();

    if (saved != null) {
      final ok =
          ref.read(ambassadorProvider.notifier).updateMonthlyTarget(saved);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor:
                ok ? AppTheme.successGreen : AppTheme.primaryRedDark,
            content: Text(
              ok
                  ? 'Aylık bağış hedefi $saved ünite olarak güncellendi.'
                  : 'Hedef 5 ile 5000 ünite arasında olmalıdır.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!_hasAccess) {
      return Container(
        key: const Key('ambassador_rbac_denied'),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF2F2),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.primaryRed),
        ),
        child: const Row(
          children: [
            Icon(Icons.lock_outline, color: AppTheme.primaryRedDark),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Gönüllü Kan Elçisi Paneli yalnızca Bağışçı / Elçi rollerine açıktır.',
                style: TextStyle(
                  color: AppTheme.primaryRedDark,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final profile = ref.watch(ambassadorProvider.select((s) => s.profile));
    final statusMsg =
        ref.watch(ambassadorProvider.select((s) => s.lastStatusMessage));

    return Column(
      key: const Key('ambassador_panel_root'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Elçi Üst Kartı
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF6B0B1D), Color(0xFF2B040C)],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0x33FFFFFF),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.volunteer_activism_outlined,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Gönüllü Kan Elçisi Paneli',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${profile.organizationName} • ${profile.city}/${profile.district}',
                          style: const TextStyle(
                            color: Color(0xFFEAD4D9),
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Yetkili: ${profile.representativeMaskedName} (${profile.type.roleTitle})',
                          style: const TextStyle(
                            color: Color(0xFFFFD6DC),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final type in AmbassadorType.values)
                    ChoiceChip(
                      key: Key('ambassador_type_${type.name}'),
                      label: Text(type.label),
                      selected: profile.type == type,
                      selectedColor: Colors.white,
                      backgroundColor: const Color(0x26FFFFFF),
                      labelStyle: TextStyle(
                        color: profile.type == type
                            ? AppTheme.primaryRedDark
                            : Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                      onSelected: (_) => ref
                          .read(ambassadorProvider.notifier)
                          .switchAmbassadorType(type),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Canlı Etki KPI Kartları
        LayoutBuilder(
          builder: (context, constraints) {
            final isNarrow = constraints.maxWidth < 420;
            final cards = [
              _impactKpi(
                key: const Key('ambassador_kpi_units'),
                icon: Icons.bloodtype_outlined,
                label: 'Toplanan Ünite',
                value: '${profile.collectedUnits}',
                sub: 'Hedef: ${profile.monthlyTargetUnits} ünite',
                color: AppTheme.primaryRed,
              ),
              _impactKpi(
                key: const Key('ambassador_kpi_lives'),
                icon: Icons.favorite_outline,
                label: 'Kurtarılan Hayat',
                value: '${profile.livesSaved}',
                sub: '1 bağış = 3 hayat',
                color: AppTheme.successGreen,
              ),
              _impactKpi(
                key: const Key('ambassador_kpi_percent'),
                icon: Icons.trending_up_rounded,
                label: 'Hedef Gerçekleşme',
                value: '%${profile.completionPercent}',
                sub: 'Aylık anonim sayaç',
                color: const Color(0xFF1D4ED8),
              ),
            ];
            if (isNarrow) {
              return Column(
                children: [
                  for (var i = 0; i < cards.length; i++) ...[
                    cards[i],
                    if (i < cards.length - 1) const SizedBox(height: 8),
                  ],
                ],
              );
            }
            return Row(
              children: [
                for (var i = 0; i < cards.length; i++) ...[
                  Expanded(child: cards[i]),
                  if (i < cards.length - 1) const SizedBox(width: 8),
                ],
              ],
            );
          },
        ),
        const SizedBox(height: 12),

        // Aylık Hedef İlerleme ve Düzenleme Kartı
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.flag_outlined, color: AppTheme.primaryRed),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Aylık Bölge / Kurum Bağış Hedefi',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      key: const Key('ambassador_edit_target_btn'),
                      onPressed: () => _openTargetEditModal(
                        context,
                        ref,
                        profile.monthlyTargetUnits,
                      ),
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: const Text('Hedefi Düzenle'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: profile.targetProgress,
                    minHeight: 10,
                    backgroundColor: const Color(0xFFF1ECEF),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppTheme.primaryRed,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${profile.collectedUnits} / ${profile.monthlyTargetUnits} ünite tamamlandı (%${profile.completionPercent})',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.slateMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Özel Davet Linki ve Kodu Kartı
        Card(
          key: const Key('ambassador_invite_card'),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.link_rounded, color: AppTheme.primaryRed),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Özel Elçi Davet Kodu & Paylaşım Linki',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8F4F6),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE7DCE1)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kısa Kod: ${profile.inviteCode}',
                        key: const Key('ambassador_invite_code_text'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 14.5,
                          color: AppTheme.primaryRedDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        profile.inviteUrl,
                        key: const Key('ambassador_invite_url_text'),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.slateMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ElevatedButton.icon(
                      key: const Key('ambassador_generate_copy_btn'),
                      onPressed: () {
                        final newUrl = ref
                            .read(ambassadorProvider.notifier)
                            .generateInviteLink();
                        Clipboard.setData(ClipboardData(text: newUrl));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: AppTheme.successGreen,
                            content: Text(
                              'Özel davet linki oluşturuldu ve kopyalandı: $newUrl',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      label: const Text('Özel Davet Linki/Kodu Oluştur & Kopyala'),
                    ),
                    OutlinedButton.icon(
                      key: const Key('ambassador_simulate_donation_btn'),
                      onPressed: () {
                        ref
                            .read(ambassadorProvider.notifier)
                            .recordDonationWithInviteCode(
                              inviteCode: profile.inviteCode,
                              bloodGroup: '0-',
                              units: 1,
                            );
                      },
                      icon: const Icon(Icons.add_circle_outline, size: 18),
                      label: const Text('Kodla Bağış Simüle Et (+1 Ünite)'),
                    ),
                  ],
                ),
                if (statusMsg != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF3),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFBBF7D0)),
                    ),
                    child: Text(
                      statusMsg,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.successGreen,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                const Row(
                  children: [
                    Icon(
                      Icons.verified_user_outlined,
                      size: 16,
                      color: AppTheme.slateMuted,
                    ),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'KVKK Veri Minimizasyonu: Donör kimlik ve iletişim bilgileri gösterilmez; yalnızca anonim ünite ve hayat sayaçları işlenir.',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppTheme.slateMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Son Anonim Etki Kayıtları
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Davet Koduyla Tamamlanan Son Anonim Bağışlar',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                ),
                const SizedBox(height: 8),
                for (final item in profile.recentImpacts)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryRed.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            item.bloodGroup,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                              color: AppTheme.primaryRed,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${item.anonymousRefCode} • ${item.units} Ünite',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                        Text(
                          '+${item.livesSaved} hayat',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.successGreen,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _impactKpi({
    required Key key,
    required IconData icon,
    required String label,
    required String value,
    required String sub,
    required Color color,
  }) {
    return Card(
      key: key,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.slateMuted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              sub,
              style: const TextStyle(
                fontSize: 11,
                color: AppTheme.slateMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
