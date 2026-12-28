/// Çevrimdışı kuyruk deposu arayüzü (platforma göre web `localStorage` veya
/// mobil/test bellek deposu olarak yüklenir).
class OfflineQueueStorage {
  final Map<String, String> _memory = <String, String>{};

  String? read(String key) => _memory[key];

  void write(String key, String value) {
    _memory[key] = value;
  }

  void delete(String key) {
    _memory.remove(key);
  }
}

OfflineQueueStorage createOfflineQueueStorage() => OfflineQueueStorage();
