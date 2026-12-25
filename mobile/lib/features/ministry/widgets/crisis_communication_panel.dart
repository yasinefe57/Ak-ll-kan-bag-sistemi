import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../models/crisis_communication_models.dart';
import '../services/crisis_communication_service.dart';

/// Faz V2-16: Bakanlık Kriz İletişimi & Kamu Spotu Merkezi Paneli.
/// Yalnızca `ministry` rolüne açık Ulusal Komuta Merkezi içinde lazy-loaded olarak yüklenir.
class CrisisCommunicationPanel extends ConsumerStatefulWidget {
  const CrisisCommunicationPanel({
    super.key,
    required this.actorRole,
    required this.actorName,
  });

  final String actorRole;
  final String actorName;

  @override
  ConsumerState<CrisisCommunicationPanel> createState() =>
      _CrisisCommunicationPanelState();
}

class _CrisisCommunicationPanelState
    extends ConsumerState<CrisisCommunicationPanel> {
  int _channelIndex = 0; // 0: SMS, 1: Sosyal Medya, 2: Basın Bülteni
  late final TextEditingController _smsCtrl;
  late final TextEditingController _socialCtrl;
  late final TextEditingController _pressCtrl;

  bool get _hasAccess => widget.actorRole == 'ministry';

  @override
  void initState() {
    super.initState();
    final draft = ref.read(crisisCommunicationProvider).draft;
    _smsCtrl = TextEditingController(text: draft.smsText);
    _socialCtrl = TextEditingController(text: draft.socialMediaText);
    _pressCtrl = TextEditingController(text: draft.pressReleaseText);
  }

  @override
  void dispose() {
    _smsCtrl.dispose();
    _socialCtrl.dispose();
    _pressCtrl.dispose();
    super.dispose();
  }

  void _syncControllersFromDraft(CrisisBroadcastDraft draft) {
    if (_smsCtrl.text != draft.smsText) _smsCtrl.text = draft.smsText;
    if (_socialCtrl.text != draft.socialMediaText) {
      _socialCtrl.text = draft.socialMediaText;
    }
    if (_pressCtrl.text != draft.pressReleaseText) {
      _pressCtrl.text = draft.pressReleaseText;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasAccess) {
      return Container(
        key: const Key('crisis_comms_rbac_denied'),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF2F2),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.primaryRed),
        ),
        child: const Row(
          children: [
            Icon(Icons.lock_outline, color: AppTheme.primaryRedDark),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Kriz İletişimi & Kamu Spotu Merkezi yalnızca Bakanlık Komuta Merkezi rolüne açıktır.',
                style: TextStyle(
                  color: AppTheme.primaryRedDark,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final selectedProvince = ref.watch(
      crisisCommunicationProvider.select((s) => s.selectedProvince),
    );
    final selectedBlood = ref.watch(
      crisisCommunicationProvider.select((s) => s.selectedBloodGroup),
    );
    final selectedUrgency = ref.watch(
      crisisCommunicationProvider.select((s) => s.selectedUrgency),
    );
    final draft = ref.watch(
      crisisCommunicationProvider.select((s) => s.draft),
    );
    final history = ref.watch(
      crisisCommunicationProvider.select((s) => s.history),
    );
    final statusMsg = ref.watch(
      crisisCommunicationProvider.select((s) => s.lastStatusMessage),
    );

    _syncControllersFromDraft(draft);

    final activeText = _channelIndex == 0
        ? _smsCtrl.text
        : _channelIndex == 1
            ? _socialCtrl.text
            : _pressCtrl.text;

    return Column(
      key: const Key('crisis_comms_panel_root'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryRed.withOpacity(0.10),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.campaign_rounded,
                        color: AppTheme.primaryRed,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Kriz İletişimi & Kamu Spotu Merkezi',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'İl/bölge, kan grubu ve aciliyet seçimiyle kurumsal SMS, Sosyal Medya ve Resmi Basın Bülteni üretimi',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.slateMuted,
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
                  runSpacing: 10,
                  children: [
                    SizedBox(
                      width: 185,
                      child: DropdownButtonFormField<String>(
                        key: const Key('crisis_province_dropdown'),
                        value: selectedProvince,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'İl / Bölge',
                          isDense: true,
                        ),
                        items: [
                          for (final p in CrisisCommunicationNotifier.provinces)
                            DropdownMenuItem(
                              value: p,
                              child: Text(p, overflow: TextOverflow.ellipsis),
                            ),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            ref
                                .read(crisisCommunicationProvider.notifier)
                                .updateSelection(province: v);
                          }
                        },
                      ),
                    ),
                    SizedBox(
                      width: 170,
                      child: DropdownButtonFormField<String>(
                        key: const Key('crisis_blood_dropdown'),
                        value: selectedBlood,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Kan Grubu',
                          isDense: true,
                        ),
                        items: [
                          for (final g
                              in CrisisCommunicationNotifier.bloodGroups)
                            DropdownMenuItem(
                              value: g,
                              child: Text(g, overflow: TextOverflow.ellipsis),
                            ),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            ref
                                .read(crisisCommunicationProvider.notifier)
                                .updateSelection(bloodGroup: v);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'Aciliyet Seviyesi',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final level in CrisisUrgencyLevel.values)
                      ChoiceChip(
                        key: Key('crisis_urgency_${level.name}'),
                        label: Text(level.label),
                        selected: selectedUrgency == level,
                        selectedColor: AppTheme.primaryRed,
                        labelStyle: TextStyle(
                          color: selectedUrgency == level
                              ? Colors.white
                              : AppTheme.darkNavy,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                        onSelected: (_) => ref
                            .read(crisisCommunicationProvider.notifier)
                            .updateSelection(urgency: level),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // 3 Kanallı Canlı Önizleme ve Düzenleme Kartı
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      key: const Key('crisis_channel_sms'),
                      label: Text('Bölgesel SMS (${_smsCtrl.text.length}/160)'),
                      selected: _channelIndex == 0,
                      selectedColor: AppTheme.primaryRedDark,
                      labelStyle: TextStyle(
                        color: _channelIndex == 0
                            ? Colors.white
                            : AppTheme.darkNavy,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                      onSelected: (_) => setState(() => _channelIndex = 0),
                    ),
                    ChoiceChip(
                      key: const Key('crisis_channel_social'),
                      label: const Text('Sosyal Medya (X / Instagram)'),
                      selected: _channelIndex == 1,
                      selectedColor: AppTheme.primaryRedDark,
                      labelStyle: TextStyle(
                        color: _channelIndex == 1
                            ? Colors.white
                            : AppTheme.darkNavy,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                      onSelected: (_) => setState(() => _channelIndex = 1),
                    ),
                    ChoiceChip(
                      key: const Key('crisis_channel_press'),
                      label: const Text('Resmi Basın Bülteni'),
                      selected: _channelIndex == 2,
                      selectedColor: AppTheme.primaryRedDark,
                      labelStyle: TextStyle(
                        color: _channelIndex == 2
                            ? Colors.white
                            : AppTheme.darkNavy,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                      onSelected: (_) => setState(() => _channelIndex = 2),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_channelIndex == 0)
                  TextField(
                    key: const Key('crisis_sms_editor'),
                    controller: _smsCtrl,
                    maxLines: 3,
                    maxLength: 160,
                    decoration: const InputDecoration(
                      labelText: 'Bölgesel SMS Metni (160 karakter uyumlu)',
                    ),
                    onChanged: (v) => ref
                        .read(crisisCommunicationProvider.notifier)
                        .updateDraftTexts(smsText: v),
                  )
                else if (_channelIndex == 1)
                  TextField(
                    key: const Key('crisis_social_editor'),
                    controller: _socialCtrl,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      labelText: 'Sosyal Medya (X / Instagram) Duyuru Metni',
                    ),
                    onChanged: (v) => ref
                        .read(crisisCommunicationProvider.notifier)
                        .updateDraftTexts(socialMediaText: v),
                  )
                else
                  TextField(
                    key: const Key('crisis_press_editor'),
                    controller: _pressCtrl,
                    maxLines: 6,
                    decoration: const InputDecoration(
                      labelText:
                          'Resmi Basın Bülteni (T.C. Sağlık Bakanlığı / Kızılay)',
                    ),
                    onChanged: (v) => ref
                        .read(crisisCommunicationProvider.notifier)
                        .updateDraftTexts(pressReleaseText: v),
                  ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ElevatedButton.icon(
                      key: const Key('crisis_simulate_broadcast_btn'),
                      onPressed: () {
                        final rec = ref
                            .read(crisisCommunicationProvider.notifier)
                            .simulateBroadcast(
                              actorRole: widget.actorRole,
                              actorName: widget.actorName,
                            );
                        if (rec != null && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: AppTheme.successGreen,
                              content: Text(
                                'Yayın simülasyonu başlatıldı (${rec.id}) ve Audit Log\'a işlendi.',
                              ),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.broadcast_on_home_rounded, size: 18),
                      label: const Text('Tek Tıkla Yayın Simülasyonu Başlat'),
                    ),
                    OutlinedButton.icon(
                      key: const Key('crisis_copy_channel_btn'),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: activeText));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            backgroundColor: AppTheme.successGreen,
                            content: Text('Aktif kanal duyuru metni kopyalandı.'),
                          ),
                        );
                      },
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      label: const Text('Metni Kopyala'),
                    ),
                  ],
                ),
                if (statusMsg != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    key: const Key('crisis_broadcast_status_banner'),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF3),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFBBF7D0)),
                    ),
                    child: Text(
                      statusMsg,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.successGreen,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),

        if (history.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Son Yayın Simülasyonları (Audit Log Kayıtlı)',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  for (final rec in history)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.verified_outlined,
                            size: 18,
                            color: AppTheme.successGreen,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${rec.id} • ${rec.province} / ${rec.bloodGroup} (${rec.urgency.label})',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                          Text(
                            '~${rec.estimatedReach} erişim',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.primaryRed,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
