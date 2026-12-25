import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../core/connectivity/lite_mode_provider.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/security/app_security_config.dart';
import '../../core/theme/accessibility_provider.dart';
import '../../core/theme/app_theme.dart';
import '../auth/models/auth_models.dart';
import '../auth/providers/auth_provider.dart';
import '../blood_bank/presentation/blood_stock_and_guide_page.dart';
import '../campaigns/presentation/campaigns_page.dart';
import '../donor/presentation/donor_dashboard_page.dart';
import '../donor/providers/donor_provider.dart';
import '../health_record/presentation/health_record_page.dart';
import '../hospital/presentation/hospital_portal_page.dart';
import '../map/presentation/live_map_page.dart';
import '../ministry/presentation/ministry_command_page.dart';
import '../ministry/widgets/crisis_mode_banner.dart';
import '../notifications/presentation/notification_center_page.dart';
import '../notifications/providers/notification_provider.dart';
import '../request/presentation/active_requests_page.dart';
import '../request/presentation/emergency_request_page.dart';
import '../request/providers/emergency_request_provider.dart';
import 'account_pages.dart';
import 'dashboard_view.dart';
import 'widgets/brand_art.dart';
import 'widgets/lite_mode_shell.dart';

class _NavItem {
  const _NavItem({
    required this.title,
    required this.shortLabel,
    required this.icon,
    required this.builder,
    this.isNotification = false,
  });

  final String title;
  final String shortLabel;
  final IconData icon;
  final Widget Function() builder;
  final bool isNotification;
}

/// Uygulama ana kabuğu: aktif role (Donör, Hastane/Hekim, Bakanlık/Komuta) göre
/// dinamik yan menü, alt menü ve Demo Rol Seçici.
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  int _selectedIndex = 0;
  String _query = '';

  void _openEmergencyWizard({
    LatLng? presetLocation,
    String? presetHospitalName,
    String? presetArea,
  }) {
    final notifier = ref.read(emergencyRequestWizardProvider.notifier);
    if (presetLocation != null ||
        presetHospitalName != null ||
        presetArea != null) {
      notifier.applyPresetLocation(
        location: presetLocation,
        hospitalName: presetHospitalName,
        approximateArea: presetArea,
      );
    } else {
      notifier.reset();
    }

    Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => const EmergencyRequestPage(),
      ),
    );
  }

  void _go(int index) => setState(() => _selectedIndex = index);

  List<_NavItem> _buildNavItems(AuthRole role, AppLocalizations l10n) {
    if (role.isHospital) {
      return [
        _NavItem(
          title: l10n.t('nav_hospital_portal'),
          shortLabel: l10n.t('nav_hospital_short'),
          icon: Icons.local_hospital_outlined,
          builder: () => const HospitalPortalPage(),
        ),
        _NavItem(
          title: l10n.t('nav_requests'),
          shortLabel: l10n.t('nav_requests_short'),
          icon: Icons.emergency_outlined,
          builder: () => ActiveRequestsPage(
            onCreateNewRequest: () => _openEmergencyWizard(),
          ),
        ),
        _NavItem(
          title: l10n.t('nav_stock'),
          shortLabel: l10n.t('nav_stock_short'),
          icon: Icons.bar_chart_rounded,
          builder: () => BloodStockAndGuidePage(
            onShowCenters: () => _go(3),
            onStartEmergencyRequest: () => _openEmergencyWizard(),
          ),
        ),
        _NavItem(
          title: l10n.t('nav_centers'),
          shortLabel: l10n.t('nav_centers_short'),
          icon: Icons.place_outlined,
          builder: () => LiveMapPage(
            onStartEmergencyRequest: _openEmergencyWizard,
          ),
        ),
        _NavItem(
          title: l10n.t('nav_notifications'),
          shortLabel: l10n.t('nav_notifications_short'),
          icon: Icons.notifications_outlined,
          isNotification: true,
          builder: () => const NotificationCenterPage(),
        ),
        _NavItem(
          title: l10n.t('nav_profile'),
          shortLabel: l10n.t('nav_profile_short'),
          icon: Icons.person_outline,
          builder: () => const ProfilePage(),
        ),
        _NavItem(
          title: l10n.t('nav_settings'),
          shortLabel: l10n.t('nav_settings'),
          icon: Icons.settings_outlined,
          builder: () => const SettingsPage(),
        ),
      ];
    }

    if (role.isMinistry) {
      return [
        _NavItem(
          title: l10n.t('nav_ministry_command'),
          shortLabel: l10n.t('nav_ministry_short'),
          icon: Icons.hub_outlined,
          builder: () => const MinistryCommandPage(),
        ),
        _NavItem(
          title: l10n.t('nav_stock'),
          shortLabel: l10n.t('nav_stock_short'),
          icon: Icons.bar_chart_rounded,
          builder: () => BloodStockAndGuidePage(
            onShowCenters: () => _go(2),
            onStartEmergencyRequest: () => _openEmergencyWizard(),
          ),
        ),
        _NavItem(
          title: l10n.t('nav_centers'),
          shortLabel: l10n.t('nav_centers_short'),
          icon: Icons.place_outlined,
          builder: () => LiveMapPage(
            onStartEmergencyRequest: _openEmergencyWizard,
          ),
        ),
        _NavItem(
          title: l10n.t('nav_requests'),
          shortLabel: l10n.t('nav_requests_short'),
          icon: Icons.emergency_outlined,
          builder: () => ActiveRequestsPage(
            onCreateNewRequest: () => _openEmergencyWizard(),
          ),
        ),
        _NavItem(
          title: l10n.t('nav_notifications'),
          shortLabel: l10n.t('nav_notifications_short'),
          icon: Icons.notifications_outlined,
          isNotification: true,
          builder: () => const NotificationCenterPage(),
        ),
        _NavItem(
          title: l10n.t('nav_profile'),
          shortLabel: l10n.t('nav_profile_short'),
          icon: Icons.person_outline,
          builder: () => const ProfilePage(),
        ),
        _NavItem(
          title: l10n.t('nav_settings'),
          shortLabel: l10n.t('nav_settings'),
          icon: Icons.settings_outlined,
          builder: () => const SettingsPage(),
        ),
      ];
    }

    // Varsayılan: Donör / Vatandaş / Hasta
    return [
      _NavItem(
        title: l10n.t('nav_home'),
        shortLabel: l10n.t('nav_home'),
        icon: Icons.home_rounded,
        builder: () => DashboardView(
          query: _query,
          onShowCenters: () => _go(1),
          onShowHistory: () => _go(3),
          onShowBloodStock: () => _go(5),
          onShowHealthRecord: () => _go(6),
          onShowCampaigns: () => _go(7),
          onStartRequest: _openEmergencyWizard,
        ),
      ),
      _NavItem(
        title: l10n.t('nav_centers'),
        shortLabel: l10n.t('nav_centers_short'),
        icon: Icons.place_outlined,
        builder: () => LiveMapPage(
          onStartEmergencyRequest: _openEmergencyWizard,
        ),
      ),
      _NavItem(
        title: l10n.t('nav_requests'),
        shortLabel: l10n.t('nav_requests_short'),
        icon: Icons.emergency_outlined,
        builder: () => ActiveRequestsPage(
          onCreateNewRequest: () => _openEmergencyWizard(),
        ),
      ),
      _NavItem(
        title: l10n.t('nav_history'),
        shortLabel: l10n.t('nav_history_short'),
        icon: Icons.assignment_outlined,
        builder: () => DonorDashboardPage(onExploreMap: () => _go(1)),
      ),
      _NavItem(
        title: l10n.t('nav_notifications'),
        shortLabel: l10n.t('nav_notifications_short'),
        icon: Icons.notifications_outlined,
        isNotification: true,
        builder: () => const NotificationCenterPage(),
      ),
      _NavItem(
        title: l10n.t('nav_stock'),
        shortLabel: l10n.t('nav_stock_short'),
        icon: Icons.bar_chart_rounded,
        builder: () => BloodStockAndGuidePage(
          onShowCenters: () => _go(1),
          onStartEmergencyRequest: () => _openEmergencyWizard(),
        ),
      ),
      _NavItem(
        title: l10n.t('nav_health'),
        shortLabel: l10n.t('nav_health_short'),
        icon: Icons.health_and_safety_outlined,
        builder: () => const HealthRecordPage(),
      ),
      _NavItem(
        title: l10n.t('nav_campaigns'),
        shortLabel: l10n.t('nav_campaigns'),
        icon: Icons.groups_rounded,
        builder: () => const CampaignsPage(),
      ),
      _NavItem(
        title: l10n.t('nav_profile'),
        shortLabel: l10n.t('nav_profile_short'),
        icon: Icons.person_outline,
        builder: () => const ProfilePage(),
      ),
      _NavItem(
        title: l10n.t('nav_settings'),
        shortLabel: l10n.t('nav_settings'),
        icon: Icons.settings_outlined,
        builder: () => const SettingsPage(),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final pending = ref.watch(
      notificationCenterProvider.select((s) => s.pendingCount),
    );
    final authUser = ref.watch(authProvider.select((s) => s.user));
    final donorName = ref.watch(
      donorDashboardProvider.select((s) => s.profile?.donorName),
    );
    final role = authUser?.role ?? AuthRole.donor;
    final name = authUser?.fullName ?? donorName;
    final wide = MediaQuery.sizeOf(context).width >= 1000;
    final l10n = ref.watch(l10nProvider);
    final a11y = ref.watch(accessibilityProvider);
    final liteEnabled = ref.watch(liteModeProvider.select((s) => s.enabled));

    final items = _buildNavItems(role, l10n);
    final safeIndex = _selectedIndex.clamp(0, items.length - 1);
    final activeItem = items[safeIndex];
    final notifIndex = items.indexWhere((i) => i.isNotification);
    final mapIndex = items.indexWhere((i) => i.icon == Icons.place_outlined);

    // Lazy rendering: yalnızca aktif ekran çizilir (gereksiz render ve bellek yükü önlenir).
    final activePage = liteEnabled
        ? const LiteModeShell()
        : KeyedSubtree(
            key: ValueKey('${role.apiValue}_$safeIndex'),
            child: activeItem.builder(),
          );

    final showFab = !liteEnabled &&
        (activeItem.icon == Icons.place_outlined ||
            activeItem.icon == Icons.emergency_outlined);

    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            if (wide && !liteEnabled)
              _sidebar(items, safeIndex, pending, role, l10n),
            Expanded(
              child: Column(
                children: [
                  const LiteModeSuggestionBanner(),
                  if (!liteEnabled)
                    CrisisModeBanner(
                      onActionPressed: mapIndex >= 0 && safeIndex != mapIndex
                          ? () => _go(mapIndex)
                          : null,
                    ),
                  _header(
                    wide: wide,
                    pending: pending,
                    name: name,
                    role: role,
                    items: items,
                    safeIndex: safeIndex,
                    notifIndex: notifIndex,
                    l10n: l10n,
                    a11y: a11y,
                    liteEnabled: liteEnabled,
                  ),
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1500),
                        child: activePage,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: showFab
          ? FloatingActionButton.extended(
              heroTag: 'emergency_request_fab',
              backgroundColor: AppTheme.primaryRed,
              foregroundColor: Colors.white,
              onPressed: () => _openEmergencyWizard(),
              icon: const Icon(Icons.emergency_share),
              label: Text(l10n.t('emergency_request_fab')),
            )
          : null,
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: safeIndex > 4 ? 0 : safeIndex,
              backgroundColor: Colors.white,
              indicatorColor: const Color(0xFFFBDDE1),
              onDestinationSelected: _go,
              destinations: [
                for (var i = 0; i < 5 && i < items.length; i++)
                  NavigationDestination(
                    icon: items[i].isNotification
                        ? Badge(
                            isLabelVisible: pending > 0,
                            label: Text('$pending'),
                            child: Icon(items[i].icon),
                          )
                        : Icon(items[i].icon),
                    label: items[i].shortLabel,
                  ),
              ],
            ),
    );
  }

  Widget _header({
    required bool wide,
    required int pending,
    required String? name,
    required AuthRole role,
    required List<_NavItem> items,
    required int safeIndex,
    required int notifIndex,
    required AppLocalizations l10n,
    required AccessibilitySettings a11y,
    required bool liteEnabled,
  }) {
    final isDonorHome = !role.isInstitutional && safeIndex == 0;
    return Padding(
      padding: EdgeInsets.fromLTRB(wide ? 24 : 14, 12, wide ? 24 : 14, 10),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: isDonorHome
                  ? ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: TextFormField(
                        initialValue: _query,
                        onChanged: (v) => setState(() => _query = v),
                        decoration: InputDecoration(
                          isDense: true,
                          prefixIcon: const Icon(Icons.search),
                          hintText: l10n.t('search_center_hint'),
                        ),
                      ),
                    )
                  : Text(
                      items[safeIndex].title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 6),
          // Tek Tıkla Lite / Düşük Veri Modu Geçişi
          InkWell(
            key: const Key('header_lite_mode_toggle'),
            borderRadius: BorderRadius.circular(999),
            onTap: () => ref.read(liteModeProvider.notifier).toggle(),
            child: Container(
              constraints: const BoxConstraints(minHeight: 36),
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              decoration: BoxDecoration(
                color: liteEnabled ? AppTheme.primaryRed : Colors.white,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: liteEnabled ? AppTheme.primaryRed : AppTheme.borderLight,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.bolt_rounded,
                    size: 15,
                    color: liteEnabled ? Colors.white : AppTheme.darkNavy,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    'Lite',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: liteEnabled ? Colors.white : AppTheme.darkNavy,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          // Tek Dokunuş TR / EN Dil Değiştirici
          InkWell(
            key: const Key('header_language_toggle'),
            borderRadius: BorderRadius.circular(999),
            onTap: () => ref.read(localeProvider.notifier).toggleLanguage(),
            child: Container(
              constraints: const BoxConstraints(minHeight: 36),
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppTheme.borderLight),
              ),
              child: Text(
                l10n.language.code,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.darkNavy,
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          // Hızlı WCAG Erişilebilirlik Menüsü
          PopupMenuButton<String>(
            key: const Key('header_accessibility_button'),
            tooltip: l10n.t('accessibility_title'),
            onSelected: (val) {
              if (val == 'hc') {
                ref.read(accessibilityProvider.notifier).toggleHighContrast();
              } else {
                ref
                    .read(accessibilityProvider.notifier)
                    .setTextScale(TextScaleOption.fromName(val));
              }
            },
            itemBuilder: (_) => [
              CheckedPopupMenuItem<String>(
                value: 'hc',
                checked: a11y.highContrast,
                child: Text(l10n.t('high_contrast')),
              ),
              const PopupMenuDivider(),
              for (final opt in TextScaleOption.values)
                CheckedPopupMenuItem<String>(
                  value: opt.name,
                  checked: a11y.textScale == opt,
                  child: Text(
                    '${l10n.t('text_size')}: ${l10n.isEnglish ? opt.labelEn : opt.labelTr}',
                  ),
                ),
            ],
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Icon(
                Icons.accessibility_new_rounded,
                color: a11y.highContrast ? AppTheme.primaryRed : AppTheme.darkNavy,
              ),
            ),
          ),
          const SizedBox(width: 4),
          if (AppSecurityConfig.isDemoModeEnabled)
            // Demo Rol Seçici (yalnızca geliştirme/demo modunda görünür)
            PopupMenuButton<AuthRole>(
              key: const Key('header_role_switcher'),
              tooltip: 'Demo Rol Değiştir',
              onSelected: (nextRole) {
                setState(() => _selectedIndex = 0);
                ref.read(authProvider.notifier).switchDemoRole(nextRole);
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: AuthRole.donor,
                  child: Row(
                    children: [
                      Icon(Icons.volunteer_activism_outlined,
                          size: 18, color: AppTheme.primaryRed),
                      SizedBox(width: 8),
                      Text('Bağışçı / Vatandaş'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: AuthRole.hospital,
                  child: Row(
                    children: [
                      Icon(Icons.local_hospital_outlined,
                          size: 18, color: AppTheme.primaryRed),
                      SizedBox(width: 8),
                      Text('Hastane / Hekim Portalı'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: AuthRole.admin,
                  child: Row(
                    children: [
                      Icon(Icons.hub_outlined,
                          size: 18, color: AppTheme.primaryRed),
                      SizedBox(width: 8),
                      Text('Bakanlık / Ulusal Komuta'),
                    ],
                  ),
                ),
              ],
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: const Color(0xFFFDECEE),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: const Color(0xFFF5B7BF)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.swap_horiz_rounded,
                      size: 16,
                      color: AppTheme.primaryRed,
                    ),
                    if (wide) ...[
                      const SizedBox(width: 5),
                      Text(
                        role.label,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primaryRed,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          if (notifIndex >= 0)
            IconButton(
              tooltip: 'Bildirimler',
              onPressed: () => _go(notifIndex),
              icon: Badge(
                isLabelVisible: pending > 0,
                label: Text('$pending'),
                child: const Icon(Icons.notifications_outlined),
              ),
            ),
          PopupMenuButton<int>(
            tooltip: 'Kullanıcı menüsü',
            onSelected: (value) {
              if (value == -1) {
                ref.read(authProvider.notifier).logout();
              } else {
                _go(value);
              }
            },
            itemBuilder: (_) => [
              for (var i = 5; i < items.length; i++)
                PopupMenuItem(value: i, child: Text(items[i].title)),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: -1,
                child: Row(
                  children: [
                    Icon(Icons.logout, size: 18, color: AppTheme.primaryRed),
                    SizedBox(width: 8),
                    Text(
                      'Çıkış Yap',
                      style: TextStyle(
                        color: AppTheme.primaryRed,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: Color(0xFF4A0B16),
                    child: Icon(Icons.person, color: Colors.white),
                  ),
                  if (wide && name != null) ...[
                    const SizedBox(width: 10),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 180),
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const Icon(Icons.expand_more),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sidebar(
    List<_NavItem> items,
    int safeIndex,
    int pending,
    AuthRole role,
    AppLocalizations l10n,
  ) {
    return Container(
      width: 242,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF5E0C1B), Color(0xFF26050C)],
        ),
      ),
      child: Stack(
        children: [
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 190,
            child: CustomPaint(painter: SideWavePainter()),
          ),
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 26, 16, 24),
            children: [
              const Icon(Icons.water_drop, color: Color(0xFFFF4056), size: 54),
              const SizedBox(height: 8),
              Text(
                l10n.t('app_title_multiline'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0x26FFFFFF),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    role.label,
                    style: const TextStyle(
                      color: Color(0xFFFFD5DC),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              for (var i = 0; i < items.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Material(
                    color:
                        i == safeIndex ? AppTheme.primaryRed : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    child: ListTile(
                      dense: true,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      leading: Icon(items[i].icon, color: Colors.white),
                      title: Text(
                        items[i].title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      trailing: items[i].isNotification && pending > 0
                          ? Badge(label: Text('$pending'))
                          : null,
                      onTap: () => _go(i),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Material(
                  color: const Color(0x22FFFFFF),
                  borderRadius: BorderRadius.circular(14),
                  child: ListTile(
                    dense: true,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    leading: const Icon(Icons.logout, color: Colors.white),
                    title: Text(
                      l10n.t('logout'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onTap: () => ref.read(authProvider.notifier).logout(),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
