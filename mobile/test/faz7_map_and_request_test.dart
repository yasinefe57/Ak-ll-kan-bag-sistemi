import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import 'package:akilli_kan_bagisi/core/cache/local_cache.dart';
import 'package:akilli_kan_bagisi/features/map/models/map_marker_item.dart';
import 'package:akilli_kan_bagisi/features/map/repositories/map_repository.dart';
import 'package:akilli_kan_bagisi/features/map/services/location_service.dart';
import 'package:akilli_kan_bagisi/features/request/models/blood_request_model.dart';
import 'package:akilli_kan_bagisi/features/request/providers/emergency_request_provider.dart';
import 'package:akilli_kan_bagisi/features/request/repositories/blood_request_repository.dart';

void main() {
  group('Faz 7 — Yerel Önbellekleme (LocalCache)', () {
    test('TTL süresi dolmadan önbellekten veri döner, dolunca null döner', () {
      final cache = LocalCache<String>(defaultTtl: const Duration(minutes: 2));
      final t0 = DateTime(2026, 12, 19, 10, 0);

      cache.set('k1', 'deger', now: t0);
      expect(cache.get('k1', now: t0.add(const Duration(minutes: 1))), 'deger');
      expect(cache.get('k1', now: t0.add(const Duration(minutes: 3))), isNull);
    });
  });

  group('Faz 7 — Harita Sayfalama ve KVKK Veri Minimizasyonu', () {
    test('MapRepository sayfalı (paginated) sonuç döndürür', () async {
      final repo = MapRepository(
        dio: Dio(BaseOptions(baseUrl: 'http://127.0.0.1:1')),
      );

      final page1 = await repo.fetchNearbyMarkers(
        center: const LatLng(41.0082, 28.9784),
        page: 1,
        pageSize: 4,
      );
      final page2 = await repo.fetchNearbyMarkers(
        center: const LatLng(41.0082, 28.9784),
        page: 2,
        pageSize: 4,
      );

      expect(page1.items.length, 4);
      expect(page1.hasMore, isTrue);
      expect(page2.items.isNotEmpty, isTrue);
      expect(
        page1.items.every((m) => m.approximateArea.isNotEmpty),
        isTrue,
      );

      final hospitalsOnly = await repo.fetchNearbyMarkers(
        center: const LatLng(41.0082, 28.9784),
        categoryFilter: MapMarkerCategory.hospital,
        page: 1,
        pageSize: 6,
      );
      expect(
        hospitalsOnly.items
            .every((m) => m.category == MapMarkerCategory.hospital),
        isTrue,
      );
    });
  });

  group('Faz 7 — 3 Adımda Acil Kan Talebi Akışı', () {
    test('En fazla 3 adımda talep oluşturma akışı tamamlanır', () async {
      BloodRequestItem? createdCallbackItem;
      final repo = BloodRequestRepository(
        dio: Dio(BaseOptions(baseUrl: 'http://127.0.0.1:1')),
      );
      final notifier = EmergencyRequestWizardNotifier(
        repository: repo,
        locationService: LocationService(),
        onRequestCreated: (item) => createdCallbackItem = item,
      );

      // Adım 1: Kan grubu ve aciliyet seçimi
      expect(notifier.state.currentStep, 0);
      notifier.selectBloodGroup('A-');
      notifier.selectUrgency(RequestUrgency.critical);
      notifier.setUnitsNeeded(2);
      notifier.nextStep();

      // Adım 2: Konum doğrulama
      expect(notifier.state.currentStep, 1);
      notifier.setLocationFromMap(
        const LatLng(41.0186, 28.9344),
        hospitalName: 'İstanbul Tıp Fakültesi Hastanesi',
        approximateArea: 'Fatih / Çapa Bölgesi',
      );
      notifier.nextStep();

      // Adım 3: Onay ve acil çağrıyı başlatma
      expect(notifier.state.currentStep, 2);
      final created = await notifier.submitEmergencyRequest();

      expect(created, isNotNull);
      expect(createdCallbackItem, isNotNull);
      expect(created!.bloodGroup, 'A-');
      expect(created.unitsNeeded, 2);
      expect(created.urgency, RequestUrgency.critical);
      expect(created.hospitalName, 'İstanbul Tıp Fakültesi Hastanesi');
    });
  });
}
