import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/privacy_masker.dart';
import '../../../core/theme/app_theme.dart';
import '../providers/emergency_request_provider.dart';
import 'smart_matching_preview_card.dart';

/// Adım 3: Özet onay, 6 haneli SMS OTP (simülasyon) doğrulaması ve
/// talebi Hastane Onayına (Pending) gönderme adımı.
class Step3ConfirmLaunch extends ConsumerStatefulWidget {
  const Step3ConfirmLaunch({super.key});

  @override
  ConsumerState<Step3ConfirmLaunch> createState() => _Step3ConfirmLaunchState();
}

class _Step3ConfirmLaunchState extends ConsumerState<Step3ConfirmLaunch> {
  late final TextEditingController _notesController;
  late final TextEditingController _otpController;

  @override
  void initState() {
    super.initState();
    final initial = ref.read(emergencyRequestWizardProvider);
    _notesController = TextEditingController(text: initial.notes);
    _otpController = TextEditingController(text: initial.enteredSmsOtp);
  }

  @override
  void dispose() {
    _notesController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bloodGroup = ref.watch(
      emergencyRequestWizardProvider.select((s) => s.bloodGroup),
    );
    final urgency = ref.watch(
      emergencyRequestWizardProvider.select((s) => s.urgency),
    );
    final unitsNeeded = ref.watch(
      emergencyRequestWizardProvider.select((s) => s.unitsNeeded),
    );
    final hospitalName = ref.watch(
      emergencyRequestWizardProvider.select((s) => s.hospitalName),
    );
    final department = ref.watch(
      emergencyRequestWizardProvider.select((s) => s.department),
    );
    final protocolNo = ref.watch(
      emergencyRequestWizardProvider.select((s) => s.protocolNo),
    );
    final approximateArea = ref.watch(
      emergencyRequestWizardProvider.select((s) => s.approximateArea),
    );
    final generatedOtp = ref.watch(
      emergencyRequestWizardProvider.select((s) => s.generatedSmsOtp),
    );
    final isOtpVerified = ref.watch(
      emergencyRequestWizardProvider.select((s) => s.isSmsOtpVerified),
    );
    final notifier = ref.read(emergencyRequestWizardProvider.notifier);

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Text(
          'SMS OTP Doğrulama ve Onay',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Bilgileri kontrol edin ve 6 haneli SMS OTP (simülasyon) kodunu onaylayın. Vatandaş talepleri önce Hastane Onayı Bekliyor (Pending) kuyruğuna iletilir.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.md),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              children: [
                _SummaryRow(
                  icon: Icons.bloodtype,
                  label: 'Aranan Kan Grubu',
                  value: '$bloodGroup ($unitsNeeded Ünite)',
                  highlight: true,
                ),
                const Divider(height: AppSpacing.lg),
                _SummaryRow(
                  icon: Icons.priority_high_rounded,
                  label: 'Aciliyet Seviyesi',
                  value: urgency.label,
                ),
                const Divider(height: AppSpacing.lg),
                _SummaryRow(
                  icon: Icons.local_hospital_outlined,
                  label: 'Hastane / Bölüm',
                  value: '$hospitalName • $department',
                ),
                const Divider(height: AppSpacing.lg),
                _SummaryRow(
                  icon: Icons.qr_code_2_outlined,
                  label: 'Hasta Protokol / Barkod No',
                  value: protocolNo.trim().isEmpty
                      ? 'Girilmedi'
                      : PrivacyMasker.maskProtocolNo(protocolNo),
                ),
                const Divider(height: AppSpacing.lg),
                _SummaryRow(
                  icon: Icons.location_on_outlined,
                  label: 'Yaklaşık Bölge',
                  value: approximateArea,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        // 6 Haneli SMS OTP Doğrulama Kartı (Simülasyon)
        Card(
          key: const Key('request_sms_otp_card'),
          color: isOtpVerified ? const Color(0xFFECFDF3) : null,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      isOtpVerified
                          ? Icons.verified_user_rounded
                          : Icons.sms_outlined,
                      color: isOtpVerified
                          ? AppTheme.successGreen
                          : AppTheme.primaryRed,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        isOtpVerified
                            ? '6 Haneli SMS OTP Doğrulandı (Simülasyon)'
                            : '6 Haneli SMS OTP Doğrulaması (Zorunlu)',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: isOtpVerified
                              ? AppTheme.successGreen
                              : AppTheme.darkNavy,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                if (generatedOtp == null)
                  OutlinedButton.icon(
                    key: const Key('request_send_otp_btn'),
                    onPressed: () {
                      notifier.sendSmsOtpSimulation();
                    },
                    icon: const Icon(Icons.send_to_mobile_outlined),
                    label: const Text('6 Haneli SMS OTP Kodu Gönder (Simülasyon)'),
                  )
                else ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.darkNavy.withOpacity(0.06),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Simülasyon SMS Kodu: $generatedOtp',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        TextButton(
                          key: const Key('request_autofill_otp_btn'),
                          onPressed: () {
                            _otpController.text = generatedOtp;
                            notifier.setEnteredSmsOtp(generatedOtp);
                            notifier.verifySmsOtpSimulation(generatedOtp);
                          },
                          child: const Text('Otomatik Doldur'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          key: const Key('request_otp_field'),
                          controller: _otpController,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          onChanged: notifier.setEnteredSmsOtp,
                          decoration: const InputDecoration(
                            labelText: '6 Haneli SMS Kodu',
                            hintText: '482916',
                            counterText: '',
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      ElevatedButton(
                        key: const Key('request_verify_otp_btn'),
                        onPressed: () => notifier
                            .verifySmsOtpSimulation(_otpController.text),
                        child: const Text('Doğrula'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SmartMatchingPreviewCard(
          bloodGroup: bloodGroup,
          urgency: urgency,
          unitsNeeded: unitsNeeded,
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          controller: _notesController,
          maxLines: 3,
          onChanged: (value) =>
              ref.read(emergencyRequestWizardProvider.notifier).setNotes(value),
          decoration: const InputDecoration(
            labelText: 'Ek Not (İsteğe Bağlı)',
            hintText: 'Örn. Acil servis girişindeki kan bankasına başvurulabilir.',
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppTheme.darkNavy.withOpacity(0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.borderLight),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.shield_outlined, color: AppTheme.darkNavy, size: 20),
              SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'İki Aşamalı Onay & Anti-Spam Güvencesi: Vatandaş talepleri doğrudan yayına girmez; ilgili hastane protokol doğrulaması yaptıktan sonra "Doğrulanmış Kurumsal Talep" rozetiyle yayınlanır. Kullanıcı başına en fazla 1 aktif talep ve 24 saat bekleme süresi (cooldown) uygulanır.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppTheme.darkNavy,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.icon,
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          color: highlight ? AppTheme.primaryRed : AppTheme.darkNavy,
          size: 22,
        ),
        const SizedBox(width: AppSpacing.sm + 4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: highlight ? AppTheme.primaryRed : AppTheme.darkNavy,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
