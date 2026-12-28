// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;

/// Web platformunda Lite / Düşük Veri Modu çevrimdışı işlem kuyruğunu
/// `window.localStorage` üzerinde kalıcı olarak saklar.
/// Not: Yalnızca maskelenmiş, KVKK uyumlu işlem özetleri yazılır.
class OfflineQueueStorage {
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
      // Kısıtlı tarayıcı modlarında bellek içi yedek kullanılır.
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

OfflineQueueStorage createOfflineQueueStorage() => OfflineQueueStorage();
