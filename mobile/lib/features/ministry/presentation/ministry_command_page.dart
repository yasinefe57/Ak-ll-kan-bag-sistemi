import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/constants/tr_provinces.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/data_sovereignty_badge.dart';
import '../../../core/widgets/deferred_module_loader.dart';
import '../../../core/widgets/searchable_province_field.dart';
import '../../auth/models/auth_models.dart';
import '../../auth/providers/auth_provider.dart';
import '../../blood_bank/models/blood_bank_models.dart';
import '../../blood_bank/providers/blood_bank_provider.dart';
import '../../blood_bank/widgets/stock_forecast_chart.dart';
import '../../campaigns/models/campaign_models.dart';
import '../../campaigns/providers/campaigns_provider.dart';
import '../../hemovigilance/widgets/cold_chain_monitor_card.dart';
import '../../hospital/widgets/iso15189_calibration_panel.dart'
    deferred as iso15189_lib;
import '../../hospital/widgets/lookback_recall_panel.dart'
    deferred as lookback_lib;
import '../../hospital/widgets/resource_consumable_panel.dart'
    deferred as resource_lib;
import '../models/crisis_mode_models.dart';
import '../models/ministry_models.dart';
import '../providers/crisis_mode_provider.dart';
import '../providers/ministry_provider.dart';
import '../services/roi_economy_service.dart';
import '../widgets/asos_afad_bridge_card.dart';
import '../widgets/bi_report_card.dart';
import '../widgets/crisis_communication_panel.dart'
    deferred as crisis_comms_lib;
import '../widgets/cross_border_bridge_panel.dart'
    deferred as cross_border_lib;
import '../widgets/digital_twin_panel.dart' deferred as digital_twin_lib;
import '../widgets/disaster_recovery_panel.dart' deferred as dr_lib;
import '../widgets/donor_churn_card.dart';
import '../widgets/epidemiology_radar_card.dart' deferred as epi_lib;
import '../widgets/executive_dashboard_view.dart' deferred as exec_lib;
import '../widgets/irdp_rare_network_panel.dart' deferred as irdp_lib;
import '../widgets/lab_workload_card.dart';
import '../widgets/live_transfer_tracker_card.dart';
import '../widgets/national_crisis_dispatch_panel.dart';
import '../widgets/roi_economy_card.dart';
import '../widgets/siem_zerotrust_panel.dart' deferred as siem_lib;
import '../widgets/system_health_panel.dart';
import '../widgets/what_if_crisis_simulator_card.dart';

enum _MinistryViewMode {
  operational('Operasyonel Komuta'),
  stockForecast('AI Stok Tahmini'),
  epidemiology('Halk Sağlığı Radarı'),
  executive('Üst Yönetim Özeti'),
  digitalTwin('Dijital İkiz'),
  irdpNetwork('IRDP / Nadir Ağ'),
  lookbackRecall('Lookback / Recall'),
  siemSecurity('SIEM & Zero-Trust'),
  resources('Kaynak & Sarf'),
  iso15189('ISO 15189 Kalite'),
  disasterRecovery('İş Sürekliliği (DR)'),
  crisisComms('Kriz İletişimi'),
  crossBorderBridge('Sınır Ötesi Köprü');

  const _MinistryViewMode(this.label);
  final String label;
}

/// Bakanlık / Ulusal Komuta Merkezi:
/// - İl bazlı kan stoku ısı haritası (Harita + İl Kartları)
/// - Kritik eşik alarmları ve bölgesel çağrı tetikleme
/// - Mobil kan bağış aracı (Kan Otobüsü) rota ve yoğunluk yönetimi
/// - Faz V2-10: ROI, 112 ASOS/AFAD, Epidemiyoloji Radarı ve Executive View
class MinistryCommandPage extends ConsumerStatefulWidget {
  const MinistryCommandPage({
    super.key,
    this.onOpenStockAnalytics,
  });

  final VoidCallback? onOpenStockAnalytics;

  @override
  ConsumerState<MinistryCommandPage> createState() =>
      _MinistryCommandPageState();
}

class _MinistryCommandPageState extends ConsumerState<MinistryCommandPage> {
  _MinistryViewMode _viewMode = _MinistryViewMode.operational;
  String _selectedProvinceFilter = kNationalAllProvincesOption;
  bool _showAll81Provinces = false;

  Color _heatColor(ProvinceStockStatus p) {
    if (p.isCritical) return AppTheme.primaryRed;
    if (p.isWarning) return AppTheme.warningAmber;
    return AppTheme.successGreen;
  }

  Future<void> _confirmToggleCrisisMode(
    BuildContext context,
    WidgetRef ref,
    CrisisModeState crisis,
  ) async {
    if (crisis.isActive) {
      final stop = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Afet / Kriz Modunu Sonlandır'),
          content: const Text(
            'Ulusal Afet / Kriz Modu sonlandırılacak ve tüm ekranlardaki acil durum şeridi kaldırılacaktır. Onaylıyor musunuz?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Vazgeç'),
            ),
            ElevatedButton(
              key: const Key('crisis_confirm_stop_btn'),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Modu Sonlandır'),
            ),
          ],
        ),
      );
      if (stop == true) {
        ref.read(crisisModeProvider.notifier).deactivate();
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              backgroundColor: AppTheme.successGreen,
              content: Text('Ulusal Afet / Kriz Modu sonlandırıldı.'),
            ),
          );
        }
      }
      return;
    }

    final regionCtrl = TextEditingController(
      text: CrisisModeNotifier.defaultRegion,
    );
    final msgCtrl = TextEditingController(
      text: CrisisModeNotifier.defaultAnnouncement,
    );
    final selectedGroups = <String>{...CrisisModeNotifier.defaultPriorityGroups};
    const allGroups = ['0-', '0+', 'A-', 'A+', 'B-', 'B+', 'AB-', 'AB+'];

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: AppTheme.primaryRed),
              SizedBox(width: 8),
              Expanded(child: Text('Ulusal Afet / Kriz Modunu Başlat')),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Bu işlem tüm kullanıcı ekranlarının en üstünde acil durum şeridi açar ve mobil kan otobüslerini haritada önceliklendirir.',
                  style: TextStyle(fontSize: 12.5, color: AppTheme.slateMuted),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('crisis_region_field'),
                  controller: regionCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Etkilenen Bölge / İl',
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  key: const Key('crisis_announcement_field'),
                  controller: msgCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Acil Duyuru Mesajı',
                    prefixIcon: Icon(Icons.campaign_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Öncelikli Kan Grupları',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final g in allGroups)
                      FilterChip(
                        label: Text(g),
                        selected: selectedGroups.contains(g),
                        selectedColor: const Color(0xFFFDECEE),
                        checkmarkColor: AppTheme.primaryRed,
                        onSelected: (v) {
                          setDialogState(() {
                            if (v) {
                              selectedGroups.add(g);
                            } else if (selectedGroups.length > 1) {
                              selectedGroups.remove(g);
                            }
                          });
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Vazgeç'),
            ),
            ElevatedButton.icon(
              key: const Key('crisis_confirm_start_btn'),
              onPressed: () => Navigator.of(ctx).pop(true),
              icon: const Icon(Icons.warning_amber_rounded, size: 18),
              label: const Text('Kriz Modunu Başlat'),
            ),
          ],
        ),
      ),
    );

    final region = regionCtrl.text;
    final announcement = msgCtrl.text;
    regionCtrl.dispose();
    msgCtrl.dispose();

    if (confirmed == true) {
      ref.read(crisisModeProvider.notifier).activate(
            affectedRegion: region,
            announcement: announcement,
            priorityBloodGroups: selectedGroups.toList(),
          );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppTheme.primaryRed,
            content: Text('Ulusal Afet / Kriz Modu tüm ağda aktifleştirildi.'),
          ),
        );
      }
    }
  }

  Future<void> _editBusRoute(
    BuildContext context,
    WidgetRef ref,
    BloodBusUnit bus,
  ) async {
    final districtCtrl = TextEditingController(text: bus.district);
    final routeCtrl = TextEditingController(text: bus.routeNote);
    var occupancy = bus.occupancyPercent.toDouble();

    final saved = await showModalBottomSheet<bool>(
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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Kan Otobüsü Rota Güncelle (${bus.plateCode})',
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: districtCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Konum / İlçe Meydanı',
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: routeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Rota ve Çalışma Saatleri',
                    prefixIcon: Icon(Icons.route_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Tahmini Yoğunluk: %${occupancy.round()}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Slider(
                  value: occupancy,
                  min: 0,
                  max: 100,
                  divisions: 20,
                  activeColor: AppTheme.primaryRed,
                  onChanged: (v) => setModalState(() => occupancy = v),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  onPressed: () {
                    ref.read(ministryCommandProvider.notifier).updateBusRoute(
                          busId: bus.id,
                          district: districtCtrl.text,
                          routeNote: routeCtrl.text,
                          occupancyPercent: occupancy.round(),
                        );
                    Navigator.of(ctx).pop(true);
                  },
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('Rotayı Güncelle ve Aktifleştir'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    districtCtrl.dispose();
    routeCtrl.dispose();

    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.successGreen,
          content: Text('${bus.plateCode} rotası güncellendi.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(ministryCommandProvider);
    final crisis = ref.watch(crisisModeProvider);
    final campaigns = ref.watch(campaignsProvider);
    final bloodState = ref.watch(bloodBankProvider);
    final stocks = bloodState.stocks;
    final currentRole =
        ref.watch(authProvider.select((s) => s.user?.role ?? AuthRole.admin));
    final actorRole = currentRole.isMinistry ? 'ministry' : currentRole.apiValue;
    final sortedProvinces = [...state.provinces]
      ..sort((a, b) => a.fillPercent.compareTo(b.fillPercent));
    final roiSummary = RoiEconomyService.computeSummary();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Ulusal Komuta Merkezi Üst Panel
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF6B0B1D), Color(0xFF2B040C)],
              ),
              borderRadius: BorderRadius.circular(22),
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
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.hub_outlined,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Bakanlık / Ulusal Kan Komuta Merkezi',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            'İl Bazlı Stok Isı Haritası, Kritik Alarmlar ve Mobil Filo Yönetimi',
                            style: TextStyle(
                              color: Color(0xFFEAD4D9),
                              fontSize: 12.5,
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
                  runSpacing: 10,
                  children: [
                    _kpi('Ulusal Ortalama', '%${bloodState.averageFillPercent}'),
                    _kpi('Toplam Stok', '${bloodState.totalAvailableUnits} Ünite'),
                    _kpi('Kritik Kan Grubu', '${bloodState.criticalCount} Grup'),
                    _kpi('Kritik İl', '${state.criticalProvinceCount} İl'),
                    _kpi('Aktif Kan Otobüsü', '${state.activeBusCount} Araç'),
                    _kpi('Günlük Bağış', '${state.totalDailyDonations} Ünite'),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: crisis.isActive
                        ? const Color(0x38FF2A44)
                        : const Color(0x1CFFFFFF),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: crisis.isActive
                          ? const Color(0xFFFFB4BE)
                          : const Color(0x33FFFFFF),
                    ),
                  ),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            crisis.isActive
                                ? 'Ulusal Afet / Kriz Modu AKTİF'
                                : 'Ulusal Afet / Kriz Koordinasyon Protokolü',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            crisis.isActive
                                ? '${crisis.affectedRegion} • Öncelik: ${crisis.priorityBloodGroups.join(", ")} • ${crisis.formattedActivatedTime}'
                                : 'Büyük ölçekli afetlerde tek tıkla tüm ekranlarda acil durum şeridi ve mobil otobüs önceliği başlatın.',
                            style: const TextStyle(
                              color: Color(0xFFFFDDE2),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      ElevatedButton.icon(
                        key: const Key('ministry_crisis_toggle_btn'),
                        onPressed: () =>
                            _confirmToggleCrisisMode(context, ref, crisis),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: crisis.isActive
                              ? Colors.white
                              : AppTheme.primaryRed,
                          foregroundColor: crisis.isActive
                              ? AppTheme.primaryRedDark
                              : Colors.white,
                        ),
                        icon: Icon(
                          crisis.isActive
                              ? Icons.stop_circle_outlined
                              : Icons.warning_amber_rounded,
                          size: 18,
                        ),
                        label: Text(
                          crisis.isActive
                              ? 'Ulusal Afet / Kriz Modunu Sonlandır'
                              : 'Ulusal Afet / Kriz Modunu Başlat',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),
          // Faz V2-10: Komuta Merkezi Görünüm Seçici (Lazy-Loaded)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final mode in _MinistryViewMode.values)
                ChoiceChip(
                  key: Key('ministry_mode_${mode.name}'),
                  label: Text(mode.label),
                  selected: _viewMode == mode,
                  selectedColor: AppTheme.primaryRed,
                  labelStyle: TextStyle(
                    color:
                        _viewMode == mode ? Colors.white : AppTheme.darkNavy,
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                  ),
                  onSelected: (_) => setState(() => _viewMode = mode),
                ),
            ],
          ),
          const SizedBox(height: 14),

          if (_viewMode == _MinistryViewMode.stockForecast) ...[
            StockForecastSection(
              stocks: stocks,
              actorRole: actorRole,
            ),
          ] else if (_viewMode == _MinistryViewMode.executive) ...[
            DeferredModuleLoader(
              moduleKey: 'ministry_executive',
              loadLibrary: exec_lib.loadLibrary,
              builder: (_) => exec_lib.ExecutiveDashboardView(
                provinces: state.provinces,
                roiSummary: roiSummary,
              ),
            ),
          ] else if (_viewMode == _MinistryViewMode.epidemiology) ...[
            DeferredModuleLoader(
              moduleKey: 'ministry_epidemiology',
              loadLibrary: epi_lib.loadLibrary,
              builder: (_) => epi_lib.EpidemiologyRadarCard(),
            ),
            const SizedBox(height: 12),
            const DataSovereigntyBadge(),
          ] else if (_viewMode == _MinistryViewMode.digitalTwin) ...[
            DeferredModuleLoader(
              moduleKey: 'ministry_digital_twin',
              loadLibrary: digital_twin_lib.loadLibrary,
              builder: (_) => digital_twin_lib.DigitalTwinPanel(),
            ),
          ] else if (_viewMode == _MinistryViewMode.irdpNetwork) ...[
            DeferredModuleLoader(
              moduleKey: 'ministry_irdp',
              loadLibrary: irdp_lib.loadLibrary,
              builder: (_) => irdp_lib.IrdpRareNetworkPanel(
                actorRole: 'ministry',
                requestingHospital: 'Ulusal Komuta Merkezi',
              ),
            ),
          ] else if (_viewMode == _MinistryViewMode.lookbackRecall) ...[
            DeferredModuleLoader(
              moduleKey: 'ministry_lookback',
              loadLibrary: lookback_lib.loadLibrary,
              builder: (_) => lookback_lib.LookbackRecallPanel(
                actorRole: 'ministry',
                actorName: 'Ulusal Komuta Merkezi',
              ),
            ),
          ] else if (_viewMode == _MinistryViewMode.siemSecurity) ...[
            DeferredModuleLoader(
              moduleKey: 'ministry_siem',
              loadLibrary: siem_lib.loadLibrary,
              builder: (_) => siem_lib.SiemZeroTrustPanel(),
            ),
          ] else if (_viewMode == _MinistryViewMode.resources) ...[
            DeferredModuleLoader(
              moduleKey: 'ministry_resources',
              loadLibrary: resource_lib.loadLibrary,
              builder: (_) => resource_lib.ResourceConsumablePanel(
                actorRole: 'ministry',
                actorName: 'Ulusal Komuta Merkezi',
              ),
            ),
          ] else if (_viewMode == _MinistryViewMode.iso15189) ...[
            DeferredModuleLoader(
              moduleKey: 'ministry_iso15189',
              loadLibrary: iso15189_lib.loadLibrary,
              builder: (_) => iso15189_lib.Iso15189CalibrationPanel(
                actorRole: 'ministry',
                actorName: 'Ulusal Komuta Merkezi',
              ),
            ),
          ] else if (_viewMode == _MinistryViewMode.disasterRecovery) ...[
            DeferredModuleLoader(
              moduleKey: 'ministry_dr',
              loadLibrary: dr_lib.loadLibrary,
              builder: (_) => dr_lib.DisasterRecoveryPanel(
                actorRole: 'ministry',
                actorName: 'Ulusal Komuta Merkezi',
              ),
            ),
          ] else if (_viewMode == _MinistryViewMode.crisisComms) ...[
            DeferredModuleLoader(
              moduleKey: 'ministry_crisis_comms',
              loadLibrary: crisis_comms_lib.loadLibrary,
              builder: (_) => crisis_comms_lib.CrisisCommunicationPanel(
                actorRole: 'ministry',
                actorName: 'Ulusal Komuta Merkezi',
              ),
            ),
          ] else if (_viewMode == _MinistryViewMode.crossBorderBridge) ...[
            DeferredModuleLoader(
              moduleKey: 'ministry_cross_border',
              loadLibrary: cross_border_lib.loadLibrary,
              builder: (_) => cross_border_lib.CrossBorderBridgePanel(
                actorRole: 'ministry',
                actorName: 'Ulusal Komuta Merkezi',
              ),
            ),
          ] else ...[
          if (state.lastAlertMessage != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF3),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFBBF7D0)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.campaign_outlined,
                    color: AppTheme.successGreen,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      state.lastAlertMessage!,
                      style: const TextStyle(
                        color: AppTheme.successGreen,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 18),
          // 8 Kan Grubu Gerçek Stok Özet Şeridi (bloodBankProvider ile senkronize)
          Card(
            key: const Key('ministry_command_stock_summary_card'),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.bloodtype_outlined,
                        color: AppTheme.primaryRed,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Ulusal Kan Grubu Stok Özeti (8 Grup)',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.darkNavy,
                          ),
                        ),
                      ),
                      if (widget.onOpenStockAnalytics != null)
                        TextButton.icon(
                          key: const Key('ministry_command_open_stock_btn'),
                          onPressed: widget.onOpenStockAnalytics,
                          icon: const Icon(Icons.analytics_outlined, size: 17),
                          label: const Text('Stok & AI Analiz'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in stocks)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: s.level == BloodStockLevel.critical
                                ? const Color(0xFFFDECEE)
                                : s.level == BloodStockLevel.low
                                    ? const Color(0xFFFEF3C7)
                                    : const Color(0xFFECFDF3),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: (s.level == BloodStockLevel.critical
                                      ? AppTheme.primaryRed
                                      : s.level == BloodStockLevel.low
                                          ? AppTheme.warningAmber
                                          : AppTheme.successGreen)
                                  .withOpacity(0.35),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                s.bloodGroup,
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13,
                                  color: s.level == BloodStockLevel.critical
                                      ? AppTheme.primaryRed
                                      : s.level == BloodStockLevel.low
                                          ? AppTheme.warningAmber
                                          : AppTheme.successGreen,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '%${s.fillPercent} • ${s.availableUnits} ün.',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.darkNavy,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          // Ulusal Kriz Masası & Bölgeler Arası Kan Sevkiyatı
          const NationalCrisisDispatchPanel(),
          const SizedBox(height: 14),
          // 7–14 Günlük Yapay Zeka Stok Tükenme Tahmini (Yalnızca Bakanlık Portalı)
          StockForecastSection(
            stocks: stocks,
            actorRole: actorRole,
          ),
          const SizedBox(height: 18),
          const Text(
            'İl Bazlı Kan Stoku Isı Haritası',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),

          // Türkiye Isı Haritası (flutter_map)
          Card(
            clipBehavior: Clip.antiAlias,
            child: SizedBox(
              height: 250,
              child: FlutterMap(
                options: const MapOptions(
                  initialCenter: LatLng(39.1, 34.8),
                  initialZoom: 5.2,
                  interactionOptions: InteractionOptions(
                    flags: InteractiveFlag.drag |
                        InteractiveFlag.pinchZoom |
                        InteractiveFlag.doubleTapZoom,
                  ),
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.akillikanbagisi.mobile',
                  ),
                  CircleLayer(
                    circles: [
                      for (final p in state.provinces)
                        CircleMarker(
                          point: p.location,
                          radius: p.isCritical ? 24 : 18,
                          color: _heatColor(p).withOpacity(0.32),
                          borderColor: _heatColor(p),
                          borderStrokeWidth: 2,
                        ),
                    ],
                  ),
                  MarkerLayer(
                    markers: [
                      for (final p in state.provinces)
                        Marker(
                          point: p.location,
                          width: 78,
                          height: 36,
                          child: Container(
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: _heatColor(p),
                              borderRadius: BorderRadius.circular(10),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x33000000),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                            child: Text(
                              '${p.provinceName}\n%${p.fillPercent}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                height: 1.1,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Expanded(
                child: Text(
                  '81 İl Stok Durumu & Kritik Alarm Yönetimi',
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                ),
              ),
              if (_selectedProvinceFilter == kNationalAllProvincesOption)
                TextButton(
                  onPressed: () => setState(
                    () => _showAll81Provinces = !_showAll81Provinces,
                  ),
                  child: Text(
                    _showAll81Provinces
                        ? 'Öncelikli 12 İli Göster'
                        : '81 İlin Tamamını Göster',
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          SearchableProvinceField(
            key: const Key('ministry_command_province_filter'),
            value: _selectedProvinceFilter,
            labelText: 'İl Filtrele / Ara (81 İl)',
            includeNationalOption: true,
            isDense: true,
            onChanged: (v) => setState(() => _selectedProvinceFilter = v),
          ),
          const SizedBox(height: 12),

          // İl Stok Kartları & Kritik Alarm Tetikleme
          LayoutBuilder(
            builder: (context, box) {
              final cols = box.maxWidth >= 900
                  ? 4
                  : box.maxWidth >= 560
                      ? 2
                      : 1;
              final w = (box.maxWidth - (cols - 1) * 10) / cols;
              final visibleProvinces =
                  _selectedProvinceFilter != kNationalAllProvincesOption
                      ? sortedProvinces
                          .where(
                            (p) => p.provinceName == _selectedProvinceFilter,
                          )
                          .toList()
                      : (_showAll81Provinces
                          ? sortedProvinces
                          : sortedProvinces.take(12).toList());
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final p in visibleProvinces)
                    SizedBox(
                      width: w,
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      p.provinceName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '%${p.fillPercent}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 16,
                                      color: _heatColor(p),
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                '${p.region} • ${p.activeHospitals} Hastane • ${p.dailyDonations} ünite/gün',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppTheme.slateMuted,
                                ),
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: LinearProgressIndicator(
                                  value: p.fillPercent / 100.0,
                                  minHeight: 7,
                                  backgroundColor: const Color(0xFFF1ECEF),
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    _heatColor(p),
                                  ),
                                ),
                              ),
                              if (p.criticalGroups.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(
                                  'Kritik: ${p.criticalGroups.join(", ")}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.primaryRedDark,
                                  ),
                                ),
                              ],
                              if (p.isCritical) ...[
                                const SizedBox(height: 8),
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton.icon(
                                    onPressed: () => ref
                                        .read(ministryCommandProvider.notifier)
                                        .sendRegionalAlert(p.provinceName),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppTheme.primaryRed,
                                      side: const BorderSide(
                                        color: AppTheme.primaryRed,
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.campaign_outlined,
                                      size: 16,
                                    ),
                                    label: const Text('Kritik Alarm Yay'),
                                  ),
                                ),
                              ],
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
          // Mobil Kan Bağış Araçları (Kan Otobüsü)
          const SizedBox(height: 22),
          // Soğuk Zincir Sıcaklık Takip Grafiği & İhlal Alarmları (Ulusal Komuta)
          const ColdChainMonitorCard(
            portalLabel: 'Ulusal Komuta Merkezi',
          ),
          const SizedBox(height: 22),
          // Kurumsal Mobil Kan Otobüsü Talepleri Kuyruğu
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Mobil Kan Otobüsü Talepleri Kuyruğu',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.warningAmber.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '${campaigns.pendingBusRequestCount} Bekleyen',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.warningAmber,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (campaigns.busRequests.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(14),
                child: Text(
                  'Henüz kurumsal mobil kan otobüsü talebi bulunmuyor.',
                  style: TextStyle(fontSize: 12.5, color: AppTheme.slateMuted),
                ),
              ),
            )
          else
            for (final req in campaigns.busRequests)
              Card(
                key: Key('ministry_bus_request_card_${req.id}'),
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.directions_bus_outlined,
                            color: AppTheme.primaryRed,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${req.institutionName} (${req.city})',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                  ),
                                ),
                                Text(
                                  '${req.campusAddress} • Yetkili: ${req.contactNameMasked} (${req.contactPhoneMasked}) • ~${req.estimatedDonors} bağışçı',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.slateMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryRed.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              req.status.label,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.primaryRed,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ElevatedButton.icon(
                            key: Key('ministry_bus_approve_${req.id}'),
                            onPressed: () {
                              ref
                                  .read(campaignsProvider.notifier)
                                  .updateBusRequestStatus(
                                    requestId: req.id,
                                    status: MobileBusRequestStatus.approved,
                                  );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.successGreen,
                            ),
                            icon: const Icon(Icons.check, size: 16),
                            label: const Text('Onayla'),
                          ),
                          OutlinedButton.icon(
                            key: Key('ministry_bus_plan_${req.id}'),
                            onPressed: () {
                              ref
                                  .read(campaignsProvider.notifier)
                                  .updateBusRequestStatus(
                                    requestId: req.id,
                                    status: MobileBusRequestStatus.planned,
                                  );
                            },
                            icon: const Icon(Icons.event_available, size: 16),
                            label: const Text('Planla'),
                          ),
                          TextButton.icon(
                            key: Key('ministry_bus_reject_${req.id}'),
                            onPressed: () {
                              ref
                                  .read(campaignsProvider.notifier)
                                  .updateBusRequestStatus(
                                    requestId: req.id,
                                    status: MobileBusRequestStatus.rejected,
                                  );
                            },
                            icon: const Icon(
                              Icons.close,
                              size: 16,
                              color: AppTheme.primaryRedDark,
                            ),
                            label: const Text(
                              'Reddet',
                              style: TextStyle(color: AppTheme.primaryRedDark),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          const SizedBox(height: 12),
          const Text(
            'Mobil Kan Bağış Araçları (Kan Otobüsü Filosu)',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          for (final bus in state.bloodBuses)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: bus.isActive
                              ? const Color(0xFFFDECEE)
                              : const Color(0xFFF1ECEF),
                          child: Icon(
                            Icons.directions_bus_filled_outlined,
                            color: bus.isActive
                                ? AppTheme.primaryRed
                                : AppTheme.slateMuted,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${bus.plateCode} • ${bus.city} / ${bus.district}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                '${bus.routeNote} • Yoğunluk: %${bus.occupancyPercent}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.slateMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: bus.isActive,
                          activeColor: AppTheme.primaryRed,
                          onChanged: (_) => ref
                              .read(ministryCommandProvider.notifier)
                              .toggleBusActive(bus.id),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: LinearProgressIndicator(
                              value: bus.occupancyPercent / 100.0,
                              minHeight: 6,
                              backgroundColor: const Color(0xFFF1ECEF),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                bus.occupancyPercent > 75
                                    ? AppTheme.warningAmber
                                    : AppTheme.successGreen,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        TextButton.icon(
                          onPressed: () => _editBusRoute(context, ref, bus),
                          icon: const Icon(Icons.edit_location_alt_outlined,
                              size: 18),
                          label: const Text('Rota Yönet'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),
          WhatIfCrisisSimulatorCard(provinces: state.provinces),
          const SizedBox(height: 12),
          const LiveTransferTrackerCard(),
          const SizedBox(height: 12),
          const LabWorkloadCard(),
          const SizedBox(height: 12),
          const DonorChurnCard(),
          const SizedBox(height: 12),
          const BiReportCard(
            institutionName: 'T.C. Sağlık Bakanlığı Ulusal Komuta Merkezi',
            isMinistry: true,
          ),
          const SizedBox(height: 12),
          const SystemHealthPanel(),
          const SizedBox(height: 12),
          RoiEconomyCard(summary: roiSummary),
          const SizedBox(height: 12),
          const AsosAfadBridgeCard(isHospitalPortal: false),
          const SizedBox(height: 12),
          const DataSovereigntyBadge(),
          ],
        ],
      ),
    );
  }

  Widget _kpi(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0x1CFFFFFF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0x28FFFFFF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            label,
            style: const TextStyle(color: Color(0xFFEAD4D9), fontSize: 11),
          ),
        ],
      ),
    );
  }
}
