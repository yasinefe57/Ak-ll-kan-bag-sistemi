import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/empty_state_card.dart';
import '../../../core/widgets/skeleton_screen.dart';
import '../data/map_models.dart';
import 'map_provider.dart';

class LiveMapScreen extends ConsumerStatefulWidget {
  const LiveMapScreen({super.key});

  @override
  ConsumerState<LiveMapScreen> createState() => _LiveMapScreenState();
}

class _LiveMapScreenState extends ConsumerState<LiveMapScreen> {
  final MapController _mapController = MapController();

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(mapProvider.notifier).initializeLocationAndLoad(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mapState = ref.watch(mapProvider);
    final center = LatLng(mapState.latitude, mapState.longitude);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Canlı Harita'),
        actions: [
          IconButton(
            tooltip: 'Konumumu Yenile',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: () {
              ref.read(mapProvider.notifier).initializeLocationAndLoad();
            },
            icon: const Icon(Icons.my_location),
          ),
        ],
      ),
      body: Column(
        children: [
          _FilterBar(
            selectedFilter: mapState.selectedFilter,
            onSelected: (filter) {
              ref.read(mapProvider.notifier).setFilter(filter);
            },
          ),
          if (mapState.errorMessage != null)
            Container(
              width: double.infinity,
              color: AppColors.warning.withValues(alpha: 0.12),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Text(
                mapState.errorMessage!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.secondary,
                      fontWeight: FontWeight.w500,
                    ),
              ),
            ),
          Expanded(
            flex: 5,
            child: mapState.isLoading
                ? const Padding(
                    padding: EdgeInsets.all(AppSpacing.md),
                    child: SkeletonList(itemCount: 3),
                  )
                : FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: center,
                      initialZoom: 13.5,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.akillikanbagisi.app',
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: center,
                            width: 48,
                            height: 48,
                            child: const Icon(
                              Icons.person_pin_circle,
                              color: AppColors.secondary,
                              size: 36,
                            ),
                          ),
                          ...mapState.markers.map(
                            (item) => Marker(
                              point: LatLng(item.latitude, item.longitude),
                              width: 48,
                              height: 48,
                              child: Semantics(
                                button: true,
                                label: item.title,
                                child: InkWell(
                                  onTap: () {
                                    ref
                                        .read(mapProvider.notifier)
                                        .selectMarker(item);
                                    _mapController.move(
                                      LatLng(item.latitude, item.longitude),
                                      14.5,
                                    );
                                  },
                                  child: _MarkerPin(type: item.type),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
          ),
          Expanded(
            flex: 4,
            child: _NearbyListSection(
              mapState: mapState,
              onSelectMarker: (item) {
                ref.read(mapProvider.notifier).selectMarker(item);
                _mapController.move(LatLng(item.latitude, item.longitude), 14.5);
              },
              onLoadMore: () => ref.read(mapProvider.notifier).loadMarkers(),
              onRefresh: () =>
                  ref.read(mapProvider.notifier).loadMarkers(refresh: true),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.selectedFilter,
    required this.onSelected,
  });

  final MapPointType? selectedFilter;
  final ValueChanged<MapPointType?> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          _buildChip('Tümü', null),
          const SizedBox(width: AppSpacing.sm),
          _buildChip('Hastaneler', MapPointType.hospital),
          const SizedBox(width: AppSpacing.sm),
          _buildChip('Kan Merkezleri', MapPointType.bloodCenter),
          const SizedBox(width: AppSpacing.sm),
          _buildChip('Acil Çağrılar', MapPointType.emergencyCall),
        ],
      ),
    );
  }

  Widget _buildChip(String label, MapPointType? type) {
    final isSelected = selectedFilter == type;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: AppColors.primary.withValues(alpha: 0.15),
      labelStyle: TextStyle(
        color: isSelected ? AppColors.primary : AppColors.secondary,
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
      ),
      onSelected: (_) => onSelected(type),
    );
  }
}

class _MarkerPin extends StatelessWidget {
  const _MarkerPin({required this.type});

  final MapPointType type;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (type) {
      MapPointType.hospital => (Icons.local_hospital, AppColors.secondary),
      MapPointType.bloodCenter => (Icons.bloodtype, AppColors.info),
      MapPointType.emergencyCall => (Icons.emergency, AppColors.primary),
    };

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 2),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Icon(icon, color: color, size: 22),
    );
  }
}

class _NearbyListSection extends StatelessWidget {
  const _NearbyListSection({
    required this.mapState,
    required this.onSelectMarker,
    required this.onLoadMore,
    required this.onRefresh,
  });

  final MapState mapState;
  final ValueChanged<MapMarkerItem> onSelectMarker;
  final VoidCallback onLoadMore;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    if (mapState.isLoading) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.md),
        child: SkeletonList(itemCount: 3),
      );
    }

    if (mapState.markers.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: EmptyStateCard(
          icon: Icons.location_off_outlined,
          title: 'Yakında Nokta Bulunamadı',
          description:
              'Seçili filtreye uygun hastane, kan merkezi veya acil çağrı bulunamadı.',
          actionLabel: 'Yenile',
          onAction: onRefresh,
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: mapState.markers.length + (mapState.hasMore ? 1 : 0),
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) {
        if (index >= mapState.markers.length) {
          return SizedBox(
            height: 48,
            child: OutlinedButton(
              onPressed: mapState.isLoadingMore ? null : onLoadMore,
              child: mapState.isLoadingMore
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Daha Fazla Yükle'),
            ),
          );
        }

        final item = mapState.markers[index];
        final isSelected = mapState.selectedMarker?.id == item.id;
        return Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: isSelected ? AppColors.primary : AppColors.border,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: ListTile(
            minVerticalPadding: AppSpacing.sm,
            leading: _MarkerPin(type: item.type),
            title: Text(
              item.title,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              item.approximateArea != null
                  ? '${item.subtitle} • ${item.approximateArea}'
                  : item.subtitle,
            ),
            trailing: item.distanceKm != null
                ? Text(
                    '${item.distanceKm!.toStringAsFixed(1)} km',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.secondary,
                    ),
                  )
                : null,
            onTap: () => onSelectMarker(item),
          ),
        );
      },
    );
  }
}
