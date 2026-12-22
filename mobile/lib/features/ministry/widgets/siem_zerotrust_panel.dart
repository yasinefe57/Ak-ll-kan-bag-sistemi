import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/audit_log.dart';
import '../../../core/theme/app_theme.dart';
import '../models/siem_zerotrust_models.dart';
import '../services/siem_zerotrust_service.dart';

/// Faz V2-12: Ulusal Siber Güvenlik (SIEM & Zero-Trust) İzleme Paneli.
/// Komuta Merkezi'nde yalnızca `ministry` rolüne lazy-loaded olarak sunulur.
class SiemZeroTrustPanel extends ConsumerStatefulWidget {
  const SiemZeroTrustPanel({super.key});

  @override
  ConsumerState<SiemZeroTrustPanel> createState() => _SiemZeroTrustPanelState();
}

class _SiemZeroTrustPanelState extends ConsumerState<SiemZeroTrustPanel> {
  SiemSeverity? _severityFilter;

  Color _severityColor(SiemSeverity severity) {
    switch (severity) {
      case SiemSeverity.low:
        return AppTheme.slateMuted;
      case SiemSeverity.medium:
        return AppTheme.warningAmber;
      case SiemSeverity.high:
        return AppTheme.primaryRed;
      case SiemSeverity.critical:
        return AppTheme.primaryRedDark;
    }
  }

  Future<void> _openStepUpDialog() async {
    final codeCtrl = TextEditingController(text: '654321');
    String? errorText;

    final verified = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text(
            'Zero-Trust Step-Up Oturum Doğrulaması',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Bakanlık Komuta Merkezi kritik güvenlik aksiyonları için 6 haneli OTP / e-İmza doğrulaması gereklidir.',
                style: TextStyle(fontSize: 12.5, color: AppTheme.slateMuted),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('siem_stepup_code_field'),
                controller: codeCtrl,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: InputDecoration(
                  labelText: '6 Haneli Step-Up Kodu',
                  hintText: '654321',
                  errorText: errorText,
                  prefixIcon: const Icon(Icons.security_outlined),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Vazgeç'),
            ),
            ElevatedButton(
              key: const Key('siem_stepup_confirm_btn'),
              onPressed: () {
                final ok = ref
                    .read(siemZeroTrustProvider.notifier)
                    .verifyStepUpCode(codeCtrl.text);
                if (!ok) {
                  setDialogState(() {
                    errorText = 'Geçerli 6 haneli sayısal kod girin.';
                  });
                  return;
                }
                ref.read(auditLogProvider.notifier).record(
                      action: AuditAction.zeroTrustStepUpVerified,
                      actorName: 'Bakanlık Güvenlik Operatörü',
                      actorRole: 'ministry',
                      targetId: 'SIEM_ZERO_TRUST',
                      detail: 'SIEM paneli Step-Up doğrulaması tamamlandı.',
                    );
                Navigator.of(ctx).pop(true);
              },
              child: const Text('Doğrula'),
            ),
          ],
        ),
      ),
    );
    codeCtrl.dispose();

    if (verified == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppTheme.successGreen,
          content: Text('Zero-Trust Step-Up doğrulaması 15 dakika için aktif.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeThreats = ref.watch(
      siemZeroTrustProvider.select((s) => s.activeThreatCount),
    );
    final quarantinedCount = ref.watch(
      siemZeroTrustProvider.select((s) => s.quarantinedCount),
    );
    final compliancePercent = ref.watch(
      siemZeroTrustProvider.select((s) => s.zeroTrustCompliancePercent),
    );
    final blocked24h = ref.watch(
      siemZeroTrustProvider.select((s) => s.blockedAttempts24h),
    );
    final isStepUpValid = ref.watch(
      siemZeroTrustProvider.select((s) => s.isStepUpValid),
    );
    final events = ref.watch(siemZeroTrustProvider.select((s) => s.events));
    final policies = ref.watch(
      siemZeroTrustProvider.select((s) => s.policies),
    );

    final filteredEvents =
        SiemZeroTrustNotifier.filterBySeverity(events, _severityFilter);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE5DCE0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.darkNavy.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.shield_outlined,
                      color: AppTheme.darkNavy,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ulusal Siber Güvenlik (SIEM & Zero-Trust)',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.darkNavy,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Gerçek zamanlı tehdit korelasyonu, IP/oturum karantina ve En Az Ayrıcalık (Least Privilege) denetimi.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.slateMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _SecurityKpiCard(
                    label: 'Aktif Tehdit',
                    value: '$activeThreats',
                    color: activeThreats > 0
                        ? AppTheme.primaryRed
                        : AppTheme.successGreen,
                  ),
                  _SecurityKpiCard(
                    label: 'Karantina Oturum',
                    value: '$quarantinedCount',
                    color: AppTheme.primaryRedDark,
                  ),
                  _SecurityKpiCard(
                    label: 'Zero-Trust Uyum',
                    value: '%$compliancePercent',
                    color: AppTheme.successGreen,
                  ),
                  _SecurityKpiCard(
                    label: '24s Engellenen',
                    value: '$blocked24h',
                    color: AppTheme.darkNavy,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isStepUpValid
                      ? const Color(0xFFECFDF3)
                      : const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isStepUpValid
                        ? const Color(0xFFBBF7D0)
                        : const Color(0xFFFED7AA),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      isStepUpValid
                          ? Icons.verified_user
                          : Icons.gpp_maybe_outlined,
                      color: isStepUpValid
                          ? AppTheme.successGreen
                          : AppTheme.warningAmber,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        isStepUpValid
                            ? 'Zero-Trust Step-Up Oturumu Doğrulandı (15 dk geçerli).'
                            : 'Kritik müdahaleler için Zero-Trust Step-Up doğrulaması önerilir.',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.darkNavy,
                        ),
                      ),
                    ),
                    if (!isStepUpValid)
                      TextButton(
                        key: const Key('siem_step_up_btn'),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                        onPressed: _openStepUpDialog,
                        child: const Text('Step-Up Doğrula'),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Canlı SIEM Güvenlik Olay Akışı',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.darkNavy,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    key: const Key('siem_filter_all'),
                    label: const Text('Tümü'),
                    selected: _severityFilter == null,
                    selectedColor: AppTheme.primaryRed,
                    labelStyle: TextStyle(
                      color: _severityFilter == null
                          ? Colors.white
                          : AppTheme.darkNavy,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                    onSelected: (_) => setState(() => _severityFilter = null),
                  ),
                  for (final sev in SiemSeverity.values)
                    ChoiceChip(
                      key: Key('siem_filter_${sev.name}'),
                      label: Text(sev.label),
                      selected: _severityFilter == sev,
                      selectedColor: AppTheme.primaryRed,
                      labelStyle: TextStyle(
                        color: _severityFilter == sev
                            ? Colors.white
                            : AppTheme.darkNavy,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                      onSelected: (_) => setState(() => _severityFilter = sev),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              for (final event in filteredEvents)
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDFBFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE5DCE0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: _severityColor(event.severity)
                                  .withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              '${event.severity.label.toUpperCase()} • ${event.id}',
                              style: TextStyle(
                                color: _severityColor(event.severity),
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            event.status.label,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: event.status == SiemEventStatus.active
                                  ? AppTheme.primaryRed
                                  : AppTheme.slateMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        event.category.label,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.darkNavy,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        event.summary,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppTheme.slateMuted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Kaynak IP (Maskeli): ${event.sourceIpMasked} • Aktör: ${event.actorMasked} • Hedef: ${event.targetModule}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.darkNavy,
                        ),
                      ),
                      if (event.status == SiemEventStatus.active) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ElevatedButton.icon(
                              key: Key('siem_quarantine_${event.id}'),
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size(48, 48),
                                backgroundColor: AppTheme.primaryRedDark,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () {
                                final ok = ref
                                    .read(siemZeroTrustProvider.notifier)
                                    .quarantineEvent(event.id);
                                if (ok) {
                                  ref.read(auditLogProvider.notifier).record(
                                        action:
                                            AuditAction.siemSessionQuarantined,
                                        actorName: 'Bakanlık Güvenlik Operatörü',
                                        actorRole: 'ministry',
                                        targetId: event.id,
                                        detail:
                                            '${event.sourceIpMasked} oturumu SIEM üzerinden karantinaya alındı.',
                                      );
                                }
                              },
                              icon: const Icon(Icons.block, size: 16),
                              label: const Text('Oturumu / IP Karantinaya Al'),
                            ),
                            OutlinedButton(
                              key: Key('siem_dismiss_${event.id}'),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(48, 48),
                              ),
                              onPressed: () {
                                ref
                                    .read(siemZeroTrustProvider.notifier)
                                    .dismissEvent(event.id);
                              },
                              child: const Text('Yanlış Pozitif'),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE5DCE0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Zero-Trust En Az Ayrıcalık (Least Privilege) RBAC Matrisi',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.darkNavy,
                ),
              ),
              const SizedBox(height: 10),
              for (final rule in policies)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            rule.roleLabel,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.darkNavy,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            'Oturum TTL: ${rule.sessionTtlMinutes} dk',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.successGreen,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'İzinli: ${rule.allowedScopes.join(', ')}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.slateMuted,
                        ),
                      ),
                      Text(
                        'Kısıtlı: ${rule.restrictedScopes.join(', ')}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.primaryRedDark,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SecurityKpiCard extends StatelessWidget {
  const _SecurityKpiCard({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 130),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: AppTheme.darkNavy,
            ),
          ),
        ],
      ),
    );
  }
}
