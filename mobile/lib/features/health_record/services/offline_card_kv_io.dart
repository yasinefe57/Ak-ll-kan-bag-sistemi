import 'dart:io';

/// Mobil / masaüstü (dart:io) platformları için hafif dosya + bellek önbelleği.
class PlatformKeyValueStorage {
  final Map<String, String> _memory = <String, String>{};

  File _fileForKey(String key) {
    final safeKey = key.replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '_');
    return File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}akb_$safeKey.json',
    );
  }

  String? read(String key) {
    final cached = _memory[key];
    if (cached != null) return cached;
    try {
      final file = _fileForKey(key);
      if (file.existsSync()) {
        final content = file.readAsStringSync();
        if (content.isNotEmpty) {
          _memory[key] = content;
          return content;
        }
      }
    } catch (_) {
      // Dosya sistemi erişim kısıtında bellek önbelleği kullanılır.
    }
    return null;
  }

  void write(String key, String value) {
    _memory[key] = value;
    try {
      _fileForKey(key).writeAsStringSync(value, flush: true);
    } catch (_) {
      // Dosya yazılamazsa bellek önbelleğiyle devam edilir.
    }
  }

  void delete(String key) {
    _memory.remove(key);
    try {
      final file = _fileForKey(key);
      if (file.existsSync()) {
        file.deleteSync();
      }
    } catch (_) {
      // Sessizce yoksayılır.
    }
  }
}

PlatformKeyValueStorage createPlatformKeyValueStorage() =>
    PlatformKeyValueStorage();
