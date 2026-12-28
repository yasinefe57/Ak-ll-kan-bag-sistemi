import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/connectivity/lite_mode_provider.dart';
import '../../../core/connectivity/lite_offline_queue_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/searchable_province_field.dart';
import '../../auth/models/auth_models.dart';
import '../../auth/providers/auth_provider.dart';
import '../../blood_bank/providers/blood_bank_provider.dart';
import '../../blood_bank/services/center_queue_service.dart';
import '../../request/providers/emergency_request_provider.dart';
import 'lite_mode_role_views.dart';

/// Aktif role göre Lite Modu üst şerit etiketini döndürür.
String liteRoleBadgeLabel(AuthRole role) {
  if (role.isHospital) return 'Hastane Lite';
  if (role.isMinistry) return 'Bakanlık Lite';
  return 'Bağışçı Lite';
}

/// Çevrimdışı kuyruğu senkronize eder ve varsa kullanıcıya bildirim (toast) gösterir.
int syncOfflineQueueWithToast(BuildContext context, WidgetRef ref) {
  final synced = ref.read(liteOfflineQueueProvider.notifier).syncAll();
  if (synced > 0 && context.mounted) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(
      SnackBar(
        key: const Key('lite_offline_sync_toast'),
        backgroundColor: AppTheme.successGreen,
        behavior: SnackBarBehavior.floating,
        content: Text(
          buildOfflineSyncToastMessage(synced),
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
  return synced;
}

/// Yavaş bağlantı algılandığında üstte gösterilen otomatik Lite Mod öneri bandı.
class LiteModeSuggestionBanner extends ConsumerWidget {
  const LiteModeSuggestionBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shouldShow = ref.watch(
      liteModeProvider.select((s) => s.shouldShowSuggestionBanner),
    );
    final kbps = ref.watch(
      liteModeProvider.select((s) => s.estimatedKbps),
    );

    if (!shouldShow) return const SizedBox.shrink();

    return Container(
      key: const Key('lite_mode_suggestion_banner'),
      width: double.infinity,
      color: const Color(0xFFFFFBEB),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Wrap(
        spacing: 10,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.network_check_rounded,
                color: AppTheme.warningAmber,
                size: 20,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Yavaş bağlantı algılandı (~$kbps kbps) — Lite / Düşük Veri Moduna geçilsin mi?',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.darkNavy,
                  ),
                ),
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              FilledButton(
                key: const Key('lite_mode_accept_suggestion_btn'),
                onPressed: () =>
                    ref.read(liteModeProvider.notifier).setEnabled(true),
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primaryRed,
                  minimumSize: const Size(48, 36),
                ),
                child: const Text('Lite Moda Geç'),
              ),
              const SizedBox(width: 6),
              TextButton(
                key: const Key('lite_mode_dismiss_suggestion_btn'),
                onPressed: () =>
                    ref.read(liteModeProvider.notifier).dismissSuggestion(),
                child: const Text('Kapat'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LiteTabSpec {
  const _LiteTabSpec({required this.key, required this.label});

  final Key key;
  final String label;
}

/// 2G / Kırsal bağlantılar için görsel, animasyon ve harita katmanı içermeyen
/// rol tabanlı (RBAC) ultra hafif metin arayüzü.
class LiteModeShell extends ConsumerStatefulWidget {
  const LiteModeShell({super.key});

  @override
  ConsumerState<LiteModeShell> createState() => _LiteModeShellState();
}

class _LiteModeShellState extends ConsumerState<LiteModeShell> {
  int _tabIndex = 0;
  String _selectedCenterId = 'km_ank_kizilay';
  String _selectedBloodGroup = '0-';
  String _selectedSlot = '10:30';
  String? _bookingFeedback;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(activeRequestsProvider.notifier).loadInitial();
    });
  }

  List<_LiteTabSpec> _tabsForRole(AuthRole role) {
    if (role.isHospital) {
      return const [
        _LiteTabSpec(
          key: Key('lite_hospital_tab_order'),
          label: 'Hızlı Acil İstem',
        ),
        _LiteTabSpec(
          key: Key('lite_hospital_tab_crossmatch'),
          label: 'Bekleyen Cross-Match',
        ),
        _LiteTabSpec(
          key: Key('lite_hospital_tab_queue'),
          label: 'Çevrimdışı Kuyruk',
        ),
      ];
    }
    if (role.isMinistry) {
      return const [
        _LiteTabSpec(
          key: Key('lite_ministry_tab_alarms'),
          label: 'Kritik Stok Alarmları',
        ),
        _LiteTabSpec(
          key: Key('lite_ministry_tab_sms'),
          label: 'Acil Seferberlik / SMS',
        ),
        _LiteTabSpec(
          key: Key('lite_ministry_tab_transfers'),
          label: 'Hızlı Transfer Onayı',
        ),
      ];
    }
    return const [
      _LiteTabSpec(
        key: Key('lite_tab_requests'),
        label: 'Acil Çağrılar',
      ),
      _LiteTabSpec(
        key: Key('lite_tab_centers'),
        label: 'En Yakın Merkezler',
      ),
      _LiteTabSpec(
        key: Key('lite_tab_appointment'),
        label: 'Temel Randevu',
      ),
    ];
  }

  void _handleSync() {
    syncOfflineQueueWithToast(context, ref);
  }

  void _handleExitLiteMode() {
    syncOfflineQueueWithToast(context, ref);
    ref.read(liteModeProvider.notifier).setEnabled(false);
  }

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(
      authProvider.select((s) => s.user?.role ?? AuthRole.donor),
    );
    ref.listen<AuthRole>(
      authProvider.select((s) => s.user?.role ?? AuthRole.donor),
      (prev, next) {
        if (prev != next && mounted) {
          setState(() => _tabIndex = 0);
        }
      },
    );

    final pendingQueueCount = ref.watch(
      liteOfflineQueueProvider.select((s) => s.pendingCount),
    );
    final tabs = _tabsForRole(role);
    final safeTabIndex = _tabIndex.clamp(0, tabs.length - 1);
    final roleBadge = liteRoleBadgeLabel(role);

    return Column(
      key: const Key('lite_mode_shell'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          color: const Color(0xFF4A0B16),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Icon(Icons.bolt_rounded, color: Colors.white, size: 18),
                  const Text(
                    'LITE / DÜŞÜK VERİ MODU AKTİF (Harita ve görseller kapalı)',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Container(
                    key: const Key('lite_mode_role_badge'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0x33FFFFFF),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: const Color(0x66FFFFFF)),
                    ),
                    child: Text(
                      roleBadge,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (pendingQueueCount > 0) ...[
                    Container(
                      key: const Key('lite_queue_pending_badge'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.warningAmber,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'Bekleyen $pendingQueueCount İşlem',
                        style: const TextStyle(
                          color: AppTheme.darkNavy,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    FilledButton(
                      key: const Key('lite_queue_sync_btn'),
                      onPressed: _handleSync,
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF4A0B16),
                        minimumSize: const Size(48, 34),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      child: const Text(
                        'Senkronize Et',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                  TextButton(
                    key: const Key('lite_mode_exit_btn'),
                    onPressed: _handleExitLiteMode,
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      minimumSize: const Size(48, 36),
                    ),
                    child: const Text(
                      'Normal Mod',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < tabs.length; i++)
                ChoiceChip(
                  key: tabs[i].key,
                  label: Text(tabs[i].label),
                  selected: safeTabIndex == i,
                  selectedColor: AppTheme.primaryRed,
                  labelStyle: TextStyle(
                    color: safeTabIndex == i ? Colors.white : AppTheme.darkNavy,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) => setState(() => _tabIndex = i),
                ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              if (role.isHospital)
                HospitalLiteView(
                  tabIndex: safeTabIndex,
                  onSyncPressed: _handleSync,
                )
              else if (role.isMinistry)
                MinistryLiteView(tabIndex: safeTabIndex)
              else
                ..._buildDonorContent(safeTabIndex),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _buildDonorContent(int tabIndex) {
    final requests = ref.watch(
      activeRequestsProvider.select((s) => s.items),
    );
    final centers = ref.watch(
      centerQueueProvider.select((s) => s.centers),
    );
    final selectedProvince = ref.watch(
      centerQueueProvider.select((s) => s.selectedProvince),
    );
    final activeTicket = ref.watch(
      centerQueueProvider.select((s) => s.activeTicket),
    );
    final activeAppointments = ref.watch(
      bloodBankProvider.select((s) => s.activeAppointments),
    );

    if (tabIndex == 0) {
      return [
        const Text(
          'Acil Kan Çağrıları (Metin Görünümü)',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        if (requests.isEmpty)
          const Text(
            'Şu an listelenen aktif acil çağrı bulunmuyor.',
            style: TextStyle(color: AppTheme.slateMuted),
          )
        else
          for (final req in requests.take(10))
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: AppTheme.borderLight),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '[${req.bloodGroup}] ${req.hospitalName} • ${req.unitsNeeded} Ünite',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primaryRed,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${req.approximateArea} • ${req.urgency.label}',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                ],
              ),
            ),
      ];
    }

    if (tabIndex == 1) {
      return [
        const Text(
          'En Yakın Kan Merkezleri (Metin Listesi)',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        SearchableProvinceField(
          key: const Key('lite_donor_centers_province_picker'),
          value: selectedProvince,
          labelText: 'İl Seçin (81 İl)',
          isDense: true,
          onChanged: (province) {
            ref.read(centerQueueProvider.notifier).selectProvince(province);
            final updatedCenters = ref.read(centerQueueProvider).centers;
            if (updatedCenters.isNotEmpty) {
              setState(() => _selectedCenterId = updatedCenters.first.centerId);
            }
          },
        ),
        const SizedBox(height: 10),
        if (activeTicket != null)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF3),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFF86EFAC)),
            ),
            child: Text(
              'Aktif Sıranız: ${activeTicket.queueNumber} • ${activeTicket.centerName} (~${activeTicket.estimatedMinutes} dk)',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        for (final c in centers)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: AppTheme.borderLight),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c.centerName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (c.address.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          'Adres: ${c.address}',
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ],
                      if (c.phone.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          'Tel: ${c.phone}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.darkNavy,
                          ),
                        ),
                      ],
                      const SizedBox(height: 2),
                      Text(
                        '${c.distanceKm.toStringAsFixed(1)} km • Yoğunluk: ${c.crowdLevel.label} (~${c.estimatedWaitMinutes} dk)',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.slateMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => ref
                      .read(centerQueueProvider.notifier)
                      .takeQueueTicket(c.centerId),
                  child: const Text('Sıra Al'),
                ),
              ],
            ),
          ),
      ];
    }

    final effectiveCenterId =
        centers.any((c) => c.centerId == _selectedCenterId)
            ? _selectedCenterId
            : centers.first.centerId;

    return [
      const Text(
        'Temel Hızlı Randevu',
        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 10),
      SearchableProvinceField(
        key: const Key('lite_donor_appointment_province_picker'),
        value: selectedProvince,
        labelText: 'İl Seçin (81 İl)',
        isDense: true,
        onChanged: (province) {
          ref.read(centerQueueProvider.notifier).selectProvince(province);
          final updatedCenters = ref.read(centerQueueProvider).centers;
          if (updatedCenters.isNotEmpty) {
            setState(() => _selectedCenterId = updatedCenters.first.centerId);
          }
        },
      ),
      const SizedBox(height: 10),
      DropdownButtonFormField<String>(
        value: effectiveCenterId,
        decoration: const InputDecoration(
          labelText: 'Kan Merkezi',
          border: OutlineInputBorder(),
        ),
        items: [
          for (final c in centers)
            DropdownMenuItem(
              value: c.centerId,
              child: Text(c.centerName),
            ),
        ],
        onChanged: (v) {
          if (v != null) setState(() => _selectedCenterId = v);
        },
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(
            child: DropdownButtonFormField<String>(
              value: _selectedBloodGroup,
              decoration: const InputDecoration(
                labelText: 'Kan Grubu',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final g in const [
                  '0-',
                  '0+',
                  'A-',
                  'A+',
                  'B-',
                  'B+',
                  'AB-',
                  'AB+'
                ])
                  DropdownMenuItem(value: g, child: Text(g)),
              ],
              onChanged: (v) {
                if (v != null) {
                  setState(() => _selectedBloodGroup = v);
                }
              },
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: DropdownButtonFormField<String>(
              value: _selectedSlot,
              decoration: const InputDecoration(
                labelText: 'Saat',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final s in const ['09:30', '10:30', '13:30', '15:00'])
                  DropdownMenuItem(value: s, child: Text(s)),
              ],
              onChanged: ref.watch(
                bloodBankProvider.select(
                  (s) => s.trustProfile.isRestricted(),
                ),
              )
                  ? null
                  : (v) {
                      if (v != null) {
                        setState(() => _selectedSlot = v);
                      }
                    },
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      Builder(
        builder: (context) {
          final trust = ref.watch(
            bloodBankProvider.select((s) => s.trustProfile),
          );
          final isRestricted = trust.noShowCount >= 2 || trust.isRestricted();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isRestricted) ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.primaryRed),
                  ),
                  child: Text(
                    'Üst üste randevuya gelmediğiniz için '
                    '${trust.formattedRestrictedUntil}\'e kadar online randevu alamazsınız. '
                    'Bağış için merkeze randevusuz başvurabilirsiniz.',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primaryRedDark,
                    ),
                  ),
                ),
              ],
              ElevatedButton(
                key: const Key('lite_book_appointment_btn'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                ),
                onPressed: isRestricted
                    ? null
                    : () {
                        final liveTrust =
                            ref.read(bloodBankProvider).trustProfile;
                        if (liveTrust.noShowCount >= 2 ||
                            liveTrust.isRestricted()) {
                          return;
                        }
                        final chosen = centers.firstWhere(
                          (c) => c.centerId == _selectedCenterId,
                          orElse: () => centers.first,
                        );
                        try {
                          final apt = ref
                              .read(bloodBankProvider.notifier)
                              .bookAppointment(
                                centerName: chosen.centerName,
                                approximateArea: chosen.district,
                                date: DateTime.now()
                                    .add(const Duration(days: 1)),
                                timeSlot: _selectedSlot,
                                bloodGroup: _selectedBloodGroup,
                              );
                          ref.read(liteOfflineQueueProvider.notifier).enqueue(
                                role: AuthRole.donor,
                                actionType: OfflineQueueActionType.appointment,
                                title: 'Hızlı Randevu: ${apt.code}',
                                detail:
                                    '${apt.centerName} • ${apt.bloodGroup} • ${apt.timeSlot}',
                              );
                          setState(() {
                            _bookingFeedback =
                                'Randevu oluşturuldu ve kuyruğa eklendi: ${apt.code} (${apt.centerName}, ${apt.timeSlot})';
                          });
                        } on AppointmentGuardException catch (e) {
                          setState(() {
                            _bookingFeedback = e.message;
                          });
                        }
                      },
                child: Text(
                  isRestricted
                      ? 'Online Randevu Kısıtlı'
                      : 'Randevuyu Onayla (Düşük Veri)',
                ),
              ),
            ],
          );
        },
      ),
      if (_bookingFeedback != null) ...[
        const SizedBox(height: 10),
        Text(
          _bookingFeedback!,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: AppTheme.successGreen,
          ),
        ),
      ],
      if (activeAppointments.isNotEmpty) ...[
        const SizedBox(height: 14),
        const Text(
          'Aktif Randevularım',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        for (final apt in activeAppointments)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              '• ${apt.code}: ${apt.centerName} (${apt.timeSlot} • ${apt.bloodGroup})',
              style: const TextStyle(fontSize: 12.5),
            ),
          ),
      ],
    ];
  }
}
