import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/audit_log.dart';
import '../../../core/security/privacy_masker.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../../hemovigilance/models/cold_chain_models.dart';
import '../../hemovigilance/providers/cold_chain_provider.dart';
import '../../hemovigilance/widgets/cold_chain_monitor_card.dart';
import '../../ministry/services/roi_economy_service.dart';
import '../../ministry/widgets/asos_afad_bridge_card.dart';
import '../../ministry/widgets/bi_report_card.dart';
import '../../ministry/widgets/irdp_rare_network_panel.dart';
import '../../ministry/widgets/live_transfer_tracker_card.dart';
import '../../ministry/widgets/roi_economy_card.dart';
import '../../donor/widgets/platelet_vigil_calendar_panel.dart';
import '../../request/models/blood_request_model.dart';
import '../../request/providers/emergency_request_provider.dart';
import '../models/hospital_models.dart';
import '../providers/hospital_provider.dart';
import '../services/medula_sut_service.dart';
import '../widgets/bedside_verification_sheet.dart';
import '../widgets/component_calculator_card.dart';
import '../widgets/fefo_inventory_card.dart';
import '../widgets/genotypic_matching_panel.dart';
import '../widgets/iso15189_calibration_panel.dart';
import '../widgets/lookback_recall_panel.dart';
import '../widgets/medula_billing_card.dart';
import '../widgets/reaction_report_sheet.dart';
import '../widgets/resource_consumable_panel.dart';
import '../widgets/surgery_exchange_panel.dart';
import '../widgets/autologous_donation_panel.dart';

const _departments = <String>[
  'Acil Servis (Kırmızı Alan)',
  'Kalp ve Damar Cerrahisi',
  'Yoğun Bakım Ünitesi',
  'Hematoloji Servisi',
  'Kadın Doğum & Ameliyathane',
];

const _bloodGroups = <String>['0-', '0+', 'A-', 'A+', 'B-', 'B+', 'AB-', 'AB+'];

/// Hastane / Hekim Portalı:
/// - Hasta barkodu / protokol no ile doğrulanmış acil kan istemi oluşturma
/// - Hastane içi kan stoku takibi ve hızlı ünite güncelleme
/// - Çapraz eşleştirme (Cross-Match) durum yönetimi
class HospitalPortalPage extends ConsumerWidget {
  const HospitalPortalPage({super.key});

  Color _statusColor(CrossMatchStatus status) {
    switch (status) {
      case CrossMatchStatus.pending:
        return AppTheme.warningAmber;
      case CrossMatchStatus.compatible:
        return const Color(0xFF1D4ED8);
      case CrossMatchStatus.incompatible:
        return AppTheme.primaryRedDark;
      case CrossMatchStatus.readyForTransfusion:
        return AppTheme.successGreen;
    }
  }

  Future<void> _openNewOrderSheet(BuildContext context, WidgetRef ref) async {
    final formKey = GlobalKey<FormState>();
    final protocolCtrl = TextEditingController(text: 'PRT-2026-');
    final patientCtrl = TextEditingController();
    var selectedDept = _departments.first;
    var selectedBlood = '0-';
    var units = 2;
    var isCritical = true;

    final created = await showModalBottomSheet<HospitalBloodOrder>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFD6CDD4),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Doğrulanmış Acil Kan İstemi Oluştur',
                      style:
                          TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Hasta adı KVKK gereği sistemde otomatik maskelenerek (ör. A*** Y***) saklanır.',
                      style:
                          TextStyle(fontSize: 12, color: AppTheme.slateMuted),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      key: const Key('hospital_protocol_field'),
                      controller: protocolCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Hasta Barkod / Protokol No',
                        hintText: 'PRT-2026-9041',
                        prefixIcon: Icon(Icons.qr_code_2_outlined),
                      ),
                      validator: (v) {
                        if ((v ?? '').trim().length < 6) {
                          return 'Geçerli protokol/barkod numarası giriniz.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      key: const Key('hospital_patient_field'),
                      controller: patientCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Hasta Adı Soyadı (Otomatik Maskelenir)',
                        hintText: 'Örn. Ali Yılmaz',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: (v) {
                        if ((v ?? '').trim().length < 2) {
                          return 'Hasta bilgisi giriniz.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      value: selectedDept,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Talep Eden Birim / Servis',
                        prefixIcon: Icon(Icons.local_hospital_outlined),
                      ),
                      items: [
                        for (final d in _departments)
                          DropdownMenuItem(value: d, child: Text(d)),
                      ],
                      onChanged: (v) {
                        if (v != null) setModalState(() => selectedDept = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Kan Grubu',
                      style:
                          TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final bg in _bloodGroups)
                          ChoiceChip(
                            label: Text(bg),
                            selected: selectedBlood == bg,
                            selectedColor: AppTheme.primaryRed,
                            labelStyle: TextStyle(
                              color: selectedBlood == bg
                                  ? Colors.white
                                  : AppTheme.darkNavy,
                              fontWeight: FontWeight.w800,
                            ),
                            onSelected: (_) =>
                                setModalState(() => selectedBlood = bg),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Text(
                          'Ünite Sayısı:',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          onPressed: units > 1
                              ? () => setModalState(() => units--)
                              : null,
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        Text(
                          '$units Ünite',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        IconButton(
                          onPressed: units < 10
                              ? () => setModalState(() => units++)
                              : null,
                          icon: const Icon(Icons.add_circle_outline),
                        ),
                        const Spacer(),
                        FilterChip(
                          label: const Text('Kritik'),
                          selected: isCritical,
                          selectedColor: AppTheme.primaryRed,
                          checkmarkColor: Colors.white,
                          labelStyle: TextStyle(
                            color:
                                isCritical ? Colors.white : AppTheme.darkNavy,
                            fontWeight: FontWeight.w700,
                          ),
                          onSelected: (v) =>
                              setModalState(() => isCritical = v),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    ElevatedButton.icon(
                      key: const Key('hospital_submit_order_button'),
                      onPressed: () {
                        if (!formKey.currentState!.validate()) return;
                        final order = ref
                            .read(hospitalPortalProvider.notifier)
                            .createVerifiedOrder(
                              protocolNo: protocolCtrl.text,
                              patientFullName: patientCtrl.text,
                              department: selectedDept,
                              bloodGroup: selectedBlood,
                              units: units,
                              isCritical: isCritical,
                            );
                        Navigator.of(ctx).pop(order);
                      },
                      icon: const Icon(Icons.verified_outlined),
                      label: const Text('İstemi Doğrula ve Cross-Match Başlat'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    protocolCtrl.dispose();
    patientCtrl.dispose();

    if (created != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.successGreen,
          content: Text(
            'Doğrulanmış istem oluşturuldu (${created.protocolNo} • ${created.unitBarcode})',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(hospitalPortalProvider);
    final moderation = ref.watch(requestModerationProvider);
    final auditLogs = ref.watch(auditLogProvider);
    final safetyReports = ref.watch(postDonationSafetyProvider).reports;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Üst Kurumsal Hastane Banner
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF6B0B1D), Color(0xFF2B040C)],
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0x33FF4D64),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.local_hospital_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Hastane / Hekim Transfüzyon Portalı',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            state.hospitalName,
                            style: const TextStyle(
                              color: Color(0xFFEAD4D9),
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _kpiBadge(
                      'Onay Bekleyen',
                      '${moderation.pendingRequests.length}',
                    ),
                    _kpiBadge('Aktif İstem', '${state.orders.length}'),
                    _kpiBadge(
                      'Cross-Match Bekleyen',
                      '${state.pendingCrossMatchCount}',
                    ),
                    _kpiBadge('Transfüzyona Hazır', '${state.readyCount}'),
                    _kpiBadge('Kritik Stok Grubu', '${state.criticalStockCount}'),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    ElevatedButton.icon(
                      key: const Key('hospital_new_order_button'),
                      onPressed: () => _openNewOrderSheet(context, ref),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppTheme.primaryRed,
                      ),
                      icon: const Icon(Icons.add_circle_outline),
                      label: const Text('Protokol No ile Doğrulanmış İstem Aç'),
                    ),
                    OutlinedButton.icon(
                      key: const Key('hospital_reaction_report_btn'),
                      onPressed: () => showTransfusionReactionSheet(
                        context,
                        ref,
                        hospitalName: state.hospitalName,
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Color(0x99FFFFFF)),
                      ),
                      icon: const Icon(Icons.assignment_late_outlined),
                      label: const Text('Reaksiyon Bildir (Hemovijilans)'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // İki Aşamalı Hastane Onayı Kuyruğu (Gelen Vatandaş Talepleri)
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Gelen Vatandaş Talepleri — Hastane Onay Kuyruğu (Pending)',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.warningAmber.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '${moderation.pendingRequests.length} Bekliyor',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.warningAmber,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (moderation.pendingRequests.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(14),
                child: Text(
                  'Onay bekleyen vatandaş kan talebi bulunmuyor. Yeni başvurular doğrudan yayına alınmaz, önce bu kuyruğa düşer.',
                  style: TextStyle(fontSize: 13, color: AppTheme.slateMuted),
                ),
              ),
            )
          else
            for (final req in moderation.pendingRequests)
              Card(
                key: Key('pending_request_card_${req.id}'),
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 20,
                            backgroundColor: const Color(0xFFFDECEE),
                            child: Text(
                              req.bloodGroup,
                              style: const TextStyle(
                                color: AppTheme.primaryRed,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${req.hospitalName} • ${req.department}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                  ),
                                ),
                                Text(
                                  'Protokol: ${PrivacyMasker.maskProtocolNo(req.protocolNo)} • ${req.unitsNeeded} Ünite • Başvuran: ${req.requesterNameMasked ?? 'V*** K***'}',
                                  style: const TextStyle(
                                    fontSize: 12,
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
                              color: AppTheme.warningAmber.withOpacity(0.14),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: const Text(
                              'Pending',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.warningAmber,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ElevatedButton.icon(
                            key: Key('approve_pending_btn_${req.id}'),
                            onPressed: () {
                              final approved = ref
                                  .read(requestModerationProvider.notifier)
                                  .approvePendingRequest(req.id);
                              if (approved != null && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    backgroundColor: AppTheme.successGreen,
                                    content: Text(
                                      '${approved.bloodGroup} talebi "Doğrulanmış Kurumsal Talep" rozetiyle yayına alındı.',
                                    ),
                                  ),
                                );
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.successGreen,
                              foregroundColor: Colors.white,
                            ),
                            icon: const Icon(Icons.verified_outlined, size: 18),
                            label: const Text('Onayla ve Yayına Al'),
                          ),
                          OutlinedButton.icon(
                            key: Key('reject_pending_btn_${req.id}'),
                            onPressed: () {
                              final rejected = ref
                                  .read(requestModerationProvider.notifier)
                                  .rejectPendingRequest(req.id);
                              if (rejected != null && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    backgroundColor: AppTheme.primaryRedDark,
                                    content: Text(
                                      'Talep reddedildi ve Audit Log\'a kaydedildi.',
                                    ),
                                  ),
                                );
                              }
                            },
                            icon: const Icon(Icons.close, size: 18),
                            label: const Text('Reddet'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

          const SizedBox(height: 16),

          // Yayındaki Doğrulanmış Talepler: 24s TTL Yenileme & Şüpheli Bildirim
          const Text(
            'Yayındaki Doğrulanmış Talepler (24 Saat TTL & Güvenlik)',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          for (final vReq in moderation.verifiedRequests.take(4))
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: Padding(
                padding: const EdgeInsets.all(12),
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
                            color: AppTheme.successGreen.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'Doğrulanmış Kurumsal Talep',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.successGreen,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${vReq.bloodGroup} • ${vReq.hospitalName}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        OutlinedButton.icon(
                          key: Key('renew_ttl_btn_${vReq.id}'),
                          onPressed: () {
                            ref
                                .read(requestModerationProvider.notifier)
                                .renewRequestTtl(vReq.id);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  backgroundColor: AppTheme.successGreen,
                                  content: Text(
                                    'Talebin 24 saatlik TTL süresi yenilendi ve Audit Log\'a kaydedildi.',
                                  ),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.update, size: 16),
                          label: const Text('24 Saat Yenile (TTL)'),
                        ),
                        TextButton.icon(
                          key: Key('hospital_report_btn_${vReq.id}'),
                          onPressed: () {
                            try {
                              final updated = ref
                                  .read(requestModerationProvider.notifier)
                                  .reportSuspiciousRequest(requestId: vReq.id);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    backgroundColor: updated.verificationStatus ==
                                            RequestVerificationStatus
                                                .hiddenSuspicious
                                        ? AppTheme.primaryRedDark
                                        : AppTheme.warningAmber,
                                    content: Text(
                                      updated.verificationStatus ==
                                              RequestVerificationStatus
                                                  .hiddenSuspicious
                                          ? '3 rapora ulaşan talep otomatik gizlendi.'
                                          : 'Şüpheli talep bildirildi (${updated.reportCount}/3).',
                                    ),
                                  ),
                                );
                              }
                            } on RequestPolicyException catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(e.message)),
                                );
                              }
                            }
                          },
                          icon: const Icon(
                            Icons.flag_outlined,
                            size: 16,
                            color: AppTheme.primaryRedDark,
                          ),
                          label: const Text(
                            'Şüpheli Talep Bildir',
                            style: TextStyle(color: AppTheme.primaryRedDark),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

          const SizedBox(height: 16),

          // Cross-Match ve Doğrulanmış İstemler
          const Text(
            'Doğrulanmış Kan İstemleri & Çapraz Eşleştirme (Cross-Match)',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          for (final order in state.orders)
            Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: const Color(0xFFFDECEE),
                          child: Text(
                            order.bloodGroup,
                            style: const TextStyle(
                              color: AppTheme.primaryRed,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${PrivacyMasker.maskProtocolNo(order.protocolNo)} • ${order.patientMaskedName}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14.5,
                                ),
                              ),
                              Text(
                                '${order.department} • ${order.units} Ünite • ${order.unitBarcode}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.slateMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: _statusColor(order.crossMatchStatus)
                                .withOpacity(0.12),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            order.crossMatchStatus.label,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: _statusColor(order.crossMatchStatus),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (order.pastReactions.isNotEmpty ||
                        order.detectedAntibodies.isNotEmpty) ...[
                      Container(
                        key: Key('antibody_panel_${order.id}'),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: order.hasAntibodyConflict
                              ? const Color(0xFFFEF2F2)
                              : const Color(0xFFFFFBEB),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: order.hasAntibodyConflict
                                ? AppTheme.primaryRedDark
                                : AppTheme.warningAmber,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (order.pastReactions.isNotEmpty)
                              Text(
                                'Geçmiş Reaksiyon: ${order.pastReactions.join(', ')}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.darkNavy,
                                ),
                              ),
                            if (order.detectedAntibodies.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  'Antikor Profili: ${order.detectedAntibodies.join(', ')}',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.primaryRedDark,
                                  ),
                                ),
                              ),
                            if (order.hasAntibodyConflict)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.lock_outline,
                                      size: 16,
                                      color: AppTheme.primaryRedDark,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        'GÜVENLİK KİLİDİ: ${order.conflictingAntigens.join(', ')} uyumsuzluğu nedeniyle "Transfüzyona Hazır" engellendi.',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                          color: AppTheme.primaryRedDark,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final st in CrossMatchStatus.values)
                          ChoiceChip(
                            label: Text(
                              st.label,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: order.crossMatchStatus == st
                                    ? Colors.white
                                    : AppTheme.darkNavy,
                              ),
                            ),
                            selected: order.crossMatchStatus == st,
                            selectedColor: _statusColor(st),
                            onSelected: (_) {
                              final ok = ref
                                  .read(hospitalPortalProvider.notifier)
                                  .updateCrossMatchStatus(order.id, st);
                              if (!ok &&
                                  st == CrossMatchStatus.readyForTransfusion) {
                                final user = ref.read(authProvider).user;
                                ref.read(auditLogProvider.notifier).record(
                                      action: AuditAction.antibodyLockTriggered,
                                      actorName:
                                          user?.fullName ?? 'Kan Bankası Uzmanı',
                                      actorRole: user?.role.name ?? 'hospital',
                                      targetId: order.protocolNo,
                                      detail:
                                          'Antikor uyumsuzluğu (${order.conflictingAntigens.join(', ')}) nedeniyle onay kilitlendi.',
                                    );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    backgroundColor: AppTheme.primaryRedDark,
                                    content: Text(
                                      'Güvenlik Kilidi: Antikor uyumsuzluğu olan ünite Transfüzyona Hazır yapılamaz!',
                                    ),
                                  ),
                                );
                              }
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton.icon(
                        key: Key('bedside_verify_open_${order.id}'),
                        onPressed: () => showBedsideVerificationSheet(
                          context,
                          order: order,
                        ),
                        icon: const Icon(Icons.qr_code_scanner, size: 18),
                        label: const Text('Hasta Başı Doğrulama'),
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (order.eSignature != null)
                      Container(
                        key: Key('esignature_stamp_${order.id}'),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFECFDF5),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppTheme.successGreen),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.verified_user,
                                size: 18, color: AppTheme.successGreen),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                order.eSignature!.stampText,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF065F46),
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Align(
                        alignment: Alignment.centerRight,
                        child: OutlinedButton.icon(
                          key: Key('esignature_btn_${order.id}'),
                          onPressed: () {
                            final user = ref.read(authProvider).user;
                            final doctorName = user?.fullName ?? 'Dr. Yetkili Hekim';
                            final stamp = ref
                                .read(hospitalPortalProvider.notifier)
                                .applyElectronicSignature(
                                  order.id,
                                  doctorName: doctorName,
                                  newStatus:
                                      order.crossMatchStatus == CrossMatchStatus.pending
                                          ? CrossMatchStatus.readyForTransfusion
                                          : null,
                                );
                            ref.read(auditLogProvider.notifier).record(
                                  action: AuditAction.electronicSignatureApplied,
                                  actorName: doctorName,
                                  actorRole: user?.role.apiValue ?? 'hospital',
                                  targetId: order.protocolNo,
                                  detail: stamp.stampText,
                                );
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: AppTheme.successGreen,
                                content: Text(stamp.stampText),
                              ),
                            );
                          },
                          icon: const Icon(Icons.draw_outlined, size: 17),
                          label: const Text('5070 e-İmza ile Onayla (Simülasyon)'),
                        ),
                      ),
                  ],
                ),
              ),
            ),

          const SizedBox(height: 12),
          // Hastane İçi Kan Stoku
          const Text(
            'Hastane İçi Kan Bankası Stoku',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, box) {
              final cols = box.maxWidth >= 900
                  ? 4
                  : box.maxWidth >= 560
                      ? 2
                      : 1;
              final w = (box.maxWidth - (cols - 1) * 10) / cols;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final s in state.stocks)
                    SizedBox(
                      width: w,
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: s.isCritical
                                    ? const Color(0xFFFDECEE)
                                    : const Color(0xFFECFDF3),
                                child: Text(
                                  s.bloodGroup,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: s.isCritical
                                        ? AppTheme.primaryRed
                                        : AppTheme.successGreen,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${s.availableUnits} Ünite Mevcut',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                    Text(
                                      'Rezerve: ${s.reservedUnits} • Eşik: ${s.criticalThreshold}',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppTheme.slateMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: '1 Ünite Ekle',
                                onPressed: () => ref
                                    .read(hospitalPortalProvider.notifier)
                                    .adjustStock(s.bloodGroup, 1),
                                icon: const Icon(
                                  Icons.add_circle_outline,
                                  color: AppTheme.primaryRed,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          // FEFO Stok Sıralaması, ISBT 128 & Hastaneler Arası Acil Transfer
          const FefoInventoryCard(),
          const SizedBox(height: 20),
          // Kan Bileşeni İhtiyaç Hesaplayıcı (Klinik Karar Destek)
          const ComponentCalculatorCard(),
          const SizedBox(height: 20),
          // Canlı Acil Transfer Takibi (Özet)
          const LiveTransferTrackerCard(compact: true),
          const SizedBox(height: 20),
          // Kurumsal BI Raporlama (PDF / CSV)
          BiReportCard(
            institutionName: state.hospitalName,
            isMinistry: false,
          ),
          const SizedBox(height: 20),
          // Soğuk Zincir Sıcaklık Takip Grafiği & İhlal Alarmı
          const ColdChainMonitorCard(
            portalLabel: 'Hastane Transfüzyon Merkezi',
          ),
          const SizedBox(height: 20),
          // Bağış Sonrası 24s Yan Etki & Tıbbi Güvenlik Bildirimleri
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Bağış Sonrası Yan Etki Bildirimleri (Tıbbi Güvenlik)',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ),
              if (safetyReports.isNotEmpty)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryRed.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '${safetyReports.length} Kayıt',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primaryRed,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Card(
            key: const Key('hospital_post_donation_reports_card'),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: safetyReports.isEmpty
                  ? const Text(
                      'Son 24 saat içinde donörlerden iletilen yan etki bildirimi bulunmuyor.',
                      style:
                          TextStyle(fontSize: 12.5, color: AppTheme.slateMuted),
                    )
                  : Column(
                      children: [
                        for (final r in safetyReports.take(5))
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              r.severity == PostDonationSeverity.urgent
                                  ? Icons.emergency
                                  : Icons.monitor_heart_outlined,
                              color: r.isWellnessOnly
                                  ? AppTheme.successGreen
                                  : AppTheme.primaryRed,
                            ),
                            title: Text(
                              '${r.donorNameMasked} (${r.bloodGroup}) • ${r.severity.label}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                            subtitle: Text(
                              '${r.symptoms.map((s) => s.label).join(", ")}${r.note.isNotEmpty ? " — ${r.note}" : ""}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            trailing: r.reviewedByHospital
                                ? const Icon(
                                    Icons.check_circle,
                                    color: AppTheme.successGreen,
                                  )
                                : TextButton(
                                    onPressed: () => ref
                                        .read(postDonationSafetyProvider.notifier)
                                        .markReviewed(r.id),
                                    child: const Text('İncelendi'),
                                  ),
                          ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 20),
          // 112 ASOS & AFAD Ön Hazırlık Köprüsü + ROI & MEDULA SUT Özeti
          const AsosAfadBridgeCard(isHospitalPortal: true),
          const SizedBox(height: 12),
          RoiEconomyCard(
            summary: RoiEconomyService.computeSummary(
              isHospitalScope: true,
              hospitalName: state.hospitalName,
              extraExchangeUnits: state.readyCount * 3,
            ),
          ),
          const SizedBox(height: 12),
          MedulaBillingCard(
            summary: MedulaSutService.buildMonthlySummary(
              readyOrderCount: state.readyCount,
            ),
          ),
          const SizedBox(height: 20),
          _HospitalRndLazySection(hospitalName: state.hospitalName),
          const SizedBox(height: 20),

          // Güvenlik & Denetim Günlüğü (Audit Log)
          const Text(
            'Güvenlik & Denetim Günlüğü (Audit Log)',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Card(
            key: const Key('hospital_audit_log_card'),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: auditLogs.isEmpty
                  ? const Text(
                      'Henüz denetim kaydı yok. Talep açma, OTP, hastane onay/ret, TTL yenileme ve şüpheli bildirim aksiyonları burada anlık kaydedilir.',
                      style:
                          TextStyle(fontSize: 12.5, color: AppTheme.slateMuted),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final entry in auditLogs.take(6))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.history_edu_outlined,
                                  size: 16,
                                  color: AppTheme.primaryRed,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '[${entry.action.code}] ${entry.actorLabel} (${entry.actorRole}) • ${entry.detail}',
                                    style: const TextStyle(fontSize: 12),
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
      ),
    );
  }

  Widget _kpiBadge(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0x1CFFFFFF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0x28FFFFFF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            label,
            style: const TextStyle(color: Color(0xFFEAD4D9), fontSize: 11),
          ),
        ],
      ),
    );
  }
}

enum _HospitalRndTab {
  none,
  genotypic,
  irdp,
  lookback,
  surgeryExchange,
  plateletVigil,
  resources,
  iso15189,
  autologous,
}

/// Faz V2-11: Talasemi/Orak Hücre Genotipik Eşleştirme ve IRDP/WHO Nadir Kan Ağı
/// modüllerini yalnızca seçildiğinde (lazy-loaded) ekrana yükleyen bölüm.
class _HospitalRndLazySection extends StatefulWidget {
  const _HospitalRndLazySection({required this.hospitalName});

  final String hospitalName;

  @override
  State<_HospitalRndLazySection> createState() =>
      _HospitalRndLazySectionState();
}

class _HospitalRndLazySectionState extends State<_HospitalRndLazySection> {
  _HospitalRndTab _activeTab = _HospitalRndTab.none;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Hassas Tıp, Nadir Kan & Lookback Hemovijilans',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              key: const Key('hospital_rnd_genotypic_chip'),
              label: const Text('Talasemi & Orak Hücre (Genotipik)'),
              selected: _activeTab == _HospitalRndTab.genotypic,
              selectedColor: AppTheme.primaryRed,
              labelStyle: TextStyle(
                color: _activeTab == _HospitalRndTab.genotypic
                    ? Colors.white
                    : AppTheme.darkNavy,
                fontWeight: FontWeight.w700,
              ),
              onSelected: (selected) {
                setState(() {
                  _activeTab =
                      selected ? _HospitalRndTab.genotypic : _HospitalRndTab.none;
                });
              },
            ),
            ChoiceChip(
              key: const Key('hospital_rnd_irdp_chip'),
              label: const Text('WHO / IRDP Nadir Kan Ağı'),
              selected: _activeTab == _HospitalRndTab.irdp,
              selectedColor: AppTheme.primaryRed,
              labelStyle: TextStyle(
                color: _activeTab == _HospitalRndTab.irdp
                    ? Colors.white
                    : AppTheme.darkNavy,
                fontWeight: FontWeight.w700,
              ),
              onSelected: (selected) {
                setState(() {
                  _activeTab =
                      selected ? _HospitalRndTab.irdp : _HospitalRndTab.none;
                });
              },
            ),
            ChoiceChip(
              key: const Key('hospital_rnd_lookback_chip'),
              label: const Text('Lookback & Acil Geri Çağırma'),
              selected: _activeTab == _HospitalRndTab.lookback,
              selectedColor: AppTheme.primaryRed,
              labelStyle: TextStyle(
                color: _activeTab == _HospitalRndTab.lookback
                    ? Colors.white
                    : AppTheme.darkNavy,
                fontWeight: FontWeight.w700,
              ),
              onSelected: (selected) {
                setState(() {
                  _activeTab = selected
                      ? _HospitalRndTab.lookback
                      : _HospitalRndTab.none;
                });
              },
            ),
            ChoiceChip(
              key: const Key('hospital_rnd_exchange_chip'),
              label: const Text('Planlı Ameliyat & Takas'),
              selected: _activeTab == _HospitalRndTab.surgeryExchange,
              selectedColor: AppTheme.primaryRed,
              labelStyle: TextStyle(
                color: _activeTab == _HospitalRndTab.surgeryExchange
                    ? Colors.white
                    : AppTheme.darkNavy,
                fontWeight: FontWeight.w700,
              ),
              onSelected: (selected) {
                setState(() {
                  _activeTab = selected
                      ? _HospitalRndTab.surgeryExchange
                      : _HospitalRndTab.none;
                });
              },
            ),
            ChoiceChip(
              key: const Key('hospital_rnd_vigil_chip'),
              label: const Text('Umut Nöbeti (Trombosit)'),
              selected: _activeTab == _HospitalRndTab.plateletVigil,
              selectedColor: AppTheme.primaryRed,
              labelStyle: TextStyle(
                color: _activeTab == _HospitalRndTab.plateletVigil
                    ? Colors.white
                    : AppTheme.darkNavy,
                fontWeight: FontWeight.w700,
              ),
              onSelected: (selected) {
                setState(() {
                  _activeTab = selected
                      ? _HospitalRndTab.plateletVigil
                      : _HospitalRndTab.none;
                });
              },
            ),
            ChoiceChip(
              key: const Key('hospital_rnd_resources_chip'),
              label: const Text('Kaynak & Sarf Planlama'),
              selected: _activeTab == _HospitalRndTab.resources,
              selectedColor: AppTheme.primaryRed,
              labelStyle: TextStyle(
                color: _activeTab == _HospitalRndTab.resources
                    ? Colors.white
                    : AppTheme.darkNavy,
                fontWeight: FontWeight.w700,
              ),
              onSelected: (selected) {
                setState(() {
                  _activeTab = selected
                      ? _HospitalRndTab.resources
                      : _HospitalRndTab.none;
                });
              },
            ),
            ChoiceChip(
              key: const Key('hospital_rnd_iso15189_chip'),
              label: const Text('ISO 15189 Kalibrasyon'),
              selected: _activeTab == _HospitalRndTab.iso15189,
              selectedColor: AppTheme.primaryRed,
              labelStyle: TextStyle(
                color: _activeTab == _HospitalRndTab.iso15189
                    ? Colors.white
                    : AppTheme.darkNavy,
                fontWeight: FontWeight.w700,
              ),
              onSelected: (selected) {
                setState(() {
                  _activeTab = selected
                      ? _HospitalRndTab.iso15189
                      : _HospitalRndTab.none;
                });
              },
            ),
            ChoiceChip(
              key: const Key('hospital_rnd_autologous_chip'),
              label: const Text('Otolog Bağışlar'),
              selected: _activeTab == _HospitalRndTab.autologous,
              selectedColor: AppTheme.primaryRed,
              labelStyle: TextStyle(
                color: _activeTab == _HospitalRndTab.autologous
                    ? Colors.white
                    : AppTheme.darkNavy,
                fontWeight: FontWeight.w700,
              ),
              onSelected: (selected) {
                setState(() {
                  _activeTab = selected
                      ? _HospitalRndTab.autologous
                      : _HospitalRndTab.none;
                });
              },
            ),
          ],
        ),
        if (_activeTab == _HospitalRndTab.genotypic) ...[
          const SizedBox(height: 12),
          const GenotypicMatchingPanel(),
        ] else if (_activeTab == _HospitalRndTab.irdp) ...[
          const SizedBox(height: 12),
          IrdpRareNetworkPanel(
            actorRole: 'hospital',
            requestingHospital: widget.hospitalName,
          ),
        ] else if (_activeTab == _HospitalRndTab.lookback) ...[
          const SizedBox(height: 12),
          LookbackRecallPanel(
            actorRole: 'hospital',
            actorName: widget.hospitalName,
          ),
        ] else if (_activeTab == _HospitalRndTab.surgeryExchange) ...[
          const SizedBox(height: 12),
          SurgeryExchangePanel(
            hospitalName: widget.hospitalName,
          ),
        ] else if (_activeTab == _HospitalRndTab.plateletVigil) ...[
          const SizedBox(height: 12),
          PlateletVigilCalendarPanel(
            actorRole: 'hospital',
            hospitalName: widget.hospitalName,
          ),
        ] else if (_activeTab == _HospitalRndTab.resources) ...[
          const SizedBox(height: 12),
          ResourceConsumablePanel(
            actorRole: 'hospital',
            actorName: widget.hospitalName,
          ),
        ] else if (_activeTab == _HospitalRndTab.iso15189) ...[
          const SizedBox(height: 12),
          Iso15189CalibrationPanel(
            actorRole: 'hospital',
            actorName: widget.hospitalName,
          ),
        ] else if (_activeTab == _HospitalRndTab.autologous) ...[
          const SizedBox(height: 12),
          AutologousDonationPanel(
            hospitalName: widget.hospitalName,
            actorRole: 'hospital',
          ),
        ],
      ],
    );
  }
}
