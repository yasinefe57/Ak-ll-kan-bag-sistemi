import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../models/blood_request_model.dart';
import '../services/smart_matching_service.dart';

/// Acil Kan Talebi 3. adımında gösterilen KVKK uyumlu Akıllı Eşleştirme ve
/// Kademeli Dalga Çağrısı (1. Dalga 0–5 km, 2. Dalga 5–15 km) önizleme kartı.
class SmartMatchingPreviewCard extends StatefulWidget {
  const SmartMatchingPreviewCard({
    super.key,
    required this.bloodGroup,
    required this.urgency,
    required this.unitsNeeded,
  });

  final String bloodGroup;
  final RequestUrgency urgency;
  final int unitsNeeded;

  @override
  State<SmartMatchingPreviewCard> createState() =>
      _SmartMatchingPreviewCardState();
}

class _SmartMatchingPreviewCardState extends State<SmartMatchingPreviewCard> {
  bool _wave2Activated = false;

  @override
  Widget build(BuildContext context) {
    final plan = SmartMatchingService.buildWavePlan(
      targetBloodGroup: widget.bloodGroup,
      urgency: widget.urgency,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryRed.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.hub_outlined,
                    color: AppTheme.primaryRed,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Akıllı Donör Eşleştirme & Dalga Planı',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.darkNavy,
                        ),
                      ),
                      Text(
                        'Mesafe, ETA, uygunluk ve bildirim yorgunluğu puanlaması',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppTheme.slateMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Dalga özet rozetleri
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _WaveStatPill(
                  label: '1. Dalga (0–5 km)',
                  value: '${plan.wave1Donors.length} donör',
                  color: AppTheme.primaryRed,
                ),
                _WaveStatPill(
                  label: '2. Dalga (5–15 km)',
                  value: '${plan.wave2Donors.length} donör',
                  color: AppTheme.warningAmber,
                ),
                _WaveStatPill(
                  label: 'Bekleme/Uygun Değil',
                  value: '${plan.excludedIneligibleCount} elendi',
                  color: AppTheme.slateMuted,
                ),
              ],
            ),
            const SizedBox(height: 14),

            // 1. Dalga listesi
            _WaveHeader(
              wave: MatchWave.wave1,
              active: true,
              count: plan.wave1Donors.length,
            ),
            const SizedBox(height: 8),
            if (plan.wave1Donors.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 6),
                child: Text(
                  '0–5 km yarıçapında uyumlu donör bulunamadı; 2. dalga doğrudan önerilir.',
                  style: TextStyle(fontSize: 12.5, color: AppTheme.slateMuted),
                ),
              )
            else
              for (final match in plan.wave1Donors.take(3))
                _MatchedDonorTile(match: match),

            const SizedBox(height: 12),

            // 2. Dalga kademeli genişletme simülasyonu
            if (!_wave2Activated)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => setState(() => _wave2Activated = true),
                  icon: const Icon(Icons.radar_outlined, size: 18),
                  label: Text(
                    '2. Dalgayı Simüle Et (5–15 km • ${plan.wave2Donors.length} Donör)',
                  ),
                ),
              )
            else ...[
              _WaveHeader(
                wave: MatchWave.wave2,
                active: true,
                count: plan.wave2Donors.length,
              ),
              const SizedBox(height: 8),
              if (plan.wave2Donors.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    '5–15 km yarıçapında ek donör bulunamadı.',
                    style: TextStyle(fontSize: 12.5, color: AppTheme.slateMuted),
                  ),
                )
              else
                for (final match in plan.wave2Donors.take(3))
                  _MatchedDonorTile(match: match),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => setState(() => _wave2Activated = false),
                  child: const Text('2. Dalga Önizlemesini Gizle'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _WaveStatPill extends StatelessWidget {
  const _WaveStatPill({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.09),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.28)),
      ),
      child: Text(
        '$label: $value',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _WaveHeader extends StatelessWidget {
  const _WaveHeader({
    required this.wave,
    required this.active,
    required this.count,
  });

  final MatchWave wave;
  final bool active;
  final int count;

  @override
  Widget build(BuildContext context) {
    final color =
        wave == MatchWave.wave1 ? AppTheme.primaryRed : AppTheme.warningAmber;
    return Row(
      children: [
        Icon(
          wave == MatchWave.wave1
              ? Icons.bolt_rounded
              : Icons.podcasts_rounded,
          size: 16,
          color: color,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            '${wave.label} — $count Uyumlu Donör',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ),
        if (active)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              wave == MatchWave.wave1 ? 'Anında Çağrı' : 'Genişletilmiş',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
      ],
    );
  }
}

class _MatchedDonorTile extends StatelessWidget {
  const _MatchedDonorTile({required this.match});

  final SmartMatchedDonor match;

  @override
  Widget build(BuildContext context) {
    final d = match.candidate;
    final scoreColor = match.roundedScore >= 80
        ? AppTheme.successGreen
        : match.roundedScore >= 60
            ? AppTheme.warningAmber
            : AppTheme.primaryRed;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppTheme.backgroundLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderLight),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: AppTheme.primaryRed.withOpacity(0.12),
            child: Text(
              d.bloodGroup,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w900,
                color: AppTheme.primaryRed,
              ),
            ),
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
                    Text(
                      d.maskedName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: AppTheme.darkNavy,
                      ),
                    ),
                    if (match.isExactBloodMatch)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.successGreen.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'Tam Uyum',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.successGreen,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '~${d.distanceKm.toStringAsFixed(1)} km • ETA ${d.estimatedMinutes} dk • Son 7g: ${d.callsLast7Days} çağrı',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppTheme.slateMuted,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: scoreColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              children: [
                Text(
                  '%${match.roundedScore}',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: scoreColor,
                  ),
                ),
                Text(
                  'Skor',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: scoreColor,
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
