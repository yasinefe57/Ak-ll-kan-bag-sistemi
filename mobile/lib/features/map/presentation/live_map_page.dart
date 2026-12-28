import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/empty_state_card.dart';
import '../../../core/widgets/skeleton_widgets.dart';
import '../../blood_bank/widgets/center_queue_panel.dart';
import '../../ministry/models/ministry_models.dart';
import '../../ministry/providers/crisis_mode_provider.dart';
import '../../ministry/providers/ministry_provider.dart';
import '../models/map_marker_item.dart';
import '../providers/map_provider.dart';
import '../widgets/location_consent_banner.dart';
import '../widgets/marker_detail_sheet.dart';

/// OpenStreetMap (`flutter_map 7.0.2`) ve GPS (`geolocator 13.0.1`) tabanlı
/// canlı harita ekranı.
class LiveMapPage extends ConsumerStatefulWidget {
  const LiveMapPage({
    super.key,
    required this.onStartEmergencyRequest,
  });

  final void Function({
    LatLng? presetLocation,
    String? presetHospitalName,
    String? presetArea,
  }) onStartEmergencyRequest;

  @override
  ConsumerState<LiveMapPage> createState() => _LiveMapPageState();
}

class _LiveMapPageState extends ConsumerState<LiveMapPage> {
  final MapController _mapController = MapController();
  bool _showInlineCenterQueue = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(liveMapProvider.notifier).initialize();
    });
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _showLocationConsentDialog() async {
    final approved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konum Erişimi Onayı'),
        content: const Text(
          'Size en yakın hastaneleri, Kızılay kan merkezlerini ve aktif acil çağrıları gösterebilmek için konum izninize ihtiyacımız var.\n\n'
          'KVKK kapsamında açık adresiniz veya telefonunuz diğer kullanıcılarla paylaşılmaz.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Şimdi Değil'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Onayla ve İzin Ver'),
          ),
        ],
      ),
    );

    if (approved == true && mounted) {
      await ref.read(liveMapProvider.notifier).requestLocationWithConsent();
      final newCenter = ref.read(liveMapProvider).center;
      _mapController.move(newCenter, 13.0);
    }
  }

  void _openMarkerDetail(MapMarkerItem marker) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surfaceWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => MarkerDetailSheet(
        marker: marker,
        onCreateRequestHere: () {
          Navigator.of(ctx).pop();
          widget.onStartEmergencyRequest(
            presetLocation: marker.point,
            presetHospitalName: marker.title,
            presetArea: marker.approximateArea,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Riverpod select kullanımı ile yalnızca ilgili state parçaları değiştiğinde re-render.
    final isLoading = ref.watch(liveMapProvider.select((s) => s.isLoading));
    final permissionState =
        ref.watch(liveMapProvider.select((s) => s.permissionState));
    final activeFilter =
        ref.watch(liveMapProvider.select((s) => s.activeFilter));
    final markers = ref.watch(liveMapProvider.select((s) => s.markers));
    final center = ref.watch(liveMapProvider.select((s) => s.center));
    final userLocation =
        ref.watch(liveMapProvider.select((s) => s.userLocation));
    final hasMore = ref.watch(liveMapProvider.select((s) => s.hasMore));
    final isLoadingMore =
        ref.watch(liveMapProvider.select((s) => s.isLoadingMore));
    final feedbackMessage =
        ref.watch(liveMapProvider.select((s) => s.feedbackMessage));
    final crisisActive = ref.watch(crisisModeProvider.select((s) => s.isActive));
    final activeBuses = ref.watch(
      ministryCommandProvider.select(
        (s) => s.bloodBuses.where((b) => b.isActive).toList(),
      ),
    );

    if (isLoading && markers.isEmpty) {
      return const MapSkeletonView();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final mapHeight = (constraints.maxHeight * 0.48).clamp(220.0, 380.0);

        return RefreshIndicator(
          onRefresh: () =>
              ref.read(liveMapProvider.notifier).loadMarkers(forceRefresh: true),
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: LocationConsentBanner(
                  permissionState: permissionState,
                  onAllowLocation: _showLocationConsentDialog,
                  onOpenSettings: () =>
                      ref.read(liveMapProvider.notifier).openSettings(),
                ),
              ),
              if (feedbackMessage != null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.sm,
                      AppSpacing.md,
                      0,
                    ),
                    child: Material(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.sm + 4),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.info_outline,
                              color: AppTheme.warningAmber,
                              size: 20,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                feedbackMessage,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppTheme.darkNavy,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              SliverToBoxAdapter(
                child: _FilterChipBar(
                  activeFilter: activeFilter,
                  onSelected: (cat) =>
                      ref.read(liveMapProvider.notifier).setFilter(cat),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    0,
                    AppSpacing.md,
                    10,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Material(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          key: const Key('map_open_center_queue_btn'),
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => setState(
                            () => _showInlineCenterQueue =
                                !_showInlineCenterQueue,
                          ),
                          child: Container(
                            constraints: const BoxConstraints(
                              minHeight: AppSpacing.minTouchTarget,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: _showInlineCenterQueue
                                    ? AppTheme.primaryRed
                                    : const Color(0xFFF5B7BF),
                              ),
                              color: _showInlineCenterQueue
                                  ? const Color(0xFFFFF5F6)
                                  : Colors.white,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryRed.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Icons.confirmation_number_outlined,
                                    color: AppTheme.primaryRed,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Canlı Merkez Yoğunluğu & Online Sıra',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13.5,
                                          color: AppTheme.darkNavy,
                                        ),
                                      ),
                                      Text(
                                        'Anlık bekleme sürelerini gör ve tek dokunuşla online sıra al',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: AppTheme.slateMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  _showInlineCenterQueue
                                      ? Icons.keyboard_arrow_up_rounded
                                      : Icons.keyboard_arrow_down_rounded,
                                  color: AppTheme.primaryRed,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (_showInlineCenterQueue) ...[
                        const SizedBox(height: 10),
                        const CenterQueuePanel(),
                      ],
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                  child: RepaintBoundary(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: SizedBox(
                        height: mapHeight,
                        child: Stack(
                          children: [
                            FlutterMap(
                            mapController: _mapController,
                            options: MapOptions(
                              initialCenter: center,
                              initialZoom: 12.2,
                              minZoom: 5.0,
                              maxZoom: 18.0,
                            ),
                            children: [
                              TileLayer(
                                urlTemplate:
                                    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                userAgentPackageName:
                                    'com.akillikanbagisi.mobile',
                              ),
                              MarkerLayer(
                                markers: [
                                  if (userLocation != null)
                                    Marker(
                                      point: userLocation,
                                      width: 48,
                                      height: 48,
                                      child: const _UserLocationDot(),
                                    ),
                                  if (crisisActive)
                                    ...activeBuses.map(
                                      (bus) => Marker(
                                        point: bus.location,
                                        width: 52,
                                        height: 52,
                                        child: Tooltip(
                                          message:
                                              'Mobil Kan Otobüsü: ${bus.city} / ${bus.district}',
                                          child: Container(
                                            decoration: BoxDecoration(
                                              color: AppTheme.primaryRed,
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: Colors.white,
                                                width: 2.5,
                                              ),
                                              boxShadow: const [
                                                BoxShadow(
                                                  color: Color(0x44000000),
                                                  blurRadius: 6,
                                                ),
                                              ],
                                            ),
                                            child: const Icon(
                                              Icons.directions_bus,
                                              color: Colors.white,
                                              size: 22,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ...markers.map(
                                    (item) => Marker(
                                      point: item.point,
                                      width: 48,
                                      height: 48,
                                      child: _MapPinButton(
                                        item: item,
                                        onTap: () => _openMarkerDetail(item),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          Positioned(
                            right: AppSpacing.sm,
                            bottom: AppSpacing.sm,
                            child: Semantics(
                              button: true,
                              label: 'Konumuma Odaklan',
                              child: FloatingActionButton.small(
                                heroTag: 'focus_gps_btn',
                                backgroundColor: AppTheme.surfaceWhite,
                                foregroundColor: AppTheme.darkNavy,
                                onPressed: () {
                                  if (userLocation != null) {
                                    _mapController.move(userLocation, 13.5);
                                  } else {
                                    _showLocationConsentDialog();
                                  }
                                },
                                child: const Icon(Icons.my_location),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              ),
              if (crisisActive && activeBuses.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.md,
                      AppSpacing.md,
                      0,
                    ),
                    child: _CrisisMobileBusesPanel(
                      buses: activeBuses,
                      onFocusBus: (bus) => _mapController.move(bus.location, 13.5),
                    ),
                  ),
                ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.sm,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        crisisActive
                            ? 'Afet Öncelikli Toplama Noktaları & Çağrılar'
                            : 'Yakın Noktalar ve Acil Çağrılar',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        '${markers.length} kayıt',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
              if (markers.isEmpty)
                SliverToBoxAdapter(
                  child: EmptyStateCard(
                    icon: Icons.location_off_outlined,
                    title: 'Seçili Filtrede Nokta Bulunamadı',
                    description:
                        'Filtreyi sıfırlayarak tüm yakın hastaneleri, kan merkezlerini ve acil çağrıları görebilirsiniz.',
                    actionLabel: 'Tümünü Göster',
                    onAction: () =>
                        ref.read(liveMapProvider.notifier).setFilter(null),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                  sliver: SliverList.separated(
                    itemCount: markers.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) {
                      final item = markers[index];
                      return _MarkerListCard(
                        item: item,
                        onTap: () {
                          _mapController.move(item.point, 14.0);
                          _openMarkerDetail(item);
                        },
                      );
                    },
                  ),
                ),
              if (hasMore)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: OutlinedButton(
                      onPressed: isLoadingMore
                          ? null
                          : () => ref
                              .read(liveMapProvider.notifier)
                              .loadMoreMarkers(),
                      child: isLoadingMore
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Daha Fazla Göster'),
                    ),
                  ),
                ),
              const SliverToBoxAdapter(
                child: SizedBox(height: 88),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FilterChipBar extends StatelessWidget {
  const _FilterChipBar({
    required this.activeFilter,
    required this.onSelected,
  });

  final MapMarkerCategory? activeFilter;
  final ValueChanged<MapMarkerCategory?> onSelected;

  @override
  Widget build(BuildContext context) {
    final options = <(String, MapMarkerCategory?)>[
      ('Tümü', null),
      ('Acil Çağrılar', MapMarkerCategory.emergencyRequest),
      ('Hastaneler', MapMarkerCategory.hospital),
      ('Kan Merkezleri', MapMarkerCategory.bloodCenter),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 4,
      ),
      child: Row(
        children: options.map((opt) {
          final isSelected = activeFilter == opt.$2;
          return Padding(
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSpacing.minTouchTarget,
              ),
              child: ChoiceChip(
                label: Text(opt.$1),
                selected: isSelected,
                onSelected: (_) => onSelected(opt.$2),
                selectedColor: AppTheme.primaryRed,
                labelStyle: TextStyle(
                  color: isSelected ? Colors.white : AppTheme.darkNavy,
                  fontWeight: FontWeight.w600,
                ),
                backgroundColor: AppTheme.surfaceWhite,
                side: BorderSide(
                  color: isSelected ? AppTheme.primaryRed : AppTheme.borderLight,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _MapPinButton extends StatelessWidget {
  const _MapPinButton({
    required this.item,
    required this.onTap,
  });

  final MapMarkerItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (item.category) {
      MapMarkerCategory.emergencyRequest => (
          AppTheme.primaryRed,
          Icons.bloodtype
        ),
      MapMarkerCategory.bloodCenter => (
          const Color(0xFF0369A1),
          Icons.local_hospital_outlined
        ),
      MapMarkerCategory.hospital => (AppTheme.darkNavy, Icons.local_hospital),
    };

    return Semantics(
      button: true,
      label: '${item.categoryLabel}: ${item.title}',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Center(
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2.5),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
        ),
      ),
    );
  }
}

class _UserLocationDot extends StatelessWidget {
  const _UserLocationDot();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          color: const Color(0xFF2563EB),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: const [
            BoxShadow(
              color: Color(0x442563EB),
              blurRadius: 8,
            ),
          ],
        ),
      ),
    );
  }
}

class _MarkerListCard extends StatelessWidget {
  const _MarkerListCard({
    required this.item,
    required this.onTap,
  });

  final MapMarkerItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isEmergency = item.category == MapMarkerCategory.emergencyRequest;

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSpacing.minTouchTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: (isEmergency ? AppTheme.primaryRed : AppTheme.darkNavy)
                        .withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: isEmergency && item.bloodGroup != null
                        ? Text(
                            item.bloodGroup!,
                            style: const TextStyle(
                              color: AppTheme.primaryRed,
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          )
                        : Icon(
                            item.category == MapMarkerCategory.bloodCenter
                                ? Icons.water_drop_outlined
                                : Icons.local_hospital,
                            color: AppTheme.darkNavy,
                          ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: Theme.of(context).textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        item.approximateArea,
                        style: Theme.of(context).textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                if (item.distanceKm != null)
                  Text(
                    '${item.distanceKm!.toStringAsFixed(1)} km',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppTheme.darkNavy,
                      fontSize: 13,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CrisisMobileBusesPanel extends StatelessWidget {
  const _CrisisMobileBusesPanel({
    required this.buses,
    required this.onFocusBus,
  });

  final List<BloodBusUnit> buses;
  final ValueChanged<BloodBusUnit> onFocusBus;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('map_crisis_mobile_buses_panel'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF5F6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.primaryRed, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.directions_bus_filled, color: AppTheme.primaryRed),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Afet Modu: Öncelikli Mobil Kan Otobüsleri',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                    color: AppTheme.primaryRedDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final bus in buses)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => onFocusBus(bus),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFF5B7BF)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.directions_bus_outlined,
                        size: 18,
                        color: AppTheme.primaryRed,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${bus.plateCode} • ${bus.city} / ${bus.district} (${bus.routeNote})',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.darkNavy,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.my_location,
                        size: 16,
                        color: AppTheme.primaryRed,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
