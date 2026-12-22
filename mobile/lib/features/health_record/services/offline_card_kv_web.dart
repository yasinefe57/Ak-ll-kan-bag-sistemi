// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;

/// Web platformunda hassas verilerin kalıcı `localStorage` yerine yalnızca
/// oturum süresince tutulduğu `window.sessionStorage` deposu.
class PlatformKeyValueStorage {
  final Map<String, String> _fallback = <String, String>{};

  String? read(String key) {
    try {
      return html.window.sessionStorage[key] ?? _fallback[key];
    } catch (_) {
      return _fallback[key];
    }
  }

  void write(String key, String value) {
    _fallback[key] = value;
    try {
      html.window.sessionStorage[key] = value;
    } catch (_) {
      // Gizli sekme veya kısıtlı ortamda bellek yedeği kullanılır.
    }
  }

  void delete(String key) {
    _fallback.remove(key);
    try {
      html.window.sessionStorage.remove(key);
    } catch (_) {
      // Sessizce yoksayılır.
    }
  }
}

PlatformKeyValueStorage createPlatformKeyValueStorage() =>
    PlatformKeyValueStorage();
