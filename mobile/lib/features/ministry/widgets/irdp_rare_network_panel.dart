import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/audit_log.dart';
import '../../../core/theme/app_theme.dart';
import '../models/irdp_rare_network_models.dart';
import '../services/irdp_rare_network_service.dart';

/// Yalnızca Sağlık Bakanlığı / Ulusal Komuta Merkezi —
/// Gelen Nadir Kan Eskalasyonları + WHO / Uluslararası Nadir Donör Paneli (IRDP)
/// ve Kriyoprezervasyon (-80°C / -196°C) Uluslararası Stok Köprüsü.
class IrdpRareNetworkPanel extends ConsumerWidget {
  const IrdpRareNetworkPanel({
    super.key,
    required this.actorRole,
    required this.requestingHospital,
    this.actorName = 'Ulusal Komuta Yetkilisi',
  });

  final String actorRole;
  final String requestingHospital;
  final String actorName;

  Color _escalationStatusColor(RareBloodEscalationStatus status) {
    switch (status) {
      case RareBloodEscalationStatus.underMinistryReview:
        return AppTheme.warningAmber;
      case RareBloodEscalationStatus.scanningNationalStock:
        return const Color(0xFF1D4ED8);
      case RareBloodEscalationStatus.internationalProcessInitiated:
        return AppTheme.primaryRed;
      case RareBloodEscalationStatus.approvedAndDispatched:
        return AppTheme.successGreen;
    }
  }

  String _formatTimestamp(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    final s = dt.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // RBAC Arayüz Kilidi: Yalnızca MINISTRY (Bakanlık / Admin) erişebilir.
    if (!IrdpRareNetworkService.isMinistryRole(actorRole)) {
      return Card(
        key: const Key('irdp_access_denied_card'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.lock_outline,
                color: AppTheme.primaryRedDark,
                size: 24,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Yetkisiz Erişim Engellendi (Sadece Bakanlık Yetkisi)',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.primaryRedDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Uluslararası Nadir Kan Ağı (WHO / IRDP) kriyoprezervasyon stok sorgulama ve sınır ötesi acil talep oluşturma işlemleri yalnızca Sağlık Bakanlığı (MINISTRY) rolüne kilitlidir. Mevcut rol: $actorRole',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.slateMuted,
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

    final state = ref.watch(irdpRareNetworkProvider);
    final notifier = ref.read(irdpRareNetworkProvider.notifier);
    final auditLogs = ref.watch(
      auditLogProvider.select(
        (logs) => logs
            .where(
              (l) =>
                  l.action == AuditAction.rareBloodEscalationSubmitted ||
                  l.action == AuditAction.rareBloodEscalationForwardedToIrdp ||
                  l.action == AuditAction.irdpCrossBorderRequested ||
                  l.action == AuditAction.irdpRequestStatusAdvanced ||
                  l.action == AuditAction.irdpAccessDenied,
            )
            .take(5)
            .toList(),
      ),
    );
    final matching = state.matchingStocks;
    final selectedEscalation = state.selectedEscalation;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Gelen Nadir Kan Eskalasyonları Kuyruğu
        Row(
          children: [
            const Expanded(
              child: Text(
                'Gelen Nadir Kan Eskalasyonları',
                style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
              ),
            ),
            Chip(
              key: const Key('ministry_pending_escalation_badge'),
              label: Text(
                '${state.pendingEscalationCount} Bekleyen',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (state.escalations.isEmpty)
          const Card(
            key: Key('ministry_escalations_empty_card'),
            child: Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                'Hastanelerden iletilen bekleyen nadir kan eskalasyon bildirimi bulunmuyor.',
                style: TextStyle(fontSize: 12.5, color: AppTheme.slateMuted),
              ),
            ),
          )
        else
          for (final esc in state.escalations)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                key: Key('ministry_escalation_card_${esc.id}'),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: selectedEscalation?.id == esc.id
                        ? AppTheme.primaryRed
                        : AppTheme.borderLight,
                    width: selectedEscalation?.id == esc.id ? 2 : 1,
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => notifier.selectEscalation(
                    esc.id,
                    actorRole: actorRole,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${esc.id} • ${esc.phenotype.label}',
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: _escalationStatusColor(esc.status)
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                esc.status.label,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: _escalationStatusColor(esc.status),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${esc.hospitalName} • Vaka: ${esc.caseCode} • ${esc.unitsNeeded} Ünite (${esc.urgency.label})',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.slateMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          esc.clinicalJustification,
                          style: const TextStyle(fontSize: 12.5),
                        ),
                        const SizedBox(height: 10),
                        if (!esc.nationalStockExhaustedApproved)
                          OutlinedButton.icon(
                            key: Key('ministry_approve_redirect_${esc.id}'),
                            onPressed: () {
                              notifier.approveNationalStockExhausted(
                                escalationId: esc.id,
                                actorRole: actorRole,
                                actorName: actorName,
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: const Color(0xFF1D4ED8),
                                  content: Text(
                                    '${esc.id} için ulusal stok taraması tamamlandı ve uluslararası IRDP ağına yönlendirildi.',
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(
                              Icons.verified_user_outlined,
                              size: 18,
                            ),
                            label: const Text(
                              'Ulusal Stokta Yok / Uluslararası Ağa Yönlendir',
                            ),
                          )
                        else
                          Row(
                            children: [
                              const Icon(
                                Icons.check_circle_outline,
                                size: 16,
                                color: AppTheme.successGreen,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  esc.linkedIrdpCode != null
                                      ? 'Uluslararası IRDP süreci aktif (${esc.linkedIrdpCode})'
                                      : 'Ulusal stokta yok onayı verildi — Aşağıdaki merkezlerden sınır ötesi talep başlatılabilir.',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.successGreen,
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

        const SizedBox(height: 12),

        // 2. Uluslararası Nadir Kan Ağı (WHO / IRDP) Başlık & Fenotip Seçici
        Card(
          key: const Key('irdp_network_header_card'),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryRed.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.public_outlined,
                        color: AppTheme.primaryRed,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Uluslararası Nadir Kan Ağı (WHO / IRDP)',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Yalnızca Bakanlık Yetkisi • Bombay fenotipi, Rh null vb. ultra nadir gruplar için kriyoprezervasyon stok sorgulama & sınır ötesi talep',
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
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final phenotype in UltraRarePhenotype.values)
                      ChoiceChip(
                        key: Key('irdp_phenotype_${phenotype.name}'),
                        label: Text(phenotype.label),
                        selected: state.selectedPhenotype == phenotype,
                        onSelected: (_) => notifier.selectPhenotype(
                          phenotype,
                          actorRole: actorRole,
                        ),
                        selectedColor:
                            AppTheme.primaryRed.withValues(alpha: 0.14),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Kriyoprezervasyon (-80°C / -196°C) Uluslararası Stoklar (${matching.length} Merkez)',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        if (selectedEscalation != null &&
            !selectedEscalation.nationalStockExhaustedApproved) ...[
          const SizedBox(height: 6),
          Container(
            key: const Key('irdp_approval_gate_notice'),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.warningAmber.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppTheme.warningAmber.withValues(alpha: 0.4),
              ),
            ),
            child: Text(
              'Seçili eskalasyon (${selectedEscalation.id}) için sınır ötesi talep başlatmadan önce yukarıdan "Ulusal Stokta Yok / Uluslararası Ağa Yönlendir" adımını onaylayın.',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppTheme.warningAmber,
              ),
            ),
          ),
        ],
        const SizedBox(height: 8),
        for (final bank in matching)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Card(
              key: Key('irdp_bank_${bank.id}'),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${bank.centerName} • ${bank.country}',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Chip(
                          label: Text(
                            '${bank.frozenUnits} Ünite (${bank.storageTempCelsius}°C)',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'ISBT Kodu: ${bank.phenotype.isbtCode} • Çözünme + Sınır Ötesi Lojistik: ~${bank.thawAndTransitHours} saat',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.slateMuted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Builder(
                      builder: (context) {
                        final requiresApprovalFirst =
                            selectedEscalation != null &&
                                !selectedEscalation
                                    .nationalStockExhaustedApproved;
                        final canRequest =
                            bank.frozenUnits > 0 && !requiresApprovalFirst;
                        final targetUnits = selectedEscalation != null &&
                                selectedEscalation.phenotype == bank.phenotype
                            ? selectedEscalation.unitsNeeded
                                .clamp(1, bank.frozenUnits)
                            : 1;
                        return ElevatedButton.icon(
                          key: Key('irdp_request_btn_${bank.id}'),
                          onPressed: !canRequest
                              ? null
                              : () {
                                  try {
                                    final req =
                                        notifier.createCrossBorderRequest(
                                      sourceBank: bank,
                                      units: targetUnits,
                                      requestingHospital:
                                          selectedEscalation?.hospitalName ??
                                              requestingHospital,
                                      actorRole: actorRole,
                                      actorName: actorName,
                                      escalationId: selectedEscalation?.id,
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        backgroundColor: AppTheme.successGreen,
                                        content: Text(
                                          'IRDP Sınır Ötesi Talep oluşturuldu: ${req.irdpCode}',
                                        ),
                                      ),
                                    );
                                  } on Exception catch (e) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        backgroundColor:
                                            AppTheme.primaryRedDark,
                                        content: Text(e.toString()),
                                      ),
                                    );
                                  }
                                },
                          icon: const Icon(
                            Icons.flight_takeoff_outlined,
                            size: 18,
                          ),
                          label: Text(
                            'Sınır Ötesi Acil Talep Oluştur ($targetUnits Ünite)',
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (state.requests.isNotEmpty) ...[
          const SizedBox(height: 10),
          const Text(
            'Aktif Sınır Ötesi IRDP Talepleri',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          for (final req in state.requests)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                key: Key('irdp_req_${req.irdpCode}'),
                child: ListTile(
                  leading: const Icon(
                    Icons.ac_unit_outlined,
                    color: AppTheme.primaryRed,
                  ),
                  title: Text(
                    '${req.irdpCode} • ${req.phenotype.label}',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  subtitle: Text(
                    '${req.sourceBankName} → ${req.requestingHospital}'
                    '${req.caseCode != null ? ' (Vaka: ${req.caseCode})' : ''}'
                    '\nDurum: ${req.status.label}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: req.status == IrdpRequestStatus.dispatched
                      ? const Icon(
                          Icons.check_circle,
                          color: AppTheme.successGreen,
                        )
                      : TextButton(
                          key: Key('irdp_advance_btn_${req.irdpCode}'),
                          onPressed: () => notifier.advanceRequestStatus(
                            req.irdpCode,
                            actorRole: actorRole,
                            actorName: actorName,
                          ),
                          child: const Text('İlerlet'),
                        ),
                ),
              ),
            ),
        ],
        if (auditLogs.isNotEmpty) ...[
          const SizedBox(height: 10),
          const Text(
            'Güvenlik & Denetim Günlüğü (IRDP / Eskalasyon)',
            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Card(
            key: const Key('ministry_irdp_audit_log_card'),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final entry in auditLogs)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        '[${_formatTimestamp(entry.timestamp)}] [${entry.action.code}] ${entry.actorLabel} (${entry.actorRole}) • ${entry.detail}',
                        style: const TextStyle(fontSize: 11.5),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
