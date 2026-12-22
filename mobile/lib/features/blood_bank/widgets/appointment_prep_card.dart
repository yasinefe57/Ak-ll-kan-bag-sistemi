import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/file_exporter.dart';
import '../models/blood_bank_models.dart';
import '../services/ics_calendar_builder.dart';

/// Randevu kartına eklenen `.ics` takvim dışa aktarımı ve
/// interaktif "Bağış Öncesi Hazırlık Kontrol Listesi".
class AppointmentPrepCard extends StatefulWidget {
  const AppointmentPrepCard({
    super.key,
    required this.appointment,
  });

  final DonationAppointment appointment;

  @override
  State<AppointmentPrepCard> createState() => _AppointmentPrepCardState();
}

class _AppointmentPrepCardState extends State<AppointmentPrepCard> {
  static const _checklistItems = <String>[
    'Hafif ve yağsız bir öğün tükettim (Tok karnına)',
    'En az 500 ml su içtim',
    'T.C. Kimlik Kartım yanımda',
    'Son 24 saatte alkol veya ağır egzersiz yapmadım',
    'En az 6 saat uyudum',
  ];

  final Set<int> _checked = <int>{};
  bool _expanded = false;

  Future<void> _downloadIcs() async {
    final bytes = IcsCalendarBuilder.buildIcsBytes(widget.appointment);
    final msg = await exportPlatformFile(
      fileName: 'Kan-Bagisi-${widget.appointment.code}.ics',
      bytes: bytes,
      label: 'Takvim Dosyası (.ics)',
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.successGreen,
        content: Text(msg),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final apt = widget.appointment;
    final dateStr =
        '${apt.date.day.toString().padLeft(2, '0')}.${apt.date.month.toString().padLeft(2, '0')}.${apt.date.year}';

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.event_available, color: AppTheme.successGreen),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Randevu Onaylı: ${apt.centerName}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 13.5),
                      ),
                      Text(
                        '$dateStr • ${apt.timeSlot} • ${apt.donationTypeLabel} • Kod: ${apt.code}',
                        style: const TextStyle(
                            fontSize: 12, color: AppTheme.slateMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  key: Key('ics_export_btn_${apt.id}'),
                  onPressed: _downloadIcs,
                  icon: const Icon(Icons.calendar_month_outlined, size: 17),
                  label: const Text('Takvime Ekle (.ics)'),
                ),
                TextButton.icon(
                  key: Key('prep_checklist_toggle_${apt.id}'),
                  onPressed: () => setState(() => _expanded = !_expanded),
                  icon: Icon(
                    _expanded ? Icons.expand_less : Icons.checklist_rtl,
                    size: 18,
                  ),
                  label: Text(
                    'Hazırlık Kontrol Listesi (${_checked.length}/${_checklistItems.length})',
                  ),
                ),
              ],
            ),
            if (_expanded) ...[
              const Divider(height: 18),
              for (var i = 0; i < _checklistItems.length; i++)
                CheckboxListTile(
                  key: Key('prep_item_${apt.id}_$i'),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: _checked.contains(i),
                  activeColor: AppTheme.successGreen,
                  title: Text(
                    _checklistItems[i],
                    style: const TextStyle(fontSize: 12.5),
                  ),
                  onChanged: (val) {
                    setState(() {
                      if (val == true) {
                        _checked.add(i);
                      } else {
                        _checked.remove(i);
                      }
                    });
                  },
                ),
            ],
          ],
        ),
      ),
    );
  }
}
