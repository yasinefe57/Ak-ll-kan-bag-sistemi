import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../../eligibility/models/donation_types.dart';
import '../../eligibility/widgets/pre_donation_screening_sheet.dart';
import '../../hospital/services/surgery_exchange_service.dart';
import '../models/blood_bank_models.dart';
import '../providers/blood_bank_provider.dart';

const _timeSlots = <String>[
  '09:30',
  '11:00',
  '13:30',
  '15:00',
  '16:30',
];

/// Online Kan Bağışı Randevusu akışı:
/// 1) Önce zorunlu Tıbbi Uygunluk ve Kronik Hastalık Taraması yapılır.
/// 2) Uygun bağışçılar tarih ve saat seçerek onaylı randevu kodu alır.
Future<DonationAppointment?> startDonationAppointmentFlow(
  BuildContext context,
  WidgetRef ref, {
  required String centerName,
  required String approximateArea,
}) async {
  // Adım 1: Tıbbi uygunluk kontrolü (her önüne gelen randevu/bağış yapamaz)
  final eligible = await showPreDonationScreeningSheet(
    context,
    ref,
    actionTitle: 'Randevu Öncesi Tıbbi Uygunluk',
    confirmLabel: 'Tıbbi Uygunluğu Onayla ve Tarih Seç',
  );
  if (!eligible || !context.mounted) return null;

  // Adım 2: Tarih ve saat seçimi
  return showModalBottomSheet<DonationAppointment>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AppointmentSlotSheet(
      centerName: centerName,
      approximateArea: approximateArea,
    ),
  );
}

class _AppointmentSlotSheet extends ConsumerStatefulWidget {
  const _AppointmentSlotSheet({
    required this.centerName,
    required this.approximateArea,
  });

  final String centerName;
  final String approximateArea;

  @override
  ConsumerState<_AppointmentSlotSheet> createState() =>
      _AppointmentSlotSheetState();
}

class _AppointmentSlotSheetState extends ConsumerState<_AppointmentSlotSheet> {
  final _exchangeCodeCtrl = TextEditingController();
  int _selectedDayOffset = 0;
  String _selectedSlot = _timeSlots.first;
  DonationType _selectedType = DonationType.wholeBlood;
  bool _syncWithMhrs = true;

  @override
  void dispose() {
    _exchangeCodeCtrl.dispose();
    super.dispose();
  }

  String _formatDay(DateTime dt) {
    const days = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
    const months = [
      'Oca',
      'Şub',
      'Mar',
      'Nis',
      'May',
      'Haz',
      'Tem',
      'Ağu',
      'Eyl',
      'Eki',
      'Kas',
      'Ara',
    ];
    return '${days[dt.weekday - 1]}, ${dt.day} ${months[dt.month - 1]}';
  }

  void _confirm() {
    final user = ref.read(authProvider).user;
    final code = _exchangeCodeCtrl.text.trim();
    if (code.isNotEmpty) {
      try {
        ref.read(surgeryExchangeProvider.notifier).redeemExchangeCode(
              exchangeCode: code,
              sourceCity: widget.approximateArea,
              sourceCenterName: widget.centerName,
              donorName: user?.fullName ?? 'Gönüllü Bağışçı',
            );
      } on SurgeryExchangeException catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppTheme.primaryRedDark,
            content: Text(e.message),
          ),
        );
        return;
      }
    }

    final date = DateTime.now().add(Duration(days: _selectedDayOffset));
    final appointment = ref.read(bloodBankProvider.notifier).bookAppointment(
          centerName: widget.centerName,
          approximateArea: widget.approximateArea,
          date: date,
          timeSlot: _selectedSlot,
          bloodGroup: user?.bloodGroup ?? '0-',
          donationTypeLabel: _selectedType.label,
          syncWithMhrs: _syncWithMhrs,
        );
    Navigator.of(context).pop(appointment);
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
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
          Row(
            children: [
              const Icon(Icons.event_available, color: AppTheme.primaryRed),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.centerName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      widget.approximateArea,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.slateMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF3),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFBBF7D0)),
            ),
            child: const Row(
              children: [
                Icon(Icons.verified, color: AppTheme.successGreen, size: 18),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Tıbbi ön tarama onaylandı. Uygun gün ve saati seçin.',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.successGreen,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Bağış Türü Seçin',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final type in DonationType.values)
                ChoiceChip(
                  label: Text(type.shortLabel),
                  selected: _selectedType == type,
                  selectedColor: AppTheme.primaryRed,
                  labelStyle: TextStyle(
                    color: _selectedType == type
                        ? Colors.white
                        : AppTheme.darkNavy,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) => setState(() => _selectedType = type),
                ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Tarih Seçin',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < 6; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(_formatDay(today.add(Duration(days: i)))),
                      selected: _selectedDayOffset == i,
                      selectedColor: AppTheme.primaryRed,
                      labelStyle: TextStyle(
                        color: _selectedDayOffset == i
                            ? Colors.white
                            : AppTheme.darkNavy,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) => setState(() => _selectedDayOffset = i),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Saat Aralığı',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final slot in _timeSlots)
                ChoiceChip(
                  label: Text(slot),
                  selected: _selectedSlot == slot,
                  selectedColor: AppTheme.primaryRed,
                  labelStyle: TextStyle(
                    color: _selectedSlot == slot
                        ? Colors.white
                        : AppTheme.darkNavy,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) => setState(() => _selectedSlot = slot),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFFF8F5F7),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE7DCE0)),
            ),
            child: SwitchListTile(
              key: const Key('appointment_mhrs_switch'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              title: const Text(
                'MHRS ile Senkronize Et (Simülasyon)',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
              ),
              subtitle: const Text(
                'Merkezi Hekim Randevu Sistemi kodu üretir',
                style: TextStyle(fontSize: 11.5, color: AppTheme.slateMuted),
              ),
              value: _syncWithMhrs,
              activeColor: AppTheme.primaryRed,
              onChanged: (v) => setState(() => _syncWithMhrs = v),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('appointment_exchange_code_field'),
            controller: _exchangeCodeCtrl,
            decoration: const InputDecoration(
              labelText: 'Ameliyat Takas Kodu (Varsa - Şehirler Arası)',
              hintText: 'Örn. TKS-ANK-2026-4812',
              prefixIcon: Icon(Icons.swap_horiz_rounded),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _confirm,
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 52),
            ),
            icon: const Icon(Icons.check_circle_outline),
            label: const Text('Randevuyu Onayla ve Kod Oluştur'),
          ),
        ],
      ),
    );
  }
}
