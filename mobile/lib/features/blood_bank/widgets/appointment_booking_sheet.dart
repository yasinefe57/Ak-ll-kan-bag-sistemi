import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/app_security_config.dart';
import '../../../core/security/privacy_masker.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../../eligibility/models/donation_types.dart';
import '../../eligibility/widgets/pre_donation_screening_sheet.dart';
import '../../hospital/services/lookback_recall_service.dart';
import '../../hospital/services/surgery_exchange_service.dart';
import '../../map/providers/map_provider.dart';
import '../models/blood_bank_models.dart';
import '../providers/blood_bank_provider.dart';
import 'sms_otp_verification_dialog.dart';

const _timeSlots = BloodBankNotifier.standardTimeSlots;

/// Online Kan Bağışı Randevusu akışı (5 Katmanlı Güvenlik & Doğrulama):
/// 1) 15 günlük no-show kısıtlaması veya tekil aktif randevu kontrolü yapılır.
/// 2) Zorunlu Tıbbi Uygunluk ve Kronik Hastalık Taraması yapılır.
/// 3) Tarih/saat (dinamik kontenjan + yedek liste) ve mesafe/zaman tutarlılığı kontrol edilir.
/// 4) 6 haneli SMS OTP doğrulaması tamamlanmadan randevu kesinleşmez.
Future<DonationAppointment?> startDonationAppointmentFlow(
  BuildContext context,
  WidgetRef ref, {
  required String centerName,
  required String approximateArea,
  double? distanceKm,
  double? centerLatitude,
  double? centerLongitude,
  String? emergencyProtocolNo,
  String? requestedBloodGroup,
  VoidCallback? onNavigateToActiveAppointment,
  bool skipMedicalScreening = false,
  bool isDemoSimulation = false,
  int? demoCooldownRemainingDays,
}) async {
  // Katman 0: Lookback / Hemovijilans Donör Karantinası & Bağış Engeli Kilidi
  final activeDeferral = ref.read(activeDonorDeferralProvider);
  if (activeDeferral != null) {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        key: const Key('appointment_donor_deferral_lock_dialog'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.block_rounded, color: AppTheme.primaryRedDark),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Karantinalı / Bağış Engelli',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        content: Text(
          activeDeferral.donorPortalWarningMessage,
          style: const TextStyle(fontSize: 13, height: 1.4),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Anladım'),
          ),
        ],
      ),
    );
    return null;
  }

  if (isDemoSimulation) {
    return showModalBottomSheet<DonationAppointment>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AppointmentSlotSheet(
        centerName: centerName,
        approximateArea: approximateArea,
        distanceKm: distanceKm,
        centerLatitude: centerLatitude,
        centerLongitude: centerLongitude,
        emergencyProtocolNo: emergencyProtocolNo,
        requestedBloodGroup: requestedBloodGroup,
        isDemoSimulation: true,
        demoCooldownRemainingDays: demoCooldownRemainingDays,
      ),
    );
  }

  final bankState = ref.read(bloodBankProvider);

  // Katman 4: 15 günlük online randevu kısıtlaması varsa doğrudan kilitli modalı aç.
  if (bankState.trustProfile.isRestricted()) {
    return showModalBottomSheet<DonationAppointment>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AppointmentSlotSheet(
        centerName: centerName,
        approximateArea: approximateArea,
        distanceKm: distanceKm,
        centerLatitude: centerLatitude,
        centerLongitude: centerLongitude,
        emergencyProtocolNo: emergencyProtocolNo,
        requestedBloodGroup: requestedBloodGroup,
      ),
    );
  }

  // Katman 1: Tekil Aktif Randevu Limiti
  final existingActive = bankState.primaryActiveAppointment;
  if (existingActive != null) {
    await _showActiveAppointmentGuardDialog(
      context,
      appointment: existingActive,
      onNavigateToActiveAppointment: onNavigateToActiveAppointment,
    );
    return null;
  }

  // Tıbbi uygunluk kontrolü
  if (!skipMedicalScreening) {
    final eligible = await showPreDonationScreeningSheet(
      context,
      ref,
      actionTitle: 'Randevu Öncesi Tıbbi Uygunluk',
      confirmLabel: 'Tıbbi Uygunluğu Onayla ve Tarih Seç',
    );
    if (!eligible || !context.mounted) return null;
  }

  // Tarih, saat, kontenjan, mesafe ve SMS OTP akışı
  return showModalBottomSheet<DonationAppointment>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => AppointmentSlotSheet(
      centerName: centerName,
      approximateArea: approximateArea,
      distanceKm: distanceKm,
      centerLatitude: centerLatitude,
      centerLongitude: centerLongitude,
      emergencyProtocolNo: emergencyProtocolNo,
      requestedBloodGroup: requestedBloodGroup,
    ),
  );
}

Future<void> _showActiveAppointmentGuardDialog(
  BuildContext context, {
  required DonationAppointment appointment,
  VoidCallback? onNavigateToActiveAppointment,
}) {
  final dateStr =
      '${appointment.date.day.toString().padLeft(2, '0')}.${appointment.date.month.toString().padLeft(2, '0')}.${appointment.date.year}';
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      key: const Key('single_active_appointment_dialog'),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Row(
        children: [
          Icon(Icons.event_busy_rounded, color: AppTheme.primaryRed),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Aktif Randevunuz Bulunuyor',
              style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Mevcut aktif randevunuzu iptal etmeden yeni randevu alamazsınız.',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppTheme.darkNavy,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  appointment.centerName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$dateStr • ${appointment.timeSlot} • Kod: ${appointment.code}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.slateMuted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Durum: ${appointment.status.label}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primaryRed,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Kapat'),
        ),
        ElevatedButton.icon(
          key: const Key('go_to_active_appointment_btn'),
          onPressed: () {
            Navigator.of(ctx).pop();
            onNavigateToActiveAppointment?.call();
          },
          icon: const Icon(Icons.arrow_forward_rounded, size: 18),
          label: const Text('Mevcut Randevuma Git'),
        ),
      ],
    ),
  );
}

/// Kan Merkezi Randevu Modalı (testler ve doğrudan açılışlar için public).
class AppointmentSlotSheet extends ConsumerStatefulWidget {
  const AppointmentSlotSheet({
    super.key,
    required this.centerName,
    required this.approximateArea,
    this.distanceKm,
    this.centerLatitude,
    this.centerLongitude,
    this.emergencyProtocolNo,
    this.requestedBloodGroup,
    this.fixedTestOtpCode,
    this.isDemoSimulation = false,
    this.demoCooldownRemainingDays,
  });

  final String centerName;
  final String approximateArea;
  final double? distanceKm;
  final double? centerLatitude;
  final double? centerLongitude;
  final String? emergencyProtocolNo;
  final String? requestedBloodGroup;
  final String? fixedTestOtpCode;
  final bool isDemoSimulation;
  final int? demoCooldownRemainingDays;

  @override
  ConsumerState<AppointmentSlotSheet> createState() =>
      _AppointmentSlotSheetState();
}

class _AppointmentSlotSheetState extends ConsumerState<AppointmentSlotSheet> {
  final _exchangeCodeCtrl = TextEditingController();
  int _selectedDayOffset = 0;
  String? _selectedSlot;
  String? _inspectedFullSlot;
  DonationType _selectedType = DonationType.wholeBlood;
  bool _syncWithMhrs = true;
  bool _confirmedFarDistance = false;
  bool _simulateFarDistance = false;

  @override
  void initState() {
    super.initState();
    _pickFirstAvailableSlot(0);
  }

  @override
  void dispose() {
    _exchangeCodeCtrl.dispose();
    super.dispose();
  }

  DateTime _selectedDate([int? offset]) =>
      DateTime.now().add(Duration(days: offset ?? _selectedDayOffset));

  void _pickFirstAvailableSlot(int dayOffset) {
    final bankState = ref.read(bloodBankProvider);
    final date = _selectedDate(dayOffset);
    String? firstOpen;
    for (final slot in _timeSlots) {
      final cap = bankState.getSlotCapacity(
        centerName: widget.centerName,
        date: date,
        timeSlot: slot,
      );
      if (!cap.isFull) {
        firstOpen = slot;
        break;
      }
    }
    _selectedSlot = firstOpen;
    _inspectedFullSlot = null;
    _confirmedFarDistance = false;
  }

  double? _resolveEffectiveDistanceKm() {
    if (_simulateFarDistance) return 145.0;
    if (widget.distanceKm != null) return widget.distanceKm;
    if (widget.centerLatitude != null && widget.centerLongitude != null) {
      final mapState = ref.read(liveMapProvider);
      final origin = mapState.userLocation ?? mapState.center;
      return AppointmentDistanceGuard.haversineKm(
        lat1: origin.latitude,
        lon1: origin.longitude,
        lat2: widget.centerLatitude!,
        lon2: widget.centerLongitude!,
      );
    }
    return null;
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

  Future<void> _confirm() async {
    final currentTrust = ref.read(bloodBankProvider).trustProfile;
    final isRestricted = !widget.isDemoSimulation &&
        (currentTrust.noShowCount >= 2 || currentTrust.isRestricted());
    if (isRestricted) return;

    final slot = _selectedSlot;
    if (slot == null) return;

    final user = ref.read(authProvider).user;
    final code = _exchangeCodeCtrl.text.trim();
    if (!widget.isDemoSimulation && code.isNotEmpty) {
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

    // Katman 1: 6 haneli SMS OTP doğrulaması tamamlanmadan randevu kesinleşmez
    final otpVerified = await showSmsOtpVerificationDialog(
      context,
      centerName: widget.centerName,
      timeSlot: slot,
      fixedTestCode: widget.fixedTestOtpCode,
    );
    if (!otpVerified || !mounted) return;

    // OTP sonrası tekrar kısıtlama kontrolü (erken dönüş)
    final postOtpTrust = ref.read(bloodBankProvider).trustProfile;
    if (!widget.isDemoSimulation &&
        (postOtpTrust.noShowCount >= 2 || postOtpTrust.isRestricted())) {
      return;
    }

    try {
      final date = _selectedDate();
      final effectiveDistance = _resolveEffectiveDistanceKm();
      final appointment = ref.read(bloodBankProvider.notifier).bookAppointment(
            centerName: widget.centerName,
            approximateArea: widget.approximateArea,
            date: date,
            timeSlot: slot,
            bloodGroup: user?.bloodGroup ?? '0-',
            donationTypeLabel: _selectedType.label,
            syncWithMhrs: _syncWithMhrs,
            isOtpVerified: true,
            distanceKm: effectiveDistance,
            emergencyProtocolNo: widget.emergencyProtocolNo,
            enforceGuards: !widget.isDemoSimulation,
            isDemoSimulation: widget.isDemoSimulation,
          );
      if (!mounted) return;
      Navigator.of(context).pop(appointment);
    } on AppointmentGuardException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.primaryRedDark,
          content: Text(e.message),
        ),
      );
    }
  }

  void _joinWaitlist(String slot) {
    final date = _selectedDate();
    ref.read(bloodBankProvider.notifier).joinWaitlist(
          centerName: widget.centerName,
          approximateArea: widget.approximateArea,
          date: date,
          timeSlot: slot,
        );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.darkNavy,
        content: Text(
          '$slot saati için yedek sıraya alındınız. Slot açıldığında Bildirimler üzerinden haber verilecektir.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final selectedDate = _selectedDate();
    final bankState = ref.watch(bloodBankProvider);
    final trust = bankState.trustProfile;
    final isRestricted = !widget.isDemoSimulation &&
        (trust.noShowCount >= 2 || trust.isRestricted());
    final effectiveDistanceKm = _resolveEffectiveDistanceKm();

    final needsDistanceConfirm = !isRestricted &&
        _selectedSlot != null &&
        AppointmentDistanceGuard.requiresConfirmation(
          distanceKm: effectiveDistanceKm,
          dayOffset: _selectedDayOffset,
        );

    final canSubmit = !isRestricted &&
        _selectedSlot != null &&
        (!needsDistanceConfirm || _confirmedFarDistance);

    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 12, 20, 24 + bottomInset),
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
              if (widget.isDemoSimulation) ...[
                Container(
                  key: const Key('demo_simulation_info_banner'),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: const Color(0xFFF59E0B),
                      width: 1.4,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.science_outlined,
                        color: Color(0xFFB45309),
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFB45309),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Text(
                                    'DEMO SİMÜLASYONU',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                ),
                                if (widget.demoCooldownRemainingDays != null &&
                                    widget.demoCooldownRemainingDays! > 0)
                                  Text(
                                    'Bekleme: ${widget.demoCooldownRemainingDays} gün kaldı',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFFB45309),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Demo Simülasyonu: Bekleme süreniz dolmadığı için bu işlem canlı sistemde engellenir. Şu an yalnızca randevu akışını test ediyorsunuz.',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF78350F),
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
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
                          effectiveDistanceKm != null
                              ? '${widget.approximateArea} • ~${effectiveDistanceKm.toStringAsFixed(1)} km'
                              : widget.approximateArea,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppTheme.slateMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: trust.trustScore >= 80
                          ? const Color(0xFFECFDF3)
                          : const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(
                        color: trust.trustScore >= 80
                            ? const Color(0xFFBBF7D0)
                            : const Color(0xFFFDE68A),
                      ),
                    ),
                    child: Text(
                      'Güven: ${trust.trustScore}',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: trust.trustScore >= 80
                            ? AppTheme.successGreen
                            : const Color(0xFFB45309),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              if (widget.emergencyProtocolNo != null &&
                  widget.emergencyProtocolNo!.trim().isNotEmpty) ...[
                Container(
                  key: const Key('appointment_emergency_protocol_badge'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFECACA)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.emergency_rounded,
                        color: AppTheme.primaryRed,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          widget.requestedBloodGroup != null &&
                                  widget.requestedBloodGroup!.isNotEmpty
                              ? 'Acil Talep Protokolü: ${PrivacyMasker.maskProtocolNo(widget.emergencyProtocolNo!)} • ${widget.requestedBloodGroup}'
                              : 'Acil Talep Protokolü: ${PrivacyMasker.maskProtocolNo(widget.emergencyProtocolNo!)}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primaryRedDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // Katman 4: 15 Günlük Online Randevu Kısıtlaması Uyarısı
              if (isRestricted) ...[
                Container(
                  key: const Key('noshow_restriction_banner'),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppTheme.primaryRed,
                      width: 1.4,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.lock_clock_rounded,
                        color: AppTheme.primaryRed,
                        size: 22,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Üst üste randevuya gelmediğiniz için '
                          '${trust.formattedRestrictedUntil}\'e kadar online randevu alamazsınız. '
                          'Bağış için merkeze randevusuz başvurabilirsiniz.',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primaryRedDark,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ] else if (trust.noShowCount == 1) ...[
                Container(
                  key: const Key('noshow_first_warning_banner'),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFF59E0B)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: Color(0xFFD97706),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Daha önce 1 randevuya gelmediğiniz için güven puanınız ${trust.trustScore}. '
                          'Bir kez daha iptal etmeden gelmezseniz 15 gün online kısıtlama uygulanır.',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF92400E),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ] else if (!widget.isDemoSimulation) ...[
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF3),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFBBF7D0)),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.verified,
                        color: AppTheme.successGreen,
                        size: 18,
                      ),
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
              ],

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
                      onSelected: isRestricted
                          ? null
                          : (_) => setState(() => _selectedType = type),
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
                          key: Key('appointment_day_$i'),
                          label: Text(
                            i == 0
                                ? 'Bugün (${_formatDay(today)})'
                                : _formatDay(today.add(Duration(days: i))),
                          ),
                          selected: _selectedDayOffset == i,
                          selectedColor: AppTheme.primaryRed,
                          labelStyle: TextStyle(
                            color: _selectedDayOffset == i
                                ? Colors.white
                                : AppTheme.darkNavy,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: isRestricted
                              ? null
                              : (_) {
                                  setState(() {
                                    _selectedDayOffset = i;
                                    _pickFirstAvailableSlot(i);
                                  });
                                },
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Saat Aralığı ve Kontenjan',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  if (AppSecurityConfig.isDemoModeEnabled &&
                      (widget.distanceKm == null || widget.distanceKm! <= 100))
                    FilterChip(
                      key: const Key('demo_far_distance_toggle'),
                      label: const Text(
                        '145 km Testi',
                        style: TextStyle(fontSize: 11.5),
                      ),
                      selected: _simulateFarDistance,
                      selectedColor: const Color(0xFFFFFBEB),
                      checkmarkColor: const Color(0xFFD97706),
                      onSelected: isRestricted
                          ? null
                          : (v) => setState(() {
                                _simulateFarDistance = v;
                                _confirmedFarDistance = false;
                              }),
                    ),
                ],
              ),
              const SizedBox(height: 8),

              // Katman 5: Dinamik Kontenjanlı Saat Butonları
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final slot in _timeSlots)
                    Builder(
                      builder: (context) {
                        final cap = bankState.getSlotCapacity(
                          centerName: widget.centerName,
                          date: selectedDate,
                          timeSlot: slot,
                        );
                        final isSelected = !cap.isFull && _selectedSlot == slot;
                        final isInspectedFull =
                            cap.isFull && _inspectedFullSlot == slot;
                        final onWaitlist = bankState.isOnWaitlist(
                          centerName: widget.centerName,
                          date: selectedDate,
                          timeSlot: slot,
                        );

                        return ChoiceChip(
                          key: Key('slot_chip_$slot'),
                          avatar: cap.isFull
                              ? Icon(
                                  onWaitlist
                                      ? Icons.notifications_active
                                      : Icons.block,
                                  size: 16,
                                  color: onWaitlist
                                      ? const Color(0xFFD97706)
                                      : AppTheme.primaryRed,
                                )
                              : null,
                          label: Text(
                            cap.isFull
                                ? '$slot • ${onWaitlist ? "Yedekte" : "Dolu"}'
                                : '$slot (${cap.remaining}/${cap.capacity})',
                          ),
                          selected: isSelected || isInspectedFull,
                          selectedColor: cap.isFull
                              ? const Color(0xFFFEF2F2)
                              : AppTheme.primaryRed,
                          backgroundColor: cap.isFull
                              ? const Color(0xFFF8F4F5)
                              : Colors.white,
                          side: BorderSide(
                            color: cap.isFull
                                ? (isInspectedFull
                                    ? AppTheme.primaryRed
                                    : const Color(0xFFE5C8CE))
                                : (isSelected
                                    ? AppTheme.primaryRed
                                    : AppTheme.borderLight),
                          ),
                          labelStyle: TextStyle(
                            color: cap.isFull
                                ? AppTheme.primaryRedDark
                                : (isSelected
                                    ? Colors.white
                                    : AppTheme.darkNavy),
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                          onSelected: isRestricted
                              ? null
                              : (_) {
                                  setState(() {
                                    if (cap.isFull) {
                                      _inspectedFullSlot = slot;
                                    } else {
                                      _selectedSlot = slot;
                                      _inspectedFullSlot = null;
                                      _confirmedFarDistance = false;
                                    }
                                  });
                                },
                        );
                      },
                    ),
                ],
              ),

              // Katman 5: Dolu Saat -> Yedek Liste (Waitlist) Kartı
              if (_inspectedFullSlot != null) ...[
                const SizedBox(height: 12),
                Builder(
                  builder: (context) {
                    final fullSlot = _inspectedFullSlot!;
                    final wlEntry = bankState.findWaitlistEntry(
                      centerName: widget.centerName,
                      date: selectedDate,
                      timeSlot: fullSlot,
                    );
                    return Container(
                      key: Key('waitlist_card_$fullSlot'),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFFECACA)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.hourglass_top_rounded,
                                color: AppTheme.primaryRed,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  wlEntry != null
                                      ? '$fullSlot saati için yedek sıradasınız. Slot açılırsa anlık bildirim alacaksınız.'
                                      : 'Bu saat ($fullSlot) dolu. Yedek Sıraya Gir (Slot açılırsa bildirim al)',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.darkNavy,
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
                              if (wlEntry == null)
                                ElevatedButton.icon(
                                  key: Key('join_waitlist_btn_$fullSlot'),
                                  onPressed: isRestricted
                                      ? null
                                      : () => _joinWaitlist(fullSlot),
                                  icon: const Icon(
                                    Icons.notifications_active_outlined,
                                    size: 18,
                                  ),
                                  label: const Text('Yedek Sıraya Gir'),
                                )
                              else ...[
                                const Chip(
                                  avatar: Icon(
                                    Icons.check_circle,
                                    color: AppTheme.successGreen,
                                    size: 16,
                                  ),
                                  label: Text('Yedek Listede Aktif'),
                                ),
                                OutlinedButton.icon(
                                  key: Key(
                                      'simulate_waitlist_open_btn_$fullSlot'),
                                  onPressed: () {
                                    ref
                                        .read(bloodBankProvider.notifier)
                                        .simulateWaitlistSlotOpening(
                                            wlEntry.id);
                                    setState(() {
                                      _selectedSlot = fullSlot;
                                      _inspectedFullSlot = null;
                                    });
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        backgroundColor: AppTheme.successGreen,
                                        content: Text(
                                          'Boşluk Açıldı! $fullSlot saati boşa düştü ve Bildirimler ekranına bildirim gönderildi.',
                                        ),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.bolt, size: 16),
                                  label: const Text(
                                      'Slot Açılmasını Simüle Et'),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],

              // Katman 2: Mesafe (>100 km) ve Zaman Tutarlılığı Uyarısı + Zorunlu Checkbox
              if (needsDistanceConfirm && effectiveDistanceKm != null) ...[
                const SizedBox(height: 14),
                Container(
                  key: const Key('distance_consistency_warning_box'),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: const Color(0xFFF59E0B),
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.warning_amber_rounded,
                            color: Color(0xFFD97706),
                            size: 22,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Seçtiğiniz merkez ${effectiveDistanceKm.round()} km uzaklıkta. '
                              'Bugün $_selectedSlot randevusuna yetişebileceğinizden emin misiniz?',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF92400E),
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Material(
                        type: MaterialType.transparency,
                        child: CheckboxListTile(
                          key: const Key('distance_confirm_checkbox'),
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          controlAffinity: ListTileControlAffinity.leading,
                          activeColor: const Color(0xFFD97706),
                          value: _confirmedFarDistance,
                          title: const Text(
                            'Evet, o saatte merkezde olacağım',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.darkNavy,
                            ),
                          ),
                          onChanged: (v) => setState(
                            () => _confirmedFarDistance = v == true,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 14),
              Material(
                color: const Color(0xFFF8F5F7),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: Color(0xFFE7DCE0)),
                ),
                child: SwitchListTile(
                  key: const Key('appointment_mhrs_switch'),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  title: const Text(
                    'MHRS ile Senkronize Et (Simülasyon)',
                    style:
                        TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text(
                    'Merkezi Hekim Randevu Sistemi kodu üretir',
                    style: TextStyle(fontSize: 11.5, color: AppTheme.slateMuted),
                  ),
                  value: _syncWithMhrs,
                  activeColor: AppTheme.primaryRed,
                  onChanged: isRestricted
                      ? null
                      : (v) => setState(() => _syncWithMhrs = v),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('appointment_exchange_code_field'),
                controller: _exchangeCodeCtrl,
                enabled: !isRestricted,
                decoration: const InputDecoration(
                  labelText: 'Ameliyat Takas Kodu (Varsa - Şehirler Arası)',
                  hintText: 'Örn. TKS-ANK-2026-4812',
                  prefixIcon: Icon(Icons.swap_horiz_rounded),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                key: const Key('appointment_confirm_btn'),
                onPressed: canSubmit ? _confirm : null,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 52),
                  backgroundColor: widget.isDemoSimulation
                      ? const Color(0xFFB45309)
                      : null,
                  foregroundColor:
                      widget.isDemoSimulation ? Colors.white : null,
                ),
                icon: Icon(
                  isRestricted
                      ? Icons.lock_outline
                      : (widget.isDemoSimulation
                          ? Icons.science_outlined
                          : Icons.check_circle_outline),
                ),
                label: Text(
                  isRestricted
                      ? 'Online Randevu Kısıtlı'
                      : (widget.isDemoSimulation
                          ? 'Demo Randevuyu Simüle Et'
                          : 'Randevuyu Onayla ve Kod Oluştur'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
