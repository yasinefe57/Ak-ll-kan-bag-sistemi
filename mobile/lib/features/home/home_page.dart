import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../core/theme/app_theme.dart';
import '../donor/presentation/donor_dashboard_page.dart';
import '../map/presentation/live_map_page.dart';
import '../notifications/presentation/notification_center_page.dart';
import '../notifications/providers/notification_provider.dart';
import '../request/presentation/active_requests_page.dart';
import '../request/presentation/emergency_request_page.dart';
import '../request/providers/emergency_request_provider.dart';

/// Uygulama ana kabuğu: Canlı Harita, Aktif Acil Talepler, Bağışçı Paneli
/// ve Bildirim Merkezi + tek dokunuşla açılan 3 Adımda Acil Kan Talebi akışı.
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  int _selectedIndex = 0;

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

  @override
  Widget build(BuildContext context) {
    final pendingNotifications = ref.watch(
      notificationCenterProvider.select((s) => s.pendingCount),
    );

    const titles = [
      'Canlı Kan Haritası',
      'Aktif Acil Talepler',
      'Bağışçı Paneli',
      'Bildirim Merkezi',
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_selectedIndex]),
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          LiveMapPage(
            onStartEmergencyRequest: ({
              LatLng? presetLocation,
              String? presetHospitalName,
              String? presetArea,
            }) {
              _openEmergencyWizard(
                presetLocation: presetLocation,
                presetHospitalName: presetHospitalName,
                presetArea: presetArea,
              );
            },
          ),
          ActiveRequestsPage(
            onCreateNewRequest: () => _openEmergencyWizard(),
          ),
          DonorDashboardPage(
            onExploreMap: () => setState(() => _selectedIndex = 0),
          ),
          const NotificationCenterPage(),
        ],
      ),
      floatingActionButton: _selectedIndex <= 1
          ? FloatingActionButton.extended(
              heroTag: 'emergency_request_fab',
              backgroundColor: AppTheme.primaryRed,
              foregroundColor: Colors.white,
              onPressed: () => _openEmergencyWizard(),
              icon: const Icon(Icons.emergency_share),
              label: const Text(
                'Acil Kan Talebi',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        backgroundColor: AppTheme.surfaceWhite,
        indicatorColor: AppTheme.primaryRed.withOpacity(0.14),
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.map_outlined),
            selectedIcon: Icon(Icons.map, color: AppTheme.primaryRed),
            label: 'Harita',
          ),
          const NavigationDestination(
            icon: Icon(Icons.bloodtype_outlined),
            selectedIcon: Icon(Icons.bloodtype, color: AppTheme.primaryRed),
            label: 'Talepler',
          ),
          const NavigationDestination(
            icon: Icon(Icons.volunteer_activism_outlined),
            selectedIcon:
                Icon(Icons.volunteer_activism, color: AppTheme.primaryRed),
            label: 'Bağışçı',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: pendingNotifications > 0,
              label: Text('$pendingNotifications'),
              child: const Icon(Icons.notifications_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: pendingNotifications > 0,
              label: Text('$pendingNotifications'),
              child: const Icon(Icons.notifications, color: AppTheme.primaryRed),
            ),
            label: 'Bildirimler',
          ),
        ],
      ),
    );
  }
}
