import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/audit_log.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../services/donor_churn_service.dart';

/// Bakanlık Komuta Merkezi — AI Donör Kayıp (Churn) Tahmini ve Geri Kazanım kartı.
class DonorChurnCard extends ConsumerStatefulWidget {
  const DonorChurnCard({super.key});

  @override
  ConsumerState<DonorChurnCard> createState() => _DonorChurnCardState();
}

class _DonorChurnCardState extends ConsumerState<DonorChurnCard> {
  late List<DonorChurnCandidate> _candidates;

  @override
  void initState() {
    super.initState();
    _candidates = [
      DonorChurnEngine.evaluate(
        donorId: 'dnr-401',
        rawName: 'Ahmet Demir',
        bloodGroup: '0-',
        daysSinceLastDonation: 265,
        pastDonationsCount: 7,
      ),
      DonorChurnEngine.evaluate(
        donorId: 'dnr-402',
        rawName: 'Zeynep Kaya',
        bloodGroup: 'A-',
        daysSinceLastDonation: 195,
        pastDonationsCount: 4,
      ),
      DonorChurnEngine.evaluate(
        donorId: 'dnr-403',
        rawName: 'Murat Şahin',
        bloodGroup: 'B+',
        daysSinceLastDonation: 182,
        pastDonationsCount: 3,
      ),
    ];
  }

  void _scheduleWinback(DonorChurnCandidate c) {
    final msg = DonorChurnEngine.resolveDispatchWindow(DateTime.now());
    setState(() {
      _candidates = [
        for (final item in _candidates)
          if (item.donorId == c.donorId)
            item.copyWith(winbackScheduled: true)
          else
            item,
      ];
    });
    final user = ref.read(authProvider).user;
    ref.read(auditLogProvider.notifier).record(
          action: AuditAction.churnWinbackScheduled,
          actorName: user?.fullName ?? 'Bakanlık AI Koordinatörü',
          actorRole: user?.role.name ?? 'ministry',
          targetId: c.donorId,
          detail: '${c.maskedName} (${c.bloodGroup}) — $msg',
        );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.successGreen,
        content: Text('${c.maskedName}: $msg'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheduledCount =
        _candidates.where((c) => c.winbackScheduled).length;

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
                    'AI Donör Kayıp (Churn) Tahmini & Geri Kazanım',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '180+ gündür bağış yapmayan düzenli donörler (KVKK maskeli) • Etki Önizleme: +%34 geri dönüş, +${_candidates.length} Ünite potansiyel ($scheduledCount planlandı)',
              style: const TextStyle(fontSize: 12, color: AppTheme.slateMuted),
            ),
            const SizedBox(height: 10),
            for (final c in _candidates)
              Container(
                key: Key('churn_row_${c.donorId}'),
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9F6F8),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE6DDE2)),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: AppTheme.primaryRed.withValues(alpha: 0.12),
                      child: Text(
                        c.bloodGroup,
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
                            '${c.maskedName} • ${c.riskLevel.label} (%${c.riskScore})',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                            ),
                          ),
                          Text(
                            'Son bağış: ${c.daysSinceLastDonation} gün önce • ${c.pastDonationsCount} geçmiş bağış',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppTheme.slateMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    c.winbackScheduled
                        ? const Icon(
                            Icons.check_circle,
                            color: AppTheme.successGreen,
                          )
                        : OutlinedButton(
                            key: Key('churn_winback_${c.donorId}'),
                            onPressed: () => _scheduleWinback(c),
                            child: const Text(
                              'Planla',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
