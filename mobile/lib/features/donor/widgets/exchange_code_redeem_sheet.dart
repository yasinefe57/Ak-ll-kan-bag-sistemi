import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../../hospital/services/surgery_exchange_service.dart';

const _turkishCities = <String>[
  'İzmir',
  'İstanbul',
  'Ankara',
  'Bursa',
  'Antalya',
  'Adana',
  'Trabzon',
  'Gaziantep',
];

/// Başka bir şehirdeki akraba/gönüllünün kendi şehrindeki kan merkezinde
/// Ameliyat Takas Kodu ile bağış/randevu eşleştirmesi yapmasını sağlayan alt sayfa.
Future<void> showExchangeCodeRedeemSheet(
  BuildContext context,
  WidgetRef ref,
) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _ExchangeCodeRedeemSheet(),
  );
}

class _ExchangeCodeRedeemSheet extends ConsumerStatefulWidget {
  const _ExchangeCodeRedeemSheet();

  @override
  ConsumerState<_ExchangeCodeRedeemSheet> createState() =>
      _ExchangeCodeRedeemSheetState();
}

class _ExchangeCodeRedeemSheetState
    extends ConsumerState<_ExchangeCodeRedeemSheet> {
  final _codeCtrl = TextEditingController(text: 'TKS-ANK-2026-4812');
  String _selectedCity = 'İzmir';

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  void _redeem() {
    final user = ref.read(authProvider).user;
    try {
      final entry = ref
          .read(surgeryExchangeProvider.notifier)
          .redeemExchangeCode(
            exchangeCode: _codeCtrl.text.trim(),
            sourceCity: _selectedCity,
            sourceCenterName: '$_selectedCity Bölge Kan Bağışı Merkezi',
            donorName: user?.fullName ?? 'Gönüllü Bağışçı',
          );
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.successGreen,
          content: Text(
            '${entry.exchangeCode} eşleşti! ${entry.sourceCity} bağışınız ${entry.targetCity} ameliyat kotasından düşüldü ve Ulusal Stok Dengeleme kaydına işlendi.',
          ),
        ),
      );
    } on SurgeryExchangeException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.primaryRedDark,
          content: Text(e.message),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final previewOrder = ref
        .watch(surgeryExchangeProvider.notifier)
        .findByCode(_codeCtrl.text);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD6CDD4),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Şehirler Arası Ameliyat Takas Bağışı',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              const Text(
                'Yakınınızın hastanesinden alınan Ameliyat Takas Kodunu girerek kendi şehrinizde bağış yapın; kota otomatik düşsün.',
                style: TextStyle(fontSize: 12.5, color: AppTheme.slateMuted),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('donor_exchange_code_field'),
                controller: _codeCtrl,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Ameliyat Takas Kodu',
                  hintText: 'TKS-ANK-2026-4812',
                  prefixIcon: Icon(Icons.confirmation_number_outlined),
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: _selectedCity,
                decoration: const InputDecoration(
                  labelText: 'Bağış Yapacağınız Şehir',
                  prefixIcon: Icon(Icons.location_city_outlined),
                ),
                items: _turkishCities
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _selectedCity = v);
                },
              ),
              if (previewOrder != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.backgroundLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.borderLight),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${previewOrder.hospitalName} (${previewOrder.hospitalCity})',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Hasta: ${previewOrder.maskedPatientName} • Kan Grubu: ${previewOrder.bloodGroup} • Kalan Kota: ${previewOrder.remainingUnits}/${previewOrder.unitsRequired} Ünite',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.slateMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              ElevatedButton.icon(
                key: const Key('donor_redeem_exchange_btn'),
                onPressed: _redeem,
                icon: const Icon(Icons.volunteer_activism_outlined, size: 18),
                label: const Text('Takas Koduyla Bağışı / Randevuyu Eşleştir'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
