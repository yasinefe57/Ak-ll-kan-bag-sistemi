import 'package:flutter/foundation.dart';

/// Merkezi istemci güvenlik ve demo yapılandırması.
///
/// - [DEMO_MODE]: Bekleme süresi dolmamış bağışçıların Acil Talepler ekranında
///   randevu akışını simüle edebilmesini sağlayan merkezi bayraktır.
///   `false` yapıldığında (veya `--dart-define=DEMO_MODE=false` ile derlendiğinde)
///   sistem hiçbir ek değişiklik gerektirmeden üretim (production) davranışına
///   döner ve bekleme süresi kilidindeki buton tekrar pasif (`disabled`) olur.
/// - [isDemoModeEnabled]: Demo Rol Seçici, çevrimdışı sahte oturum ve geliştirme
///   araçları için kullanılır (`kDebugMode` veya `--dart-define=ENABLE_DEMO_MODE=true`).
class AppSecurityConfig {
  const AppSecurityConfig._();

  /// Merkezi Demo Simülasyon Modu bayrağı.
  // ignore: constant_identifier_names
  static const bool DEMO_MODE =
      bool.fromEnvironment('DEMO_MODE', defaultValue: true);

  static const bool _demoFlag =
      bool.fromEnvironment('ENABLE_DEMO_MODE', defaultValue: false);

  static bool get isDemoModeEnabled => kDebugMode || _demoFlag;
}
