import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../models/surgery_exchange_models.dart';
import '../services/surgery_exchange_service.dart';

const _bloodGroups = <String>['0-', '0+', 'A-', 'A+', 'B-', 'B+', 'AB-', 'AB+'];

/// Hastane/Hekim Portalı için Şehirler Arası Planlı Ameliyat & Takas Kodu Paneli.
class SurgeryExchangePanel extends ConsumerStatefulWidget {
  const SurgeryExchangePanel({
    super.key,
    required this.hospitalName,
    this.hospitalCity = 'Ankara',
  });

  final String hospitalName;
  final String hospitalCity;

  @override
  ConsumerState<SurgeryExchangePanel> createState() =>
      _SurgeryExchangePanelState();
}

class _SurgeryExchangePanelState extends ConsumerState<SurgeryExchangePanel> {
  final _patientCtrl = TextEditingController();
  final _protocolCtrl = TextEditingController(text: 'PRT-2026-');
  String _selectedBloodGroup = 'A+';
  String _selectedDepartment = 'Kalp ve Damar Cerrahisi';
  int _unitsRequired = 3;
  int _daysUntilSurgery = 5;

  @override
  void dispose() {
    _patientCtrl.dispose();
    _protocolCtrl.dispose();
    super.dispose();
  }

  String _formatDate(DateTime dt) =>
      '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')}.${dt.year}';

  void _generateCode() {
    if (_patientCtrl.text.trim().length < 2 ||
        _protocolCtrl.text.trim().length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppTheme.warningAmber,
          content: Text('Lütfen hasta adı ve geçerli protokol numarası giriniz.'),
        ),
      );
      return;
    }

    final created = ref.read(surgeryExchangeProvider.notifier).createExchangeOrder(
          patientName: _patientCtrl.text.trim(),
          protocolNo: _protocolCtrl.text.trim(),
          hospitalName: widget.hospitalName,
          hospitalCity: widget.hospitalCity,
          department: _selectedDepartment,
          bloodGroup: _selectedBloodGroup,
          unitsRequired: _unitsRequired,
          surgeryDate: DateTime.now().add(Duration(days: _daysUntilSurgery)),
        );

    _patientCtrl.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.successGreen,
        content: Text(
          'Aileye Özel Takas Kodu Üretildi: ${created.exchangeCode}',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final orders = ref.watch(
      surgeryExchangeProvider.select((s) => s.orders),
    );
    final ledger = ref.watch(
      surgeryExchangeProvider.select((s) => s.balanceLedger),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Row(
                  children: [
                    Icon(Icons.swap_horiz_rounded, color: AppTheme.primaryRed),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Planlı Ameliyat & Şehirler Arası Takas Kodu Üret',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Farklı şehirdeki akrabalar kendi şehrindeki kan merkezinde bu kodu girerek bağış yaptığında hastanın ameliyat kotasından otomatik düşer.',
                  style: TextStyle(fontSize: 12, color: AppTheme.slateMuted),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('surgery_exchange_patient_field'),
                  controller: _patientCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Hasta Adı Soyadı (KVKK Maskeli Saklanır)',
                    hintText: 'Örn. Mehmet Yılmaz',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  key: const Key('surgery_exchange_protocol_field'),
                  controller: _protocolCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Ameliyat Protokol No',
                    prefixIcon: Icon(Icons.qr_code_2_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    DropdownButton<String>(
                      value: _selectedBloodGroup,
                      items: _bloodGroups
                          .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedBloodGroup = v);
                      },
                    ),
                    DropdownButton<String>(
                      value: _selectedDepartment,
                      items: const [
                        'Kalp ve Damar Cerrahisi',
                        'Ortopedi ve Travmatoloji',
                        'Genel Cerrahi',
                        'Beyin Cerrahisi',
                      ]
                          .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedDepartment = v);
                      },
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Ünite:', style: TextStyle(fontWeight: FontWeight.w700)),
                        IconButton(
                          onPressed: _unitsRequired > 1
                              ? () => setState(() => _unitsRequired--)
                              : null,
                          icon: const Icon(Icons.remove_circle_outline, size: 20),
                        ),
                        Text(
                          '$_unitsRequired',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        IconButton(
                          onPressed: _unitsRequired < 12
                              ? () => setState(() => _unitsRequired++)
                              : null,
                          icon: const Icon(Icons.add_circle_outline, size: 20),
                        ),
                      ],
                    ),
                    DropdownButton<int>(
                      value: _daysUntilSurgery,
                      items: const [
                        DropdownMenuItem(value: 2, child: Text('2 gün sonra')),
                        DropdownMenuItem(value: 5, child: Text('5 gün sonra')),
                        DropdownMenuItem(value: 7, child: Text('7 gün sonra')),
                        DropdownMenuItem(value: 14, child: Text('14 gün sonra')),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _daysUntilSurgery = v);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  key: const Key('generate_surgery_exchange_btn'),
                  onPressed: _generateCode,
                  icon: const Icon(Icons.confirmation_number_outlined, size: 18),
                  label: const Text('Aileye Özel Takas Kodu Üret'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Aktif Ameliyat Takas Kodları',
          style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        for (final SurgeryExchangeOrder order in orders)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: order.isCompleted
                              ? AppTheme.successGreen.withOpacity(0.12)
                              : AppTheme.primaryRed.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          order.exchangeCode,
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 12.5,
                            color: order.isCompleted
                                ? AppTheme.successGreen
                                : AppTheme.primaryRed,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${order.bloodGroup} • ${order.maskedPatientName} (${order.maskedProtocolNo})',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Kodu Kopyala',
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: order.exchangeCode),
                          );
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${order.exchangeCode} kopyalandı.'),
                            ),
                          );
                        },
                        icon: const Icon(Icons.copy_rounded, size: 18),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Ameliyat: ${_formatDate(order.surgeryDate)} • ${order.department}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.slateMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: LinearProgressIndicator(
                          value: order.unitsRequired == 0
                              ? 1.0
                              : order.unitsFulfilled / order.unitsRequired,
                          minHeight: 7,
                          borderRadius: BorderRadius.circular(99),
                          backgroundColor: AppTheme.borderLight,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            order.isCompleted
                                ? AppTheme.successGreen
                                : AppTheme.primaryRed,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        order.isCompleted
                            ? 'Kota Tamamlandı (${order.unitsFulfilled}/${order.unitsRequired})'
                            : '${order.unitsFulfilled}/${order.unitsRequired} Ünite (Kalan: ${order.remainingUnits})',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: order.isCompleted
                              ? AppTheme.successGreen
                              : AppTheme.darkNavy,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        if (ledger.isNotEmpty) ...[
          const SizedBox(height: 10),
          const Text(
            'Ulusal Stok Dengeleme Kayıtları (Şehirler Arası Mahsuplaşma)',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          for (final entry in ledger.take(5))
            Card(
              margin: const EdgeInsets.only(bottom: 6),
              child: ListTile(
                dense: true,
                leading: const Icon(
                  Icons.account_balance_outlined,
                  color: AppTheme.successGreen,
                ),
                title: Text(
                  '${entry.sourceCity} → ${entry.targetCity} (${entry.bloodGroup}, +${entry.unitsCredited} Ünite)',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
                subtitle: Text(
                  '${entry.exchangeCode} • ${entry.sourceCenterName} • Donör: ${entry.maskedDonorName}',
                  style: const TextStyle(fontSize: 11.5),
                ),
              ),
            ),
        ],
      ],
    );
  }
}
