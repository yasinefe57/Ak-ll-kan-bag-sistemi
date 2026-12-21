import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/empty_state_card.dart';
import '../../../core/widgets/skeleton_widgets.dart';
import '../../auth/providers/auth_provider.dart';
import '../../eligibility/widgets/pre_donation_screening_sheet.dart';
import '../../ministry/providers/crisis_mode_provider.dart';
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
      ref.read(notificationCenterProvider.notifier).initialize();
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

    return Column(
      children: [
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
            ],
          ),
        ),
        Expanded(
          child: isLoading && visibleItems.isEmpty
              ? const RequestListSkeleton()
              : visibleItems.isEmpty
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
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          AppSpacing.xs,
                          AppSpacing.md,
                          96,
                        ),
                        itemCount: visibleItems.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppSpacing.sm + 4),
                        itemBuilder: (context, index) {
                          final item = visibleItems[index];
                          return EmergencyNotificationCard(
                            item: item,
                            isProcessing: processingId == item.id,
                            onAccept: () => _handleRespond(item.id, true),
                            onDecline: () => _handleRespond(item.id, false),
                          );
                        },
                      ),
                    ),
        ),
      ],
    );
  }
}
