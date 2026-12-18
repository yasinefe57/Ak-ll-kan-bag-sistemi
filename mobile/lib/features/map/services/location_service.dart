import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// GPS izin durumları.
enum LocationPermissionState {
  unknown,
  granted,
  denied,
  deniedForever,
  serviceDisabled,
}

/// Konum alma sonucu ve kullanıcı dostu Türkçe mesaj.
class LocationResult {
  const LocationResult({
    required this.permissionState,
    this.position,
    this.message,
  });

  final LocationPermissionState permissionState;
  final LatLng? position;
  final String? message;

  bool get isSuccess =>
      permissionState == LocationPermissionState.granted && position != null;
}

/// `geolocator 13.0.1` ile GPS konum alma ve izin yönetimi servisi.
class LocationService {
  /// Varsayılan yedek merkez koordinatı (İstanbul).
  static const LatLng defaultCenter = LatLng(41.0082, 28.9784);

  /// Mevcut konum izni durumunu kontrol eder (izin istemeden).
  Future<LocationPermissionState> checkPermissionStatus() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return LocationPermissionState.serviceDisabled;
    }

    final permission = await Geolocator.checkPermission();
    return _mapPermission(permission);
  }

  /// Açık rıza sonrası konum izni ister ve güncel GPS koordinatını alır.
  Future<LocationResult> requestAndGetCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const LocationResult(
          permissionState: LocationPermissionState.serviceDisabled,
          message:
              'Konum servisiniz kapalı görünüyor. Yakın hastaneleri görmek için cihaz ayarlarından konumu açabilirsiniz.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        return const LocationResult(
          permissionState: LocationPermissionState.denied,
          message:
              'Konum izni verilmedi. Haritadan manuel olarak bölge seçebilirsiniz.',
        );
      }

      if (permission == LocationPermission.deniedForever) {
        return const LocationResult(
          permissionState: LocationPermissionState.deniedForever,
          message:
              'Konum izni kalıcı olarak reddedilmiş. Uygulama ayarlarından izin verebilir veya haritadan konum seçebilirsiniz.',
        );
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 8),
        ),
      );

      return LocationResult(
        permissionState: LocationPermissionState.granted,
        position: LatLng(pos.latitude, pos.longitude),
      );
    } catch (_) {
      return const LocationResult(
        permissionState: LocationPermissionState.denied,
        message:
            'Konum bilgisi şu an alınamadı. Harita üzerinden manuel seçim yapabilirsiniz.',
      );
    }
  }

  /// İki koordinat arasındaki mesafeyi kilometre cinsinden hesaplar.
  double distanceInKm(LatLng from, LatLng to) {
    final meters = Geolocator.distanceBetween(
      from.latitude,
      from.longitude,
      to.latitude,
      to.longitude,
    );
    return double.parse((meters / 1000.0).toStringAsFixed(1));
  }

  /// Cihazın uygulama ayarlarını açar.
  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  /// Cihazın konum ayarlarını açar.
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  LocationPermissionState _mapPermission(LocationPermission permission) {
    switch (permission) {
      case LocationPermission.always:
      case LocationPermission.whileInUse:
        return LocationPermissionState.granted;
      case LocationPermission.deniedForever:
        return LocationPermissionState.deniedForever;
      case LocationPermission.denied:
      case LocationPermission.unableToDetermine:
        return LocationPermissionState.denied;
    }
  }
}
