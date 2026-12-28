import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/models/auth_models.dart';
import '../../blood_bank/models/blood_bank_models.dart';
import '../../notifications/models/notification_models.dart';
import '../../notifications/providers/notification_provider.dart';
import '../models/hospital_models.dart';
import '../providers/hospital_provider.dart';
import '../widgets/stock_movement_modal.dart';

/// Hastane / Hekim Portalı — "Hastane Stok & Tedarik Yönetimi" ekranı.
/// Bağışçılara özel halka açık ihtiyaç / randevu / paylaşım içerikleri barındırmaz.
class HospitalStockSupplyPage extends ConsumerStatefulWidget {
  const HospitalStockSupplyPage({
    super.key,
    required this.onCreateEmergencyRequest,
  });

  final void Function({String? bloodGroup}) onCreateEmergencyRequest;

  @override
  ConsumerState<HospitalStockSupplyPage> createState() =>
      _HospitalStockSupplyPageState();
}

class _HospitalStockSupplyPageState
    extends ConsumerState<HospitalStockSupplyPage> {
  String _selectedBloodGroup = '0-';
  bool _isPlasmaMode = false;

  static const _regionalCenters = <String>[
    'Türk Kızılay Marmara Bölge Kan Merkezi',
    'Türk Kızılay Kuzey Marmara Bölge Kan Merkezi',
    'Türk Kızılay Orta Anadolu Bölge Kan Merkezi',
    'Türk Kızılay Ege Bölge Kan Merkezi',
  ];

  static const _componentTypes = <String>[
    'Eritrosit Süspansiyonu',
    'Trombosit (Aferez / Havuz)',
    'Taze Donmuş Plazma (TDP)',
  ];

  /// Klinik Plazma (TDP) uyumluluk haritası (Eritrosit uyumluluğunun tersi).
  static const Map<String, ({List<String> donateTo, List<String> receiveFrom, String note})>
      _plasmaCompat = {
    '0-': (
      donateTo: ['0-', '0+'],
      receiveFrom: ['0-', '0+', 'A-', 'A+', 'B-', 'B+', 'AB-', 'AB+'],
      note: 'Plazma açısından genel alıcıdır; yalnızca 0 grubu alıcılara verilebilir.',
    ),
    '0+': (
      donateTo: ['0-', '0+'],
      receiveFrom: ['0-', '0+', 'A-', 'A+', 'B-', 'B+', 'AB-', 'AB+'],
      note: 'Plazma açısından genel alıcıdır; 0 grubu alıcılara verilebilir.',
    ),
    'A-': (
      donateTo: ['A-', 'A+', '0-', '0+'],
      receiveFrom: ['A-', 'A+', 'AB-', 'AB+'],
      note: 'A ve 0 grubu alıcılara plazma verebilir.',
    ),
    'A+': (
      donateTo: ['A-', 'A+', '0-', '0+'],
      receiveFrom: ['A-', 'A+', 'AB-', 'AB+'],
      note: 'A ve 0 grubu alıcılara plazma verebilir.',
    ),
    'B-': (
      donateTo: ['B-', 'B+', '0-', '0+'],
      receiveFrom: ['B-', 'B+', 'AB-', 'AB+'],
      note: 'B ve 0 grubu alıcılara plazma verebilir.',
    ),
    'B+': (
      donateTo: ['B-', 'B+', '0-', '0+'],
      receiveFrom: ['B-', 'B+', 'AB-', 'AB+'],
      note: 'B ve 0 grubu alıcılara plazma verebilir.',
    ),
    'AB-': (
      donateTo: ['0-', '0+', 'A-', 'A+', 'B-', 'B+', 'AB-', 'AB+'],
      receiveFrom: ['AB-', 'AB+'],
      note: 'Plazma açısından genel vericidir; tüm kan gruplarına güvenle verilebilir.',
    ),
    'AB+': (
      donateTo: ['0-', '0+', 'A-', 'A+', 'B-', 'B+', 'AB-', 'AB+'],
      receiveFrom: ['AB-', 'AB+'],
      note: 'Plazma açısından genel vericidir; acil koagülopati vakalarında ilk tercihtir.',
    ),
  };

  ({int eritrosit, int trombosit, int tdp}) _componentBreakdown(
    HospitalStockItem stock,
  ) {
    final total = stock.availableUnits;
    if (total <= 0) return (eritrosit: 0, trombosit: 0, tdp: 0);
    final eritrosit = (total * 0.55).ceil().clamp(0, total);
    final remaining = total - eritrosit;
    final trombosit = remaining > 0 ? (remaining * 0.4).ceil() : 0;
    final tdp = (total - eritrosit - trombosit).clamp(0, total);
    return (eritrosit: eritrosit, trombosit: trombosit, tdp: tdp);
  }

  Future<void> _openRegionalSupplyRequestModal({String? presetGroup}) async {
    var selectedGroup = presetGroup ?? '0-';
    var selectedCenter = _regionalCenters.first;
    var selectedComponent = _componentTypes.first;
    var units = 4;

    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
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
                  const Row(
                    children: [
                      Icon(Icons.local_shipping_outlined,
                          color: AppTheme.primaryRed),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Bölge Kan Merkezinden Stok Talep Et',
                          style: TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: selectedCenter,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Bölge Kan Merkezi (BKM)',
                      prefixIcon: Icon(Icons.apartment_outlined),
                    ),
                    items: [
                      for (final c in _regionalCenters)
                        DropdownMenuItem(value: c, child: Text(c)),
                    ],
                    onChanged: (v) {
                      if (v != null) setModalState(() => selectedCenter = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: selectedComponent,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Kan Bileşeni',
                      prefixIcon: Icon(Icons.science_outlined),
                    ),
                    items: [
                      for (final comp in _componentTypes)
                        DropdownMenuItem(value: comp, child: Text(comp)),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        setModalState(() => selectedComponent = v);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Kan Grubu',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final bg in BloodCompatibilityInfo.table.keys)
                        ChoiceChip(
                          label: Text(bg),
                          selected: selectedGroup == bg,
                          selectedColor: AppTheme.primaryRed,
                          labelStyle: TextStyle(
                            color: selectedGroup == bg
                                ? Colors.white
                                : AppTheme.darkNavy,
                            fontWeight: FontWeight.w800,
                          ),
                          onSelected: (_) =>
                              setModalState(() => selectedGroup = bg),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Text(
                        'Talep Miktarı:',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        onPressed: units > 1
                            ? () => setModalState(() => units--)
                            : null,
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      Text(
                        '$units Ünite',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      IconButton(
                        onPressed: units < 25
                            ? () => setModalState(() => units++)
                            : null,
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    key: const Key('bkm_supply_submit_btn'),
                    onPressed: () => Navigator.of(ctx).pop(true),
                    icon: const Icon(Icons.send_rounded, size: 18),
                    label: const Text('BKM İkmal Talebini İlet'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (submitted != true || !mounted) return;
    final refCode = 'BKM-${DateTime.now().millisecondsSinceEpoch % 90000 + 10000}';
    ref.read(roleNotificationsProvider.notifier).addNotification(
          RoleNotificationItem(
            id: 'hn-bkm-${DateTime.now().microsecondsSinceEpoch}',
            targetRole: AuthRole.hospital,
            category: RoleNotificationCategory.hospitalCourier,
            severity: RoleNotificationSeverity.info,
            title: 'BKM Stok İkmal Talebi Oluşturuldu ($selectedGroup)',
            message:
                '$selectedCenter üzerinden $units Ünite $selectedGroup $selectedComponent talep edildi. Soğuk zincir sevkiyatı planlanıyor.',
            createdAt: DateTime.now(),
            sourceLabel: 'Hastane Tedarik Birimi',
            referenceCode: refCode,
          ),
        );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.successGreen,
        content: Text(
          '$selectedCenter için $units Ünite $selectedGroup ($selectedComponent) stok talebi iletildi ($refCode).',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hospitalState = ref.watch(hospitalPortalProvider);
    final stocks = hospitalState.stocks;
    final fefoUnits = hospitalState.sortedFefoInventory;
    final now = DateTime.now();
    final criticalCount = hospitalState.criticalStockCount;
    final fireRiskCount = hospitalState.fireRiskCount;
    final totalUnits =
        stocks.fold<int>(0, (sum, s) => sum + s.availableUnits);

    final rbcCompat = BloodCompatibilityInfo.table[_selectedBloodGroup]!;
    final plasmaCompat = _plasmaCompat[_selectedBloodGroup]!;

    return SingleChildScrollView(
      key: const Key('hospital_stock_supply_page'),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Üst Kurumsal Banner
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF1E293B), Color(0xFF6B0B1D)],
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
                        color: const Color(0x33FFFFFF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.inventory_2_outlined,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Hastane Stok & Tedarik Yönetimi',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '${hospitalState.hospitalName} • Toplam $totalUnits Ünite • $criticalCount Kritik Grup • $fireRiskCount FEFO Riskli',
                            style: const TextStyle(
                              color: Color(0xFFE2E8F0),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    ElevatedButton.icon(
                      key: const Key('hospital_bkm_supply_btn'),
                      onPressed: () => _openRegionalSupplyRequestModal(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppTheme.primaryRed,
                      ),
                      icon: const Icon(Icons.local_shipping_outlined, size: 18),
                      label: const Text('Bölge Kan Merkezinden Stok Talep Et'),
                    ),
                    OutlinedButton.icon(
                      key: const Key('hospital_new_emergency_request_btn'),
                      onPressed: () => widget.onCreateEmergencyRequest(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Color(0x99FFFFFF)),
                      ),
                      icon: const Icon(Icons.emergency_share, size: 18),
                      label: const Text('Yeni Acil Talep Oluştur'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => showHospitalStockMovementModal(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Color(0x66FFFFFF)),
                      ),
                      icon: const Icon(Icons.swap_vert_rounded, size: 18),
                      label: const Text('Stok Hareketi Kaydet'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Gerçek Kurumsal Stok Kartları (8 Kan Grubu)
          const Text(
            'Hastane İçi Kurumsal Kan Stoku (Bileşen & FEFO Kırılımı)',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppTheme.darkNavy,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            '8 kan grubu için mevcut ünite stoku, Eritrosit / Trombosit / TDP dağılımı ve Son Kullanma Tarihi yaklaşan (FEFO) uyarıları.',
            style: TextStyle(fontSize: 12.5, color: AppTheme.slateMuted),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, box) {
              final cols = box.maxWidth >= 960
                  ? 4
                  : box.maxWidth >= 600
                      ? 2
                      : 1;
              final itemWidth = (box.maxWidth - (cols - 1) * 10) / cols;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final stock in stocks) ...[
                    Builder(
                      builder: (context) {
                        final breakdown = _componentBreakdown(stock);
                        final expiringUnits = fefoUnits
                            .where(
                              (u) =>
                                  u.bloodGroup == stock.bloodGroup &&
                                  u.isFireRiskAt(now),
                            )
                            .toList();
                        final statusLabel = stock.isCritical
                            ? 'Kritik'
                            : (stock.availableUnits <=
                                    stock.criticalThreshold + 4
                                ? 'Düşük'
                                : 'Yeterli');
                        final accent = stock.isCritical
                            ? AppTheme.primaryRed
                            : (statusLabel == 'Düşük'
                                ? AppTheme.warningAmber
                                : AppTheme.successGreen);

                        return SizedBox(
                          width: itemWidth,
                          child: Card(
                            key: Key('hospital_supply_card_${stock.bloodGroup}'),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: BorderSide(
                                color: accent.withOpacity(
                                  stock.isCritical ? 0.55 : 0.25,
                                ),
                                width: stock.isCritical ? 1.5 : 1.0,
                              ),
                            ),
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
                                            accent.withOpacity(0.12),
                                        child: Text(
                                          stock.bloodGroup,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w900,
                                            fontSize: 15,
                                            color: accent,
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
                                              '${stock.bloodGroup}: ${stock.availableUnits} Ünite • $statusLabel',
                                              style: TextStyle(
                                                fontWeight: FontWeight.w800,
                                                fontSize: 13.5,
                                                color: stock.isCritical
                                                    ? AppTheme.primaryRed
                                                    : AppTheme.darkNavy,
                                              ),
                                            ),
                                            Text(
                                              'Rezerve: ${stock.reservedUnits} • Kritik Eşik: ${stock.criticalThreshold}',
                                              style: const TextStyle(
                                                fontSize: 11.5,
                                                color: AppTheme.slateMuted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  // Bileşen Dağılımı (Eritrosit, Trombosit, TDP)
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      _componentChip(
                                        'Eritrosit: ${breakdown.eritrosit}',
                                      ),
                                      _componentChip(
                                        'Trombosit: ${breakdown.trombosit}',
                                      ),
                                      _componentChip('TDP: ${breakdown.tdp}'),
                                    ],
                                  ),
                                  if (expiringUnits.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFFFBEB),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: const Color(0xFFF59E0B),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.warning_amber_rounded,
                                            size: 14,
                                            color: Color(0xFFB45309),
                                          ),
                                          const SizedBox(width: 5),
                                          Expanded(
                                            child: Text(
                                              'FEFO SKT Uyarısı: ${expiringUnits.length} Ünite (${expiringUnits.first.remainingDaysAt(now)} gün kaldı)',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w800,
                                                color: Color(0xFF92400E),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 10),
                                  SizedBox(
                                    width: double.infinity,
                                    child: OutlinedButton.icon(
                                      key: Key(
                                        'hospital_stock_request_btn_${stock.bloodGroup}',
                                      ),
                                      onPressed: () =>
                                          widget.onCreateEmergencyRequest(
                                        bloodGroup: stock.bloodGroup,
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppTheme.primaryRed,
                                        side: const BorderSide(
                                          color: AppTheme.primaryRed,
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.add_alert_outlined,
                                        size: 16,
                                      ),
                                      label: const Text('Bu Grup İçin Talep Aç'),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 22),

          // Klinik Referans: Kan Grubu Uyumluluk Tablosu (Eritrosit / Plazma Seçilebilir)
          Card(
            key: const Key('hospital_clinical_compat_card'),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.biotech_outlined,
                        color: AppTheme.primaryRed,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Klinik Kan Grubu Uyumluluk Tablosu',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        key: const Key('compat_mode_rbc'),
                        label: const Text('Eritrosit (RBC) Uyumluluğu'),
                        selected: !_isPlasmaMode,
                        selectedColor: AppTheme.primaryRed,
                        labelStyle: TextStyle(
                          color: !_isPlasmaMode
                              ? Colors.white
                              : AppTheme.darkNavy,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) =>
                            setState(() => _isPlasmaMode = false),
                      ),
                      ChoiceChip(
                        key: const Key('compat_mode_plasma'),
                        label: const Text('Plazma (TDP) Uyumluluğu'),
                        selected: _isPlasmaMode,
                        selectedColor: AppTheme.darkNavy,
                        labelStyle: TextStyle(
                          color:
                              _isPlasmaMode ? Colors.white : AppTheme.darkNavy,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) =>
                            setState(() => _isPlasmaMode = true),
                      ),
                    ],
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
                    _isPlasmaMode
                        ? 'Plazma Verebileceği Gruplar'
                        : 'Eritrosit Verebileceği Gruplar',
                    _isPlasmaMode
                        ? plasmaCompat.donateTo
                        : rbcCompat.canDonateTo,
                    AppTheme.primaryRed,
                  ),
                  const SizedBox(height: 10),
                  _compatRow(
                    _isPlasmaMode
                        ? 'Plazma Alabileceği Gruplar'
                        : 'Eritrosit Alabileceği Gruplar',
                    _isPlasmaMode
                        ? plasmaCompat.receiveFrom
                        : rbcCompat.canReceiveFrom,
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
                      _isPlasmaMode
                          ? plasmaCompat.note
                          : rbcCompat.clinicalNote,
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
        ],
      ),
    );
  }

  Widget _componentChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppTheme.darkNavy,
        ),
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
