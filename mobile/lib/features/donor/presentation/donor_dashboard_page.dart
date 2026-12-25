import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/empty_state_card.dart';
import '../../../core/widgets/skeleton_widgets.dart';
import '../../blood_bank/providers/blood_bank_provider.dart';
import '../../blood_bank/widgets/appointment_prep_card.dart';
import '../../eligibility/providers/eligibility_provider.dart';
import '../../eligibility/widgets/eligibility_assistant_sheet.dart';
import '../../eligibility/widgets/pre_donation_screening_sheet.dart';
import '../../hemovigilance/presentation/blood_journey_sheet.dart';
import '../../hemovigilance/widgets/post_donation_safety_card.dart';
import '../providers/donor_provider.dart';
import '../widgets/badge_showcase_grid.dart';
import '../widgets/cooldown_countdown_card.dart';
import '../widgets/digital_donor_form_sheet.dart';
import '../widgets/donation_history_list.dart';
import '../widgets/donor_autologous_card.dart';
import '../widgets/donor_vital_trend_card.dart';
import '../widgets/exchange_code_redeem_sheet.dart';
import '../widgets/loyalty_rewards_panel.dart';
import '../widgets/official_medal_progress_card.dart';
import '../widgets/platelet_vigil_calendar_panel.dart';
import '../widgets/recovery_coach_card.dart';

/// Bağışçı Paneli: 90/120 gün geri sayım, rozet sistemi ve bağış geçmişi.
/// Riverpod `select` ile yalnızca değişen bölümler yeniden render edilir.
class DonorDashboardPage extends ConsumerStatefulWidget {
  const DonorDashboardPage({
    super.key,
    this.onExploreMap,
  });

  final VoidCallback? onExploreMap;

  @override
  ConsumerState<DonorDashboardPage> createState() => _DonorDashboardPageState();
}

class _DonorDashboardPageState extends ConsumerState<DonorDashboardPage> {
  bool _showLoyaltyTab = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(donorDashboardProvider.notifier).loadDashboard();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(
      donorDashboardProvider.select((s) => s.isLoading),
    );
    final profile = ref.watch(
      donorDashboardProvider.select((s) => s.profile),
    );
    final badges = ref.watch(
      donorDashboardProvider.select((s) => s.badges),
    );
    final history = ref.watch(
      donorDashboardProvider.select((s) => s.history),
    );
    final errorMessage = ref.watch(
      donorDashboardProvider.select((s) => s.errorMessage),
    );
    final screening = ref.watch(medicalEligibilityProvider);
    final eligibility = screening.evaluate();
    final donationTypeStatuses = screening.evaluateDonationTypes(
      fallbackWholeBloodDate: profile?.lastDonationDate,
    );
    final activeAppointments = ref.watch(
      bloodBankProvider.select((s) => s.activeAppointments),
    );

    if (isLoading && profile == null) {
      return const RequestListSkeleton(itemCount: 4);
    }

    if (profile == null) {
      return EmptyStateCard(
        icon: Icons.person_outline,
        title: 'Bağışçı Profili Yüklenemedi',
        description: errorMessage ??
            'Bağışçı bilgilerinize şu an ulaşılamıyor. Lütfen tekrar deneyin.',
        actionLabel: 'Yeniden Dene',
        onAction: () => ref
            .read(donorDashboardProvider.notifier)
            .loadDashboard(forceRefresh: true),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref
          .read(donorDashboardProvider.notifier)
          .loadDashboard(forceRefresh: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          96,
        ),
        children: [
          // Faz V2-16: Bağışçı Özeti / Teşvik Puanı & Avantajlar (Lazy-Loaded)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                key: const Key('donor_tab_overview'),
                label: const Text('Bağışçı Özeti'),
                selected: !_showLoyaltyTab,
                selectedColor: AppTheme.primaryRed,
                labelStyle: TextStyle(
                  color: !_showLoyaltyTab ? Colors.white : AppTheme.darkNavy,
                  fontWeight: FontWeight.w800,
                ),
                onSelected: (_) => setState(() => _showLoyaltyTab = false),
              ),
              ChoiceChip(
                key: const Key('donor_tab_loyalty'),
                label: const Text('Teşvik Puanı & Avantajlar'),
                selected: _showLoyaltyTab,
                selectedColor: AppTheme.primaryRed,
                labelStyle: TextStyle(
                  color: _showLoyaltyTab ? Colors.white : AppTheme.darkNavy,
                  fontWeight: FontWeight.w800,
                ),
                onSelected: (_) => setState(() => _showLoyaltyTab = true),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (_showLoyaltyTab)
            LoyaltyRewardsPanel(
              actorRole: 'donor',
              donorName: profile.donorName,
            )
          else ...[
          // Dijital Bağışçı & Tıbbi Uygunluk Kartı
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
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: Colors.white,
                      child: Text(
                        profile.bloodGroup,
                        style: const TextStyle(
                          color: AppTheme.primaryRed,
                          fontWeight: FontWeight.w900,
                          fontSize: 18,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile.donorName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            screening.isScreened
                                ? 'Tıbbi Durum: ${eligibility.status.label}'
                                : 'Tıbbi Uygunluk Taraması Bekleniyor',
                            style: TextStyle(
                              color: eligibility.canDonate
                                  ? const Color(0xFFBBF7D0)
                                  : const Color(0xFFFFB8C2),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (screening.rareSubgroup.hasPriority ||
                              screening.turkokRegistered) ...[
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                if (screening.rareSubgroup.hasPriority)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0x33FFD166),
                                      borderRadius: BorderRadius.circular(99),
                                      border: Border.all(
                                        color: const Color(0x88FFD166),
                                      ),
                                    ),
                                    child: Text(
                                      'Nadir Öncelik: ${screening.rareSubgroup.label}',
                                      style: const TextStyle(
                                        color: Color(0xFFFFE6A3),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                if (screening.turkokRegistered)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0x33BBF7D0),
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: const Text(
                                      'TÜRKÖK Gönüllüsü',
                                      style: TextStyle(
                                        color: Color(0xFFBBF7D0),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => showPreDonationScreeningSheet(
                        context,
                        ref,
                        actionTitle: 'Tıbbi Uygunluk ve Kronik Hastalık Taraması',
                        confirmLabel: 'Tıbbi Beyanımı Güncelle',
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Color(0x88FFFFFF)),
                      ),
                      icon: const Icon(Icons.medical_services_outlined, size: 18),
                      label: Text(
                        screening.isScreened
                            ? 'Tıbbi Taramayı Güncelle'
                            : 'Tıbbi Uygunluk Taramasını Tamamla',
                      ),
                    ),
                    OutlinedButton.icon(
                      key: const Key('donor_open_assistant_btn'),
                      onPressed: () => showEligibilityAssistantSheet(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Color(0x88FFFFFF)),
                      ),
                      icon: const Icon(Icons.psychology_alt_outlined, size: 18),
                      label: const Text('Uygunluk Asistanı'),
                    ),
                    OutlinedButton.icon(
                      key: const Key('donor_open_exchange_sheet_btn'),
                      onPressed: () => showExchangeCodeRedeemSheet(context, ref),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Color(0x88FFFFFF)),
                      ),
                      icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                      label: const Text('Ameliyat Takas Kodu'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (activeAppointments.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            for (final apt in activeAppointments)
              AppointmentPrepCard(appointment: apt),
          ],
          const SizedBox(height: AppSpacing.md),
          PostDonationSafetyCard(
            donationId: history.isNotEmpty ? history.first.id : 'don-latest',
            donorName: profile.donorName,
            bloodGroup: profile.bloodGroup,
            lastDonationAt: profile.lastDonationDate,
          ),
          const SizedBox(height: AppSpacing.md),
          const RecoveryCoachCard(),
          const SizedBox(height: AppSpacing.md),
          const PlateletVigilCalendarPanel(actorRole: 'donor'),
          const SizedBox(height: AppSpacing.md),
          // Çok Yönlü Bağış Türleri Dinamik Uygunluk Paneli
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.biotech_outlined, color: AppTheme.primaryRed),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Çok Yönlü Bağış Uygunluğu (Tam Kan / Aferez / Plazma / TÜRKÖK)',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (final status in donationTypeStatuses)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Icon(
                            status.isEligible
                                ? Icons.check_circle_outline
                                : Icons.schedule,
                            size: 18,
                            color: status.isEligible
                                ? AppTheme.successGreen
                                : AppTheme.warningAmber,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  status.type.label,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                                Text(
                                  status.summary,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppTheme.slateMuted,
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
                              color: (status.isEligible
                                      ? AppTheme.successGreen
                                      : AppTheme.warningAmber)
                                  .withOpacity(0.12),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              status.isEligible
                                  ? 'Uygun'
                                  : status.remainingDays > 0
                                      ? '${status.remainingDays} gün'
                                      : 'Kısıtlı',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: status.isEligible
                                    ? AppTheme.successGreen
                                    : AppTheme.warningAmber,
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
          const SizedBox(height: AppSpacing.md),
          CooldownCountdownCard(profile: profile),
          const SizedBox(height: AppSpacing.md),
          OfficialMedalProgressCard(totalDonations: profile.totalDonations),
          const SizedBox(height: AppSpacing.md),
          const DonorVitalTrendCard(),
          const SizedBox(height: AppSpacing.md),
          const DonorAutologousCard(),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            key: const Key('open_digital_donor_form_btn'),
            onPressed: () => showDigitalDonorFormSheet(
              context,
              donorName: profile.donorName,
              bloodGroup: profile.bloodGroup,
            ),
            icon: const Icon(Icons.qr_code_2_outlined),
            label: const Text('Dijital Donör Sorgulama Formu (QR / PDF)'),
          ),
          const SizedBox(height: AppSpacing.lg),
          BadgeShowcaseGrid(badges: badges),
          const SizedBox(height: AppSpacing.lg),
          DonationHistoryList(
            history: history,
            onExploreMap: widget.onExploreMap,
            onSelectDonation: (item) => showBloodJourneySheet(
              context,
              donation: item,
              donorName: profile.donorName,
            ),
          ),
          ],
        ],
      ),
    );
  }
}
