import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/connectivity/lite_mode_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../blood_bank/providers/blood_bank_provider.dart';
import '../../blood_bank/services/center_queue_service.dart';
import '../../request/providers/emergency_request_provider.dart';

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

/// 2G / Kırsal bağlantılar için görsel, animasyon ve harita katmanı içermeyen
/// ultra hafif metin tabanlı arayüz.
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

  @override
  Widget build(BuildContext context) {
    final requests = ref.watch(
      activeRequestsProvider.select((s) => s.items),
    );
    final centers = ref.watch(
      centerQueueProvider.select((s) => s.centers),
    );
    final activeTicket = ref.watch(
      centerQueueProvider.select((s) => s.activeTicket),
    );
    final activeAppointments = ref.watch(
      bloodBankProvider.select((s) => s.activeAppointments),
    );

    return Column(
      key: const Key('lite_mode_shell'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          color: const Color(0xFF4A0B16),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              const Icon(Icons.bolt_rounded, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'LITE / DÜŞÜK VERİ MODU AKTİF (Harita ve görseller kapalı)',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              TextButton(
                key: const Key('lite_mode_exit_btn'),
                onPressed: () =>
                    ref.read(liteModeProvider.notifier).setEnabled(false),
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                child: const Text('Normal Mod'),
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
              ChoiceChip(
                key: const Key('lite_tab_requests'),
                label: const Text('Acil Çağrılar'),
                selected: _tabIndex == 0,
                selectedColor: AppTheme.primaryRed,
                labelStyle: TextStyle(
                  color: _tabIndex == 0 ? Colors.white : AppTheme.darkNavy,
                  fontWeight: FontWeight.w700,
                ),
                onSelected: (_) => setState(() => _tabIndex = 0),
              ),
              ChoiceChip(
                key: const Key('lite_tab_centers'),
                label: const Text('En Yakın Merkezler'),
                selected: _tabIndex == 1,
                selectedColor: AppTheme.primaryRed,
                labelStyle: TextStyle(
                  color: _tabIndex == 1 ? Colors.white : AppTheme.darkNavy,
                  fontWeight: FontWeight.w700,
                ),
                onSelected: (_) => setState(() => _tabIndex = 1),
              ),
              ChoiceChip(
                key: const Key('lite_tab_appointment'),
                label: const Text('Temel Randevu'),
                selected: _tabIndex == 2,
                selectedColor: AppTheme.primaryRed,
                labelStyle: TextStyle(
                  color: _tabIndex == 2 ? Colors.white : AppTheme.darkNavy,
                  fontWeight: FontWeight.w700,
                ),
                onSelected: (_) => setState(() => _tabIndex = 2),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              if (_tabIndex == 0) ...[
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
              ] else if (_tabIndex == 1) ...[
                const Text(
                  'En Yakın Kan Merkezleri (Metin Listesi)',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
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
                              const SizedBox(height: 2),
                              Text(
                                '${c.distanceKm.toStringAsFixed(1)} km • Yoğunluk: ${c.crowdLevel.label} (~${c.estimatedWaitMinutes} dk)',
                                style: const TextStyle(fontSize: 12.5),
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
              ] else ...[
                const Text(
                  'Temel Hızlı Randevu',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: _selectedCenterId,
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
                        onChanged: (v) {
                          if (v != null) setState(() => _selectedSlot = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  key: const Key('lite_book_appointment_btn'),
                  onPressed: () {
                    final chosen = centers.firstWhere(
                      (c) => c.centerId == _selectedCenterId,
                      orElse: () => centers.first,
                    );
                    final apt =
                        ref.read(bloodBankProvider.notifier).bookAppointment(
                              centerName: chosen.centerName,
                              approximateArea: chosen.district,
                              date: DateTime.now().add(const Duration(days: 1)),
                              timeSlot: _selectedSlot,
                              bloodGroup: _selectedBloodGroup,
                            );
                    setState(() {
                      _bookingFeedback =
                          'Randevu oluşturuldu: ${apt.code} (${apt.centerName}, ${apt.timeSlot})';
                    });
                  },
                  child: const Text('Randevuyu Onayla (Düşük Veri)'),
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
              ],
            ],
          ),
        ),
      ],
    );
  }
}
