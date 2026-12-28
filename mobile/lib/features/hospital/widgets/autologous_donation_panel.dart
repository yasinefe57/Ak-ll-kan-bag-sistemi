import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/models/auth_models.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/autologous_donation_models.dart';
import '../services/autologous_donation_service.dart';

/// Hastane / Kan Merkezi Yetkilisi ve Hekim rolüne özel
/// Nadir Kan Grubu & Özel Vaka Otolog Kilidi paneli.
class AutologousDonationPanel extends ConsumerStatefulWidget {
  const AutologousDonationPanel({
    super.key,
    required this.hospitalName,
    this.actorRole = 'hospital',
  });

  final String hospitalName;
  final String actorRole;

  @override
  ConsumerState<AutologousDonationPanel> createState() =>
      _AutologousDonationPanelState();
}

class _AutologousDonationPanelState
    extends ConsumerState<AutologousDonationPanel> {
  final _nameCtrl = TextEditingController();
  final _protocolCtrl = TextEditingController();
  String _bloodGroup = kRareAutologousBloodGroups.first;
  int _daysUntilSurgery = 14;
  bool _physicianApprovalConfirmed = false;

  bool get _canSubmit =>
      _physicianApprovalConfirmed &&
      _nameCtrl.text.trim().isNotEmpty &&
      _protocolCtrl.text.trim().isNotEmpty;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _protocolCtrl.dispose();
    super.dispose();
  }

  void _createReservation() {
    if (!_canSubmit) return;

    final created = ref
        .read(autologousDonationProvider.notifier)
        .createAutologousReservation(
          actorRole: widget.actorRole,
          patientFullName: _nameCtrl.text,
          protocolNo: _protocolCtrl.text,
          bloodGroup: _bloodGroup,
          plannedSurgeryDate:
              DateTime.now().add(Duration(days: _daysUntilSurgery)),
          hospitalName: widget.hospitalName,
          physicianApprovalConfirmed: _physicianApprovalConfirmed,
        );
    if (created != null) {
      _nameCtrl.clear();
      _protocolCtrl.clear();
      setState(() => _physicianApprovalConfirmed = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Otolog ünite ${created.unitBarcode} rezervasyon kilidiyle ayrıldı.',
          ),
        ),
      );
    }
  }

  String _formatDate(DateTime dt) =>
      '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')}.${dt.year}';

  @override
  Widget build(BuildContext context) {
    final sessionRole = ref.watch(authProvider.select((s) => s.user?.role));
    final hasSessionAccess = sessionRole == null ||
        sessionRole == AuthRole.hospital ||
        sessionRole == AuthRole.admin;
    final hasRoleAccess =
        hasSessionAccess && isAuthorizedAutologousRole(widget.actorRole);

    if (!hasRoleAccess) {
      return const SizedBox.shrink();
    }

    final records = ref.watch(
      autologousDonationProvider.select((s) => s.records),
    );
    final lastError = ref.watch(
      autologousDonationProvider.select((s) => s.lastError),
    );

    return Card(
      key: const Key('hospital_autologous_panel'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Nadir Kan Grubu & Özel Vaka Otolog Kilidi',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            const Text(
              'Rutin ameliyatlarda israfı önlemek amacıyla yalnızca nadir fenotip veya çoklu antikor bulunan hastalar için hekim onayıyla ünite kilidi oluşturulabilir.',
              style: TextStyle(fontSize: 12, color: AppTheme.slateMuted),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('autologous_patient_name_field'),
                    controller: _nameCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Hasta Adı (KVKK Maskelenir)',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    key: const Key('autologous_protocol_field'),
                    controller: _protocolCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Protokol No',
                      hintText: 'Örn. PRT-2026-8842',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    key: const Key('autologous_blood_group_dropdown'),
                    value: _bloodGroup,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Kan Grubu'),
                    items: [
                      for (final entry
                          in kCategorizedRareAutologousBloodGroups.entries) ...[
                        DropdownMenuItem<String>(
                          value: '__header_${entry.key}__',
                          enabled: false,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              vertical: 4,
                              horizontal: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFDECEE),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              entry.key,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.primaryRedDark,
                              ),
                            ),
                          ),
                        ),
                        for (final group in entry.value)
                          DropdownMenuItem<String>(
                            value: group,
                            child: Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: Text(
                                group,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                      ],
                    ],
                    selectedItemBuilder: (context) => [
                      for (final entry
                          in kCategorizedRareAutologousBloodGroups.entries) ...[
                        const SizedBox.shrink(),
                        for (final group in entry.value)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              group,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                    ],
                    onChanged: (v) {
                      if (v != null && kRareAutologousBloodGroups.contains(v)) {
                        setState(() => _bloodGroup = v);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    value: _daysUntilSurgery,
                    isExpanded: true,
                    decoration:
                        const InputDecoration(labelText: 'Ameliyat Süresi'),
                    items: const [
                      DropdownMenuItem(value: 7, child: Text('7 Gün Sonra')),
                      DropdownMenuItem(value: 14, child: Text('14 Gün Sonra')),
                      DropdownMenuItem(value: 21, child: Text('21 Gün Sonra')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _daysUntilSurgery = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Material(
              color: const Color(0xFFF8FAFC),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: AppTheme.borderLight),
              ),
              clipBehavior: Clip.antiAlias,
              child: CheckboxListTile(
                key: const Key('autologous_physician_approval_checkbox'),
                value: _physicianApprovalConfirmed,
                onChanged: (value) {
                  setState(() => _physicianApprovalConfirmed = value ?? false);
                },
                activeColor: AppTheme.primaryRed,
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                title: const Text(
                  'Bu vakanın nadir kan grubu veya çoklu antikor nedeniyle dışarıdan temin edilemediğini ve hekim onayı bulunduğunu beyan ederim.',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.darkNavy,
                    height: 1.35,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const Key('autologous_create_btn'),
              onPressed: _canSubmit ? _createReservation : null,
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.primaryRed,
                minimumSize: const Size(
                  AppSpacing.minTouchTarget,
                  AppSpacing.minTouchTarget,
                ),
              ),
              icon: const Icon(Icons.lock_outline),
              label: const Text('Otolog Ünite Barkodu & Kilit Oluştur'),
            ),
            if (lastError != null) ...[
              const SizedBox(height: 8),
              Text(
                lastError,
                style: const TextStyle(
                  color: AppTheme.primaryRedDark,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            const SizedBox(height: 14),
            for (final rec in records)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.borderLight),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFDECEE),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            rec.unitBarcode,
                            style: const TextStyle(
                              color: AppTheme.primaryRed,
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${rec.maskedPatientName} • ${rec.protocolNo}',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                        const Icon(
                          Icons.lock_rounded,
                          size: 16,
                          color: AppTheme.successGreen,
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          'Kilitli',
                          style: TextStyle(
                            color: AppTheme.successGreen,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Kan Grubu: ${rec.bloodGroup} • Ameliyat: ${_formatDate(rec.plannedSurgeryDate)} • Kalan Saklama Ömrü: ${rec.remainingStorageDays()} gün',
                      style: const TextStyle(fontSize: 12.5),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      key: Key('autologous_hemovigilance_note_${rec.id}'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF5F5),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFFECACA)),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 14,
                            color: AppTheme.primaryRedDark,
                          ),
                          SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Sadece ilgili hasta için geçerlidir; kullanılmaması halinde genel hasta havuzuna aktarılamaz (imha protokolü uygulanır).',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.primaryRedDark,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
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
