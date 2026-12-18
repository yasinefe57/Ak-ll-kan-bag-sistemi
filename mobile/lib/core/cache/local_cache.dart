/// TTL (Time-To-Live) destekli hafif bellek içi yerel önbellek.
/// Sık değişmeyen harita işaretçileri ve sayfalı talep listeleri için
/// gereksiz ağ isteklerini önler.
class LocalCache<T> {
  LocalCache({this.defaultTtl = const Duration(minutes: 3)});

  final Duration defaultTtl;
  final Map<String, _CacheEntry<T>> _store = {};

  /// Önbellekten geçerli (süresi dolmamış) veriyi döndürür.
  T? get(String key, {DateTime? now}) {
    final entry = _store[key];
    if (entry == null) return null;
    final current = now ?? DateTime.now();
    if (current.isAfter(entry.expiresAt)) {
      _store.remove(key);
      return null;
    }
    return entry.value;
  }

  /// Veriyi belirli bir TTL ile önbelleğe yazar.
  void set(String key, T value, {Duration? ttl, DateTime? now}) {
    final current = now ?? DateTime.now();
    _store[key] = _CacheEntry<T>(
      value: value,
      expiresAt: current.add(ttl ?? defaultTtl),
    );
  }

  /// Belirli anahtarı önbellekten siler.
  void invalidate(String key) {
    _store.remove(key);
  }

  /// Belirli bir önek ile başlayan tüm kayıtları temizler (ör. sayfa önbelleği).
  void invalidatePrefix(String prefix) {
    _store.removeWhere((key, _) => key.startsWith(prefix));
  }

  /// Tüm önbelleği temizler.
  void clear() {
    _store.clear();
  }

  int get length => _store.length;
}

class _CacheEntry<T> {
  const _CacheEntry({required this.value, required this.expiresAt});

  final T value;
  final DateTime expiresAt;
}

/// Sayfalı API yanıtları için hafif genel model.
class PaginatedResult<T> {
  const PaginatedResult({
    required this.items,
    required this.page,
    required this.pageSize,
    required this.totalCount,
  });

  final List<T> items;
  final int page;
  final int pageSize;
  final int totalCount;

  bool get hasMore => page * pageSize < totalCount;
}
