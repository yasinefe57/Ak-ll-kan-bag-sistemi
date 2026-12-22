import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../services/federated_learning_service.dart';

/// Bakanlık Komuta Merkezi — Sıfır Veri Paylaşımlı Federe Öğrenme
/// (Federated Learning & Differential Privacy) İzleme Paneli.
class FederatedLearningPanel extends ConsumerWidget {
  const FederatedLearningPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flState = ref.watch(federatedLearningProvider);
    final notifier = ref.read(federatedLearningProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          key: const Key('federated_learning_summary_card'),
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
                        color: AppTheme.successGreen.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.security_outlined,
                        color: AppTheme.successGreen,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Sıfır Veri Paylaşımlı AI (Federated Learning)',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Ham hasta verisi hastaneden çıkmaz; yalnızca anonim model ağırlıkları + DP gürültüsü iletilir.',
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
                // Canlı Mimari Akış Şeması
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F3F7),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.borderLight),
                  ),
                  child: const Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _ArchStepBadge(
                        icon: Icons.local_hospital_outlined,
                        text: '1. Yerel Hastane Sunucusu (PII Çıkmaz)',
                      ),
                      Icon(Icons.arrow_forward, size: 16),
                      _ArchStepBadge(
                        icon: Icons.lock_outline,
                        text: '2. Anonim Ağırlık + Differential Privacy',
                      ),
                      Icon(Icons.arrow_forward, size: 16),
                      _ArchStepBadge(
                        icon: Icons.account_balance_outlined,
                        text: '3. Ulusal Federe Toplayıcı',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    _kpiBox('Eğitim Turu', 'Round #${flState.currentRound}'),
                    _kpiBox(
                      'Küresel Doğruluk',
                      '%${flState.globalAccuracyPercent}',
                    ),
                    _kpiBox(
                      'Gizlilik Bütçesi (ε)',
                      '${flState.consumedEpsilon} / ${flState.totalPrivacyBudgetEpsilon}',
                    ),
                    _kpiBox(
                      'Ham PII İfşası',
                      flState.zeroRawDataShared ? '0 Kayıt (KVKK OK)' : 'Uyarı',
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Differential Privacy Bütçe Kullanımı (%${(flState.privacyUsageRatio * 100).round()})',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: flState.privacyUsageRatio,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(99),
                  backgroundColor: const Color(0xFFEAE4EA),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppTheme.primaryRed,
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  key: const Key('federated_run_round_btn'),
                  onPressed: () {
                    notifier.runNextRound();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: AppTheme.successGreen,
                        content: Text(
                          'Federe Öğrenme Tur #${flState.currentRound + 1} tamamlandı (0 ham veri transferi).',
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.play_circle_outline),
                  label: const Text('Yeni Eğitim Turu Çalıştır (Simülasyon)'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (final node in flState.nodes)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Card(
              key: Key('fl_node_${node.id}'),
              child: ListTile(
                leading: const Icon(
                  Icons.dns_outlined,
                  color: AppTheme.darkNavy,
                ),
                title: Text(
                  '${node.hospitalName} (${node.city})',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                subtitle: Text(
                  'Yerel Veri: ${node.localDatasetSize} kayıt (Sunucuda) • Ağırlık: ${node.weightPayloadKb} KB • ε=${node.epsilonSpent}',
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: Text(
                  '%${node.localAccuracyPercent}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.successGreen,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _kpiBox(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: AppTheme.primaryRed.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w900,
              color: AppTheme.darkNavy,
            ),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: AppTheme.slateMuted),
          ),
        ],
      ),
    );
  }
}

class _ArchStepBadge extends StatelessWidget {
  const _ArchStepBadge({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.borderLight),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppTheme.primaryRed),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              style:
                  const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
