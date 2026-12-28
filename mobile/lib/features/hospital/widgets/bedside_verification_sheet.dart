import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/audit_log.dart';
import '../../../core/security/privacy_masker.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../../hemovigilance/services/isbt128_service.dart';
import '../models/hospital_models.dart';
import '../providers/hospital_provider.dart';
import '../services/bedside_verification_service.dart';

/// Hasta Başı Çift Barkod Doğrulama (Bedside Verification) 2 adımlı güvenlik ekranı.
Future<void> showBedsideVerificationSheet(
  BuildContext context, {
  required HospitalBloodOrder order,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _BedsideVerificationSheet(order: order),
  );
}

class _BedsideVerificationSheet extends ConsumerStatefulWidget {
  const _BedsideVerificationSheet({required this.order});

  final HospitalBloodOrder order;

  @override
  ConsumerState<_BedsideVerificationSheet> createState() =>
      _BedsideVerificationSheetState();
}

class _BedsideVerificationSheetState
    extends ConsumerState<_BedsideVerificationSheet> {
  final _wristCtrl = TextEditingController();
  final _bagCtrl = TextEditingController();
  int _step = 0; // 0: Bileklik, 1: Torba ISBT 128, 2: Sonuç
  BedsideVerificationResult? _result;

  @override
  void dispose() {
    _wristCtrl.dispose();
    _bagCtrl.dispose();
    super.dispose();
  }

  void _simulateWristScan() {
    _wristCtrl.text = widget.order.protocolNo;
    setState(() => _step = 1);
  }

  void _simulateValidBagScan() {
    final unit = Isbt128Service.generate(
      centerCode: '3401',
      collectedAt: DateTime.now().subtract(const Duration(days: 3)),
      sequence: 900412,
      bloodGroup: widget.order.bloodGroup,
    );
    _bagCtrl.text = unit.fullPayload;
    _runVerification();
  }

  void _simulateWrongBagScan() {
    final wrongGroup = widget.order.bloodGroup == '0-' ? 'A+' : '0-';
    final unit = Isbt128Service.generate(
      centerCode: '3401',
      collectedAt: DateTime.now().subtract(const Duration(days: 3)),
      sequence: 999111,
      bloodGroup: wrongGroup,
    );
    _bagCtrl.text = unit.fullPayload;
    _runVerification();
  }

  void _runVerification() {
    final res = BedsideVerificationService.verify(
      order: widget.order,
      wristbandCode: _wristCtrl.text,
      bagBarcode: _bagCtrl.text,
    );
    final user = ref.read(authProvider).user;
    ref.read(auditLogProvider.notifier).record(
          action: res.isApproved
              ? AuditAction.bedsideVerified
              : AuditAction.bedsideBlocked,
          actorName: user?.fullName ?? 'Nöbetçi Hekim',
          actorRole: user?.role.name ?? 'hospital',
          targetId: widget.order.protocolNo,
          detail: res.reason,
        );
    if (res.isApproved) {
      ref.read(hospitalPortalProvider.notifier).markBedsideVerified(
            widget.order.id,
          );
    }
    setState(() {
      _result = res;
      _step = 2;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final res = _result;
    final isBlocked = _step == 2 && res != null && !res.isApproved;
    final isApproved = _step == 2 && res != null && res.isApproved;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: BoxDecoration(
          color: isBlocked
              ? AppTheme.primaryRedDark
              : isApproved
                  ? const Color(0xFFECFDF5)
                  : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isBlocked ? Colors.white38 : const Color(0xFFD6CDD4),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              if (isBlocked) ...[
                const Icon(
                  Icons.gpp_bad_rounded,
                  color: Colors.white,
                  size: 56,
                ),
                const SizedBox(height: 10),
                Text(
                  res.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black26,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    res.reason,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  key: const Key('bedside_retry_btn'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppTheme.primaryRedDark,
                  ),
                  onPressed: () => setState(() {
                    _step = 0;
                    _result = null;
                  }),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Kontrolü Yeniden Başlat'),
                ),
              ] else if (isApproved) ...[
                const Icon(
                  Icons.verified_user_rounded,
                  color: AppTheme.successGreen,
                  size: 56,
                ),
                const SizedBox(height: 10),
                Text(
                  res.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppTheme.successGreen,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  res.reason,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, color: AppTheme.darkNavy),
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Kapat ve Transfüzyona Başla'),
                ),
              ] else ...[
                Row(
                  children: [
                    const Icon(Icons.qr_code_scanner, color: AppTheme.primaryRed),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Hasta Başı Çift Barkod Doğrulama (${PrivacyMasker.maskProtocolNo(widget.order.protocolNo)})',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Hasta: ${widget.order.patientMaskedName} • Hedef Grup: ${widget.order.bloodGroup} • Ünite: ${widget.order.unitBarcode}',
                  style: const TextStyle(fontSize: 12, color: AppTheme.slateMuted),
                ),
                const SizedBox(height: 14),
                Text(
                  '1. Adım: Hasta Bilekliği Barkodu',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: _step == 0 ? AppTheme.primaryRed : AppTheme.darkNavy,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  key: const Key('bedside_wrist_field'),
                  controller: _wristCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Örn: PRT-2026-8412',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: const Key('bedside_sim_wrist_btn'),
                  onPressed: _simulateWristScan,
                  icon: const Icon(Icons.qr_code_2),
                  label: const Text('Bileklik Barkodunu Tara (Simülasyon)'),
                ),
                const SizedBox(height: 14),
                Text(
                  '2. Adım: Kan Torbası ISBT 128 Barkodu',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: _step == 1 ? AppTheme.primaryRed : AppTheme.darkNavy,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  key: const Key('bedside_bag_field'),
                  controller: _bagCtrl,
                  decoration: const InputDecoration(
                    hintText: 'ISBT 128 veya Ünite Kodu (Örn: ISBT-900412)',
                    prefixIcon: Icon(Icons.bloodtype_outlined),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      key: const Key('bedside_sim_valid_bag_btn'),
                      onPressed: _simulateValidBagScan,
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text('Uyumlu Torba Tara'),
                    ),
                    OutlinedButton.icon(
                      key: const Key('bedside_sim_wrong_bag_btn'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.primaryRedDark,
                      ),
                      onPressed: _simulateWrongBagScan,
                      icon: const Icon(Icons.warning_amber_rounded),
                      label: const Text('Hatalı Torba Simüle Et'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  key: const Key('bedside_verify_btn'),
                  onPressed: _runVerification,
                  icon: const Icon(Icons.verified_user_outlined),
                  label: const Text('Çift Barkodu Doğrula'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
