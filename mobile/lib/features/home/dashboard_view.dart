import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../core/theme/app_theme.dart';
import '../auth/providers/auth_provider.dart';
import '../blood_bank/providers/blood_bank_provider.dart';
import '../blood_bank/widgets/appointment_booking_sheet.dart';
import '../donor/providers/donor_provider.dart';
import '../eligibility/providers/eligibility_provider.dart';
import '../eligibility/widgets/eligibility_assistant_sheet.dart';
import '../eligibility/widgets/pre_donation_screening_sheet.dart';
import '../map/models/map_marker_item.dart';
import '../map/providers/map_provider.dart';
import '../map/widgets/marker_detail_sheet.dart';
import '../ministry/models/crisis_mode_models.dart';
import '../ministry/models/ministry_models.dart';
import '../ministry/providers/crisis_mode_provider.dart';
import '../ministry/providers/ministry_provider.dart';
import 'widgets/brand_art.dart';

const _redGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFFD9112F), Color(0xFF7A0819)],
);

BoxDecoration _panel([double radius = 18]) => BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: const [
        BoxShadow(
            color: Color(0x123D0A14), blurRadius: 10, offset: Offset(0, 4)),
      ],
    );

/// Ana sayfa: karşılama alanı, harita, yakındaki merkezler ve hızlı kartlar.
class DashboardView extends ConsumerStatefulWidget {
  const DashboardView({
    super.key,
    required this.query,
    required this.onShowCenters,
    required this.onShowHistory,
    required this.onShowBloodStock,
    required this.onShowHealthRecord,
    this.onShowCampaigns,
    required this.onStartRequest,
  });

  final String query;
  final VoidCallback onShowCenters;
  final VoidCallback onShowHistory;
  final VoidCallback onShowBloodStock;
  final VoidCallback onShowHealthRecord;
  final VoidCallback? onShowCampaigns;
  final void Function({
    LatLng? presetLocation,
    String? presetHospitalName,
    String? presetArea,
  }) onStartRequest;

  @override
  ConsumerState<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends ConsumerState<DashboardView> {
  final MapController _map = MapController();
  bool _mapReady = false;

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  Future<void> _locate() async {
    final approved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konum Erişimi Onayı'),
        content: const Text(
            'Size en yakın kan merkezlerini gösterebilmek için konum izninize ihtiyacımız var. '
            'Açık adresiniz diğer kullanıcılarla paylaşılmaz.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Şimdi Değil')),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('İzin Ver')),
        ],
      ),
    );
    if (approved != true || !mounted) return;
    await ref.read(liveMapProvider.notifier).requestLocationWithConsent();
    if (!mounted) return;
    final message = ref.read(liveMapProvider).feedbackMessage;
    if (message != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  void _openDetail(MapMarkerItem item) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => MarkerDetailSheet(
        marker: item,
        onCreateRequestHere: () {
          Navigator.pop(ctx);
          widget.onStartRequest(
            presetLocation: item.point,
            presetHospitalName: item.title,
            presetArea: item.approximateArea,
          );
        },
      ),
    );
  }

  Future<void> _appointment(MapMarkerItem item) async {
    final booked = await startDonationAppointmentFlow(
      context,
      ref,
      centerName: item.title,
      approximateArea: item.approximateArea,
      distanceKm: item.distanceKm,
      centerLatitude: item.latitude,
      centerLongitude: item.longitude,
      onNavigateToActiveAppointment: widget.onShowHistory,
    );
    if (booked == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.successGreen,
        content: Text(
          'Randevunuz oluşturuldu (${booked.code}): ${booked.centerName} • ${booked.timeSlot} (${booked.status.label})',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(liveMapProvider);
    final user = ref.watch(authProvider.select((s) => s.user));
    final donorProfile =
        ref.watch(donorDashboardProvider.select((s) => s.profile));
    final history = ref.watch(donorDashboardProvider.select((s) => s.history));
    final criticalStockCount = ref.watch(
      bloodBankProvider.select((s) => s.criticalCount),
    );
    final activeAppointmentCount = ref.watch(
      bloodBankProvider.select((s) => s.activeAppointments.length),
    );
    final screening = ref.watch(medicalEligibilityProvider);
    final eligibility = screening.evaluate();
    final crisis = ref.watch(crisisModeProvider);
    final activeBuses = ref.watch(
      ministryCommandProvider.select(
        (s) => s.bloodBuses.where((b) => b.isActive).toList(),
      ),
    );

    ref.listen(liveMapProvider.select((s) => s.center), (_, next) {
      if (_mapReady) _map.move(next, 12);
    });

    final q = widget.query.trim().toLowerCase();
    final centers = state.markers
        .where((m) => m.category != MapMarkerCategory.emergencyRequest)
        .where((m) =>
            q.isEmpty ||
            '${m.title} ${m.approximateArea}'.toLowerCase().contains(q))
        .toList()
      ..sort((a, b) {
        if (a.category != b.category) {
          return a.category == MapMarkerCategory.bloodCenter ? -1 : 1;
        }
        return (a.distanceKm ?? 0).compareTo(b.distanceKm ?? 0);
      });

    final lastDate = history.isEmpty ? null : history.first.donatedAt;
    final lastText = lastDate == null
        ? 'Henüz bağış kaydı yok'
        : 'Son bağışınız: ${lastDate.day.toString().padLeft(2, '0')}.'
            '${lastDate.month.toString().padLeft(2, '0')}.${lastDate.year}';

    return LayoutBuilder(builder: (context, box) {
      final wide = box.maxWidth >= 880;

      final main = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _mapPanel(state, centers),
          const SizedBox(height: 20),
          Row(
            children: [
              const Icon(Icons.location_on, color: AppTheme.primaryRed),
              const SizedBox(width: 8),
              const Expanded(
                child: Text('Yakındaki Kan Merkezleri',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              ),
              TextButton(
                  onPressed: widget.onShowCenters,
                  child: const Text('Tümünü Gör')),
            ],
          ),
          const SizedBox(height: 8),
          if (state.isLoading && centers.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (centers.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: _panel(),
              child: const Text(
                  'Eşleşen merkez bulunamadı. Aramayı değiştirin veya "Tümünü Gör" ekranında filtreyi "Tümü" yapın.'),
            )
          else
            for (final item in centers.take(3))
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _CenterRow(
                  item: item,
                  onTap: () => _openDetail(item),
                  onAppointment: () => _appointment(item),
                ),
              ),
        ],
      );

      final side = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _donateCard(),
          if (widget.onShowCampaigns != null) ...[
            const SizedBox(height: 12),
            _InfoTile(
              icon: Icons.groups_rounded,
              title: 'Üniversite & Kurum Kampanyaları',
              subtitle: 'Kurum koduyla katıl, liderlik tablosu & kan otobüsü',
              onTap: widget.onShowCampaigns!,
            ),
          ],
          const SizedBox(height: 12),
          _InfoTile(
            icon: Icons.psychology_alt_outlined,
            title: 'Akıllı Uygunluk Asistanı',
            subtitle: 'Antibiyotik, dövme, diş tedavisi — anında soru sor',
            onTap: () => showEligibilityAssistantSheet(context),
          ),
          const SizedBox(height: 12),
          _InfoTile(
            icon: Icons.history,
            title: 'Bağış Geçmişim',
            subtitle: lastText,
            onTap: widget.onShowHistory,
          ),
          const SizedBox(height: 12),
          _InfoTile(
            icon: Icons.menu_book_outlined,
            title: 'Bağış Rehberi & İhtiyaç',
            subtitle:
                '$criticalStockCount kan grubunda acil ihtiyaç • Uyumluluk & Rehber',
            onTap: widget.onShowBloodStock,
          ),
          const SizedBox(height: 12),
          _InfoTile(
            icon: Icons.health_and_safety_outlined,
            title: 'Sağlık Dosyam & Tahliller',
            subtitle: 'Hemogram, seroloji ve Acil Durum Kartı (ICE)',
            onTap: widget.onShowHealthRecord,
          ),
          const SizedBox(height: 16),
          _hopeCard(),
        ],
      );

      // Harita kaydırınca yok edilmesin diye ListView yerine tek parça kaydırma.
      return SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(wide ? 24 : 14, 4, wide ? 24 : 14, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (crisis.isActive) ...[
              _crisisPriorityPointsCard(crisis, activeBuses, centers),
              const SizedBox(height: 14),
            ],
            _personalHealthBar(
              name: user?.fullName ?? donorProfile?.donorName ?? 'Bağışçı',
              bloodGroup: user?.bloodGroup ?? donorProfile?.bloodGroup ?? '0-',
              eligibilityLabel: screening.isScreened
                  ? eligibility.status.label
                  : 'Tarama Bekleniyor',
              canDonate: eligibility.canDonate,
              totalDonations: donorProfile?.totalDonations ?? history.length,
              activeAppointments: activeAppointmentCount,
            ),
            const SizedBox(height: 14),
            _hero(box.maxWidth),
            const SizedBox(height: 16),
            _quickServicesGrid(box.maxWidth),
            const SizedBox(height: 18),
            if (wide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: main),
                  const SizedBox(width: 20),
                  SizedBox(width: 320, child: side),
                ],
              )
            else ...[
              main,
              const SizedBox(height: 8),
              side,
            ],
            const SizedBox(height: 20),
            _trustStrip(),
          ],
        ),
      );
    });
  }

  Widget _crisisPriorityPointsCard(
    CrisisModeState crisis,
    List<BloodBusUnit> activeBuses,
    List<MapMarkerItem> centers,
  ) {
    return Container(
      key: const Key('dashboard_crisis_priority_card'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF5F6),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.primaryRed, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.directions_bus_filled_outlined,
                color: AppTheme.primaryRed,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Afet Modu: Öncelikli Kan Toplama Noktaları & Mobil Otobüsler (${crisis.affectedRegion})',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                    color: AppTheme.primaryRedDark,
                  ),
                ),
              ),
              TextButton(
                onPressed: widget.onShowCenters,
                child: const Text('Haritada Gör'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final bus in activeBuses.take(3))
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFF5B7BF)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.directions_bus,
                        size: 16,
                        color: AppTheme.primaryRed,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${bus.city} / ${bus.district} (${bus.plateCode})',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.darkNavy,
                        ),
                      ),
                    ],
                  ),
                ),
              for (final center in centers.take(2))
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFF5B7BF)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.local_hospital_outlined,
                        size: 16,
                        color: AppTheme.primaryRed,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        center.title,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.darkNavy,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _personalHealthBar({
    required String name,
    required String bloodGroup,
    required String eligibilityLabel,
    required bool canDonate,
    required int totalDonations,
    required int activeAppointments,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _panel(18),
      child: Wrap(
        spacing: 14,
        runSpacing: 12,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: const Color(0xFFFDECEE),
                child: Text(
                  bloodGroup,
                  style: const TextStyle(
                    color: AppTheme.primaryRed,
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hoş geldiniz, $name',
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.darkNavy,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        canDonate
                            ? Icons.verified_outlined
                            : Icons.gpp_bad_outlined,
                        size: 15,
                        color: canDonate
                            ? AppTheme.successGreen
                            : AppTheme.primaryRedDark,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        eligibilityLabel,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: canDonate
                              ? AppTheme.successGreen
                              : AppTheme.primaryRedDark,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _miniMetricChip(
                Icons.favorite_outline,
                '$totalDonations Bağış (${totalDonations * 3} Hayat)',
              ),
              _miniMetricChip(
                Icons.event_available_outlined,
                '$activeAppointments Aktif Randevu',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniMetricChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF7F9),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.borderLight),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppTheme.primaryRed),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppTheme.darkNavy,
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickServicesGrid(double maxWidth) {
    final actions = <({
      IconData icon,
      String title,
      String subtitle,
      VoidCallback onTap,
    })>[
      (
        icon: Icons.emergency_share,
        title: 'Acil Kan Talebi',
        subtitle: '3 adımda çağrı aç',
        onTap: () => widget.onStartRequest(),
      ),
      (
        icon: Icons.health_and_safety_outlined,
        title: 'Sağlık Dosyam',
        subtitle: 'Tahlil & Acil Kart',
        onTap: widget.onShowHealthRecord,
      ),
      (
        icon: Icons.menu_book_outlined,
        title: 'Bağış Rehberi',
        subtitle: 'İhtiyaç & uyumluluk',
        onTap: widget.onShowBloodStock,
      ),
      (
        icon: Icons.medical_services_outlined,
        title: 'Uygunluk Testi',
        subtitle: 'Tıbbi ön tarama',
        onTap: () => showPreDonationScreeningSheet(
          context,
          ref,
          actionTitle: 'Tıbbi Uygunluk ve Kronik Hastalık Taraması',
          confirmLabel: 'Tıbbi Beyanımı Kaydet',
        ),
      ),
      (
        icon: Icons.place_outlined,
        title: 'Kan Merkezleri',
        subtitle: 'Harita & randevu',
        onTap: widget.onShowCenters,
      ),
      (
        icon: Icons.assignment_outlined,
        title: 'Bağış Geçmişim',
        subtitle: 'Rozet & geri sayım',
        onTap: widget.onShowHistory,
      ),
    ];

    final cols = maxWidth >= 1000
        ? 6
        : maxWidth >= 600
            ? 3
            : 2;
    final tileWidth = (maxWidth - (cols - 1) * 10) / cols;

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final act in actions)
          SizedBox(
            width: tileWidth,
            child: Container(
              decoration: _panel(16),
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: act.onTap,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFDECEE),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            act.icon,
                            color: AppTheme.primaryRed,
                            size: 20,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          act.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                            color: AppTheme.darkNavy,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          act.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppTheme.slateMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _hero(double width) {
    final compact = width < 700;
    final text = Padding(
      padding: EdgeInsets.all(compact ? 20 : 36),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            const TextSpan(
              text: 'Akıllı Kan Bağışı ile\n',
              children: [
                TextSpan(
                    text: 'Hayat Kurtarın!',
                    style: TextStyle(color: AppTheme.primaryRed)),
              ],
            ),
            style: TextStyle(
                fontSize: compact ? 27 : 40,
                height: 1.1,
                fontWeight: FontWeight.w900,
                color: AppTheme.darkNavy),
          ),
          const SizedBox(height: 14),
          Text(
            'Size en yakın kan merkezini bulun,\nkan bağışı yapın, hayatlara umut olun.',
            style: TextStyle(
                fontSize: compact ? 14 : 17,
                height: 1.45,
                color: AppTheme.slateMuted),
          ),
          const SizedBox(height: 22),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ElevatedButton.icon(
                onPressed: widget.onShowCenters,
                style: ElevatedButton.styleFrom(shape: const StadiumBorder()),
                icon: const Icon(Icons.water_drop, size: 20),
                label: const Text('Kan Merkezi Bul'),
              ),
              OutlinedButton.icon(
                onPressed: () => widget.onStartRequest(),
                style: OutlinedButton.styleFrom(
                  shape: const StadiumBorder(),
                  backgroundColor: Colors.white,
                  foregroundColor: AppTheme.primaryRed,
                  side: const BorderSide(color: AppTheme.primaryRed),
                ),
                icon: const Icon(Icons.emergency_share, size: 20),
                label: const Text('Acil Kan Talebi'),
              ),
            ],
          ),
        ],
      ),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
              colors: [Colors.white, Color(0xFFFFF0F1), Color(0xFFF6C9CF)]),
        ),
        child: Stack(
          children: [
            if (!compact)
              const Positioned.fill(
                  child: CustomPaint(painter: HeroArtPainter())),
            SizedBox(width: double.infinity, child: text),
          ],
        ),
      ),
    );
  }

  Widget _mapPanel(LiveMapState state, List<MapMarkerItem> centers) {
    final nearest = centers.isEmpty ? null : centers.first;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: _panel(),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 0, 0, 6),
            child: Row(
              children: [
                const Icon(Icons.location_on, color: AppTheme.primaryRed),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text('En Yakın Kan Merkezleri',
                      style:
                          TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                ),
                TextButton.icon(
                  onPressed: _locate,
                  icon: const Icon(Icons.place_outlined, size: 18),
                  label: Text(state.userLocation == null
                      ? 'Konumumu Kullan'
                      : 'Konumunuz alındı'),
                ),
              ],
            ),
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              height: 280,
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _map,
                    options: MapOptions(
                      initialCenter: state.center,
                      initialZoom: 11,
                      minZoom: 5,
                      maxZoom: 18,
                      // Sayfa kaydırması harita tarafından yakalanmasın.
                      interactionOptions: const InteractionOptions(
                        flags: InteractiveFlag.drag |
                            InteractiveFlag.pinchZoom |
                            InteractiveFlag.doubleTapZoom,
                      ),
                      onMapReady: () => _mapReady = true,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.akillikanbagisi.mobile',
                      ),
                      MarkerLayer(
                        markers: [
                          if (state.userLocation != null)
                            Marker(
                              point: state.userLocation!,
                              width: 20,
                              height: 20,
                              child: const DecoratedBox(
                                decoration: BoxDecoration(
                                  color: Color(0xFF2563EB),
                                  shape: BoxShape.circle,
                                  border: Border.fromBorderSide(BorderSide(
                                      color: Colors.white, width: 3)),
                                ),
                              ),
                            ),
                          for (final item in centers)
                            Marker(
                              point: item.point,
                              width: 52,
                              height: 52,
                              child: IconButton(
                                tooltip: item.title,
                                padding: EdgeInsets.zero,
                                onPressed: () => _openDetail(item),
                                icon: Icon(Icons.location_on,
                                    size: item.id == nearest?.id ? 46 : 36,
                                    color: AppTheme.primaryRed,
                                    shadows: const [
                                      Shadow(color: Colors.white, blurRadius: 8)
                                    ]),
                              ),
                            ),
                        ],
                      ),
                      const SimpleAttributionWidget(
                          source: Text('OpenStreetMap katkıcıları')),
                    ],
                  ),
                  if (nearest != null)
                    Positioned(
                      top: 10,
                      right: 10,
                      child: Container(
                        width: 190,
                        padding: const EdgeInsets.all(12),
                        decoration: _panel(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(nearest.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700, fontSize: 13)),
                            if (nearest.distanceKm != null)
                              Text(
                                  '${nearest.distanceKm!.toStringAsFixed(1)} km',
                                  style: const TextStyle(
                                      color: AppTheme.primaryRed,
                                      fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    ),
                  Positioned(
                    left: 10,
                    top: 10,
                    child: Column(
                      children: [
                        _mapButton(Icons.add, 'Yakınlaştır', () => _zoom(1)),
                        const SizedBox(height: 4),
                        _mapButton(Icons.remove, 'Uzaklaştır', () => _zoom(-1)),
                      ],
                    ),
                  ),
                  Positioned(
                    right: 10,
                    bottom: 24,
                    child:
                        _mapButton(Icons.my_location, 'Konumuma odaklan', () {
                      final me = state.userLocation;
                      if (me == null) {
                        _locate();
                      } else if (_mapReady) {
                        _map.move(me, 13);
                      }
                    }),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _zoom(double delta) {
    if (!_mapReady) return;
    _map.move(_map.camera.center, (_map.camera.zoom + delta).clamp(5.0, 18.0));
  }

  Widget _mapButton(IconData icon, String tooltip, VoidCallback onPressed) =>
      Material(
        color: Colors.white,
        elevation: 3,
        borderRadius: BorderRadius.circular(10),
        child: IconButton(
            tooltip: tooltip, onPressed: onPressed, icon: Icon(icon)),
      );

  Widget _donateCard() => Material(
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: const BoxDecoration(gradient: _redGradient),
          child: InkWell(
            onTap: widget.onShowCenters,
            child: const Padding(
              padding: EdgeInsets.all(20),
              child: Row(
                children: [
                  Icon(Icons.water_drop, color: Colors.white, size: 40),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Kan Bağışı Yap',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                fontWeight: FontWeight.w800)),
                        SizedBox(height: 4),
                        Text('Size en yakın merkezi seçin.',
                            style: TextStyle(color: Colors.white, height: 1.3)),
                      ],
                    ),
                  ),
                  CircleAvatar(
                    backgroundColor: Colors.white,
                    child:
                        Icon(Icons.arrow_forward, color: AppTheme.primaryRed),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

  Widget _hopeCard() => ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Container(
          constraints: const BoxConstraints(minHeight: 200),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF3A0610), Color(0xFF8E0B20)]),
          ),
          child: const CustomPaint(
            painter: DropArtPainter(),
            child: Padding(
              padding: EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 30),
                  Text('Kan Bağışla,\nUmut Ol',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          height: 1.15,
                          fontWeight: FontWeight.w900)),
                  SizedBox(height: 14),
                  Text('Unutma, her bağış\nbir hayat demek!',
                      style: TextStyle(color: Colors.white, height: 1.4)),
                ],
              ),
            ),
          ),
        ),
      );

  Widget _trustStrip() {
    Widget item(IconData icon, String title, String body) => SizedBox(
          width: 250,
          child: Row(
            children: [
              Icon(icon, color: AppTheme.primaryRed, size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(body,
                        style: const TextStyle(
                            fontSize: 12, color: AppTheme.slateMuted)),
                  ],
                ),
              ),
            ],
          ),
        );

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _panel(),
      child: Wrap(
        spacing: 24,
        runSpacing: 16,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          item(Icons.verified_user_outlined, 'Gizlilik Odaklı',
              'Bilgileriniz onayınızla paylaşılır.'),
          item(Icons.bolt_outlined, 'Hızlı Talep', '3 adımda acil çağrı.'),
          item(Icons.favorite_outline, 'Hayat Kurtarma',
              'Birlikte daha güçlüyüz.'),
          const Text('İyilik Paylaştıkça Çoğalır ♥',
              style: TextStyle(
                  fontSize: 18,
                  fontStyle: FontStyle.italic,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primaryRed)),
        ],
      ),
    );
  }
}

class _CenterRow extends StatelessWidget {
  const _CenterRow({
    required this.item,
    required this.onTap,
    required this.onAppointment,
  });

  final MapMarkerItem item;
  final VoidCallback onTap;
  final VoidCallback onAppointment;

  @override
  Widget build(BuildContext context) {
    final isCenter = item.category == MapMarkerCategory.bloodCenter;

    final info = Row(
      children: [
        CircleAvatar(
          radius: 24,
          backgroundColor: const Color(0xFFFDECEE),
          child: Icon(isCenter ? Icons.water_drop : Icons.local_hospital,
              color: AppTheme.primaryRed),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(
                [
                  item.approximateArea,
                  if (item.distanceKm != null)
                    '${item.distanceKm!.toStringAsFixed(1)} km',
                ].join(', '),
                style:
                    const TextStyle(fontSize: 12.5, color: AppTheme.slateMuted),
              ),
            ],
          ),
        ),
      ],
    );

    // Hastanelerde bağış randevusu yerine detay açılır.
    final button = ElevatedButton(
      onPressed: isCenter ? onAppointment : onTap,
      style: ElevatedButton.styleFrom(shape: const StadiumBorder()),
      child: Text(isCenter ? 'Randevu Al' : 'Detaylar'),
    );

    return Container(
      decoration: _panel(16),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: LayoutBuilder(
              builder: (context, box) => box.maxWidth < 480
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [info, const SizedBox(height: 8), button],
                    )
                  : Row(
                      children: [
                        Expanded(child: info),
                        const SizedBox(width: 12),
                        button,
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: _panel(),
      child: Material(
        type: MaterialType.transparency,
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          leading: Icon(icon, color: AppTheme.slateMuted, size: 30),
          title:
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(subtitle),
          trailing: onTap == null ? null : const Icon(Icons.arrow_forward),
          onTap: onTap,
        ),
      ),
    );
  }
}
