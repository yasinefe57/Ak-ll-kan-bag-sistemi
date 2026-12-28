import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/audit_log.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../services/donor_churn_service.dart';

/// Bakanlık Komuta Merkezi — Bölge ve Kan Grubu Bazlı Toplu AI Donör Geri Kazanım Kampanyaları.
class DonorChurnCard extends ConsumerStatefulWidget {
  const DonorChurnCard({super.key});

  @override
  ConsumerState<DonorChurnCard> createState() => _DonorChurnCardState();
}

class _DonorChurnCardState extends ConsumerState<DonorChurnCard> {
  final Set<String> _expandedCampaignIds = <String>{};

  void _launchBulkCampaign(DonorChurnCampaign campaign) {
    final launched = ref
        .read(donorChurnCampaignProvider.notifier)
        .launchCampaign(campaign.id);
    if (launched == null) return;

    final dispatchMsg = DonorChurnEngine.resolveDispatchWindow(DateTime.now());
    final user = ref.read(authProvider).user;
    ref.read(auditLogProvider.notifier).record(
          action: AuditAction.churnWinbackScheduled,
          actorName: user?.fullName ?? 'Bakanlık AI Koordinatörü',
          actorRole: user?.role.name ?? 'ministry',
          targetId: campaign.id,
          detail:
              '${campaign.region} • ${campaign.bloodGroup} (${campaign.targetDonorCount} donör, +${campaign.estimatedReturnUnits} ünite) toplu SMS/Push kampanyası başlatıldı. $dispatchMsg',
        );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.successGreen,
        content: Text(
          '${campaign.region} (${campaign.bloodGroup}): ${campaign.targetDonorCount} donöre toplu hatırlatma başlatıldı (Tahmini +${campaign.estimatedReturnUnits} Ünite).',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final campaigns = ref.watch(donorChurnCampaignProvider);
    final activeCampaigns = campaigns.where((c) => c.isDispatched).toList();
    final activeCount = activeCampaigns.length;
    final activeEstimatedUnits = activeCampaigns.fold<int>(
      0,
      (sum, c) => sum + c.estimatedReturnUnits,
    );
    final totalPotentialUnits = campaigns.fold<int>(
      0,
      (sum, c) => sum + c.estimatedReturnUnits,
    );
    final activeTargetDonors = activeCampaigns.fold<int>(
      0,
      (sum, c) => sum + c.targetDonorCount,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.psychology_outlined, color: AppTheme.primaryRed),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'AI Donör Kayıp (Churn) Tahmini & Toplu Geri Kazanım',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Bölge ve kan grubu bazlı 180+ gündür bağış yapmayan donör segmentleri (KVKK uyumlu)',
              style: const TextStyle(fontSize: 12, color: AppTheme.slateMuted),
            ),
            const SizedBox(height: 10),
            // Etki Önizleme Sayacı
            Container(
              key: const Key('churn_impact_summary_banner'),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: activeCount > 0
                    ? const Color(0xFFECFDF5)
                    : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: activeCount > 0
                      ? AppTheme.successGreen
                      : AppTheme.borderLight,
                ),
              ),
              child: Wrap(
                spacing: 14,
                runSpacing: 6,
                children: [
                  Text(
                    'Aktif Kampanya: $activeCount / ${campaigns.length}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: activeCount > 0
                          ? AppTheme.successGreen
                          : AppTheme.darkNavy,
                    ),
                  ),
                  Text(
                    'Erişilen Donör: $activeTargetDonors',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.darkNavy,
                    ),
                  ),
                  Text(
                    'Etki Önizleme: +$activeEstimatedUnits / +$totalPotentialUnits Ünite',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primaryRed,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            for (final cmp in campaigns) ...[
              Container(
                key: Key('churn_campaign_${cmp.id}'),
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: cmp.isDispatched
                      ? const Color(0xFFECFDF5)
                      : const Color(0xFFF9F6F8),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: cmp.isDispatched
                        ? AppTheme.successGreen
                        : const Color(0xFFE6DDE2),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor:
                              AppTheme.primaryRed.withValues(alpha: 0.12),
                          child: Text(
                            cmp.bloodGroup,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.primaryRed,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${cmp.bloodGroup} Kan Grubu • ${cmp.region}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                  color: AppTheme.darkNavy,
                                ),
                              ),
                              Text(
                                '${cmp.inactiveDaysThreshold}+ Gündür Bağış Yapmayan ${cmp.targetDonorCount} Donör • Tahmini Geri Dönüş: +${cmp.estimatedReturnUnits} Ünite (%${cmp.estimatedReturnPercent})',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppTheme.slateMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: cmp.isDispatched
                                ? AppTheme.successGreen.withValues(alpha: 0.15)
                                : AppTheme.warningAmber.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            cmp.statusLabel,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: cmp.isDispatched
                                  ? AppTheme.successGreen
                                  : const Color(0xFFB45309),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        ElevatedButton.icon(
                          key: Key('churn_launch_${cmp.id}'),
                          onPressed: cmp.isDispatched
                              ? null
                              : () => _launchBulkCampaign(cmp),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryRed,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 40),
                          ),
                          icon: Icon(
                            cmp.isDispatched
                                ? Icons.check_circle_outline
                                : Icons.send_outlined,
                            size: 16,
                          ),
                          label: Text(
                            cmp.isDispatched
                                ? 'Aktif / Gönderildi'
                                : 'Toplu Hatırlatma Başlat (SMS/Push)',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          key: Key('churn_expand_${cmp.id}'),
                          onPressed: () {
                            setState(() {
                              if (_expandedCampaignIds.contains(cmp.id)) {
                                _expandedCampaignIds.remove(cmp.id);
                              } else {
                                _expandedCampaignIds.add(cmp.id);
                              }
                            });
                          },
                          icon: Icon(
                            _expandedCampaignIds.contains(cmp.id)
                                ? Icons.expand_less
                                : Icons.expand_more,
                            size: 18,
                          ),
                          label: const Text(
                            'KVKK Maskeli Örnek Liste',
                            style: TextStyle(fontSize: 11.5),
                          ),
                        ),
                      ],
                    ),
                    if (_expandedCampaignIds.contains(cmp.id)) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppTheme.borderLight),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Örnek Donör Segmenti (KVKK Maskeli):',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.slateMuted,
                              ),
                            ),
                            const SizedBox(height: 4),
                            for (final d in cmp.sampleDonors)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 3),
                                child: Text(
                                  '• ${d.maskedName} (${d.bloodGroup}) — Son bağış: ${d.daysSinceLastDonation} gün önce • ${d.pastDonationsCount} bağış • Risk: %${d.riskScore}',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppTheme.darkNavy,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
