import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../models/genotypic_matching_models.dart';
import '../services/genotypic_matching_service.dart';

/// Hastane / Hekim Portalı — Talasemi & Orak Hücre Kronik Hasta
/// Genotipik Eşleştirme ve Kişiye Özel Düzenli Donör Havuzu Modülü.
class GenotypicMatchingPanel extends ConsumerWidget {
  const GenotypicMatchingPanel({super.key});

  Color _riskColor(AlloimmunizationRiskLevel risk) {
    switch (risk) {
      case AlloimmunizationRiskLevel.low:
        return AppTheme.successGreen;
      case AlloimmunizationRiskLevel.moderate:
        return AppTheme.warningAmber;
      case AlloimmunizationRiskLevel.high:
        return AppTheme.primaryRed;
      case AlloimmunizationRiskLevel.critical:
        return AppTheme.primaryRedDark;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(genotypicMatchingProvider);
    final notifier = ref.read(genotypicMatchingProvider.notifier);
    final patient = state.selectedPatient;
    final matches = notifier.currentMatches();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          key: const Key('genotypic_patient_card'),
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
                        color: AppTheme.primaryRed.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.biotech_outlined,
                        color: AppTheme.primaryRed,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Talasemi & Orak Hücre Genotipik Eşleştirme',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Rh (C/c/E/e), Kell, Kidd, Duffy, MNS moleküler profil & alloimmünizasyon analizi',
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
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final p in state.patients)
                      ChoiceChip(
                        key: Key('genotypic_patient_${p.id}'),
                        label: Text('${p.maskedName} (${p.aboRh})'),
                        selected: p.id == patient.id,
                        onSelected: (_) => notifier.selectPatient(p.id),
                        selectedColor:
                            AppTheme.primaryRed.withValues(alpha: 0.14),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  '${patient.condition.label} • Protokol: ${patient.maskedProtocolNo}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Nakil Sıklığı: Her ${patient.transfusionFrequencyDays} günde 1 • Toplam Transfüzyon: ${patient.lifetimeTransfusionCount} • Mevcut Antikorlar: ${patient.existingAntibodies.join(", ")}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.slateMuted,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final entry in patient.genotype.toAntigenMap().entries)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F3F7),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppTheme.borderLight),
                        ),
                        child: Text(
                          '${entry.key}: ${entry.value}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Kişiye Özel Düzenli Donör Havuzu (${state.activeReservedCodes.length} Rezerve)',
          style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        for (final match in matches)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              key: Key('genotypic_donor_${match.candidate.donorCode}'),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${match.candidate.maskedDonorName} (${match.candidate.donorCode}) • ${match.candidate.city}',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _riskColor(match.riskLevel)
                                .withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            '%${match.matchScorePercent} Uyum',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: _riskColor(match.riskLevel),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    LinearProgressIndicator(
                      value: match.matchScorePercent / 100.0,
                      minHeight: 7,
                      borderRadius: BorderRadius.circular(99),
                      backgroundColor: const Color(0xFFEAE4EA),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        _riskColor(match.riskLevel),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Alloimmünizasyon: ${match.riskLevel.label}'
                      '${match.mismatchedSystems.isEmpty ? " • Tüm alt gruplar tam uyumlu" : " • Uyumsuz: ${match.mismatchedSystems.join(", ")}"}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _riskColor(match.riskLevel),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        ElevatedButton.icon(
                          key: Key(
                            'genotypic_toggle_${match.candidate.donorCode}',
                          ),
                          onPressed: () => notifier
                              .toggleDonorInPool(match.candidate.donorCode),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: match.isReservedInPool
                                ? AppTheme.successGreen
                                : AppTheme.primaryRed,
                          ),
                          icon: Icon(
                            match.isReservedInPool
                                ? Icons.verified_user_outlined
                                : Icons.person_add_alt_1_outlined,
                            size: 18,
                          ),
                          label: Text(
                            match.isReservedInPool
                                ? 'Düzenli Havuzda (Çıkar)'
                                : 'Özel Havuza Ekle',
                          ),
                        ),
                        Text(
                          match.candidate.eligibleToDonate
                              ? 'Bağışa Uygun'
                              : 'Bekleme Süresinde',
                          style: TextStyle(
                            fontSize: 12,
                            color: match.candidate.eligibleToDonate
                                ? AppTheme.successGreen
                                : AppTheme.warningAmber,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
