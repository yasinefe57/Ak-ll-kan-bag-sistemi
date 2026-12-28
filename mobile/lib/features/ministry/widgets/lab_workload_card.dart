import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/audit_log.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/lab_workload_provider.dart';

/// Bölge Laboratuvarı İş Yükü Dengeleme (NAT / ELISA) yönetim kartı.
class LabWorkloadCard extends ConsumerStatefulWidget {
  const LabWorkloadCard({super.key});

  @override
  ConsumerState<LabWorkloadCard> createState() => _LabWorkloadCardState();
}

class _LabWorkloadCardState extends ConsumerState<LabWorkloadCard> {
  String? _lastBalanceFeedback;

  @override
  Widget build(BuildContext context) {
    final labs = ref.watch(labWorkloadProvider);
    final bottleneckCount = labs.where((l) => l.isBottleneck).length;
    final avgWait = labs.isEmpty
        ? 0
        : (labs.fold<int>(0, (s, l) => s + l.estimatedWaitMinutes) /
                labs.length)
            .round();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.biotech_outlined, color: AppTheme.primaryRed),
                    SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Bölge Laboratuvarı İş Yükü Dengeleme (NAT / ELISA)',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                  ],
                ),
                if (bottleneckCount > 0)
                  ElevatedButton.icon(
                    key: const Key('lab_balance_all_btn'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryRed,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 40),
                    ),
                    onPressed: () {
                      final res = ref
                          .read(labWorkloadProvider.notifier)
                          .rebalanceAllBottlenecks();
                      if (res == null) return;
                      final user = ref.read(authProvider).user;
                      ref.read(auditLogProvider.notifier).record(
                            action: AuditAction.labLoadBalanced,
                            actorName: user?.fullName ?? 'Bakanlık Koordinatörü',
                            actorRole: user?.role.name ?? 'ministry',
                            targetId: 'all-bottlenecks',
                            detail: res.summaryMessage,
                          );
                      setState(() => _lastBalanceFeedback = res.summaryMessage);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          backgroundColor: AppTheme.successGreen,
                          content: Text(res.summaryMessage),
                        ),
                      );
                    },
                    icon: const Icon(Icons.balance, size: 16),
                    label: const Text(
                      'Yük Dengele',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Kapasitesi %80 üzeri yoğun merkezlerdeki fazla numuneleri düşük yoğunluklu bölge laboratuvarlarına aktarın • Ort. Bekleme: $avgWait dk',
              style: const TextStyle(fontSize: 12, color: AppTheme.slateMuted),
            ),
            if (_lastBalanceFeedback != null) ...[
              const SizedBox(height: 8),
              Container(
                key: const Key('lab_balance_feedback_banner'),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.successGreen),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle_outline,
                      size: 18,
                      color: AppTheme.successGreen,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _lastBalanceFeedback!,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.successGreen,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 10),
            for (final lab in labs)
              Container(
                key: Key('lab_row_${lab.id}'),
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: lab.isBottleneck
                      ? const Color(0xFFFEF2F2)
                      : const Color(0xFFF9F6F8),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: lab.isBottleneck
                        ? AppTheme.primaryRed.withValues(alpha: 0.45)
                        : const Color(0xFFE6DDE2),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            lab.labName,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                        Text(
                          '%${lab.loadPercent}',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 13,
                            color: lab.isBottleneck
                                ? AppTheme.primaryRedDark
                                : AppTheme.successGreen,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                      value: lab.loadPercent / 100.0,
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(99),
                      color: lab.isBottleneck
                          ? AppTheme.primaryRed
                          : AppTheme.successGreen,
                      backgroundColor: const Color(0xFFE6DDE2),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${lab.pendingSamples} numune • Bekleme: ${lab.estimatedWaitMinutes} dk',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppTheme.slateMuted,
                            ),
                          ),
                        ),
                        if (lab.isBottleneck)
                          ElevatedButton.icon(
                            key: Key('lab_balance_${lab.id}'),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              minimumSize: const Size(0, 36),
                            ),
                            onPressed: () {
                              final res = ref
                                  .read(labWorkloadProvider.notifier)
                                  .rebalanceFrom(lab.id);
                              if (res == null) return;
                              final user = ref.read(authProvider).user;
                              ref.read(auditLogProvider.notifier).record(
                                    action: AuditAction.labLoadBalanced,
                                    actorName:
                                        user?.fullName ?? 'Bakanlık Koordinatörü',
                                    actorRole: user?.role.name ?? 'ministry',
                                    targetId: lab.id,
                                    detail: res.summaryMessage,
                                  );
                              setState(
                                () => _lastBalanceFeedback = res.summaryMessage,
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: AppTheme.successGreen,
                                  content: Text(res.summaryMessage),
                                ),
                              );
                            },
                            icon: const Icon(Icons.balance, size: 15),
                            label: const Text(
                              'Yük Dengele',
                              style: TextStyle(fontSize: 11.5),
                            ),
                          ),
                      ],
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
