import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/connectivity/lite_mode_provider.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/security/audit_log.dart';
import '../../core/security/privacy_masker.dart';
import '../../core/theme/accessibility_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/data_sovereignty_badge.dart';
import '../auth/models/auth_models.dart';
import '../auth/providers/auth_provider.dart';
import '../blood_bank/providers/blood_bank_provider.dart';
import '../donor/providers/donor_provider.dart';
import '../eligibility/providers/eligibility_provider.dart';
import '../eligibility/widgets/pre_donation_screening_sheet.dart';
import '../map/providers/map_provider.dart';
import 'widgets/lite_mode_shell.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  String _formatDateTime(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$d.$m.${dt.year} $h:$min';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider.select((s) => s.user));
    final role = user?.role ?? AuthRole.donor;

    Widget row(IconData icon, String label, String value, {Color? valueColor}) =>
        Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            leading: Icon(icon, color: AppTheme.primaryRed),
            title: Text(label),
            trailing: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 210),
              child: Text(
                value,
                textAlign: TextAlign.end,
                overflow: TextOverflow.ellipsis,
                maxLines: 2,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: valueColor ?? AppTheme.darkNavy,
                ),
              ),
            ),
          ),
        );

    Widget logoutButton() => OutlinedButton.icon(
          key: const Key('profile_logout_button'),
          onPressed: () => ref.read(authProvider.notifier).logout(),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTheme.primaryRed,
            side: const BorderSide(color: AppTheme.primaryRed, width: 1.5),
          ),
          icon: const Icon(Icons.logout),
          label: const Text('Çıkış Yap'),
        );

    // 1) HASTANE / HEKİM PROFİLİ — Kurumsal Hekim Profili
    if (role.isHospital) {
      final rawName = user?.fullName.trim() ?? '';
      final doctorName = rawName.isEmpty
          ? 'Dr. Selin Arslan'
          : (rawName.contains('•') ? rawName.split('•').first.trim() : rawName);
      final maskedEmail = user != null
          ? PrivacyMasker.maskEmail(user.email)
          : 'h***@kanbagisi.org';

      Widget statTile({
        required IconData icon,
        required String label,
        required String value,
        Color accent = AppTheme.primaryRed,
      }) {
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.borderLight),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 16, color: accent),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.slateMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                value,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: accent,
                ),
              ),
            ],
          ),
        );
      }

      return ListView(
        key: const Key('hospital_profile_view'),
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF5E0C1B), Color(0xFF1E293B)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0x33FFFFFF),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.local_hospital_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'KURUMSAL HEKİM PROFİLİ',
                        style: TextStyle(
                          color: Color(0xFFFFD5DC),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        doctorName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Text(
                        'Acil Tıp • Transfüzyon Merkezi Sorumlusu',
                        style: TextStyle(
                          color: Color(0xFFE2E8F0),
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          row(Icons.person_outline, 'Ad Soyad & Unvan', doctorName),
          row(
            Icons.medical_services_outlined,
            'Uzmanlık / Birim',
            'Acil Tıp • Transfüzyon Merkezi Sorumlusu',
          ),
          row(
            Icons.business_outlined,
            'Kurum Adı',
            'İstanbul Şehir Hastanesi (Başakşehir Yerleşkesi)',
          ),
          row(Icons.qr_code_2_outlined, 'Kurum Kodu (SBYS)', 'IST-34-SH01'),
          row(
            Icons.badge_outlined,
            'Hekim Sicil / ÇKYS No (Maskeli)',
            'TR-HEK-****-4821',
          ),
          row(
            Icons.email_outlined,
            'Kurumsal E-posta (KVKK Maskeli)',
            maskedEmail,
          ),
          row(
            Icons.verified_user_outlined,
            'Hesap Türü & Yetki',
            'Hastane / Hekim (Doğrulanmış Kurumsal Yetkili)',
          ),
          Card(
            key: const Key('hospital_institutional_stats_card'),
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.analytics_outlined,
                        color: AppTheme.primaryRed,
                        size: 20,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Kurumsal Talep İstatistikleri',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                          color: AppTheme.darkNavy,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: statTile(
                          icon: Icons.campaign_outlined,
                          label: 'Oluşturulan Talep',
                          value: '48',
                          accent: AppTheme.darkNavy,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: statTile(
                          icon: Icons.check_circle_outline_rounded,
                          label: 'Karşılanan Talep Oranı',
                          value: '%94',
                          accent: AppTheme.successGreen,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: statTile(
                          icon: Icons.emergency_outlined,
                          label: 'Aktif Talep',
                          value: '3',
                          accent: AppTheme.primaryRed,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: statTile(
                          icon: Icons.local_shipping_outlined,
                          label: 'Kurumlar Arası Transfer',
                          value: '16 Ünite',
                          accent: AppTheme.darkNavy,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          row(
            Icons.security_rounded,
            'Güvenlik & Entegrasyon',
            'e-İmza / 2FA Aktif • Cross-Match Laboratuvarı 7/24 Aktif',
            valueColor: AppTheme.successGreen,
          ),
          const SizedBox(height: 12),
          logoutButton(),
        ],
      );
    }

    // 2) BAKANLIK / KOMUTA PROFİLİ — Kurumsal Komuta Hesabı
    if (role.isMinistry) {
      final auditEntries = ref.watch(auditLogProvider);
      final now = DateTime.now();
      final operatorName = (user?.fullName.trim().isNotEmpty ?? false)
          ? user!.fullName
          : 'Ulusal Komuta Operatörü';
      final maskedEmail =
          user != null ? PrivacyMasker.maskEmail(user.email) : 'k***@saglik.gov.tr';

      return ListView(
        key: const Key('ministry_profile_view'),
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF1E293B), Color(0xFF5E0C1B)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0x33FFFFFF),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.account_balance_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'KURUMSAL KOMUTA HESABI',
                        style: TextStyle(
                          color: Color(0xFFFFD5DC),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Ulusal Kan Komuta Merkezi',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Ulusal - 81 İl / Tam Yetki • $operatorName',
                        style: const TextStyle(
                          color: Color(0xFFE2E8F0),
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          row(
            Icons.account_balance_outlined,
            'Birim Adı',
            'Ulusal Kan Komuta Merkezi',
          ),
          row(Icons.email_outlined, 'Kurumsal E-posta', maskedEmail),
          row(
            Icons.public_outlined,
            'Yetki Kapsamı',
            'Ulusal - 81 İl / Tam Yetki',
          ),
          row(
            Icons.badge_outlined,
            'Aktif Nöbetçi Amir / Operatör Kodu',
            '$operatorName (KMT-TR-01)',
          ),
          row(
            Icons.security_rounded,
            'Güvenlik Seviyesi',
            '2FA / Zero-Trust Aktif',
            valueColor: AppTheme.successGreen,
          ),
          Card(
            key: const Key('ministry_access_log_card'),
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.terminal_rounded,
                        size: 18,
                        color: AppTheme.primaryRed,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Sistem Erişim Logu (Son Oturumlar)',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: AppTheme.darkNavy,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '• Aktif Oturum: ${_formatDateTime(now)} — Zero-Trust Doğrulandı (KMT-TR-01)',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.darkNavy,
                    ),
                  ),
                  if (auditEntries.isEmpty)
                    Text(
                      '• Önceki Oturum: ${_formatDateTime(now.subtract(const Duration(hours: 6)))} — Ulusal Stok & Komuta Konsolu',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.slateMuted,
                      ),
                    )
                  else
                    for (final entry in auditEntries.take(3))
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          '• ${_formatDateTime(entry.timestamp)} — ${entry.action.label}: ${entry.detail}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.slateMuted,
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ),
          logoutButton(),
        ],
      );
    }

    // 3) BAĞIŞÇI PROFİLİ (Kişisel Bağışçı Bilgileri)
    final profile = ref.watch(donorDashboardProvider.select((s) => s.profile));
    final trustProfile = ref.watch(
      bloodBankProvider.select((s) => s.trustProfile),
    );
    final screening = ref.watch(medicalEligibilityProvider);
    final eligibility = screening.evaluate();

    return ListView(
      key: const Key('donor_profile_view'),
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
          Icons.verified_outlined,
          'Bağışçı Güven Puanı',
          '${trustProfile.trustScore} / 100',
        ),
        row(
          Icons.event_busy_outlined,
          'Randevuya Gelmeme (No-Show)',
          trustProfile.isRestricted()
              ? '${trustProfile.noShowCount} (Kısıtlı: ${trustProfile.formattedRestrictedUntil})'
              : '${trustProfile.noShowCount}',
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: OutlinedButton.icon(
            key: const Key('reset_trust_profile_btn'),
            onPressed: () {
              ref.read(bloodBankProvider.notifier).resetTrustProfile();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  backgroundColor: AppTheme.successGreen,
                  content: Text(
                    'Kısıtlama kaldırıldı ve No-Show sayacı sıfırlandı (Güven Puanı: 100).',
                  ),
                ),
              );
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.darkNavy,
              side: const BorderSide(color: AppTheme.borderLight),
            ),
            icon: const Icon(Icons.restart_alt_rounded, size: 18),
            label: const Text(
              'Kısıtlamayı ve No-Show Sayacını Sıfırla (Test)',
            ),
          ),
        ),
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
        logoutButton(),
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
                  onChanged: (v) {
                    if (!v) {
                      syncOfflineQueueWithToast(context, ref);
                    }
                    ref.read(liteModeProvider.notifier).setEnabled(v);
                  },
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
