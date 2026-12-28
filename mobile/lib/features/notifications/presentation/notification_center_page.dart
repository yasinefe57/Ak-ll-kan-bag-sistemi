import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/empty_state_card.dart';
import '../../../core/widgets/skeleton_widgets.dart';
import '../../auth/models/auth_models.dart';
import '../../auth/providers/auth_provider.dart';
import '../../blood_bank/models/blood_bank_models.dart';
import '../../blood_bank/providers/blood_bank_provider.dart';
import '../../blood_bank/widgets/appointment_booking_sheet.dart';
import '../../eligibility/widgets/pre_donation_screening_sheet.dart';
import '../../ministry/providers/crisis_mode_provider.dart';
import '../../ministry/providers/system_health_provider.dart';
import '../../request/models/blood_request_model.dart';
import '../models/notification_models.dart';
import '../providers/notification_provider.dart';
import '../providers/quiet_hours_provider.dart';
import '../widgets/emergency_notification_card.dart';

/// Bildirim Merkezi: Gelen acil kan çağrılarını tek dokunuşla kabul/ret etme.
class NotificationCenterPage extends ConsumerStatefulWidget {
  const NotificationCenterPage({super.key});

  @override
  ConsumerState<NotificationCenterPage> createState() =>
      _NotificationCenterPageState();
}

class _NotificationCenterPageState
    extends ConsumerState<NotificationCenterPage> {
  String? _quietPreviewResult;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      final role = ref.read(authProvider).user?.role ?? AuthRole.donor;
      if (!role.isInstitutional) {
        ref.read(notificationCenterProvider.notifier).initialize();
      }
    });
  }

  Future<void> _pickTime({required bool isStart}) async {
    final settings = ref.read(quietHoursProvider);
    final initial = TimeOfDay(
      hour: isStart ? settings.startHour : settings.endHour,
      minute: isStart ? settings.startMinute : settings.endMinute,
    );
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
    );
    if (picked == null) return;
    ref.read(quietHoursProvider.notifier).setRange(
          startHour: isStart ? picked.hour : settings.startHour,
          startMinute: isStart ? picked.minute : settings.startMinute,
          endHour: isStart ? settings.endHour : picked.hour,
          endMinute: isStart ? settings.endMinute : picked.minute,
        );
  }

  void _runQuietHoursPreview() {
    final userBlood = ref.read(authProvider).user?.bloodGroup ?? '0-';
    final crisisActive = ref.read(crisisModeProvider).isActive;
    final sampleNight = DateTime(2026, 12, 21, 2, 30);

    final normalCall = EmergencyCallNotification(
      id: 'preview-normal',
      requestId: 'req-prev-1',
      bloodGroup: 'A+',
      hospitalName: 'Örnek Şehir Hastanesi',
      approximateArea: 'Merkez',
      distanceKm: 3.1,
      urgency: RequestUrgency.normal,
      unitsNeeded: 1,
      receivedAt: sampleNight,
    );
    final criticalOwnCall = EmergencyCallNotification(
      id: 'preview-critical',
      requestId: 'req-prev-2',
      bloodGroup: userBlood,
      hospitalName: 'Örnek Acil Tıp Merkezi',
      approximateArea: 'Merkez',
      distanceKm: 1.4,
      urgency: RequestUrgency.critical,
      unitsNeeded: 2,
      receivedAt: sampleNight,
    );

    final notifier = ref.read(quietHoursProvider.notifier);
    final d1 = notifier.evaluateDelivery(
      notification: normalCall,
      userBloodGroup: userBlood,
      isCrisisModeActive: crisisActive,
      now: sampleNight,
    );
    final d2 = notifier.evaluateDelivery(
      notification: criticalOwnCall,
      userBloodGroup: userBlood,
      isCrisisModeActive: crisisActive,
      now: sampleNight,
    );

    setState(() {
      _quietPreviewResult =
          '02:30 Testi (Kan Grubunuz: $userBlood)\n'
          '• Normal çağrı (A+): ${d1.wasSuppressed ? "Susturuldu" : "İletildi"}\n'
          '• Kendi grubunuzda Kritik çağrı ($userBlood): ${d2.shouldDeliverImmediately ? "Sessiz Saatleri Aştı (İletildi)" : "Susturuldu"}';
    });
  }

  Future<void> _handleRespond(String id, bool accept) async {
    if (accept) {
      final eligible = await showPreDonationScreeningSheet(
        context,
        ref,
        actionTitle: 'Acil Bağış Öncesi Tıbbi Uygunluk',
        confirmLabel: 'Uygunluğumu Onayla ve Çağrıyı Kabul Et',
      );
      if (!eligible || !mounted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              backgroundColor: AppTheme.primaryRedDark,
              content: Text(
                'Tıbbi uygunluk taraması onaylanmadığı için acil çağrı kabul edilmedi.',
              ),
            ),
          );
        }
        return;
      }
    }

    final message = await ref
        .read(notificationCenterProvider.notifier)
        .respondToNotification(notificationId: id, accept: accept);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: accept ? AppTheme.successGreen : AppTheme.darkNavy,
        content: Text(message),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(
      authProvider.select((s) => s.user?.role ?? AuthRole.donor),
    );
    if (role.isHospital) {
      return _buildInstitutionalInbox(
        context,
        role: AuthRole.hospital,
        title: 'Hastane / Hekim Bildirim Kutusu',
        subtitle:
            'Cross-match sonuçları, 24 saatlik TTL uyarıları, kritik stok ve gelen kurye bildirimleri (yalnızca hastane rolüne özel).',
        filters: const [
          ('all', 'Tümü'),
          ('unread', 'Okunmamış'),
          ('hospitalCrossMatch', 'Cross-Match'),
          ('hospitalTtlWarning', 'TTL Uyarısı'),
          ('hospitalCriticalStock', 'Kritik Stok'),
          ('hospitalCourier', 'Kurye & Transfer'),
        ],
      );
    }
    if (role.isMinistry) {
      return _buildInstitutionalInbox(
        context,
        role: AuthRole.admin,
        title: 'Bakanlık / Ulusal Komuta Bildirim Kutusu',
        subtitle:
            'Bölgesel kritik stok alarmları, hastanelerden gelen şüpheli talep ihbarları, Lookback/Recall ve DevOps/IoT uyarıları.',
        filters: const [
          ('all', 'Tümü'),
          ('unread', 'Okunmamış'),
          ('ministryRegionalStock', 'Bölgesel Stok'),
          ('ministrySuspiciousReport', 'Şüpheli İhbar'),
          ('ministryLookbackRecall', 'Lookback / Recall'),
          ('ministryDevopsIot', 'DevOps / IoT'),
        ],
      );
    }
    return _buildDonorInbox(context);
  }

  Widget _buildInstitutionalInbox(
    BuildContext context, {
    required AuthRole role,
    required String title,
    required String subtitle,
    required List<(String, String)> filters,
  }) {
    final roleNotifState = ref.watch(roleNotificationsProvider);
    final allItems = roleNotifState.itemsForRole(role);
    final activeFilter = roleNotifState.filterForRole(role);
    final unreadCount = roleNotifState.unreadCountForRole(role);

    final filtered = allItems.where((item) {
      if (activeFilter == 'all') return true;
      if (activeFilter == 'unread') return !item.isRead;
      return item.category.name == activeFilter;
    }).toList();

    return Column(
      key: Key('role_inbox_${role.apiValue}'),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm + 4,
            AppSpacing.md,
            AppSpacing.xs,
          ),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.borderLight),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: const Color(0xFFFDECEE),
                  child: Icon(
                    role.isHospital
                        ? Icons.local_hospital_outlined
                        : Icons.hub_outlined,
                    color: AppTheme.primaryRed,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                          color: AppTheme.darkNavy,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.slateMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  key: Key('mark_all_read_${role.apiValue}'),
                  onPressed: unreadCount == 0
                      ? null
                      : () {
                          ref
                              .read(roleNotificationsProvider.notifier)
                              .markAllRead(role);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              backgroundColor: AppTheme.successGreen,
                              content: Text(
                                'Tüm bildirimler okundu olarak işaretlendi.',
                              ),
                            ),
                          );
                        },
                  icon: const Icon(Icons.done_all_rounded, size: 17),
                  label: const Text('Tümünü Okundu İşaretle'),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final (code, label) in filters) ...[
                  ChoiceChip(
                    key: Key('role_filter_${role.apiValue}_$code'),
                    label: Text(
                      code == 'unread' ? '$label ($unreadCount)' : label,
                    ),
                    selected: activeFilter == code,
                    selectedColor: AppTheme.primaryRed,
                    labelStyle: TextStyle(
                      color: activeFilter == code
                          ? Colors.white
                          : AppTheme.darkNavy,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) => ref
                        .read(roleNotificationsProvider.notifier)
                        .setFilter(role, code),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? EmptyStateCard(
                  icon: Icons.notifications_none_outlined,
                  title: 'Bu Filtrede Bildirim Yok',
                  description:
                      'Seçili kategoride aktif bildirim bulunmuyor. Diğer filtreleri inceleyebilirsiniz.',
                  actionLabel: 'Tümünü Göster',
                  onAction: () => ref
                      .read(roleNotificationsProvider.notifier)
                      .setFilter(role, 'all'),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.xs,
                    AppSpacing.md,
                    96,
                  ),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final item = filtered[index];
                    return _RoleNotificationCard(
                      item: item,
                      onMarkRead: () => ref
                          .read(roleNotificationsProvider.notifier)
                          .markRead(role, item.id),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildDonorInbox(BuildContext context) {
    final isLoading = ref.watch(
      notificationCenterProvider.select((s) => s.isLoading),
    );
    final showPendingOnly = ref.watch(
      notificationCenterProvider.select((s) => s.showPendingOnly),
    );
    final visibleItems = ref.watch(
      notificationCenterProvider.select((s) => s.visibleItems),
    );
    final pendingCount = ref.watch(
      notificationCenterProvider.select((s) => s.pendingCount),
    );
    final processingId = ref.watch(
      notificationCenterProvider.select((s) => s.processingId),
    );
    final quietHours = ref.watch(quietHoursProvider);
    final smsOutage = ref.watch(isSmsOtpOutageProvider);
    final appointmentAlerts = ref.watch(
      bloodBankProvider.select((s) => s.alerts),
    );
    final pendingConfirmAppointments = ref.watch(
      bloodBankProvider.select(
        (s) => s.activeAppointments
            .where((a) => a.isPendingConfirmation)
            .toList(),
      ),
    );
    final donorRoleItems = ref.watch(
      roleNotificationsProvider.select((s) => s.donorItems),
    );
    final totalDonorUnread = ref.watch(activeRoleUnreadNotificationCountProvider);

    return Column(
      children: [
        if (smsOutage)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              0,
            ),
            child: Container(
              key: const Key('notifications_sms_fallback_badge'),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF3B82F6)),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.notifications_active_outlined,
                    size: 18,
                    color: Color(0xFF1D4ED8),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Yedek İletişim Kanalı Aktif: Uygulama İçi Push Bildirim',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1E3A8A),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm + 4,
            AppSpacing.md,
            AppSpacing.xs,
          ),
          child: Card(
            key: const Key('quiet_hours_card'),
            child: ExpansionTile(
              leading: Icon(
                quietHours.enabled
                    ? Icons.bedtime_outlined
                    : Icons.notifications_active_outlined,
                color: AppTheme.primaryRed,
              ),
              title: Text(
                'Sessiz Saatler (${quietHours.formattedRange})',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
              subtitle: Text(
                quietHours.enabled
                    ? (quietHours.allowOwnBloodGroupCriticalOrCrisis
                        ? 'Aktif • Kendi kan grubunuzda Kritik / Afet çağrıları sessiz saatleri aşar'
                        : 'Aktif • Tüm bildirimler sessiz kutuya alınır')
                    : 'Kapalı • Tüm acil çağrılar anında iletilir',
                style: const TextStyle(fontSize: 12),
              ),
              childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              children: [
                SwitchListTile(
                  key: const Key('quiet_hours_enable_switch'),
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Sessiz Saatleri Etkinleştir',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                  ),
                  value: quietHours.enabled,
                  activeColor: AppTheme.primaryRed,
                  onChanged: (v) =>
                      ref.read(quietHoursProvider.notifier).setEnabled(v),
                ),
                SwitchListTile(
                  key: const Key('quiet_hours_critical_override_switch'),
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Sadece kendi kan grubumda Kritik / Afet çağrısı varsa sessiz saatleri aş',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  value: quietHours.allowOwnBloodGroupCriticalOrCrisis,
                  activeColor: AppTheme.primaryRed,
                  onChanged: quietHours.enabled
                      ? (v) => ref
                          .read(quietHoursProvider.notifier)
                          .setAllowOwnBloodGroupCriticalOrCrisis(v)
                      : null,
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed:
                          quietHours.enabled ? () => _pickTime(isStart: true) : null,
                      icon: const Icon(Icons.nights_stay_outlined, size: 16),
                      label: Text(
                        'Başlangıç: ${quietHours.startHour.toString().padLeft(2, '0')}:${quietHours.startMinute.toString().padLeft(2, '0')}',
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: quietHours.enabled
                          ? () => _pickTime(isStart: false)
                          : null,
                      icon: const Icon(Icons.wb_sunny_outlined, size: 16),
                      label: Text(
                        'Bitiş: ${quietHours.endHour.toString().padLeft(2, '0')}:${quietHours.endMinute.toString().padLeft(2, '0')}',
                      ),
                    ),
                    ElevatedButton.icon(
                      key: const Key('quiet_hours_preview_btn'),
                      onPressed: _runQuietHoursPreview,
                      icon: const Icon(Icons.play_arrow_rounded, size: 18),
                      label: const Text('Canlı Test Et (02:30)'),
                    ),
                  ],
                ),
                if (_quietPreviewResult != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    key: const Key('quiet_hours_preview_result'),
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAF7F9),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.borderLight),
                    ),
                    child: Text(
                      _quietPreviewResult!,
                      style: const TextStyle(fontSize: 12, height: 1.4),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: Row(
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSpacing.minTouchTarget,
                ),
                child: ChoiceChip(
                  label: const Text('Tümü'),
                  selected: !showPendingOnly,
                  onSelected: (_) => ref
                      .read(notificationCenterProvider.notifier)
                      .setPendingFilter(false),
                  selectedColor: AppTheme.primaryRed,
                  labelStyle: TextStyle(
                    color: !showPendingOnly ? Colors.white : AppTheme.darkNavy,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSpacing.minTouchTarget,
                ),
                child: ChoiceChip(
                  label: Text('Bekleyen ($pendingCount)'),
                  selected: showPendingOnly,
                  onSelected: (_) => ref
                      .read(notificationCenterProvider.notifier)
                      .setPendingFilter(true),
                  selectedColor: AppTheme.primaryRed,
                  labelStyle: TextStyle(
                    color: showPendingOnly ? Colors.white : AppTheme.darkNavy,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Spacer(),
              TextButton.icon(
                key: const Key('mark_all_read_donor'),
                onPressed: totalDonorUnread == 0
                    ? null
                    : () {
                        ref
                            .read(notificationCenterProvider.notifier)
                            .markAllRead();
                        ref.read(bloodBankProvider.notifier).markAllAlertsRead();
                        ref
                            .read(roleNotificationsProvider.notifier)
                            .markAllRead(AuthRole.donor);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            backgroundColor: AppTheme.successGreen,
                            content: Text(
                              'Tüm bağışçı bildirimleri okundu olarak işaretlendi.',
                            ),
                          ),
                        );
                      },
                icon: const Icon(Icons.done_all_rounded, size: 17),
                label: const Text('Tümünü Okundu İşaretle'),
              ),
            ],
          ),
        ),
        Expanded(
          child: isLoading &&
                  visibleItems.isEmpty &&
                  appointmentAlerts.isEmpty &&
                  pendingConfirmAppointments.isEmpty &&
                  donorRoleItems.isEmpty
              ? const RequestListSkeleton()
              : (visibleItems.isEmpty &&
                      appointmentAlerts.isEmpty &&
                      pendingConfirmAppointments.isEmpty &&
                      donorRoleItems.isEmpty)
                  ? EmptyStateCard(
                      icon: Icons.notifications_none_outlined,
                      title: showPendingOnly
                          ? 'Bekleyen Acil Çağrı Yok'
                          : 'Henüz Bildiriminiz Bulunmuyor',
                      description: showPendingOnly
                          ? 'Tüm acil kan çağrılarını yanıtladınız. Yeni bir uyumlu çağrı geldiğinde anında bildirim alacaksınız.'
                          : 'Yakınınızda kan grubunuzla uyumlu bir acil çağrı açıldığında burada görüntülenecektir.',
                      actionLabel:
                          showPendingOnly ? 'Tüm Bildirimleri Gör' : 'Yenile',
                      onAction: () {
                        if (showPendingOnly) {
                          ref
                              .read(notificationCenterProvider.notifier)
                              .setPendingFilter(false);
                        } else {
                          ref
                              .read(notificationCenterProvider.notifier)
                              .loadNotifications(forceRefresh: true);
                        }
                      },
                    )
                  : RefreshIndicator(
                      onRefresh: () => ref
                          .read(notificationCenterProvider.notifier)
                          .loadNotifications(forceRefresh: true),
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          AppSpacing.xs,
                          AppSpacing.md,
                          96,
                        ),
                        children: [
                          // Katman 3: Onay Bekleyen Randevular için 12 Saat Kala Onay Kartı
                          for (final apt in pendingConfirmAppointments)
                            Card(
                              key: Key('notif_pending_confirm_${apt.id}'),
                              margin: const EdgeInsets.only(bottom: 10),
                              color: const Color(0xFFFFFBEB),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                                side: const BorderSide(
                                  color: Color(0xFFF59E0B),
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.event_available,
                                          color: Color(0xFFD97706),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            'Randevu Katılım Onayı (${apt.code})',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 13.5,
                                              color: Color(0xFF92400E),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      '${apt.centerName} • ${apt.timeSlot} randevunuz onay bekliyor. Gelmeyecekseniz slotun boşa çıkması için iptal edin.',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AppTheme.darkNavy,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        ElevatedButton.icon(
                                          key: Key(
                                              'notif_confirm_attendance_btn_${apt.id}'),
                                          onPressed: () {
                                            ref
                                                .read(
                                                    bloodBankProvider.notifier)
                                                .confirmAttendance(apt.id);
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              const SnackBar(
                                                backgroundColor:
                                                    AppTheme.successGreen,
                                                content: Text(
                                                  'Katılımınız onaylandı. Randevunuz kesinleşti!',
                                                ),
                                              ),
                                            );
                                          },
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor:
                                                AppTheme.successGreen,
                                            foregroundColor: Colors.white,
                                          ),
                                          icon: const Icon(
                                            Icons.check_circle,
                                            size: 17,
                                          ),
                                          label: const Text(
                                            'Geliyorum, Randevuyu Onayla',
                                          ),
                                        ),
                                        OutlinedButton.icon(
                                          key: Key(
                                              'notif_expire_btn_${apt.id}'),
                                          onPressed: () {
                                            ref
                                                .read(
                                                    bloodBankProvider.notifier)
                                                .expireUnconfirmedAppointment(
                                                    apt.id);
                                          },
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor:
                                                AppTheme.primaryRed,
                                          ),
                                          icon: const Icon(
                                            Icons.timer_off_outlined,
                                            size: 16,
                                          ),
                                          label: const Text(
                                            'Onay Süresi Doldu (Simüle Et)',
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),

                          // Katman 3, 4 & 5: Randevu ve Yedek Liste ("Boşluk Açıldı") Bildirimleri
                          for (final alert in appointmentAlerts)
                            _AppointmentAlertCard(
                              alert: alert,
                              onDismiss: () => ref
                                  .read(bloodBankProvider.notifier)
                                  .markAlertRead(alert.id),
                              onQuickBook: alert.type ==
                                          AppointmentAlertType
                                              .waitlistSlotOpened &&
                                      alert.centerName != null
                                  ? () async {
                                      ref
                                          .read(bloodBankProvider.notifier)
                                          .markAlertRead(alert.id);
                                      await startDonationAppointmentFlow(
                                        context,
                                        ref,
                                        centerName: alert.centerName!,
                                        approximateArea:
                                            alert.approximateArea ??
                                                'Kan Bağışı Merkezi',
                                      );
                                    }
                                  : null,
                            ),

                          // Bağışçı Bilgilendirme / Teşekkür / Uygunluk Bildirimleri
                          if (!showPendingOnly)
                            for (final dItem in donorRoleItems)
                              _RoleNotificationCard(
                                item: dItem,
                                onMarkRead: () => ref
                                    .read(roleNotificationsProvider.notifier)
                                    .markRead(AuthRole.donor, dItem.id),
                              ),

                          // Acil Kan Çağrısı Bildirimleri
                          for (var i = 0; i < visibleItems.length; i++) ...[
                            if (i > 0)
                              const SizedBox(height: AppSpacing.sm + 4),
                            EmergencyNotificationCard(
                              item: visibleItems[i],
                              isProcessing: processingId == visibleItems[i].id,
                              onAccept: () =>
                                  _handleRespond(visibleItems[i].id, true),
                              onDecline: () =>
                                  _handleRespond(visibleItems[i].id, false),
                            ),
                          ],
                        ],
                      ),
                    ),
        ),
      ],
    );
  }
}

class _AppointmentAlertCard extends StatelessWidget {
  const _AppointmentAlertCard({
    required this.alert,
    required this.onDismiss,
    this.onQuickBook,
  });

  final AppointmentAlertNotification alert;
  final VoidCallback onDismiss;
  final VoidCallback? onQuickBook;

  @override
  Widget build(BuildContext context) {
    final isWaitlist = alert.type == AppointmentAlertType.waitlistSlotOpened;
    final isWarning = alert.type == AppointmentAlertType.noShowWarning ||
        alert.type == AppointmentAlertType.autoCancelled;
    final accent = isWaitlist
        ? AppTheme.successGreen
        : (isWarning ? AppTheme.primaryRed : const Color(0xFFD97706));

    return Card(
      key: Key('appointment_alert_${alert.id}'),
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: accent.withOpacity(0.45)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isWaitlist
                      ? Icons.notifications_active_rounded
                      : (isWarning
                          ? Icons.warning_amber_rounded
                          : Icons.schedule_rounded),
                  color: accent,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    alert.title,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                      color: accent,
                    ),
                  ),
                ),
                if (!alert.isRead)
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              alert.message,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppTheme.darkNavy,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (onQuickBook != null)
                  ElevatedButton.icon(
                    key: Key('waitlist_quick_book_${alert.id}'),
                    onPressed: onQuickBook,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryRed,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.event_available, size: 17),
                    label: const Text('Hemen Randevu Al'),
                  ),
                if (!alert.isRead)
                  TextButton(
                    onPressed: onDismiss,
                    child: const Text('Okundu İşaretle'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleNotificationCard extends StatelessWidget {
  const _RoleNotificationCard({
    required this.item,
    required this.onMarkRead,
  });

  final RoleNotificationItem item;
  final VoidCallback onMarkRead;

  Color _accent() {
    switch (item.severity) {
      case RoleNotificationSeverity.critical:
        return AppTheme.primaryRed;
      case RoleNotificationSeverity.warning:
        return const Color(0xFFD97706);
      case RoleNotificationSeverity.info:
        return AppTheme.darkNavy;
    }
  }

  IconData _icon() {
    switch (item.category) {
      case RoleNotificationCategory.donorAppointment:
        return Icons.event_available_outlined;
      case RoleNotificationCategory.donorEligibility:
        return Icons.volunteer_activism_outlined;
      case RoleNotificationCategory.donorEmergency:
        return Icons.emergency_outlined;
      case RoleNotificationCategory.hospitalCrossMatch:
        return Icons.biotech_outlined;
      case RoleNotificationCategory.hospitalTtlWarning:
        return Icons.timer_outlined;
      case RoleNotificationCategory.hospitalCriticalStock:
        return Icons.inventory_2_outlined;
      case RoleNotificationCategory.hospitalCourier:
        return Icons.local_shipping_outlined;
      case RoleNotificationCategory.ministryRegionalStock:
        return Icons.public_outlined;
      case RoleNotificationCategory.ministrySuspiciousReport:
        return Icons.flag_outlined;
      case RoleNotificationCategory.ministryLookbackRecall:
        return Icons.coronavirus_outlined;
      case RoleNotificationCategory.ministryDevopsIot:
        return Icons.sensors_off_outlined;
    }
  }

  String _formatTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Az önce';
    if (diff.inMinutes < 60) return '${diff.inMinutes} dk önce';
    if (diff.inHours < 24) return '${diff.inHours} sa önce';
    return '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')}.${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final accent = _accent();
    return Card(
      key: Key('role_notif_card_${item.id}'),
      margin: const EdgeInsets.only(bottom: 10),
      color: item.isRead ? Colors.white : accent.withOpacity(0.04),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: item.isRead
              ? AppTheme.borderLight
              : accent.withOpacity(0.45),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: accent.withOpacity(0.12),
                  child: Icon(_icon(), size: 18, color: accent),
                ),
                const SizedBox(width: 10),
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
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: accent.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              item.category.label,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: accent,
                              ),
                            ),
                          ),
                          if (item.sourceLabel != null)
                            Text(
                              item.sourceLabel!,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppTheme.slateMuted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          Text(
                            '• ${_formatTime(item.createdAt)}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppTheme.slateMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.title,
                        style: TextStyle(
                          fontWeight:
                              item.isRead ? FontWeight.w700 : FontWeight.w800,
                          fontSize: 13.5,
                          color: AppTheme.darkNavy,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!item.isRead)
                  Container(
                    width: 9,
                    height: 9,
                    margin: const EdgeInsets.only(top: 4),
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              item.message,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppTheme.darkNavy,
                height: 1.38,
              ),
            ),
            if (item.referenceCode != null || !item.isRead) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  if (item.referenceCode != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Ref: ${item.referenceCode}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.darkNavy,
                        ),
                      ),
                    ),
                  const Spacer(),
                  if (!item.isRead)
                    TextButton.icon(
                      key: Key('role_notif_mark_read_${item.id}'),
                      onPressed: onMarkRead,
                      icon: const Icon(Icons.check, size: 15),
                      label: const Text('Okundu İşaretle'),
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
