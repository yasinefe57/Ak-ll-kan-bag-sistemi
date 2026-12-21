import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../models/cold_chain_models.dart';
import '../providers/cold_chain_provider.dart';

/// Donör panelinde son bağıştan itibaren 24 saat boyunca aktif olan
/// "Bağış Sonrası Durum / Yan Etki Bildirimi" kartı.
class PostDonationSafetyCard extends ConsumerStatefulWidget {
  const PostDonationSafetyCard({
    super.key,
    required this.donationId,
    required this.donorName,
    required this.bloodGroup,
    required this.lastDonationAt,
  });

  final String donationId;
  final String donorName;
  final String bloodGroup;
  final DateTime? lastDonationAt;

  @override
  ConsumerState<PostDonationSafetyCard> createState() =>
      _PostDonationSafetyCardState();
}

class _PostDonationSafetyCardState
    extends ConsumerState<PostDonationSafetyCard> {
  final Set<PostDonationSymptom> _selected = <PostDonationSymptom>{};
  PostDonationSeverity _severity = PostDonationSeverity.mild;
  final TextEditingController _noteCtrl = TextEditingController();
  PostDonationReport? _lastSubmitted;

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  void _toggleSymptom(PostDonationSymptom s) {
    setState(() {
      if (s == PostDonationSymptom.feelingGood) {
        _selected
          ..clear()
          ..add(s);
        _severity = PostDonationSeverity.mild;
        return;
      }
      _selected.remove(PostDonationSymptom.feelingGood);
      if (_selected.contains(s)) {
        _selected.remove(s);
      } else {
        _selected.add(s);
      }
    });
  }

  void _submit() {
    if (_selected.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lütfen en az bir durum veya belirti seçin.'),
        ),
      );
      return;
    }

    final report = ref.read(postDonationSafetyProvider.notifier).submitReport(
          donationId: widget.donationId,
          donorName: widget.donorName,
          bloodGroup: widget.bloodGroup,
          symptoms: _selected.toList(),
          severity: _severity,
          note: _noteCtrl.text,
        );

    setState(() {
      _lastSubmitted = report;
      _noteCtrl.clear();
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: report.isWellnessOnly
            ? AppTheme.successGreen
            : AppTheme.primaryRedDark,
        content: Text(
          report.isWellnessOnly
              ? 'Durum bildiriminiz kaydedildi. Teşekkür ederiz.'
              : 'Bildiriminiz tıbbi ekibe iletildi ve Audit Log\'a kaydedildi.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final safetyState = ref.watch(postDonationSafetyProvider);
    final effectiveDonationAt =
        safetyState.simulatedRecentDonationAt ?? widget.lastDonationAt;
    final within24h =
        PostDonationSafetyNotifier.isWithin24Hours(effectiveDonationAt);

    if (!within24h) {
      return Card(
        key: const Key('post_donation_inactive_card'),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const Icon(
                Icons.health_and_safety_outlined,
                color: AppTheme.slateMuted,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bağış Sonrası 24 Saat Güvenlik Takibi',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                    Text(
                      'Son bağışınızdan 24 saatten fazla geçtiği için yan etki bildirim penceresi kapalı.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.slateMuted,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                key: const Key('post_donation_demo_activate_btn'),
                onPressed: () => ref
                    .read(postDonationSafetyProvider.notifier)
                    .activateDemo24hWindow(),
                child: const Text('24s Demo Aç'),
              ),
            ],
          ),
        ),
      );
    }

    final remaining = PostDonationSafetyNotifier.remainingWindow(
      effectiveDonationAt!,
    );
    final remHours = remaining.inHours;
    final remMins = remaining.inMinutes.remainder(60);

    return Card(
      key: const Key('post_donation_safety_card'),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFF5B7BF), width: 1.4),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.monitor_heart_outlined,
                  color: AppTheme.primaryRed,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Bağış Sonrası Durum / Yan Etki Bildirimi',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDECEE),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    'Kalan: ${remHours}s ${remMins}dk',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primaryRed,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Son bağışınızdan sonraki 24 saat boyunca durumunuzu tıbbi ekibimize anında bildirebilirsiniz.',
              style: TextStyle(fontSize: 12.5, color: AppTheme.slateMuted),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final symptom in PostDonationSymptom.values)
                  FilterChip(
                    key: Key('symptom_chip_${symptom.name}'),
                    label: Text(symptom.label),
                    selected: _selected.contains(symptom),
                    selectedColor: symptom == PostDonationSymptom.feelingGood
                        ? AppTheme.successGreen
                        : AppTheme.primaryRed,
                    checkmarkColor: Colors.white,
                    labelStyle: TextStyle(
                      color: _selected.contains(symptom)
                          ? Colors.white
                          : AppTheme.darkNavy,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                    onSelected: (_) => _toggleSymptom(symptom),
                  ),
              ],
            ),
            if (_selected.isNotEmpty &&
                !_selected.contains(PostDonationSymptom.feelingGood)) ...[
              const SizedBox(height: 12),
              const Text(
                'Şiddet Seviyesi',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final sev in PostDonationSeverity.values)
                    ChoiceChip(
                      key: Key('severity_chip_${sev.name}'),
                      label: Text(sev.label),
                      selected: _severity == sev,
                      selectedColor: sev == PostDonationSeverity.urgent
                          ? AppTheme.primaryRedDark
                          : AppTheme.darkNavy,
                      labelStyle: TextStyle(
                        color: _severity == sev ? Colors.white : AppTheme.darkNavy,
                        fontWeight: FontWeight.w700,
                      ),
                      onSelected: (_) => setState(() => _severity = sev),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            TextField(
              key: const Key('post_donation_note_field'),
              controller: _noteCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Kısa Not (İsteğe bağlı)',
                hintText: 'Örn. Bağıştan 1 saat sonra hafif baş dönmesi başladı',
                isDense: true,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                key: const Key('post_donation_submit_btn'),
                onPressed: _submit,
                icon: const Icon(Icons.send_outlined, size: 18),
                label: const Text('Tıbbi Ekibe Bildir'),
              ),
            ),
            if (_lastSubmitted != null) ...[
              const SizedBox(height: 12),
              Container(
                key: const Key('post_donation_guidance_box'),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _lastSubmitted!.isWellnessOnly
                      ? const Color(0xFFECFDF3)
                      : const Color(0xFFFFF5F6),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _lastSubmitted!.isWellnessOnly
                        ? AppTheme.successGreen
                        : AppTheme.primaryRed,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      _lastSubmitted!.isWellnessOnly
                          ? Icons.check_circle_outline
                          : Icons.medical_information_outlined,
                      color: _lastSubmitted!.isWellnessOnly
                          ? AppTheme.successGreen
                          : AppTheme.primaryRed,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _lastSubmitted!.medicalGuidance,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.darkNavy,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
