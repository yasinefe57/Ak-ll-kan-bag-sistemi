import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/privacy_masker.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/file_exporter.dart';
import '../models/blood_bank_models.dart';
import '../providers/blood_bank_provider.dart';
import '../services/ics_calendar_builder.dart';

/// Randevu kartı:
/// - MHRS tarzı "Geliyorum, Randevuyu Onayla" ve 12 saat kala onay simülasyonu
/// - Yönetici / sunum test aksiyonları: "QR Okutuldu (Geldi)" ve "Randevuya Gelmedi (No-Show)"
/// - `.ics` takvim dışa aktarımı ve "Bağış Öncesi Hazırlık Kontrol Listesi"
class AppointmentPrepCard extends ConsumerStatefulWidget {
  const AppointmentPrepCard({
    super.key,
    required this.appointment,
  });

  final DonationAppointment appointment;

  @override
  ConsumerState<AppointmentPrepCard> createState() =>
      _AppointmentPrepCardState();
}

class _AppointmentPrepCardState extends ConsumerState<AppointmentPrepCard> {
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

  Color _statusColor(AppointmentStatus status) {
    switch (status) {
      case AppointmentStatus.pendingConfirmation:
        return const Color(0xFFD97706);
      case AppointmentStatus.confirmed:
      case AppointmentStatus.completed:
        return AppTheme.successGreen;
      case AppointmentStatus.cancelledByUser:
      case AppointmentStatus.cancelledUnconfirmed:
      case AppointmentStatus.noShow:
        return AppTheme.primaryRed;
    }
  }

  IconData _statusIcon(AppointmentStatus status) {
    switch (status) {
      case AppointmentStatus.pendingConfirmation:
        return Icons.pending_actions_rounded;
      case AppointmentStatus.confirmed:
        return Icons.event_available;
      case AppointmentStatus.completed:
        return Icons.qr_code_scanner_rounded;
      case AppointmentStatus.cancelledByUser:
      case AppointmentStatus.cancelledUnconfirmed:
        return Icons.event_busy_rounded;
      case AppointmentStatus.noShow:
        return Icons.person_off_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final apt = widget.appointment;
    final statusColor = _statusColor(apt.status);
    final dateStr =
        '${apt.date.day.toString().padLeft(2, '0')}.${apt.date.month.toString().padLeft(2, '0')}.${apt.date.year}';
    final withinWindow = apt.isWithinConfirmationWindow();

    return Card(
      key: Key('appointment_card_${apt.id}'),
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(_statusIcon(apt.status), color: statusColor),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              apt.centerName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          if (apt.isDemoSimulation) ...[
                            const SizedBox(width: 6),
                            Container(
                              key: Key('demo_appointment_badge_${apt.id}'),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFFBEB),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: const Color(0xFFF59E0B),
                                ),
                              ),
                              child: const Text(
                                'DEMO',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFFB45309),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$dateStr • ${apt.timeSlot} • ${apt.donationTypeLabel} • Kod: ${apt.code}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.slateMuted,
                        ),
                      ),
                      if (apt.emergencyProtocolNo != null &&
                          apt.emergencyProtocolNo!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          'Acil Protokol: ${PrivacyMasker.maskProtocolNo(apt.emergencyProtocolNo!)}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primaryRedDark,
                          ),
                        ),
                      ],
                      if (apt.mhrsCode != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          'MHRS: ${apt.mhrsCode}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.darkNavy,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: statusColor.withOpacity(0.35)),
                  ),
                  child: Text(
                    apt.status.label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),

            if (apt.isActive) ...[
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
                  TextButton.icon(
                    key: Key('cancel_apt_btn_${apt.id}'),
                    onPressed: () {
                      ref
                          .read(bloodBankProvider.notifier)
                          .cancelAppointment(apt.id);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          backgroundColor: AppTheme.darkNavy,
                          content: Text(
                            'Randevunuz iptal edildi ve saat dilimi boşa çıkarıldı.',
                          ),
                        ),
                      );
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.primaryRed,
                    ),
                    icon: const Icon(Icons.cancel_outlined, size: 17),
                    label: const Text('İptal Et'),
                  ),
                ],
              ),
              if (_expanded) ...[
                const Divider(height: 16),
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

            // Katman 3: MHRS Tarzı "Onaylı Randevu" Kutusu
            if (apt.isPendingConfirmation) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      withinWindow
                          ? 'Randevunuza 12 saatten az kaldı! Lütfen katılımınızı onaylayın; aksi halde randevu otomatik iptal edilerek slot boşa düşer.'
                          : 'MHRS Tarzı Onay: Randevuya 12 saat kala katılım onayı istenir. Hemen onaylayabilir veya 12 saat kala hatırlatmasını simüle edebilirsiniz.',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF92400E),
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ElevatedButton.icon(
                          key: Key('confirm_attendance_btn_${apt.id}'),
                          onPressed: () {
                            ref
                                .read(bloodBankProvider.notifier)
                                .confirmAttendance(apt.id);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                backgroundColor: AppTheme.successGreen,
                                content: Text(
                                  'Katılımınız onaylandı. Randevunuz kesinleşti!',
                                ),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.successGreen,
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.check_circle, size: 17),
                          label: const Text('Geliyorum, Randevuyu Onayla'),
                        ),
                        if (!apt.confirmationWindowOpen)
                          OutlinedButton.icon(
                            key: Key('sim_12h_btn_${apt.id}'),
                            onPressed: () {
                              ref
                                  .read(bloodBankProvider.notifier)
                                  .triggerTwelveHourReminderSimulation(apt.id);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  backgroundColor: AppTheme.darkNavy,
                                  content: Text(
                                    '12 saat kala onay hatırlatması Bildirimler ekranına gönderildi.',
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.schedule_send, size: 16),
                            label: const Text('12 Saat Kala Simüle Et'),
                          ),
                        OutlinedButton.icon(
                          key: Key('sim_expire_btn_${apt.id}'),
                          onPressed: () {
                            ref
                                .read(bloodBankProvider.notifier)
                                .expireUnconfirmedAppointment(apt.id);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                backgroundColor: AppTheme.primaryRedDark,
                                content: Text(
                                  'Randevu onaylanmadığı için otomatik iptal edildi ve slot boşa çıkarıldı.',
                                ),
                              ),
                            );
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.primaryRed,
                          ),
                          icon: const Icon(Icons.timer_off_outlined, size: 16),
                          label: const Text('Süre Doldu (Oto-İptal)'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],

            if (apt.isActive) ...[
              const Divider(height: 18),
              // Katman 4: Sunum & Yönetici Test Aksiyonları (QR Geldi / No-Show)
              const Text(
                'Yönetici / Sunum Test Aksiyonları',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.slateMuted,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    key: Key('sim_qr_arrived_btn_${apt.id}'),
                    onPressed: () {
                      ref
                          .read(bloodBankProvider.notifier)
                          .markAppointmentArrived(apt.id);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          backgroundColor: AppTheme.successGreen,
                          content: Text(
                            'QR okutuldu! Bağışçı merkeze geldi olarak işaretlendi.',
                          ),
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.successGreen,
                      side: const BorderSide(color: AppTheme.successGreen),
                    ),
                    icon: const Icon(Icons.qr_code_scanner, size: 17),
                    label: const Text('QR Okutuldu (Geldi)'),
                  ),
                  OutlinedButton.icon(
                    key: Key('sim_noshow_btn_${apt.id}'),
                    onPressed: () {
                      final result = ref
                          .read(bloodBankProvider.notifier)
                          .markAppointmentNoShow(apt.id);
                      if (result == null) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          backgroundColor: result.isRestricted
                              ? AppTheme.primaryRedDark
                              : const Color(0xFFD97706),
                          duration: const Duration(seconds: 5),
                          content: Text(result.message),
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFB45309),
                      side: const BorderSide(color: Color(0xFFF59E0B)),
                    ),
                    icon: const Icon(Icons.person_off_outlined, size: 17),
                    label: const Text('Randevuya Gelmedi (No-Show Simüle Et)'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
