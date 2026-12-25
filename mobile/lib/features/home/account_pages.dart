import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/connectivity/lite_mode_provider.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/security/privacy_masker.dart';
import '../../core/theme/accessibility_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/data_sovereignty_badge.dart';
import '../auth/providers/auth_provider.dart';
import '../donor/providers/donor_provider.dart';
import '../eligibility/providers/eligibility_provider.dart';
import '../eligibility/widgets/pre_donation_screening_sheet.dart';
import '../map/providers/map_provider.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider.select((s) => s.user));
    final profile = ref.watch(donorDashboardProvider.select((s) => s.profile));
    final screening = ref.watch(medicalEligibilityProvider);
    final eligibility = screening.evaluate();

    Widget row(IconData icon, String label, String value) => Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            leading: Icon(icon, color: AppTheme.primaryRed),
            title: Text(label),
            trailing: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (user != null) ...[
          if (user.isEdevletVerified)
            Container(
              key: const Key('profile_edevlet_verified_badge'),
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF3),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF86EFAC)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.verified_user_rounded,
                    color: AppTheme.successGreen,
                    size: 26,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.verificationBadgeLabel ??
                              'e-Devlet / e-Nabız Doğrulandı (Simülasyon)',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                            color: AppTheme.successGreen,
                          ),
                        ),
                        if (user.maskedTckn != null)
                          Text(
                            'KVKK Maskeli T.C. Kimlik: ${user.maskedTckn}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.darkNavy,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          row(Icons.person_outline, 'Ad Soyad', user.fullName),
          row(
            Icons.email_outlined,
            'E-posta (KVKK Maskeli)',
            PrivacyMasker.maskEmail(user.email),
          ),
          row(Icons.badge_outlined, 'Hesap Türü', user.role.label),
          if (user.bloodGroup != null)
            row(Icons.water_drop_outlined, 'Kan Grubu', user.bloodGroup!),
        ] else if (profile != null) ...[
          row(Icons.person_outline, 'Ad Soyad', profile.donorName),
          row(Icons.water_drop_outlined, 'Kan Grubu', profile.bloodGroup),
        ],
        if (profile != null) ...[
          row(
            Icons.favorite_outline,
            'Toplam Bağış',
            '${profile.totalDonations}',
          ),
          row(
            Icons.schedule,
            'Kalan Bekleme Süresi',
            '${profile.remainingCooldownDays()} gün',
          ),
        ],
        row(
          Icons.medical_services_outlined,
          'Tıbbi Uygunluk',
          screening.isScreened ? eligibility.status.label : 'Tarama Yapılmadı',
        ),
        row(
          Icons.star_outline_rounded,
          'Nadir Kan Alt Grubu',
          screening.rareSubgroup.label,
        ),
        row(
          Icons.biotech_outlined,
          'TÜRKÖK Kök Hücre',
          screening.turkokRegistered ? 'Gönüllü Kayıtlı' : 'Kayıtlı Değil',
        ),
        const SizedBox(height: 8),
        ElevatedButton.icon(
          onPressed: () => showPreDonationScreeningSheet(
            context,
            ref,
            actionTitle: 'Tıbbi Uygunluk ve Kronik Hastalık Taraması',
            confirmLabel: 'Tıbbi Beyanımı Kaydet',
          ),
          icon: const Icon(Icons.health_and_safety_outlined),
          label: const Text('Tıbbi Uygunluk Taramasını Güncelle'),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          key: const Key('profile_logout_button'),
          onPressed: () => ref.read(authProvider.notifier).logout(),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTheme.primaryRed,
            side: const BorderSide(color: AppTheme.primaryRed, width: 1.5),
          ),
          icon: const Icon(Icons.logout),
          label: const Text('Çıkış Yap'),
        ),
      ],
    );
  }
}

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a11y = ref.watch(accessibilityProvider);
    final lang = ref.watch(localeProvider);
    final l10n = ref.watch(l10nProvider);
    final liteState = ref.watch(liteModeProvider);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Düşük İnternet (2G / Kırsal) Lite Modu Kartı
        Card(
          key: const Key('settings_lite_mode_card'),
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  key: const Key('settings_lite_mode_switch'),
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Lite / Düşük Veri Modu (2G / Kırsal)',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: const Text(
                    'Ağır görselleri, animasyonları ve harita katmanlarını kapatır; metin tabanlı minimum veri tüketimiyle çalışır.',
                    style: TextStyle(fontSize: 12),
                  ),
                  value: liteState.enabled,
                  activeColor: AppTheme.primaryRed,
                  onChanged: (v) =>
                      ref.read(liteModeProvider.notifier).setEnabled(v),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      key: const Key('settings_simulate_2g_btn'),
                      onPressed: () => ref
                          .read(liteModeProvider.notifier)
                          .simulateSlowConnection(),
                      icon: const Icon(Icons.network_check_rounded, size: 18),
                      label: const Text('Yavaş Bağlantı (2G) Simüle Et'),
                    ),
                    if (liteState.lowBandwidthDetected)
                      TextButton(
                        onPressed: () => ref
                            .read(liteModeProvider.notifier)
                            .restoreNormalConnection(),
                        child: const Text('Normal Bağlantıya Dön'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        // WCAG Erişilebilirlik Kartı
        Card(
          key: const Key('settings_accessibility_card'),
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.accessibility_new_rounded,
                      color: AppTheme.primaryRed,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.t('accessibility_title'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  key: const Key('settings_high_contrast_switch'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    l10n.t('high_contrast'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    l10n.t('high_contrast_desc'),
                    style: const TextStyle(fontSize: 12),
                  ),
                  value: a11y.highContrast,
                  activeColor: AppTheme.primaryRed,
                  onChanged: (v) => ref
                      .read(accessibilityProvider.notifier)
                      .setHighContrast(v),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.t('text_size'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final opt in TextScaleOption.values)
                      ChoiceChip(
                        key: Key('settings_text_scale_${opt.name}'),
                        label: Text(
                          l10n.isEnglish ? opt.labelEn : opt.labelTr,
                        ),
                        selected: a11y.textScale == opt,
                        selectedColor: AppTheme.primaryRed,
                        labelStyle: TextStyle(
                          color: a11y.textScale == opt
                              ? Colors.white
                              : AppTheme.darkNavy,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) => ref
                            .read(accessibilityProvider.notifier)
                            .setTextScale(opt),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        // Çoklu Dil (TR / EN) Kartı
        Card(
          key: const Key('settings_language_card'),
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.translate_rounded,
                      color: AppTheme.primaryRed,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.t('language_title'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.t('language_desc'),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.slateMuted,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final option in AppLanguage.values)
                      ChoiceChip(
                        key: Key('settings_lang_${option.name}'),
                        label: Text('${option.code} • ${option.displayName}'),
                        selected: lang == option,
                        selectedColor: AppTheme.primaryRed,
                        labelStyle: TextStyle(
                          color: lang == option
                              ? Colors.white
                              : AppTheme.darkNavy,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) => ref
                            .read(localeProvider.notifier)
                            .setLanguage(option),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: const Icon(Icons.location_on_outlined),
            title: Text(l10n.isEnglish ? 'Location settings' : 'Konum ayarları'),
            subtitle: Text(
              l10n.isEnglish
                  ? 'Opens device location permission settings.'
                  : 'Cihazın konum izni ayarlarını açar.',
            ),
            onTap: () => ref.read(liveMapProvider.notifier).openSettings(),
          ),
        ),
        const DataSovereigntyBadge(),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.logout, color: AppTheme.primaryRed),
            title: Text(
              l10n.isEnglish ? 'Sign Out' : 'Oturumu Kapat',
              style: const TextStyle(
                color: AppTheme.primaryRed,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              l10n.isEnglish
                  ? 'Return to sign-in screen to use another account.'
                  : 'Giriş ekranına dönerek farklı hesapla oturum açın.',
            ),
            onTap: () => ref.read(authProvider.notifier).logout(),
          ),
        ),
      ],
    );
  }
}
