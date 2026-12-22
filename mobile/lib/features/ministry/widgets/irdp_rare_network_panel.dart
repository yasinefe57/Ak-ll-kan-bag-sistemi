import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../models/irdp_rare_network_models.dart';
import '../services/irdp_rare_network_service.dart';

/// Hastane ve Komuta Merkezi — WHO / Uluslararası Nadir Donör Paneli (IRDP)
/// ve Kriyoprezervasyon Uluslararası Stok Köprüsü.
class IrdpRareNetworkPanel extends ConsumerWidget {
  const IrdpRareNetworkPanel({
    super.key,
    required this.actorRole,
    required this.requestingHospital,
  });

  final String actorRole;
  final String requestingHospital;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(irdpRareNetworkProvider);
    final notifier = ref.read(irdpRareNetworkProvider.notifier);
    final matching = state.matchingStocks;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          key: const Key('irdp_network_header_card'),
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
                        Icons.public_outlined,
                        color: AppTheme.primaryRed,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Uluslararası Nadir Kan Ağı (WHO / IRDP)',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Bombay fenotipi, Rh null vb. ultra nadir gruplar için kriyoprezervasyon stok sorgulama & sınır ötesi talep',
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
                    for (final phenotype in UltraRarePhenotype.values)
                      ChoiceChip(
                        key: Key('irdp_phenotype_${phenotype.name}'),
                        label: Text(phenotype.label),
                        selected: state.selectedPhenotype == phenotype,
                        onSelected: (_) => notifier.selectPhenotype(phenotype),
                        selectedColor:
                            AppTheme.primaryRed.withValues(alpha: 0.14),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Kriyoprezervasyon (-80°C / -196°C) Uluslararası Stoklar (${matching.length} Merkez)',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        for (final bank in matching)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Card(
              key: Key('irdp_bank_${bank.id}'),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${bank.centerName} • ${bank.country}',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Chip(
                          label: Text(
                            '${bank.frozenUnits} Ünite (${bank.storageTempCelsius}°C)',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'ISBT Kodu: ${bank.phenotype.isbtCode} • Çözünme + Sınır Ötesi Lojistik: ~${bank.thawAndTransitHours} saat',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.slateMuted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      key: Key('irdp_request_btn_${bank.id}'),
                      onPressed: bank.frozenUnits <= 0
                          ? null
                          : () {
                              final req = notifier.createCrossBorderRequest(
                                sourceBank: bank,
                                units: 1,
                                requestingHospital: requestingHospital,
                                actorRole: actorRole,
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: AppTheme.successGreen,
                                  content: Text(
                                    'IRDP Sınır Ötesi Talep oluşturuldu: ${req.irdpCode}',
                                  ),
                                ),
                              );
                            },
                      icon: const Icon(Icons.flight_takeoff_outlined, size: 18),
                      label: const Text('Sınır Ötesi Acil Talep Oluştur (1 Ünite)'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (state.requests.isNotEmpty) ...[
          const SizedBox(height: 10),
          const Text(
            'Aktif Sınır Ötesi IRDP Talepleri',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          for (final req in state.requests)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                key: Key('irdp_req_${req.irdpCode}'),
                child: ListTile(
                  leading: const Icon(
                    Icons.ac_unit_outlined,
                    color: AppTheme.primaryRed,
                  ),
                  title: Text(
                    '${req.irdpCode} • ${req.phenotype.label}',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  subtitle: Text(
                    '${req.sourceBankName} → ${req.requestingHospital}\nDurum: ${req.status.label}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: req.status == IrdpRequestStatus.dispatched
                      ? const Icon(
                          Icons.check_circle,
                          color: AppTheme.successGreen,
                        )
                      : TextButton(
                          onPressed: () =>
                              notifier.advanceRequestStatus(req.irdpCode),
                          child: const Text('İlerlet'),
                        ),
                ),
              ),
            ),
        ],
      ],
    );
  }
}
