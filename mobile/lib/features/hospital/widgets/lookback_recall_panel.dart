import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/audit_log.dart';
import '../../../core/theme/app_theme.dart';
import '../../ministry/services/siem_zerotrust_service.dart';
import '../models/lookback_recall_models.dart';
import '../services/lookback_recall_service.dart';

/// Faz V2-12: Geriye Dönük İzleme (Lookback) ve Acil Geri Çağırma (Recall) Paneli.
/// Hastane Portalı ve Komuta Merkezi'nde lazy-loaded olarak yüklenir.
class LookbackRecallPanel extends ConsumerStatefulWidget {
  const LookbackRecallPanel({
    super.key,
    required this.actorRole,
    required this.actorName,
  });

  final String actorRole;
  final String actorName;

  @override
  ConsumerState<LookbackRecallPanel> createState() =>
      _LookbackRecallPanelState();
}

class _LookbackRecallPanelState extends ConsumerState<LookbackRecallPanel> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  String? _selectedCaseId;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Color _statusColor(ComponentTraceStatus status) {
    switch (status) {
      case ComponentTraceStatus.inStock:
        return AppTheme.warningAmber;
      case ComponentTraceStatus.transferred:
        return const Color(0xFF1D4ED8);
      case ComponentTraceStatus.transfused:
        return AppTheme.primaryRed;
      case ComponentTraceStatus.quarantined:
        return AppTheme.primaryRedDark;
      case ComponentTraceStatus.disposed:
        return AppTheme.slateMuted;
    }
  }

  Future<bool> _ensureZeroTrustStepUp() async {
    final isValid = ref.read(
      siemZeroTrustProvider.select((s) => s.isStepUpValid),
    );
    if (isValid) return true;

    final codeCtrl = TextEditingController(text: '654321');
    String? errorText;

    final verified = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.verified_user_outlined, color: AppTheme.primaryRed),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Zero-Trust Step-Up Doğrulaması',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Acil Geri Çağırma (Recall) başlatmak için 6 haneli tek kullanımlık güvenlik/e-İmza kodunuzu onaylayın.',
                style: TextStyle(fontSize: 12.5, color: AppTheme.slateMuted),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('lookback_stepup_code_field'),
                controller: codeCtrl,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: InputDecoration(
                  labelText: '6 Haneli Doğrulama Kodu',
                  hintText: '654321',
                  errorText: errorText,
                  prefixIcon: const Icon(Icons.lock_outline),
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
              key: const Key('lookback_stepup_confirm_btn'),
              onPressed: () {
                final ok = ref
                    .read(siemZeroTrustProvider.notifier)
                    .verifyStepUpCode(codeCtrl.text);
                if (!ok) {
                  setDialogState(() {
                    errorText = '6 haneli sayısal kod girilmelidir.';
                  });
                  return;
                }
                ref.read(auditLogProvider.notifier).record(
                      action: AuditAction.zeroTrustStepUpVerified,
                      actorName: widget.actorName,
                      actorRole: widget.actorRole,
                      targetId: 'ZERO_TRUST_STEP_UP',
                      detail: 'Lookback Recall öncesi Step-Up OTP doğrulandı.',
                    );
                Navigator.of(ctx).pop(true);
              },
              child: const Text('Doğrula ve Devam Et'),
            ),
          ],
        ),
      ),
    );
    codeCtrl.dispose();
    return verified == true;
  }

  Future<void> _openDonorDeferralModal(LookbackDonorCase selectedCase) async {
    final isPermanentDefault = selectedCase.riskType == LookbackRiskType.hbv ||
        selectedCase.riskType == LookbackRiskType.hcv ||
        selectedCase.riskType == LookbackRiskType.hiv;
    var deferralType = isPermanentDefault
        ? DonorDeferralType.permanent
        : DonorDeferralType.temporary;
    var temporaryMonths = 6;
    var quarantineAllUnits = true;
    final reasonCtrl = TextEditingController(text: selectedCase.riskType.label);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final previewUntil = DateTime(
            DateTime.now().year,
            DateTime.now().month + temporaryMonths,
            DateTime.now().day,
          );
          final untilStr =
              '${previewUntil.day.toString().padLeft(2, '0')}.${previewUntil.month.toString().padLeft(2, '0')}.${previewUntil.year}';

          return AlertDialog(
            key: const Key('donor_deferral_modal'),
            title: const Row(
              children: [
                Icon(Icons.person_off_outlined, color: AppTheme.primaryRed),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Donörü Askıya Al / Bağış Engelle',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${selectedCase.donorMaskedName} (${selectedCase.donorMaskedCode}) • ${selectedCase.bloodGroup}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                      color: AppTheme.darkNavy,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Bağış Engeli Türü',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.darkNavy,
                    ),
                  ),
                  const SizedBox(height: 6),
                  RadioListTile<DonorDeferralType>(
                    key: const Key('deferral_type_temporary'),
                    value: DonorDeferralType.temporary,
                    groupValue: deferralType,
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Geçici Red (Süreli Karantina)',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: const Text(
                      'Belirli süre sonunda yeniden değerlendirme ile açılır.',
                      style: TextStyle(fontSize: 11.5),
                    ),
                    onChanged: (v) {
                      if (v != null) setDialogState(() => deferralType = v);
                    },
                  ),
                  if (deferralType == DonorDeferralType.temporary) ...[
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final m in const [3, 6, 12])
                          ChoiceChip(
                            key: Key('deferral_months_$m'),
                            label: Text(m == 12 ? '1 Yıl' : '$m Ay'),
                            selected: temporaryMonths == m,
                            selectedColor: AppTheme.primaryRed,
                            labelStyle: TextStyle(
                              color: temporaryMonths == m
                                  ? Colors.white
                                  : AppTheme.darkNavy,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                            onSelected: (_) =>
                                setDialogState(() => temporaryMonths = m),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Karantina Bitiş Tarihi: $untilStr',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primaryRedDark,
                      ),
                    ),
                  ],
                  RadioListTile<DonorDeferralType>(
                    key: const Key('deferral_type_permanent'),
                    value: DonorDeferralType.permanent,
                    groupValue: deferralType,
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Kalıcı Red (Süresiz Bağış Engeli)',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: const Text(
                      'Hepatit B/C, HIV vb. durumlar için süresiz ulusal engel.',
                      style: TextStyle(fontSize: 11.5),
                    ),
                    onChanged: (v) {
                      if (v != null) setDialogState(() => deferralType = v);
                    },
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    key: const Key('deferral_reason_field'),
                    controller: reasonCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Tıbbi Gerekçe',
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    key: const Key('deferral_quarantine_all_checkbox'),
                    value: quarantineAllUnits,
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    controlAffinity: ListTileControlAffinity.leading,
                    activeColor: AppTheme.primaryRed,
                    title: const Text(
                      'Stoktaki Tüm İlgili Üniteleri de Karantinaya Al',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onChanged: (v) =>
                        setDialogState(() => quarantineAllUnits = v ?? true),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Vazgeç'),
              ),
              ElevatedButton.icon(
                key: const Key('confirm_donor_deferral_btn'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryRedDark,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => Navigator.of(ctx).pop(true),
                icon: const Icon(Icons.block_outlined, size: 17),
                label: const Text('Engeli Onayla'),
              ),
            ],
          );
        },
      ),
    );

    if (confirmed != true || !mounted) {
      reasonCtrl.dispose();
      return;
    }

    final res = ref.read(lookbackRecallProvider.notifier).deferDonor(
          caseId: selectedCase.caseId,
          type: deferralType,
          reason: reasonCtrl.text,
          actorName: widget.actorName,
          temporaryMonths: temporaryMonths,
          quarantineAllUnits: quarantineAllUnits,
        );
    reasonCtrl.dispose();

    if (res == null || !mounted) return;

    ref.read(auditLogProvider.notifier).record(
          action: AuditAction.lookbackRecallInitiated,
          actorName: widget.actorName,
          actorRole: widget.actorRole,
          targetId: selectedCase.donorMaskedCode,
          detail:
              'Donör bağış engeli uygulandı (${res.record.type.label} • Bitiş: ${res.record.formattedUntil}) • ${res.quarantinedUnitsCount} ünite karantinaya alındı • Donör Portalı senkronize edildi.',
        );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.primaryRedDark,
        content: Text(
          '${selectedCase.donorMaskedCode} "Karantinalı / Bağış Engelli" statüsüne alındı (${res.record.formattedUntil}). ${res.quarantinedUnitsCount} ünite karantinada; Donör Portalı bağış aksiyonları kilitlendi.',
        ),
      ),
    );
  }

  Future<void> _handleRecall(LookbackDonorCase selectedCase) async {
    final stepUpOk = await _ensureZeroTrustStepUp();
    if (!stepUpOk || !mounted) return;

    final result = ref.read(lookbackRecallProvider.notifier).initiateRecall(
          selectedCase.caseId,
          actorName: widget.actorName,
        );

    ref.read(auditLogProvider.notifier).record(
          action: AuditAction.lookbackRecallInitiated,
          actorName: widget.actorName,
          actorRole: widget.actorRole,
          targetId: selectedCase.caseId,
          detail:
              '${selectedCase.donorMaskedCode} (${selectedCase.riskType.label}): ${result.quarantinedCount} ünite karantinada, ${result.recipientAlertsSent} alıcıya Lookback bildirimi iletildi.',
        );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.primaryRedDark,
        content: Text(
          'Acil Recall Başlatıldı (${selectedCase.caseId}): ${result.quarantinedCount} ünite karantinaya alındı, ${result.recipientAlertsSent} alıcı hekime bildirim gönderildi.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allCases = ref.watch(lookbackRecallProvider);
    final filteredCases = LookbackRecallNotifier.filterCases(allCases, _query);
    final selectedCase = filteredCases.isEmpty
        ? null
        : filteredCases.firstWhere(
            (c) => c.caseId == _selectedCaseId,
            orElse: () => filteredCases.first,
          );

    return Container(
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
                  color: AppTheme.primaryRed.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.history_edu_outlined,
                  color: AppTheme.primaryRed,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Geriye Dönük İzleme (Lookback & Recall)',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.darkNavy,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Bağış sonrası risk tespitinde tüm kan bileşenlerini ISBT 128 ile izle ve tek tıkla karantinaya al.',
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
          TextField(
            key: const Key('lookback_search_field'),
            controller: _searchCtrl,
            onChanged: (val) => setState(() => _query = val),
            decoration: InputDecoration(
              labelText: 'Donör Kodu, ISBT 128 Ünite veya Risk Ara',
              hintText: 'Örn: DNR-****-8421, TR-IST-2026-991041, HBV',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() => _query = '');
                      },
                      icon: const Icon(Icons.clear),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 12),
          if (filteredCases.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text(
                  'Arama kriterine uygun Lookback vakası bulunamadı.',
                  style: TextStyle(color: AppTheme.slateMuted),
                ),
              ),
            )
          else ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final item in filteredCases)
                  ChoiceChip(
                    key: Key('lookback_case_${item.caseId}'),
                    selected: selectedCase?.caseId == item.caseId,
                    selectedColor: AppTheme.primaryRed,
                    label: Text(
                      '${item.caseId} • ${item.donorMaskedCode} (${item.bloodGroup})',
                    ),
                    labelStyle: TextStyle(
                      color: selectedCase?.caseId == item.caseId
                          ? Colors.white
                          : AppTheme.darkNavy,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                    onSelected: (_) {
                      setState(() => _selectedCaseId = item.caseId);
                    },
                  ),
              ],
            ),
            if (selectedCase != null) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFDF7F8),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFF0D5DA)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${selectedCase.donorMaskedName} (${selectedCase.donorMaskedCode})',
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.darkNavy,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: selectedCase.recallInitiated
                                ? AppTheme.primaryRedDark
                                : AppTheme.warningAmber,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            selectedCase.recallInitiated
                                ? 'RECALL AKTİF'
                                : 'İNCELEME BEKLİYOR',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Tespit Edilen Risk: ${selectedCase.riskType.label} • Kan Grubu: ${selectedCase.bloodGroup}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primaryRedDark,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _MiniStatChip(
                          label: 'Stokta',
                          count: selectedCase.inStockCount,
                          color: AppTheme.warningAmber,
                        ),
                        _MiniStatChip(
                          label: 'Transferde',
                          count: selectedCase.transferredCount,
                          color: const Color(0xFF1D4ED8),
                        ),
                        _MiniStatChip(
                          label: 'Transfüze',
                          count: selectedCase.transfusedCount,
                          color: AppTheme.primaryRed,
                        ),
                        _MiniStatChip(
                          label: 'Karantinada',
                          count: selectedCase.quarantinedCount,
                          color: AppTheme.primaryRedDark,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (selectedCase.isDonorDeferred)
                      Container(
                        key: Key('donor_deferred_badge_${selectedCase.caseId}'),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppTheme.primaryRedDark),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.block_rounded,
                              size: 18,
                              color: AppTheme.primaryRedDark,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Karantinalı / Bağış Engelli',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w900,
                                      color: AppTheme.primaryRedDark,
                                    ),
                                  ),
                                  Text(
                                    '${selectedCase.donorDeferral!.type.label} • Bitiş: ${selectedCase.donorDeferral!.formattedUntil} • Gerekçe: ${selectedCase.donorDeferral!.reason} (Donör Portalı kilitli)',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: AppTheme.darkNavy,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton.icon(
                          key: const Key('lookback_defer_donor_btn'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.primaryRedDark,
                            side: const BorderSide(
                              color: AppTheme.primaryRedDark,
                            ),
                            minimumSize: const Size(48, 44),
                          ),
                          onPressed: () => _openDonorDeferralModal(selectedCase),
                          icon: const Icon(Icons.person_off_outlined, size: 17),
                          label: const Text(
                            'Donörü Askıya Al / Bağış Engelle',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Geçmiş Kan Bileşenleri İzleme Ağacı (ISBT 128)',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.darkNavy,
                ),
              ),
              const SizedBox(height: 8),
              for (final comp in selectedCase.components)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE5DCE0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${comp.componentType.label} • ${comp.isbtCode}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.darkNavy,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  _statusColor(comp.status).withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              comp.status.label,
                              style: TextStyle(
                                color: _statusColor(comp.status),
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Konum: ${comp.locationName}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.slateMuted,
                        ),
                      ),
                      if (comp.status == ComponentTraceStatus.transfused) ...[
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.medical_information_outlined,
                                size: 16,
                                color: AppTheme.primaryRed,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Alıcı: ${comp.recipientMaskedProtocol} • ${comp.recipientDepartment} (${comp.attendingPhysicianMasked})'
                                  '${comp.lookbackAlertSent ? ' • Lookback Bildirimi İletildi ✓' : ''}',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.primaryRedDark,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ] else if (comp.status == ComponentTraceStatus.inStock ||
                          comp.status == ComponentTraceStatus.transferred) ...[
                        const SizedBox(height: 6),
                        Align(
                          alignment: Alignment.centerRight,
                          child: OutlinedButton.icon(
                            key: Key('quarantine_btn_${comp.isbtCode}'),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(48, 48),
                              foregroundColor: AppTheme.primaryRedDark,
                            ),
                            onPressed: () {
                              final ok = ref
                                  .read(lookbackRecallProvider.notifier)
                                  .quarantineComponent(
                                    selectedCase.caseId,
                                    comp.isbtCode,
                                  );
                              if (ok) {
                                ref.read(auditLogProvider.notifier).record(
                                      action: AuditAction.lookbackUnitQuarantined,
                                      actorName: widget.actorName,
                                      actorRole: widget.actorRole,
                                      targetId: comp.isbtCode,
                                      detail:
                                          '${selectedCase.caseId} kapsamında tekil ünite karantinaya alındı.',
                                    );
                              }
                            },
                            icon: const Icon(Icons.lock_outline, size: 16),
                            label: const Text('Üniteyi Karantinaya Al'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              SizedBox(
                height: 48,
                child: ElevatedButton.icon(
                  key: const Key('lookback_recall_btn'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: selectedCase.recallInitiated
                        ? AppTheme.slateMuted
                        : AppTheme.primaryRed,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: selectedCase.recallInitiated
                      ? null
                      : () => _handleRecall(selectedCase),
                  icon: Icon(
                    selectedCase.recallInitiated
                        ? Icons.check_circle_outline
                        : Icons.campaign_outlined,
                  ),
                  label: Text(
                    selectedCase.recallInitiated
                        ? 'Acil Geri Çağırma (Recall) Tamamlandı'
                        : 'Tek Tıkla Acil Geri Çağırma (Recall) Başlat',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _MiniStatChip extends StatelessWidget {
  const _MiniStatChip({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$label: $count',
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
