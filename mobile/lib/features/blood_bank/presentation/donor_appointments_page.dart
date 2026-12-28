import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/privacy_masker.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/file_exporter.dart';
import '../../../core/widgets/empty_state_card.dart';
import '../../../core/widgets/qr_code_box.dart';
import '../../auth/models/auth_models.dart';
import '../../auth/providers/auth_provider.dart';
import '../../notifications/models/notification_models.dart';
import '../../notifications/providers/notification_provider.dart';
import '../models/blood_bank_models.dart';
import '../providers/blood_bank_provider.dart';
import '../services/ics_calendar_builder.dart';

/// Bağışçı Portalı — "Randevularım" sayfası.
/// İki sekmeden oluşur: Aktif Randevularım ve Geçmiş Randevularım.
class DonorAppointmentsPage extends ConsumerWidget {
  const DonorAppointmentsPage({
    super.key,
    required this.onFindCenters,
  });

  final VoidCallback onFindCenters;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeAppointments = ref.watch(
      bloodBankProvider.select((s) => s.activeAppointments),
    );
    final pastAppointments = ref.watch(
      bloodBankProvider.select((s) => s.closedAppointments),
    );
    final bloodGroup = ref.watch(
      authProvider.select((s) => s.user?.bloodGroup ?? '0-'),
    );

    return DefaultTabController(
      length: 2,
      child: Column(
        key: const Key('donor_appointments_page'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF7B0E22), Color(0xFF330610)],
                ),
                borderRadius: BorderRadius.circular(20),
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
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.calendar_month_rounded,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Randevularım',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              '${activeAppointments.length} Aktif • ${pastAppointments.length} Geçmiş Randevu',
                              style: const TextStyle(
                                color: Color(0xFFFFD6DC),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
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
                    runSpacing: 8,
                    children: [
                      ElevatedButton.icon(
                        key: const Key('donor_appointments_book_btn'),
                        onPressed: onFindCenters,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppTheme.primaryRed,
                        ),
                        icon: const Icon(Icons.add_circle_outline, size: 18),
                        label: const Text('Yeni Randevu Al'),
                      ),
                      OutlinedButton.icon(
                        key: const Key('donor_appointments_demo_sim_btn'),
                        onPressed: () {
                          final now = DateTime.now();
                          final apt = ref
                              .read(bloodBankProvider.notifier)
                              .bookAppointment(
                                centerName:
                                    'Türk Kızılay Kadıköy Kan Bağışı Merkezi',
                                approximateArea: 'Kadıköy / İstanbul',
                                date: now.add(const Duration(hours: 8)),
                                timeSlot: '13:30',
                                bloodGroup: bloodGroup,
                                donationTypeLabel: 'Tam Kan',
                                syncWithMhrs: true,
                                isOtpVerified: true,
                                surgeryExchangeCode: 'TKS-2026-904',
                                isDemoSimulation: true,
                              );
                          ref
                              .read(bloodBankProvider.notifier)
                              .triggerTwelveHourReminderSimulation(apt.id);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: AppTheme.darkNavy,
                              content: Text(
                                'Demo randevu oluşturuldu (${apt.code}). 12 saat kala onay aktif!',
                              ),
                            ),
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Color(0x88FFFFFF)),
                        ),
                        icon: const Icon(Icons.science_outlined, size: 18),
                        label: const Text('Demo Randevu Oluştur'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.borderLight),
              ),
              child: TabBar(
                indicatorSize: TabBarIndicatorSize.tab,
                indicator: BoxDecoration(
                  color: AppTheme.primaryRed,
                  borderRadius: BorderRadius.circular(12),
                ),
                labelColor: Colors.white,
                unselectedLabelColor: AppTheme.darkNavy,
                labelStyle: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
                tabs: [
                  Tab(
                    key: const Key('tab_active_appointments'),
                    text: 'Aktif Randevularım (${activeAppointments.length})',
                  ),
                  Tab(
                    key: const Key('tab_past_appointments'),
                    text: 'Geçmiş Randevularım (${pastAppointments.length})',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: TabBarView(
              children: [
                // 1. Aktif Randevularım
                activeAppointments.isEmpty
                    ? EmptyStateCard(
                        icon: Icons.event_available_outlined,
                        title: 'Aktif Randevunuz Bulunmuyor',
                        description:
                            'Yakınınızdaki bir kan merkezinden yeni bağış randevusu alabilir veya demo simülasyonuyla randevu akışını test edebilirsiniz.',
                        actionLabel: 'Kan Merkezlerini Gör',
                        onAction: onFindCenters,
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                        itemCount: activeAppointments.length,
                        itemBuilder: (context, index) => _ActiveAppointmentCard(
                          appointment: activeAppointments[index],
                        ),
                      ),

                // 2. Geçmiş Randevularım
                pastAppointments.isEmpty
                    ? const EmptyStateCard(
                        icon: Icons.history_outlined,
                        title: 'Geçmiş Randevu Kaydı Yok',
                        description:
                            'Tamamlanan, iptal edilen veya gelinmeyen randevularınız şeffaf şekilde burada listelenir.',
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                        itemCount: pastAppointments.length,
                        itemBuilder: (context, index) => _PastAppointmentCard(
                          appointment: pastAppointments[index],
                        ),
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveAppointmentCard extends ConsumerWidget {
  const _ActiveAppointmentCard({required this.appointment});

  final DonationAppointment appointment;

  void _showQrModal(BuildContext context) {
    final qrPayload =
        'AKB-CHECKIN|${appointment.code}|${appointment.centerName}|${appointment.dateKey}|${appointment.timeSlot}|${appointment.bloodGroup}';
    final dateStr =
        '${appointment.date.day.toString().padLeft(2, '0')}.${appointment.date.month.toString().padLeft(2, '0')}.${appointment.date.year}';

    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Icon(Icons.qr_code_2_rounded, color: AppTheme.primaryRed),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'QR Check-in Kodu',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.darkNavy,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                appointment.centerName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: AppTheme.darkNavy,
                ),
              ),
              Text(
                '$dateStr • ${appointment.timeSlot} • ${appointment.donationTypeLabel}',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppTheme.slateMuted,
                ),
              ),
              const SizedBox(height: 16),
              QrCodeBox(
                key: Key('qr_modal_box_${appointment.id}'),
                data: qrPayload,
                size: 210,
              ),
              const SizedBox(height: 14),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.borderLight),
                ),
                child: Text(
                  appointment.code,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                    letterSpacing: 1.2,
                    color: AppTheme.darkNavy,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Kan bağışı merkezine ulaştığınızda bu QR kodu danışma görevlisine okutarak hızlı check-in yapabilirsiniz.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: AppTheme.slateMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmEthicalCancel(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Row(
          children: [
            Icon(Icons.info_outline_rounded, color: AppTheme.primaryRed),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Randevuyu İptal Et',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
            ),
          ],
        ),
        content: const Text(
          'Slotun başka bir bağışçıya açılması için en az 12 saat önce iptal etmeniz önerilir.\n\n'
          'Bu randevuyu iptal ettiğinizde ilgili saat diliminin kontenjanı otomatik olarak geri açılır ve randevu Geçmiş Randevularım sekmesine "İptal Edildi" olarak taşınır.',
          style: TextStyle(fontSize: 13.5, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Vazgeç'),
          ),
          ElevatedButton(
            key: Key('ethical_cancel_confirm_btn_${appointment.id}'),
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryRed,
              foregroundColor: Colors.white,
            ),
            child: const Text('İptal Et ve Slotu Aç'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    ref.read(bloodBankProvider.notifier).cancelAppointment(appointment.id);
    ref.read(roleNotificationsProvider.notifier).addNotification(
          RoleNotificationItem(
            id: 'dn-cancel-${DateTime.now().microsecondsSinceEpoch}',
            targetRole: AuthRole.donor,
            category: RoleNotificationCategory.donorAppointment,
            severity: RoleNotificationSeverity.info,
            title: 'Randevunuz İptal Edildi (${appointment.code})',
            message:
                '${appointment.centerName} (${appointment.timeSlot}) randevunuz iptal edildi ve kontenjan başka bir bağışçıya açıldı.',
            createdAt: DateTime.now(),
            sourceLabel: 'Randevu Yönetimi',
          ),
        );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: AppTheme.darkNavy,
        content: Text(
          'Randevu iptal edildi, kontenjan geri açıldı ve Geçmiş Randevularım sekmesine taşındı.',
        ),
      ),
    );
  }

  Future<void> _downloadIcs(BuildContext context) async {
    final bytes = IcsCalendarBuilder.buildIcsBytes(appointment);
    final msg = await exportPlatformFile(
      fileName: 'Kan-Bagisi-${appointment.code}.ics',
      bytes: bytes,
      label: 'Takvim Dosyası (.ics)',
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(backgroundColor: AppTheme.successGreen, content: Text(msg)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dateStr =
        '${appointment.date.day.toString().padLeft(2, '0')}.${appointment.date.month.toString().padLeft(2, '0')}.${appointment.date.year}';
    final isConfirmed = appointment.isConfirmed;
    final statusColor =
        isConfirmed ? AppTheme.successGreen : const Color(0xFFD97706);
    final qrPayload =
        'AKB-CHECKIN|${appointment.code}|${appointment.centerName}|${appointment.dateKey}|${appointment.timeSlot}';

    return Card(
      key: Key('active_apt_card_${appointment.id}'),
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: statusColor.withOpacity(0.35)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            key: Key('apt_status_badge_${appointment.id}'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: statusColor.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              appointment.status.label,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: statusColor,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFDECEE),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${appointment.donationTypeLabel} • ${appointment.bloodGroup}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.primaryRed,
                              ),
                            ),
                          ),
                          if (appointment.isDemoSimulation)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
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
                      ),
                      const SizedBox(height: 8),
                      Text(
                        appointment.centerName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: AppTheme.darkNavy,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.schedule_rounded,
                            size: 15,
                            color: AppTheme.slateMuted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '$dateStr • Saat ${appointment.timeSlot}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.darkNavy,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'MHRS Senkronizasyon: ${appointment.mhrsCode ?? 'MHRS-KB-BEKLIYOR'}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.slateMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (appointment.surgeryExchangeCode != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          'Ameliyat Takas Kodu: ${appointment.surgeryExchangeCode}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1D4ED8),
                          ),
                        ),
                      ],
                      if (appointment.emergencyProtocolNo != null &&
                          appointment.emergencyProtocolNo!.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          'Acil Protokol: ${PrivacyMasker.maskProtocolNo(appointment.emergencyProtocolNo!)}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primaryRedDark,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                // Tıklanınca büyüyen QR Check-in Kodu
                InkWell(
                  key: Key('qr_checkin_tap_${appointment.id}'),
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _showQrModal(context),
                  child: Column(
                    children: [
                      QrCodeBox(data: qrPayload, size: 78),
                      const SizedBox(height: 4),
                      const Text(
                        'QR Check-in',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primaryRed,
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
                if (appointment.isPendingConfirmation)
                  ElevatedButton.icon(
                    key: Key('donor_apt_confirm_btn_${appointment.id}'),
                    onPressed: () {
                      ref
                          .read(bloodBankProvider.notifier)
                          .confirmAttendance(appointment.id);
                      ref.read(roleNotificationsProvider.notifier).addNotification(
                            RoleNotificationItem(
                              id: 'dn-conf-${DateTime.now().microsecondsSinceEpoch}',
                              targetRole: AuthRole.donor,
                              category:
                                  RoleNotificationCategory.donorAppointment,
                              severity: RoleNotificationSeverity.info,
                              title: 'Randevu Katılımı Onaylandı',
                              message:
                                  '${appointment.centerName} (${appointment.timeSlot}) randevunuz kesinleşti. QR Check-in kodunuz hazır.',
                              createdAt: DateTime.now(),
                              sourceLabel: 'MHRS Onay',
                            ),
                          );
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          backgroundColor: AppTheme.successGreen,
                          content: Text(
                            'Katılımınız onaylandı! Randevu durumu "Onaylandı" olarak güncellendi.',
                          ),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.successGreen,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.check_circle_outline, size: 18),
                    label: const Text('Geleceğimi Onayla'),
                  ),
                OutlinedButton.icon(
                  onPressed: () => _showQrModal(context),
                  icon: const Icon(Icons.qr_code_scanner, size: 17),
                  label: const Text('QR Kodu Büyüt'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _downloadIcs(context),
                  icon: const Icon(Icons.calendar_today_outlined, size: 16),
                  label: const Text('Takvime Ekle'),
                ),
                TextButton.icon(
                  key: Key('donor_apt_cancel_btn_${appointment.id}'),
                  onPressed: () => _confirmEthicalCancel(context, ref),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.primaryRed,
                  ),
                  icon: const Icon(Icons.cancel_outlined, size: 17),
                  label: const Text('İptal Et'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PastAppointmentCard extends StatelessWidget {
  const _PastAppointmentCard({required this.appointment});

  final DonationAppointment appointment;

  Color _badgeColor() {
    switch (appointment.status) {
      case AppointmentStatus.completed:
        return AppTheme.successGreen;
      case AppointmentStatus.cancelledByUser:
      case AppointmentStatus.cancelledUnconfirmed:
        return AppTheme.slateMuted;
      case AppointmentStatus.noShow:
        return AppTheme.primaryRed;
      default:
        return AppTheme.darkNavy;
    }
  }

  @override
  Widget build(BuildContext context) {
    final badgeColor = _badgeColor();
    final dateStr =
        '${appointment.date.day.toString().padLeft(2, '0')}.${appointment.date.month.toString().padLeft(2, '0')}.${appointment.date.year}';

    return Card(
      key: Key('past_apt_card_${appointment.id}'),
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: badgeColor.withOpacity(0.12),
              child: Icon(
                appointment.status == AppointmentStatus.completed
                    ? Icons.check_circle_outline
                    : (appointment.status == AppointmentStatus.noShow
                        ? Icons.person_off_outlined
                        : Icons.event_busy_outlined),
                color: badgeColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    appointment.centerName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      color: AppTheme.darkNavy,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '$dateStr • ${appointment.timeSlot} • ${appointment.donationTypeLabel} • Kod: ${appointment.code}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.slateMuted,
                    ),
                  ),
                  if (appointment.mhrsCode != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      'MHRS: ${appointment.mhrsCode}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.slateMuted,
                      ),
                    ),
                  ],
                  if (appointment.surgeryExchangeCode != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Ameliyat Takas Kodu: ${appointment.surgeryExchangeCode}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1D4ED8),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: badgeColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                appointment.status.label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: badgeColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
