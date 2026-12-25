import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../eligibility/models/medical_eligibility.dart';
import '../../eligibility/providers/eligibility_provider.dart';
import '../../eligibility/widgets/pre_donation_screening_sheet.dart';
import '../models/blood_bank_models.dart';
import '../providers/blood_bank_provider.dart';
import '../widgets/center_queue_panel.dart';
import '../widgets/stock_forecast_chart.dart';

/// Profesyonel Kan Stoku, Kan Grubu Uyumluluk Hesaplayıcı ve Randevularım Merkezi.
class BloodStockAndGuidePage extends ConsumerStatefulWidget {
  const BloodStockAndGuidePage({
    super.key,
    required this.onShowCenters,
    required this.onStartEmergencyRequest,
  });

  final VoidCallback onShowCenters;
  final VoidCallback onStartEmergencyRequest;

  @override
  ConsumerState<BloodStockAndGuidePage> createState() =>
      _BloodStockAndGuidePageState();
}

class _BloodStockAndGuidePageState
    extends ConsumerState<BloodStockAndGuidePage> {
  String _selectedBloodGroup = '0-';
  bool _showCenterQueue = false;

  Color _stockColor(BloodStockLevel level) {
    switch (level) {
      case BloodStockLevel.critical:
        return AppTheme.primaryRed;
      case BloodStockLevel.low:
        return AppTheme.warningAmber;
      case BloodStockLevel.sufficient:
        return AppTheme.successGreen;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bankState = ref.watch(bloodBankProvider);
    final screening = ref.watch(medicalEligibilityProvider);
    final eligibility = screening.evaluate();
    final compat = BloodCompatibilityInfo.table[_selectedBloodGroup]!;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Üst kritik stok özeti
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF6B0B1D), Color(0xFF2B040C)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0x33FF4D64),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.bar_chart_rounded,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Bölgesel Kan Stok İzleme Merkezi',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '${bankState.criticalCount} kan grubunda kritik eşik uyarısı aktif',
                            style: const TextStyle(
                              color: Color(0xFFFFB8C2),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    ElevatedButton.icon(
                      onPressed: widget.onShowCenters,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppTheme.primaryRed,
                      ),
                      icon: const Icon(Icons.event_available, size: 18),
                      label: const Text('Bağış Randevusu Al'),
                    ),
                    OutlinedButton.icon(
                      onPressed: widget.onStartEmergencyRequest,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Color(0x88FFFFFF)),
                      ),
                      icon: const Icon(Icons.emergency_share, size: 18),
                      label: const Text('Acil Talep Aç'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Canlı Merkez Yoğunluğu & Online Sıra (Lazy-Loaded)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                key: const Key('blood_bank_center_queue_chip'),
                label: const Text('Canlı Merkez Yoğunluğu & Online Sıra'),
                selected: _showCenterQueue,
                selectedColor: AppTheme.primaryRed,
                labelStyle: TextStyle(
                  color: _showCenterQueue ? Colors.white : AppTheme.darkNavy,
                  fontWeight: FontWeight.w700,
                ),
                onSelected: (v) => setState(() => _showCenterQueue = v),
              ),
            ],
          ),
          if (_showCenterQueue) ...[
            const SizedBox(height: 12),
            const CenterQueuePanel(),
          ],
          const SizedBox(height: 18),

          // 7–14 Günlük Yapay Zeka Stok Tükenme Tahmini ve Kritik Azalma Uyarıları
          StockForecastSection(
            stocks: bankState.stocks,
            initialBloodGroup: _selectedBloodGroup,
          ),
          const SizedBox(height: 18),

          // 8 Kan Grubu Stok Kartları
          const Text(
            'Kan Gruplarına Göre Stok Seviyeleri',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, box) {
              final cols = box.maxWidth >= 900
                  ? 4
                  : box.maxWidth >= 560
                      ? 2
                      : 1;
              final itemWidth = (box.maxWidth - (cols - 1) * 12) / cols;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final stock in bankState.stocks)
                    SizedBox(
                      width: itemWidth,
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 20,
                                    backgroundColor:
                                        _stockColor(stock.level).withOpacity(0.12),
                                    child: Text(
                                      stock.bloodGroup,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        color: _stockColor(stock.level),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          stock.level.label,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 13,
                                            color: _stockColor(stock.level),
                                          ),
                                        ),
                                        Text(
                                          'Günlük ihtiyaç: ${stock.dailyNeedUnits} ünite',
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            color: AppTheme.slateMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    '%${stock.fillPercent}',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900,
                                      color: _stockColor(stock.level),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: LinearProgressIndicator(
                                  value: stock.fillPercent / 100.0,
                                  minHeight: 8,
                                  backgroundColor: const Color(0xFFF1ECEF),
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    _stockColor(stock.level),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                stock.note,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.slateMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 22),

          // Kan Grubu Uyumluluk Hesaplayıcı
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.biotech_outlined, color: AppTheme.primaryRed),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Kan Grubu Uyumluluk Hesaplayıcı',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Eritrosit (tam kan) uyumluluğunu görmek için bir kan grubu seçin:',
                    style: TextStyle(fontSize: 12.5, color: AppTheme.slateMuted),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final bg in BloodCompatibilityInfo.table.keys)
                        ChoiceChip(
                          label: Text(bg),
                          selected: _selectedBloodGroup == bg,
                          selectedColor: AppTheme.primaryRed,
                          labelStyle: TextStyle(
                            color: _selectedBloodGroup == bg
                                ? Colors.white
                                : AppTheme.darkNavy,
                            fontWeight: FontWeight.w800,
                          ),
                          onSelected: (_) =>
                              setState(() => _selectedBloodGroup = bg),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _compatRow(
                    'Kimlere Kan Verebilir?',
                    compat.canDonateTo,
                    AppTheme.primaryRed,
                  ),
                  const SizedBox(height: 10),
                  _compatRow(
                    'Kimlerden Kan Alabilir?',
                    compat.canReceiveFrom,
                    AppTheme.darkNavy,
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAF8FB),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.borderLight),
                    ),
                    child: Text(
                      compat.clinicalNote,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.slateMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Kişisel Tıbbi Uygunluk Kartı
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        eligibility.canDonate
                            ? Icons.verified_user_outlined
                            : Icons.gpp_bad_outlined,
                        color: eligibility.canDonate
                            ? AppTheme.successGreen
                            : AppTheme.primaryRedDark,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Tıbbi Uygunluk Durumunuz: ${screening.isScreened ? eligibility.status.label : "Tarama Bekleniyor"}',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    screening.isScreened
                        ? (eligibility.canDonate
                            ? 'Kronik hastalık ve temel kriter taramanız tamamlandı. Bağış yapmaya uygunsunuz.'
                            : eligibility.reasons.join(' '))
                        : 'Bağış yapmadan önce yaş, kilo ve kronik hastalık taramanızı tamamlayabilirsiniz.',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppTheme.slateMuted,
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => showPreDonationScreeningSheet(
                      context,
                      ref,
                      actionTitle: 'Tıbbi Uygunluk Taramasını Güncelle',
                      confirmLabel: 'Tıbbi Beyanımı Kaydet',
                    ),
                    icon: const Icon(Icons.medical_information_outlined),
                    label: Text(
                      screening.isScreened
                          ? 'Tıbbi Taramayı Güncelle'
                          : 'Tıbbi Uygunluk Testini Başlat',
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Aktif Randevularım
          if (bankState.activeAppointments.isNotEmpty) ...[
            const SizedBox(height: 18),
            const Text(
              'Aktif Bağış Randevularım',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            for (final apt in bankState.activeAppointments)
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFFFDECEE),
                    child: const Icon(
                      Icons.event_available,
                      color: AppTheme.primaryRed,
                    ),
                  ),
                  title: Text(
                    '${apt.centerName} (${apt.code})',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${apt.date.day.toString().padLeft(2, '0')}.${apt.date.month.toString().padLeft(2, '0')}.${apt.date.year} • ${apt.timeSlot} • ${apt.bloodGroup}',
                  ),
                  trailing: TextButton(
                    onPressed: () => ref
                        .read(bloodBankProvider.notifier)
                        .cancelAppointment(apt.id),
                    child: const Text('İptal Et'),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _compatRow(String label, List<String> groups, Color accent) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final g in groups)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: accent.withOpacity(0.3)),
                ),
                child: Text(
                  g,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                    color: accent,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
