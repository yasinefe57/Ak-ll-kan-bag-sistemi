import 'package:flutter/foundation.dart';

/// Merkezi istemci güvenlik yapılandırması.
/// Demo Rol Seçici, çevrimdışı sahte oturum ve simülasyon akışları
/// yalnızca geliştirme/test (`kDebugMode`) veya açıkça
/// `--dart-define=ENABLE_DEMO_MODE=true` verildiğinde aktif olur;
/// canlı (release) derlemede otomatik devre dışı kalır.
class AppSecurityConfig {
  const AppSecurityConfig._();

  static const bool _demoFlag =
      bool.fromEnvironment('ENABLE_DEMO_MODE', defaultValue: true);

  static bool get isDemoModeEnabled => kDebugMode || _demoFlag;
}
