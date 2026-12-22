import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../services/component_calculator_service.dart';

/// Klinik Karar Destek: Kan Bileşeni İhtiyaç Hesaplayıcı kartı.
class ComponentCalculatorCard extends StatefulWidget {
  const ComponentCalculatorCard({super.key});

  @override
  State<ComponentCalculatorCard> createState() =>
      _ComponentCalculatorCardState();
}

class _ComponentCalculatorCardState extends State<ComponentCalculatorCard> {
  double _weightKg = 70;
  double _currentHb = 6.8;
  double _targetHb = 9.5;
  ClinicalScenario _scenario = ClinicalScenario.majorSurgery;

  @override
  Widget build(BuildContext context) {
    final result = ComponentCalculatorService.calculate(
      weightKg: _weightKg,
      currentHb: _currentHb,
      targetHb: _targetHb,
      scenario: _scenario,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.calculate_outlined, color: AppTheme.primaryRed),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Kan Bileşeni İhtiyaç Hesaplayıcı (Klinik Karar Destek)',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final sc in ClinicalScenario.values)
                  ChoiceChip(
                    key: Key('calc_scenario_${sc.name}'),
                    label: Text(sc.label),
                    selected: _scenario == sc,
                    onSelected: (_) => setState(() => _scenario = sc),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Hasta Kilosu: ${_weightKg.round()} kg',
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
            Slider(
              key: const Key('calc_weight_slider'),
              value: _weightKg,
              min: 30,
              max: 140,
              divisions: 22,
              onChanged: (v) => setState(() => _weightKg = v),
            ),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Mevcut Hb: ${_currentHb.toStringAsFixed(1)} g/dL',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Slider(
                        key: const Key('calc_current_hb_slider'),
                        value: _currentHb,
                        min: 4.0,
                        max: 13.0,
                        divisions: 18,
                        onChanged: (v) => setState(() => _currentHb = v),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hedef Hb: ${_targetHb.toStringAsFixed(1)} g/dL',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Slider(
                        key: const Key('calc_target_hb_slider'),
                        value: _targetHb,
                        min: 7.0,
                        max: 14.0,
                        divisions: 14,
                        onChanged: (v) => setState(() => _targetHb = v),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                _ResultPill(
                  key: const Key('calc_res_es'),
                  label: 'Eritrosit (ES)',
                  value: '${result.erythrocyteUnits} Ü',
                  color: AppTheme.primaryRed,
                ),
                const SizedBox(width: 8),
                _ResultPill(
                  key: const Key('calc_res_plt'),
                  label: 'Trombosit',
                  value: '${result.plateletUnits} Ü',
                  color: AppTheme.warningAmber,
                ),
                const SizedBox(width: 8),
                _ResultPill(
                  key: const Key('calc_res_tdp'),
                  label: 'TDP (Plazma)',
                  value: '${result.plasmaUnits} Ü',
                  color: const Color(0xFF1D4ED8),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Tahmini Hb Artışı: +${result.estimatedHbRise} g/dL • ${result.clinicalNote}',
              style: const TextStyle(fontSize: 12, color: AppTheme.darkNavy),
            ),
            const SizedBox(height: 4),
            const Text(
              'Tıbbi Sorumluluk Notu: Bu hesaplama klinik karar destek amaçlıdır; nihai transfüzyon kararı sorumlu hekime aittir.',
              style: TextStyle(fontSize: 11, color: AppTheme.slateMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultPill extends StatelessWidget {
  const _ResultPill({
    super.key,
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: AppTheme.darkNavy),
            ),
          ],
        ),
      ),
    );
  }
}
