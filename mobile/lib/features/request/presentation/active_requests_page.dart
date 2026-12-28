import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/tr_provinces.dart';
import '../../../core/security/app_security_config.dart';
import '../../../core/security/privacy_masker.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/empty_state_card.dart';
import '../../../core/widgets/searchable_province_field.dart';
import '../../../core/widgets/skeleton_widgets.dart';
import '../../auth/models/auth_models.dart';
import '../../auth/providers/auth_provider.dart';
import '../../blood_bank/models/blood_bank_models.dart';
import '../../blood_bank/widgets/appointment_booking_sheet.dart';
import '../../donor/models/donor_models.dart';
import '../../donor/providers/donor_provider.dart';
import '../../eligibility/models/donation_types.dart';
import '../../eligibility/providers/eligibility_provider.dart';
import '../../hospital/providers/hospital_provider.dart';
import '../../hospital/services/lookback_recall_service.dart';
import '../../ministry/models/ministry_models.dart';
import '../../ministry/providers/ministry_provider.dart';
import '../models/blood_request_model.dart';
import '../providers/emergency_request_provider.dart';
import '../widgets/live_share_card_sheet.dart';

/// Acil talep kartı için bağışçının kan grubu uyumluluğu ve bekleme süresi
/// değerlendirme sonucu.
class EmergencyDonationEligibility {
  const EmergencyDonationEligibility({
    required this.canBook,
    this.disabledLabel,
    this.tooltipMessage,
    this.isCooldownBlocked = false,
    this.remainingCooldownDays,
    this.isDemoSimulationAvailable = false,
  });

  final bool canBook;
  final String? disabledLabel;
  final String? tooltipMessage;
  final bool isCooldownBlocked;
  final int? remainingCooldownDays;
  final bool isDemoSimulationAvailable;

  /// Üretim modunda yalnızca [canBook], demo modunda bekleme süresi kilidi
  /// için simülasyon butonu da tıklanabilir olur.
  bool get isActionEnabled => canBook || isDemoSimulationAvailable;

  static String _normalizeBloodGroup(String raw) {
    final trimmed = raw.trim().toUpperCase();
    if (trimmed.startsWith('O')) {
      return '0${trimmed.substring(1)}';
    }
    return trimmed;
  }

  /// Eritrosit (RBC) uyumluluk tablosuna göre bağışçı kan grubunun alıcı
  /// grubuna bağış yapıp yapamayacağını döndürür.
  static bool isBloodGroupCompatible({
    required String donorBloodGroup,
    required String requestedBloodGroup,
  }) {
    final normalizedDonor = _normalizeBloodGroup(donorBloodGroup);
    final normalizedTarget = _normalizeBloodGroup(requestedBloodGroup);
    final info = BloodCompatibilityInfo.table[normalizedDonor];
    if (info == null) return true;
    return info.canDonateTo.contains(normalizedTarget);
  }

  static EmergencyDonationEligibility evaluate({
    required String? donorBloodGroup,
    required String requestedBloodGroup,
    required DateTime? lastWholeBloodDonationDate,
    required bool isFemale,
    required bool isMedicallyEligible,
    bool demoMode = AppSecurityConfig.DEMO_MODE,
    DateTime? now,
  }) {
    if (donorBloodGroup != null && donorBloodGroup.trim().isNotEmpty) {
      final compatible = isBloodGroupCompatible(
        donorBloodGroup: donorBloodGroup,
        requestedBloodGroup: requestedBloodGroup,
      );
      if (!compatible) {
        final normalizedDonor = _normalizeBloodGroup(donorBloodGroup);
        return EmergencyDonationEligibility(
          canBook: false,
          disabledLabel: 'Kan grubunuz uyumlu değil',
          tooltipMessage:
              'Kan grubunuz ($normalizedDonor) talep edilen $requestedBloodGroup kan grubu ile uyumlu değil. İlanı paylaşarak destek olabilirsiniz.',
        );
      }
    }

    final wholeBloodStatus = DonationTypeStatus.evaluate(
      type: DonationType.wholeBlood,
      isFemale: isFemale,
      baseMedicallyEligible: true,
      lastDonationDate: lastWholeBloodDonationDate,
      now: now,
    );
    if (wholeBloodStatus.remainingDays > 0) {
      return EmergencyDonationEligibility(
        canBook: false,
        disabledLabel: 'Bağış süreniz henüz dolmadı',
        tooltipMessage: demoMode
            ? 'Demo Simülasyonu: Bekleme süreniz henüz dolmadı (${wholeBloodStatus.remainingDays} gün kaldı). Canlı sistemde engellenen randevu akışını test edebilirsiniz.'
            : 'Son tam kan bağışınızdan sonraki bekleme süresi henüz dolmadı (${wholeBloodStatus.remainingDays} gün kaldı). İlanı paylaşarak destek olabilirsiniz.',
        isCooldownBlocked: true,
        remainingCooldownDays: wholeBloodStatus.remainingDays,
        isDemoSimulationAvailable: demoMode,
      );
    }

    if (!isMedicallyEligible) {
      return const EmergencyDonationEligibility(
        canBook: false,
        disabledLabel: 'Tıbbi uygunluk engeli',
        tooltipMessage:
            'Mevcut tıbbi ön tarama kaydınıza göre şu an kan bağışı yapmanız uygun görünmüyor.',
      );
    }

    return const EmergencyDonationEligibility(canBook: true);
  }
}

/// Sayfalı (paginated) ve yerel önbellekli (cached) aktif acil kan talepleri ekranı.
/// Yalnızca "Doğrulanmış Kurumsal Talep" rozetine sahip talepleri listeler;
/// doğrudan randevu alma ve canlı paylaşım aksiyonlarını sunar.
class ActiveRequestsPage extends ConsumerStatefulWidget {
  const ActiveRequestsPage({
    super.key,
    required this.onCreateNewRequest,
    this.onNavigateToActiveAppointment,
    this.demoModeOverride,
  });

  final VoidCallback onCreateNewRequest;
  final VoidCallback? onNavigateToActiveAppointment;

  /// Testlerde `DEMO_MODE` değerini (`true` / `false`) kolayca doğrulamak için opsiyonel geçersiz kılma.
  final bool? demoModeOverride;

  @override
  ConsumerState<ActiveRequestsPage> createState() => _ActiveRequestsPageState();
}

class _ActiveRequestsPageState extends ConsumerState<ActiveRequestsPage> {
  String _selectedProvinceFilter = kAllProvincesFilterOption;
  final Set<String> _fulfilledRequestIds = <String>{};
  final Set<String> _transferOfferedIds = <String>{};
  final Map<String, ({int units, RequestUrgency urgency})> _managedOverrides =
      <String, ({int units, RequestUrgency urgency})>{};
  final Set<String> _escalatedCriticalIds = <String>{};
  final Set<String> _transferStartedIds = <String>{};
  final Map<String, String> _transferRouteBadges = <String, String>{};
  final Set<String> _regionalAlertTriggeredIds = <String>{};

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      ref.read(activeRequestsProvider.notifier).loadInitial();
      final role = ref.read(authProvider).user?.role ?? AuthRole.donor;
      if (!role.isInstitutional) {
        final donorState = ref.read(donorDashboardProvider);
        if (donorState.profile == null && !donorState.isLoading) {
          ref.read(donorDashboardProvider.notifier).loadDashboard();
        }
      }
    });
  }

  String _resolveCurrentHospitalName(
    AuthUser? user,
    String portalHospitalName,
  ) {
    final fullName = user?.fullName.trim() ?? '';
    if (fullName.contains('•')) {
      final parts = fullName.split('•');
      if (parts.length > 1 && parts.last.trim().isNotEmpty) {
        return parts.last.trim();
      }
    }
    final cleaned = portalHospitalName
        .replaceAll(
          RegExp(r'\s*Transfüzyon Merkezi$', caseSensitive: false),
          '',
        )
        .trim();
    return cleaned.isNotEmpty ? cleaned : 'İstanbul Şehir Hastanesi';
  }

  bool _isOwnHospitalRequest(
    BloodRequestItem item,
    String currentHospitalName,
  ) {
    final itemNorm = normalizeTurkishSearch(item.hospitalName);
    final ownNorm = normalizeTurkishSearch(currentHospitalName);
    if (ownNorm.isEmpty) return false;
    return itemNorm.contains(ownNorm) || ownNorm.contains(itemNorm);
  }

  /// Hastane rolü (kendi hastanesi): talebi karşılandı olarak işaretleme.
  void _markOwnRequestFulfilled(BloodRequestItem item) {
    setState(() => _fulfilledRequestIds.add(item.id));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.successGreen,
        content: Text(
          '${item.hospitalName} (${item.unitsNeeded} Ünite ${item.bloodGroup}) talebi karşılandı olarak işaretlendi.',
        ),
      ),
    );
  }

  /// Hastane rolü (kendi hastanesi): talep durumu ve ünite sayısı yönetim modalı.
  void _openManageRequestSheet(BloodRequestItem item) {
    var selectedUnits = item.unitsNeeded;
    var selectedUrgency = item.urgency;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFD6CDD4),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Talebi Yönet (${item.bloodGroup})',
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.darkNavy,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${item.hospitalName} • ${item.department}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppTheme.slateMuted,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Aciliyet Durumu',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.darkNavy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final urgency in RequestUrgency.values)
                        ChoiceChip(
                          key: Key('manage_urgency_${urgency.name}'),
                          label: Text(urgency.label),
                          selected: selectedUrgency == urgency,
                          selectedColor: AppTheme.primaryRed,
                          labelStyle: TextStyle(
                            color: selectedUrgency == urgency
                                ? Colors.white
                                : AppTheme.darkNavy,
                            fontWeight: FontWeight.w700,
                          ),
                          onSelected: (_) =>
                              setSheetState(() => selectedUrgency = urgency),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'İhtiyaç Ünite Sayısı',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.darkNavy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      IconButton.outlined(
                        key: const Key('manage_units_dec_btn'),
                        onPressed: selectedUnits > 1
                            ? () => setSheetState(() => selectedUnits--)
                            : null,
                        icon: const Icon(Icons.remove_rounded),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: Text(
                          '$selectedUnits Ünite',
                          key: const Key('manage_units_value'),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.darkNavy,
                          ),
                        ),
                      ),
                      IconButton.outlined(
                        key: const Key('manage_units_inc_btn'),
                        onPressed: selectedUnits < 10
                            ? () => setSheetState(() => selectedUnits++)
                            : null,
                        icon: const Icon(Icons.add_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton.icon(
                    key: const Key('manage_request_save_btn'),
                    onPressed: () {
                      setState(() {
                        _managedOverrides[item.id] = (
                          units: selectedUnits,
                          urgency: selectedUrgency,
                        );
                      });
                      Navigator.of(ctx).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          backgroundColor: AppTheme.successGreen,
                          content: Text(
                            'Talep güncellendi: $selectedUnits Ünite • ${selectedUrgency.label}.',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.save_outlined, size: 18),
                    label: const Text('Değişiklikleri Kaydet'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// Hastane rolü (başka hastane): hastaneler arası stoktan kan transfer teklifi simülasyonu.
  void _offerStockTransfer(
    BloodRequestItem item,
    String sourceHospitalName,
  ) {
    setState(() => _transferOfferedIds.add(item.id));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.successGreen,
        content: Text(
          '$sourceHospitalName stoğundan ${item.hospitalName} kurumuna ${item.unitsNeeded} ünite ${item.bloodGroup} transfer teklifi iletildi.',
        ),
      ),
    );
  }

  /// Bakanlık rolü: İller Arası Transfer Planlama Modalı.
  /// Hedef bilgisi otomatik doldurulur; en yakın 3 yeterli BKM önerilir;
  /// kullanıcı dilerse 81 ilden seçim yapabilir ve taşıma modunu belirleyebilir.
  void _startIntercityTransfer(BloodRequestItem item) {
    final targetProvince = extractProvinceFromText(
      '${item.hospitalName} ${item.approximateArea}',
    );
    final ministryNotifier = ref.read(ministryCommandProvider.notifier);
    final suggestions = ministryNotifier.suggestTransferSources(
      targetProvince: targetProvince,
      unitsNeeded: item.unitsNeeded,
      limit: 3,
    );
    final fallbackSource = suggestions.isNotEmpty
        ? suggestions.first
        : ministryNotifier.buildTransferSourceCandidate(
            sourceProvince: nearestSupportProvinceFor(targetProvince),
            targetProvince: targetProvince,
          );

    var selectedProvince = fallbackSource.provinceName;
    var transportMode = TransferTransportMode.coldChainRoad;
    var showOtherProvincePicker = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final selectedCandidate = suggestions
                  .where((s) => s.provinceName == selectedProvince)
                  .firstOrNull ??
              ministryNotifier.buildTransferSourceCandidate(
                sourceProvince: selectedProvince,
                targetProvince: targetProvince,
              );
          final etaText = selectedCandidate.formattedEta(transportMode);

          return SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                16,
                12,
                16,
                MediaQuery.viewInsetsOf(ctx).bottom + 24,
              ),
              child: Column(
                key: const Key('intercity_transfer_planning_modal'),
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFD6CDD4),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Row(
                    children: [
                      Icon(
                        Icons.local_shipping_outlined,
                        color: AppTheme.primaryRed,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'İller Arası Transfer Planlama Modalı',
                          style: TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.darkNavy,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // 1. Hedef Bilgisi (Otomatik)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFDF2F2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppTheme.primaryRed.withOpacity(0.35),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Hedef Bilgisi (Otomatik)',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.primaryRedDark,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${item.hospitalName} ($targetProvince)',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.darkNavy,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Talep Edilen: ${item.bloodGroup} • ${item.unitsNeeded} Ünite (${item.urgency.label})',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.slateMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  // 2. Önerilen En Yakın 3 Kaynak BKM
                  const Text(
                    'Kaynak İl / Bölge Kan Merkezi Seçimi (En Yakın 3 Yeterli BKM)',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.darkNavy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final cand in suggestions)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: InkWell(
                        key: Key('transfer_source_opt_${cand.provinceName}'),
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => setSheetState(() {
                          selectedProvince = cand.provinceName;
                        }),
                        child: Container(
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: selectedProvince == cand.provinceName
                                ? const Color(0xFFECFDF5)
                                : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: selectedProvince == cand.provinceName
                                  ? AppTheme.successGreen
                                  : AppTheme.borderLight,
                              width:
                                  selectedProvince == cand.provinceName ? 1.5 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                selectedProvince == cand.provinceName
                                    ? Icons.radio_button_checked
                                    : Icons.radio_button_off,
                                color: selectedProvince == cand.provinceName
                                    ? AppTheme.successGreen
                                    : AppTheme.slateMuted,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${cand.bkmName} — ${cand.availableUnits} Ünite • ~${cand.formattedEta(transportMode)}',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.darkNavy,
                                      ),
                                    ),
                                    Text(
                                      'Mesafe: ~${cand.distanceKm} km • Doluluk: %${cand.fillPercent}',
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
                        ),
                      ),
                    ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      key: const Key('transfer_toggle_other_province_btn'),
                      onPressed: () => setSheetState(
                        () => showOtherProvincePicker = !showOtherProvincePicker,
                      ),
                      icon: Icon(
                        showOtherProvincePicker
                            ? Icons.expand_less
                            : Icons.travel_explore_outlined,
                        size: 18,
                      ),
                      label: Text(
                        showOtherProvincePicker
                            ? 'Diğer İl Seçimini Gizle'
                            : 'Diğer 81 İlden Farklı BKM Seç',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  if (showOtherProvincePicker) ...[
                    const SizedBox(height: 6),
                    SearchableProvinceField(
                      key: const Key('transfer_other_province_field'),
                      value: selectedProvince,
                      labelText: 'Diğer Kaynak İl (81 İl)',
                      includeAllFilterOption: false,
                      isDense: true,
                      onChanged: (val) => setSheetState(() {
                        selectedProvince = val;
                      }),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Seçilen: ${selectedCandidate.bkmName} — ${selectedCandidate.availableUnits} Ünite • ~${selectedCandidate.distanceKm} km • ~${selectedCandidate.formattedEta(transportMode)}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.darkNavy,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  // 3. Taşıma Modu
                  const Text(
                    'Taşıma Modu',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.darkNavy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final mode in TransferTransportMode.values)
                        ChoiceChip(
                          key: Key('transfer_mode_${mode.name}'),
                          avatar: Icon(
                            mode == TransferTransportMode.airAmbulance
                                ? Icons.airplanemode_active
                                : Icons.local_shipping_outlined,
                            size: 16,
                            color: transportMode == mode
                                ? Colors.white
                                : AppTheme.darkNavy,
                          ),
                          label: Text(mode.label),
                          selected: transportMode == mode,
                          selectedColor: AppTheme.darkNavy,
                          labelStyle: TextStyle(
                            color: transportMode == mode
                                ? Colors.white
                                : AppTheme.darkNavy,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                          onSelected: (_) =>
                              setSheetState(() => transportMode = mode),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // Özet Rota Bandı
                  Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFF93C5FD)),
                    ),
                    child: Text(
                      'Planlanan Rota: ${selectedCandidate.bkmName} → ${item.hospitalName} • Tahmini Varış: $etaText (${transportMode.label})',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1E3A8A),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    key: const Key('confirm_intercity_transfer_btn'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryRed,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 48),
                    ),
                    onPressed: () {
                      final transfer = ministryNotifier.startIntercityTransfer(
                        fromProvince: selectedCandidate.provinceName,
                        toProvince: targetProvince,
                        bloodGroup: item.bloodGroup,
                        units: item.unitsNeeded,
                        transportMode: transportMode,
                        estimatedEta: etaText,
                      );
                      final routeBadge =
                          '${selectedCandidate.bkmName} → ${item.hospitalName} • Yolda (Tahmini Varış: $etaText)';
                      setState(() {
                        _transferStartedIds.add(item.id);
                        _transferRouteBadges[item.id] = routeBadge;
                      });
                      Navigator.of(ctx).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          backgroundColor: AppTheme.successGreen,
                          content: Text(
                            '${transfer.id}: $routeBadge • ${selectedCandidate.provinceName} stoğundan ${item.unitsNeeded} ünite düşüldü.',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.check_circle_outline, size: 18),
                    label: const Text(
                      'Transferi Onayla ve Sevk Et',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// Bakanlık rolü: ilgili ildeki uyumlu bağışçılara bölgesel acil çağrı/SMS simülasyonu.
  void _triggerRegionalAlert(BloodRequestItem item) {
    final targetProvince = extractProvinceFromText(
      '${item.hospitalName} ${item.approximateArea}',
    );
    final reach = estimateSmsReachForProvince(targetProvince);
    ref.read(ministryCommandProvider.notifier).sendRegionalAlert(
          targetProvince,
          bloodGroup: item.bloodGroup,
        );
    setState(() => _regionalAlertTriggeredIds.add(item.id));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.primaryRed,
        content: Text(
          '$targetProvince ili (${item.bloodGroup}) için bölgesel acil SMS/bildirim çağrısı tetiklendi (~$reach erişim).',
        ),
      ),
    );
  }

  /// Bakanlık rolü: talebin önceliğini Kritik seviyesine yükseltme.
  void _escalatePriorityToCritical(BloodRequestItem item) {
    setState(() => _escalatedCriticalIds.add(item.id));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.primaryRedDark,
        content: Text(
          '${item.hospitalName} (${item.bloodGroup}) talebi "Kritik Öncelik (Ulusal Kırmızı Kod)" seviyesine yükseltildi.',
        ),
      ),
    );
  }

  BloodRequestItem _buildProvinceFallbackRequest(
    String provinceName,
    String? bloodGroupFilter,
  ) {
    final meta = getProvinceMeta(provinceName);
    final group = bloodGroupFilter ??
        (meta.criticalGroups.isNotEmpty ? meta.criticalGroups.first : '0-');
    return BloodRequestItem(
      id: 'prov_req_${meta.plateCode}_$group',
      bloodGroup: group,
      urgency: meta.fillPercent <= 35
          ? RequestUrgency.critical
          : RequestUrgency.urgent,
      unitsNeeded: 2 + (meta.plateCode % 3),
      hospitalName: '$provinceName Şehir / Eğitim ve Araştırma Hastanesi',
      department: 'Acil Servis & Transfüzyon Merkezi',
      protocolNo: 'PRT-2026-${(meta.plateCode * 113) % 8999 + 1000}',
      approximateArea: 'Merkez, $provinceName',
      latitude: meta.location.latitude,
      longitude: meta.location.longitude,
      createdAt: DateTime.now().subtract(const Duration(minutes: 25)),
      verificationStatus: RequestVerificationStatus.verifiedInstitutional,
    );
  }

  Future<void> _startEmergencyAppointment(
    BloodRequestItem item, {
    bool isDemoSimulation = false,
    int? remainingCooldownDays,
  }) async {
    final protocolNo = item.protocolNo.trim();
    final created = await startDonationAppointmentFlow(
      context,
      ref,
      centerName: item.hospitalName,
      approximateArea: item.approximateArea,
      centerLatitude: item.latitude,
      centerLongitude: item.longitude,
      emergencyProtocolNo: protocolNo.isNotEmpty ? protocolNo : null,
      requestedBloodGroup: item.bloodGroup,
      onNavigateToActiveAppointment: widget.onNavigateToActiveAppointment,
      skipMedicalScreening: isDemoSimulation,
      isDemoSimulation: isDemoSimulation,
      demoCooldownRemainingDays: remainingCooldownDays,
    );
    if (created == null || !mounted) return;
    final protocolSuffix = protocolNo.isNotEmpty
        ? ' • Protokol: ${PrivacyMasker.maskProtocolNo(protocolNo)}'
        : '';
    if (created.isDemoSimulation) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFFB45309),
          content: Text(
            'Demo randevu simülasyonu kaydedildi (${created.code})$protocolSuffix • Gerçek bağış geçmişiniz ve bekleme sayacınız etkilenmedi.',
          ),
        ),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.successGreen,
        content: Text(
          'Randevunuz oluşturuldu (${created.code})$protocolSuffix',
        ),
      ),
    );
  }

  DateTime? _mostRecentDate(DateTime? a, DateTime? b) {
    if (a == null) return b;
    if (b == null) return a;
    return a.isAfter(b) ? a : b;
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(
      activeRequestsProvider.select((s) => s.isLoading),
    );
    final items = ref.watch(
      activeRequestsProvider.select((s) => s.items),
    );
    final selectedGroup = ref.watch(
      activeRequestsProvider.select((s) => s.bloodGroupFilter),
    );
    final hasMore = ref.watch(
      activeRequestsProvider.select((s) => s.hasMore),
    );
    final isLoadingMore = ref.watch(
      activeRequestsProvider.select((s) => s.isLoadingMore),
    );

    final currentUser = ref.watch(authProvider.select((s) => s.user));
    final currentRole = currentUser?.role ?? AuthRole.donor;
    final portalHospitalName = ref.watch(
      hospitalPortalProvider.select((s) => s.hospitalName),
    );
    final currentHospitalName = _resolveCurrentHospitalName(
      currentUser,
      portalHospitalName,
    );
    final profileBloodGroup = ref.watch(
      donorDashboardProvider.select((s) => s.profile?.bloodGroup),
    );
    final authBloodGroup = ref.watch(
      authProvider.select((s) => s.user?.bloodGroup),
    );
    final donorBloodGroup = profileBloodGroup ?? authBloodGroup;

    final profileLastDonation = ref.watch(
      donorDashboardProvider.select((s) => s.profile?.lastDonationDate),
    );
    final profileIsFemale = ref.watch(
      donorDashboardProvider.select(
        (s) => s.profile?.gender == DonorGender.female,
      ),
    );
    final screeningWholeBloodDate = ref.watch(
      medicalEligibilityProvider.select(
        (s) => s.lastDonationByType[DonationType.wholeBlood],
      ),
    );
    final screeningIsFemale = ref.watch(
      medicalEligibilityProvider.select((s) => s.isFemale),
    );
    final isMedicallyEligible = ref.watch(
      medicalEligibilityProvider.select((s) => s.evaluate().canDonate),
    );
    final activeDeferral = ref.watch(activeDonorDeferralProvider);

    final lastWholeBloodDate =
        _mostRecentDate(profileLastDonation, screeningWholeBloodDate);
    final isFemale = profileIsFemale || screeningIsFemale;

    final List<BloodRequestItem> visibleItems;
    if (_selectedProvinceFilter == kAllProvincesFilterOption) {
      visibleItems = items;
    } else {
      final normProv = normalizeTurkishSearch(_selectedProvinceFilter);
      final matched = items.where((item) {
        final haystack = normalizeTurkishSearch(
          '${item.hospitalName} ${item.approximateArea}',
        );
        return haystack.contains(normProv);
      }).toList();
      visibleItems = matched.isNotEmpty
          ? matched
          : [_buildProvinceFallbackRequest(_selectedProvinceFilter, selectedGroup)];
    }

    return Column(
      children: [
        if (!currentRole.isInstitutional && activeDeferral != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              0,
            ),
            child: Container(
              key: const Key('requests_donor_deferral_banner'),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.primaryRedDark),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.block_rounded,
                    color: AppTheme.primaryRedDark,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      activeDeferral.isPermanent
                          ? 'Karantinalı / Bağış Engelli (Süresiz): Yeni acil talebe bağış yapma ve randevu alma kilitlenmiştir.'
                          : 'Karantinalı / Bağış Engelli (${activeDeferral.formattedUntil} tarihine kadar): Yeni acil talebe bağış yapma ve randevu alma kilitlenmiştir.',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primaryRedDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            0,
          ),
          child: SearchableProvinceField(
            key: const Key('active_requests_province_filter'),
            value: _selectedProvinceFilter,
            labelText: 'İl Filtresi (81 İl)',
            includeAllFilterOption: true,
            isDense: true,
            onChanged: (v) => setState(() => _selectedProvinceFilter = v),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm + 4,
          ),
          child: Row(
            children: [
              _GroupFilterChip(
                label: 'Tümü',
                selected: selectedGroup == null,
                onTap: () => ref
                    .read(activeRequestsProvider.notifier)
                    .setBloodGroupFilter(null),
              ),
              ...kBloodGroups.map(
                (group) => _GroupFilterChip(
                  label: group,
                  selected: selectedGroup == group,
                  onTap: () => ref
                      .read(activeRequestsProvider.notifier)
                      .setBloodGroupFilter(group),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: isLoading && visibleItems.isEmpty
              ? const RequestListSkeleton()
              : visibleItems.isEmpty
                  ? EmptyStateCard(
                      icon: Icons.bloodtype_outlined,
                      title: 'Aktif Doğrulanmış Talep Bulunamadı',
                      description: selectedGroup == null
                          ? 'Şu anda yayında doğrulanmış acil kan talebi bulunmuyor. İhtiyaç halinde 3 adımda yeni çağrı başlatabilirsiniz.'
                          : '$selectedGroup kan grubu için aktif çağrı bulunmuyor. Filtreyi temizleyebilir veya yeni talep oluşturabilirsiniz.',
                      actionLabel: selectedGroup == null
                          ? 'Acil Talep Oluştur'
                          : 'Filtreyi Temizle',
                      onAction: selectedGroup == null
                          ? widget.onCreateNewRequest
                          : () => ref
                              .read(activeRequestsProvider.notifier)
                              .setBloodGroupFilter(null),
                    )
                  : RefreshIndicator(
                      onRefresh: () => ref
                          .read(activeRequestsProvider.notifier)
                          .loadInitial(forceRefresh: true),
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          AppSpacing.xs,
                          AppSpacing.md,
                          96,
                        ),
                        itemCount: visibleItems.length +
                            (_selectedProvinceFilter ==
                                        kAllProvincesFilterOption &&
                                    hasMore
                                ? 1
                                : 0),
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppSpacing.sm + 4),
                        itemBuilder: (context, index) {
                          if (index == visibleItems.length) {
                            return OutlinedButton(
                              onPressed: isLoadingMore
                                  ? null
                                  : () => ref
                                      .read(activeRequestsProvider.notifier)
                                      .loadMore(),
                              child: isLoadingMore
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text('Daha Fazla Talep Yükle'),
                            );
                          }

                          final rawItem = visibleItems[index];
                          final isEscalated =
                              _escalatedCriticalIds.contains(rawItem.id);
                          final managedOverride =
                              _managedOverrides[rawItem.id];
                          final item = (isEscalated || managedOverride != null)
                              ? BloodRequestItem(
                                  id: rawItem.id,
                                  bloodGroup: rawItem.bloodGroup,
                                  urgency: isEscalated
                                      ? RequestUrgency.critical
                                      : (managedOverride?.urgency ??
                                          rawItem.urgency),
                                  unitsNeeded: managedOverride?.units ??
                                      rawItem.unitsNeeded,
                                  hospitalName: rawItem.hospitalName,
                                  department: rawItem.department,
                                  protocolNo: rawItem.protocolNo,
                                  approximateArea: rawItem.approximateArea,
                                  latitude: rawItem.latitude,
                                  longitude: rawItem.longitude,
                                  createdAt: rawItem.createdAt,
                                  verificationStatus: rawItem.verificationStatus,
                                )
                              : rawItem;

                          final demoMode = widget.demoModeOverride ??
                              AppSecurityConfig.DEMO_MODE;
                          final eligibility = activeDeferral != null
                              ? EmergencyDonationEligibility(
                                  canBook: false,
                                  disabledLabel: activeDeferral.isPermanent
                                      ? 'Karantinalı / Bağış Engelli (Süresiz)'
                                      : 'Karantinalı / Bağış Engelli (${activeDeferral.formattedUntil})',
                                  tooltipMessage:
                                      activeDeferral.donorPortalWarningMessage,
                                  isDemoSimulationAvailable: false,
                                )
                              : EmergencyDonationEligibility.evaluate(
                                  donorBloodGroup: donorBloodGroup,
                                  requestedBloodGroup: item.bloodGroup,
                                  lastWholeBloodDonationDate:
                                      lastWholeBloodDate,
                                  isFemale: isFemale,
                                  isMedicallyEligible: isMedicallyEligible,
                                  demoMode: demoMode,
                                );
                          final isOwnHospital = currentRole.isHospital &&
                              _isOwnHospitalRequest(item, currentHospitalName);

                          return _BloodRequestCard(
                            item: item,
                            role: currentRole,
                            isOwnHospitalRequest: isOwnHospital,
                            eligibility: eligibility,
                            isFulfilledRequest:
                                _fulfilledRequestIds.contains(item.id),
                            isTransferOffered:
                                _transferOfferedIds.contains(item.id),
                            isTransferStarted:
                                _transferStartedIds.contains(item.id),
                            transferRouteBadge: _transferRouteBadges[item.id],
                            isRegionalAlertTriggered:
                                _regionalAlertTriggeredIds.contains(item.id),
                            isEscalatedCritical: isEscalated,
                            onBookAppointment: () => _startEmergencyAppointment(
                              item,
                              isDemoSimulation:
                                  eligibility.isDemoSimulationAvailable,
                              remainingCooldownDays:
                                  eligibility.remainingCooldownDays,
                            ),
                            onOpenLiveShare: () => showLiveShareCardSheet(
                              context,
                              ref,
                              item: item,
                            ),
                            onManageRequest: () =>
                                _openManageRequestSheet(item),
                            onMarkFulfilled: () =>
                                _markOwnRequestFulfilled(item),
                            onOfferStockTransfer: () => _offerStockTransfer(
                              item,
                              currentHospitalName,
                            ),
                            onStartIntercityTransfer: () =>
                                _startIntercityTransfer(item),
                            onTriggerRegionalAlert: () =>
                                _triggerRegionalAlert(item),
                            onEscalatePriority: () =>
                                _escalatePriorityToCritical(item),
                          );
                        },
                      ),
                    ),
        ),
      ],
    );
  }
}

class _GroupFilterChip extends StatelessWidget {
  const _GroupFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.sm),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: AppSpacing.minTouchTarget,
        ),
        child: ChoiceChip(
          label: Text(label),
          selected: selected,
          onSelected: (_) => onTap(),
          selectedColor: AppTheme.primaryRed,
          labelStyle: TextStyle(
            color: selected ? Colors.white : AppTheme.darkNavy,
            fontWeight: FontWeight.w700,
          ),
          backgroundColor: AppTheme.surfaceWhite,
          side: BorderSide(
            color: selected ? AppTheme.primaryRed : AppTheme.borderLight,
          ),
        ),
      ),
    );
  }
}

class _BloodRequestCard extends StatelessWidget {
  const _BloodRequestCard({
    required this.item,
    required this.role,
    required this.isOwnHospitalRequest,
    required this.eligibility,
    required this.isFulfilledRequest,
    required this.isTransferOffered,
    required this.isTransferStarted,
    this.transferRouteBadge,
    required this.isRegionalAlertTriggered,
    required this.isEscalatedCritical,
    required this.onBookAppointment,
    required this.onOpenLiveShare,
    required this.onManageRequest,
    required this.onMarkFulfilled,
    required this.onOfferStockTransfer,
    required this.onStartIntercityTransfer,
    required this.onTriggerRegionalAlert,
    required this.onEscalatePriority,
  });

  final BloodRequestItem item;
  final AuthRole role;
  final bool isOwnHospitalRequest;
  final EmergencyDonationEligibility eligibility;
  final bool isFulfilledRequest;
  final bool isTransferOffered;
  final bool isTransferStarted;
  final String? transferRouteBadge;
  final bool isRegionalAlertTriggered;
  final bool isEscalatedCritical;
  final VoidCallback onBookAppointment;
  final VoidCallback onOpenLiveShare;
  final VoidCallback onManageRequest;
  final VoidCallback onMarkFulfilled;
  final VoidCallback onOfferStockTransfer;
  final VoidCallback onStartIntercityTransfer;
  final VoidCallback onTriggerRegionalAlert;
  final VoidCallback onEscalatePriority;

  @override
  Widget build(BuildContext context) {
    final urgencyColor = switch (item.urgency) {
      RequestUrgency.critical => AppTheme.primaryRed,
      RequestUrgency.urgent => AppTheme.warningAmber,
      RequestUrgency.normal => AppTheme.darkNavy,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryRed.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: Text(
                      item.bloodGroup,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.primaryRed,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            key: Key('verified_institutional_badge_${item.id}'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.successGreen.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.verified_rounded,
                                  size: 13,
                                  color: AppTheme.successGreen,
                                ),
                                SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    'Doğrulanmış Kurumsal Talep',
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: AppTheme.successGreen,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: urgencyColor.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              item.urgency.label,
                              style: TextStyle(
                                color: urgencyColor,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (role.isHospital && isOwnHospitalRequest)
                            Container(
                              key: Key('own_hospital_badge_${item.id}'),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.darkNavy.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'Kurumunuzun Talebi',
                                style: TextStyle(
                                  color: AppTheme.darkNavy,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          Text(
                            '${item.unitsNeeded} Ünite',
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs + 2),
                      Text(
                        item.hospitalName,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${item.department} • ${item.approximateArea}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      if (item.protocolNo.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          'Protokol: ${PrivacyMasker.maskProtocolNo(item.protocolNo)}',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            if (!role.isInstitutional &&
                !eligibility.canBook &&
                eligibility.disabledLabel != null) ...[
              const SizedBox(height: AppSpacing.sm + 2),
              Tooltip(
                message: eligibility.tooltipMessage ?? eligibility.disabledLabel!,
                child: Container(
                  key: Key('donate_disabled_reason_${item.id}'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 15,
                        color: Color(0xFFB45309),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 3,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              eligibility.disabledLabel!,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF92400E),
                              ),
                            ),
                            if (eligibility.remainingCooldownDays != null &&
                                eligibility.remainingCooldownDays! > 0)
                              Container(
                                key: Key('cooldown_remaining_days_${item.id}'),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEF3C7),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: const Color(0xFFF59E0B)
                                        .withOpacity(0.5),
                                  ),
                                ),
                                child: Text(
                                  '${eligibility.remainingCooldownDays} gün kaldı',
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
                  ),
                ),
              ),
            ],
            if (role.isHospital && (isFulfilledRequest || isTransferOffered)) ...[
              const SizedBox(height: AppSpacing.sm),
              Container(
                key: Key(
                  isFulfilledRequest
                      ? 'hospital_request_fulfilled_badge_${item.id}'
                      : 'hospital_transfer_offered_badge_${item.id}',
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF3),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFF86EFAC)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.check_circle_outline_rounded,
                      size: 15,
                      color: AppTheme.successGreen,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        isFulfilledRequest
                            ? 'Talep karşılandı olarak işaretlendi'
                            : 'Hastaneler arası stok transfer teklifi iletildi',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.successGreen,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (role.isMinistry &&
                (isTransferStarted ||
                    isRegionalAlertTriggered ||
                    isEscalatedCritical)) ...[
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (isTransferStarted)
                    Chip(
                      key: Key('ministry_transfer_route_badge_${item.id}'),
                      visualDensity: VisualDensity.compact,
                      backgroundColor: const Color(0xFFECFDF3),
                      side: const BorderSide(color: AppTheme.successGreen),
                      avatar: const Icon(
                        Icons.local_shipping_outlined,
                        size: 15,
                        color: AppTheme.successGreen,
                      ),
                      label: Text(
                        transferRouteBadge ?? 'İller Arası Transfer Aktif',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.successGreen,
                        ),
                      ),
                    ),
                  if (isRegionalAlertTriggered)
                    const Chip(
                      visualDensity: VisualDensity.compact,
                      backgroundColor: Color(0xFFFDECEE),
                      side: BorderSide(color: AppTheme.primaryRed),
                      label: Text(
                        'Bölgesel Acil Çağrı İletildi',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primaryRed,
                        ),
                      ),
                    ),
                  if (isEscalatedCritical)
                    const Chip(
                      visualDensity: VisualDensity.compact,
                      backgroundColor: Color(0xFF4A0B16),
                      label: Text(
                        'Ulusal Kırmızı Kod (Kritik)',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.sm + 4),
            if (role.isHospital)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: isOwnHospitalRequest
                    ? [
                        ElevatedButton.icon(
                          key: Key('hospital_manage_request_btn_${item.id}'),
                          onPressed:
                              isFulfilledRequest ? null : onManageRequest,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.darkNavy,
                            foregroundColor: Colors.white,
                            minimumSize:
                                const Size(0, AppSpacing.minTouchTarget),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.tune_rounded, size: 17),
                          label: const Text(
                            'Talebi Yönet',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        ElevatedButton.icon(
                          key: Key('hospital_mark_fulfilled_btn_${item.id}'),
                          onPressed:
                              isFulfilledRequest ? null : onMarkFulfilled,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryRed,
                            foregroundColor: Colors.white,
                            minimumSize:
                                const Size(0, AppSpacing.minTouchTarget),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(
                            Icons.check_circle_outline_rounded,
                            size: 17,
                          ),
                          label: Text(
                            isFulfilledRequest
                                ? 'Karşılandı'
                                : 'Karşılandı İşaretle',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ]
                    : [
                        ElevatedButton.icon(
                          key: Key('hospital_offer_transfer_btn_${item.id}'),
                          onPressed: isTransferOffered
                              ? null
                              : onOfferStockTransfer,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryRed,
                            foregroundColor: Colors.white,
                            minimumSize:
                                const Size(0, AppSpacing.minTouchTarget),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(
                            Icons.local_shipping_outlined,
                            size: 17,
                          ),
                          label: Text(
                            isTransferOffered
                                ? 'Transfer Teklifi İletildi'
                                : 'Stoktan Transfer Teklif Et',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        OutlinedButton.icon(
                          key: Key('hospital_inter_share_btn_${item.id}'),
                          onPressed: onOpenLiveShare,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.primaryRed,
                            side: const BorderSide(color: AppTheme.primaryRed),
                            minimumSize:
                                const Size(0, AppSpacing.minTouchTarget),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.share_outlined, size: 17),
                          label: const Text(
                            'Kurumsal Paylaş',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
              )
            else if (role.isMinistry)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ElevatedButton.icon(
                    key: Key('ministry_start_transfer_btn_${item.id}'),
                    onPressed: onStartIntercityTransfer,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.darkNavy,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, AppSpacing.minTouchTarget),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.local_shipping_outlined, size: 17),
                    label: const Text(
                      'İller Arası Transfer Başlat',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  ElevatedButton.icon(
                    key: Key('ministry_regional_alert_btn_${item.id}'),
                    onPressed: onTriggerRegionalAlert,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryRed,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, AppSpacing.minTouchTarget),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.campaign_outlined, size: 17),
                    label: const Text(
                      'Bölgesel Acil Çağrı Tetikle',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  OutlinedButton.icon(
                    key: Key('ministry_escalate_priority_btn_${item.id}'),
                    onPressed:
                        isEscalatedCritical ? null : onEscalatePriority,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.primaryRedDark,
                      side: const BorderSide(color: AppTheme.primaryRedDark),
                      minimumSize: const Size(0, AppSpacing.minTouchTarget),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.priority_high_rounded, size: 17),
                    label: Text(
                      isEscalatedCritical
                          ? 'Kritik Öncelik Aktif'
                          : 'Öncelik Yükselt (Kritik)',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              )
            else
              LayoutBuilder(
              builder: (context, constraints) {
                final isDemoSim = eligibility.isDemoSimulationAvailable;
                final isActionEnabled = eligibility.isActionEnabled;

                final primaryButton = Tooltip(
                  message: eligibility.tooltipMessage ??
                      'Hastane ve acil talep protokolü otomatik seçili olarak randevu alın',
                  child: ElevatedButton(
                    key: Key('book_donation_btn_${item.id}'),
                    onPressed: isActionEnabled ? onBookAppointment : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDemoSim
                          ? const Color(0xFFB45309)
                          : AppTheme.primaryRed,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: const Color(0xFFE2E8F0),
                      disabledForegroundColor: const Color(0xFF64748B),
                      minimumSize: const Size(0, AppSpacing.minTouchTarget),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: isDemoSim
                            ? const BorderSide(
                                color: Color(0xFFF59E0B),
                                width: 1.4,
                              )
                            : BorderSide.none,
                      ),
                      elevation: isActionEnabled ? 1 : 0,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          isDemoSim
                              ? Icons.science_outlined
                              : Icons.calendar_month_rounded,
                          size: 18,
                        ),
                        const SizedBox(width: 7),
                        Flexible(
                          child: Text(
                            isDemoSim
                                ? 'Bağış İçin Randevu Al (Simüle Et)'
                                : 'Bağış İçin Randevu Al',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (isDemoSim) ...[
                          const SizedBox(width: 6),
                          Container(
                            key: Key('demo_mode_tag_${item.id}'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.22),
                              borderRadius: BorderRadius.circular(5),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.55),
                                width: 0.8,
                              ),
                            ),
                            child: const Text(
                              'DEMO',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.5,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );

                final secondaryButton = OutlinedButton.icon(
                  key: Key('live_share_btn_${item.id}'),
                  onPressed: onOpenLiveShare,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.primaryRed,
                    side: const BorderSide(color: AppTheme.primaryRed),
                    minimumSize: const Size(0, AppSpacing.minTouchTarget),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(
                    Icons.share_rounded,
                    size: 17,
                    color: AppTheme.primaryRed,
                  ),
                  label: const Text(
                    'Canlı Paylaş',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primaryRed,
                    ),
                  ),
                );

                final rowMinWidth = isDemoSim ? 430.0 : 340.0;
                if (constraints.maxWidth >= rowMinWidth) {
                  return Row(
                    children: [
                      Expanded(child: primaryButton),
                      const SizedBox(width: AppSpacing.sm),
                      secondaryButton,
                    ],
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    primaryButton,
                    const SizedBox(height: AppSpacing.sm),
                    secondaryButton,
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
