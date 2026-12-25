import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../services/autologous_donation_service.dart';

/// Hastane / Hekim Portalı içinde lazy-loaded Otolog (Kendi Kendine) Kan Bağışı paneli.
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
  final _protocolCtrl = TextEditingController(text: 'PRT-2026-');
  String _bloodGroup = 'AB- (Nadir Alt Tip)';
  int _daysUntilSurgery = 14;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _protocolCtrl.dispose();
    super.dispose();
  }

  void _createReservation() {
    if (_nameCtrl.text.trim().isEmpty || _protocolCtrl.text.trim().isEmpty) {
      return;
    }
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
        );
    if (created != null) {
      _nameCtrl.clear();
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
              'Otolog (Kendi Kendine) Kan Bağışı & Rezervasyon Kilidi',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            const Text(
              'Nadir kan grupları veya planlı büyük ameliyatlar için hastanın kendi kanını yalnızca kendisine özel kilitleyin.',
              style: TextStyle(fontSize: 12, color: AppTheme.slateMuted),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('autologous_patient_name_field'),
                    controller: _nameCtrl,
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
                    decoration: const InputDecoration(
                      labelText: 'Protokol No',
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
                    value: _bloodGroup,
                    decoration: const InputDecoration(labelText: 'Kan Grubu'),
                    items: const [
                      DropdownMenuItem(
                        value: 'AB- (Nadir Alt Tip)',
                        child: Text('AB- (Nadir Alt Tip)'),
                      ),
                      DropdownMenuItem(
                        value: '0- (Bombay Alt Tip)',
                        child: Text('0- (Bombay Alt Tip)'),
                      ),
                      DropdownMenuItem(value: '0-', child: Text('0-')),
                      DropdownMenuItem(value: 'A-', child: Text('A-')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _bloodGroup = v);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    value: _daysUntilSurgery,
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
            FilledButton.icon(
              key: const Key('autologous_create_btn'),
              onPressed: _createReservation,
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.primaryRed,
                minimumSize: const Size(48, 46),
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
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
