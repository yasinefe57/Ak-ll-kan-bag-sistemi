import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../models/ministry_models.dart';
import '../services/crisis_simulator_service.dart';

/// Bakanlık Komuta Merkezi — "What-If" Ulusal Kriz Simülatörü kartı.
class WhatIfCrisisSimulatorCard extends StatefulWidget {
  const WhatIfCrisisSimulatorCard({
    super.key,
    required this.provinces,
  });

  final List<ProvinceStockStatus> provinces;

  @override
  State<WhatIfCrisisSimulatorCard> createState() =>
      _WhatIfCrisisSimulatorCardState();
}

class _WhatIfCrisisSimulatorCardState extends State<WhatIfCrisisSimulatorCard> {
  CrisisScenarioType _scenario = CrisisScenarioType.majorEarthquake;
  double _dropPercent = 35;

  @override
  Widget build(BuildContext context) {
    final report = CrisisSimulatorService.simulate(
      provinces: widget.provinces,
      scenario: _scenario,
      donationDropPercent: _dropPercent.round(),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.analytics_outlined, color: AppTheme.primaryRed),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '"What-If" Ulusal Kriz Simülatörü',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Senaryo ve bağış düşüş oranına göre illerin kritik eşiğe düşüş süresini ve takviye planını simüle edin.',
              style: TextStyle(fontSize: 12, color: AppTheme.slateMuted),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final sc in CrisisScenarioType.values)
                  ChoiceChip(
                    key: Key('what_if_scenario_${sc.name}'),
                    label: Text(sc.label),
                    selected: _scenario == sc,
                    onSelected: (_) => setState(() => _scenario = sc),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Bağış Düşüş Oranı: %${_dropPercent.round()}',
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
            Slider(
              key: const Key('what_if_drop_slider'),
              value: _dropPercent,
              min: 20,
              max: 50,
              divisions: 6,
              label: '%${_dropPercent.round()}',
              onChanged: (v) => setState(() => _dropPercent = v),
            ),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppTheme.primaryRed.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Kritik İl: ${report.criticalProjections.length} • Tahmini Açık: ${report.totalUnitDeficit} Ünite',
                      key: const Key('what_if_summary_text'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                        color: AppTheme.primaryRedDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            for (final p in report.projections.take(5))
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    SizedBox(
                      width: 78,
                      child: Text(
                        p.provinceName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    Expanded(
                      child: LinearProgressIndicator(
                        value: p.projectedFillPercent / 100.0,
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(99),
                        backgroundColor: const Color(0xFFE6DDE2),
                        color: p.isCritical
                            ? AppTheme.primaryRed
                            : AppTheme.warningAmber,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '%${p.projectedFillPercent} (${p.hoursToCritical}s)',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: p.isCritical
                            ? AppTheme.primaryRedDark
                            : AppTheme.darkNavy,
                      ),
                    ),
                  ],
                ),
              ),
            if (report.reinforcementPlans.isNotEmpty) ...[
              const Divider(height: 18),
              const Text(
                'Önerilen Takviye Kaydırma Planı',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
              ),
              const SizedBox(height: 6),
              for (final plan in report.reinforcementPlans.take(3))
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.local_shipping_outlined,
                        size: 16,
                        color: AppTheme.successGreen,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${plan.fromProvince} → ${plan.toProvince}: ${plan.recommendedUnits} Ünite takviye',
                          style: const TextStyle(fontSize: 12),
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
