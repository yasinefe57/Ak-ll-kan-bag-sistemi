import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/widgets/edevlet_login_sheet.dart';
import '../providers/emergency_request_provider.dart';
import '../widgets/step1_blood_urgency.dart';
import '../widgets/step2_location_verify.dart';
import '../widgets/step3_confirm_launch.dart';
import '../widgets/step_progress_header.dart';

/// 3 Adım Kuralına uygun Acil Kan Talebi oluşturma ekranı:
/// Adım 1: Kan grubu ve aciliyet seviyesi
/// Adım 2: Hastane adı, bölüm, protokol/barkod no & konum doğrulama
/// Adım 3: 6 haneli SMS OTP doğrulaması ve Hastane Onayına (Pending) gönderme
class EmergencyRequestPage extends ConsumerWidget {
  const EmergencyRequestPage({
    super.key,
    this.onRequestSubmitted,
  });

  final VoidCallback? onRequestSubmitted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider.select((s) => s.user));
    final currentStep = ref.watch(
      emergencyRequestWizardProvider.select((s) => s.currentStep),
    );
    final isSubmitting = ref.watch(
      emergencyRequestWizardProvider.select((s) => s.isSubmitting),
    );
    final errorMessage = ref.watch(
      emergencyRequestWizardProvider.select((s) => s.errorMessage),
    );
    final notifier = ref.read(emergencyRequestWizardProvider.notifier);

    final isInstitutional = user?.role.isInstitutional ?? false;
    final needsEdevletVerification =
        !isInstitutional && !(user?.isEdevletVerified ?? false);
    final isLastStep = currentStep == EmergencyRequestWizardState.totalSteps - 1;

    return Scaffold(
      appBar: AppBar(
        title: const Text('3 Adımda Acil Kan Talebi'),
      ),
      body: Column(
        children: [
          StepProgressHeader(currentStep: currentStep),
          if (needsEdevletVerification)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                0,
              ),
              child: Material(
                key: const Key('edevlet_required_banner'),
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.sm + 4),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.verified_user_outlined,
                        color: AppTheme.warningAmber,
                        size: 22,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      const Expanded(
                        child: Text(
                          'Sadece e-Devlet / e-Nabız (simülasyon) ile doğrulanmış hesaplar acil kan talebi açabilir.',
                          style: TextStyle(
                            color: AppTheme.darkNavy,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      TextButton(
                        key: const Key('request_verify_edevlet_btn'),
                        onPressed: () => showEdevletLoginSheet(context, ref),
                        child: const Text('Doğrula'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (errorMessage != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                0,
              ),
              child: Material(
                color: const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.sm + 4),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: AppTheme.primaryRedDark,
                        size: 20,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          errorMessage,
                          style: const TextStyle(
                            color: AppTheme.primaryRedDark,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Expanded(
            child: switch (currentStep) {
              0 => const Step1BloodUrgency(),
              1 => const Step2LocationVerify(),
              _ => const Step3ConfirmLaunch(),
            },
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: const BoxDecoration(
                color: AppTheme.surfaceWhite,
                border: Border(
                  top: BorderSide(color: AppTheme.borderLight),
                ),
              ),
              child: Row(
                children: [
                  if (currentStep > 0) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: isSubmitting ? null : notifier.previousStep,
                        child: const Text('Geri'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm + 4),
                  ],
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      key: const Key('emergency_wizard_primary_btn'),
                      onPressed: isSubmitting
                          ? null
                          : () async {
                              if (!isLastStep) {
                                notifier.nextStep();
                                return;
                              }
                              final created =
                                  await notifier.submitEmergencyRequest();
                              if (created != null && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    backgroundColor: created.isPendingApproval
                                        ? AppTheme.warningAmber
                                        : AppTheme.successGreen,
                                    content: Text(
                                      created.isPendingApproval
                                          ? 'Talebiniz alındı ve "Hastane Onayı Bekliyor (Pending)" kuyruğuna iletildi. Hastane onayı sonrası yayına alınacaktır.'
                                          : 'Doğrulanmış Kurumsal ${created.bloodGroup} kan çağrısı başlatıldı!',
                                    ),
                                  ),
                                );
                                notifier.reset();
                                if (onRequestSubmitted != null) {
                                  onRequestSubmitted!();
                                } else if (Navigator.of(context).canPop()) {
                                  Navigator.of(context).pop(true);
                                }
                              }
                            },
                      icon: isSubmitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Icon(
                              isLastStep
                                  ? Icons.verified_outlined
                                  : Icons.arrow_forward,
                            ),
                      label: Text(
                        isSubmitting
                            ? 'Gönderiliyor...'
                            : isLastStep
                                ? (isInstitutional
                                    ? 'Kurumsal Çağrıyı Yayınla'
                                    : 'Hastane Onayına Gönder')
                                : 'Devam Et (${currentStep + 1}/3)',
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
}
