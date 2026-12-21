// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;

/// Web platformunda `window.localStorage` kullanan çevrimdışı kalıcı depo.
class PlatformKeyValueStorage {
  final Map<String, String> _fallback = <String, String>{};

  String? read(String key) {
    try {
      return html.window.localStorage[key] ?? _fallback[key];
    } catch (_) {
      return _fallback[key];
    }
  }

  void write(String key, String value) {
    _fallback[key] = value;
    try {
      html.window.localStorage[key] = value;
    } catch (_) {
      // Gizli sekme veya kısıtlı ortamda bellek yedeği kullanılır.
    }
  }

  void delete(String key) {
    _fallback.remove(key);
    try {
      html.window.localStorage.remove(key);
    } catch (_) {
      // Sessizce yoksayılır.
    }
  }
}

PlatformKeyValueStorage createPlatformKeyValueStorage() =>
    PlatformKeyValueStorage();
