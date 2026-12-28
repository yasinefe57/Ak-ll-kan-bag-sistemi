import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/models/auth_models.dart';
import 'offline_queue_storage_stub.dart'
    if (dart.library.html) 'offline_queue_storage_web.dart'
    if (dart.library.io) 'offline_queue_storage_io.dart';

export 'offline_queue_storage_stub.dart'
    if (dart.library.html) 'offline_queue_storage_web.dart'
    if (dart.library.io) 'offline_queue_storage_io.dart';

/// Lite / Düşük Veri Modunda çevrimdışı kuyruğa alınabilen işlem türleri.
enum OfflineQueueActionType {
  appointment('Randevu'),
  bloodOrder('Acil İstem'),
  crossMatch('Cross-Match'),
  eSignature('e-İmza'),
  regionalAlert('Acil Seferberlik / SMS'),
  transferDecision('Transfer Onayı');

  const OfflineQueueActionType(this.label);

  final String label;

  static OfflineQueueActionType fromName(String? value) {
    for (final t in OfflineQueueActionType.values) {
      if (t.name == value) return t;
    }
    return OfflineQueueActionType.bloodOrder;
  }
}

/// Çevrimdışı kuyrukta bekleyen tekil işlem kaydı (KVKK maskeli özet).
class OfflineQueueItem {
  const OfflineQueueItem({
    required this.id,
    required this.roleApiValue,
    required this.actionType,
    required this.title,
    required this.detail,
    required this.createdAt,
  });

  final String id;
  final String roleApiValue;
  final OfflineQueueActionType actionType;
  final String title;
  final String detail;
  final DateTime createdAt;

  String get formattedTime =>
      '${createdAt.hour.toString().padLeft(2, '0')}:'
      '${createdAt.minute.toString().padLeft(2, '0')}:'
      '${createdAt.second.toString().padLeft(2, '0')}';

  Map<String, dynamic> toJson() => {
        'id': id,
        'role_api_value': roleApiValue,
        'action_type': actionType.name,
        'title': title,
        'detail': detail,
        'created_at': createdAt.toIso8601String(),
      };

  factory OfflineQueueItem.fromJson(Map<String, dynamic> json) {
    return OfflineQueueItem(
      id: (json['id'] as String?) ?? 'q-0',
      roleApiValue: (json['role_api_value'] as String?) ?? 'donor',
      actionType: OfflineQueueActionType.fromName(
        json['action_type'] as String?,
      ),
      title: (json['title'] as String?) ?? '',
      detail: (json['detail'] as String?) ?? '',
      createdAt: DateTime.tryParse((json['created_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}

class LiteOfflineQueueState {
  const LiteOfflineQueueState({
    this.items = const [],
    this.lastSyncedCount = 0,
    this.lastSyncedAt,
  });

  final List<OfflineQueueItem> items;
  final int lastSyncedCount;
  final DateTime? lastSyncedAt;

  int get pendingCount => items.length;
  bool get hasPending => items.isNotEmpty;

  List<OfflineQueueItem> itemsForRole(AuthRole role) {
    if (role == AuthRole.donor || role == AuthRole.patient) {
      return items
          .where((i) => i.roleApiValue == 'donor' || i.roleApiValue == 'patient')
          .toList();
    }
    return items.where((i) => i.roleApiValue == role.apiValue).toList();
  }

  LiteOfflineQueueState copyWith({
    List<OfflineQueueItem>? items,
    int? lastSyncedCount,
    DateTime? lastSyncedAt,
  }) {
    return LiteOfflineQueueState(
      items: items ?? this.items,
      lastSyncedCount: lastSyncedCount ?? this.lastSyncedCount,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
    );
  }
}

class LiteOfflineQueueNotifier extends StateNotifier<LiteOfflineQueueState> {
  LiteOfflineQueueNotifier({OfflineQueueStorage? storage})
      : _storage = storage ?? createOfflineQueueStorage(),
        super(const LiteOfflineQueueState()) {
    _hydrate();
  }

  static const storageKey = 'akb_lite_offline_queue_v1';

  final OfflineQueueStorage _storage;
  int _seq = 0;

  void _hydrate() {
    try {
      final raw = _storage.read(storageKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        final restored = <OfflineQueueItem>[];
        for (final entry in decoded) {
          if (entry is Map<String, dynamic>) {
            restored.add(OfflineQueueItem.fromJson(entry));
          }
        }
        state = state.copyWith(items: restored);
      }
    } catch (_) {
      // Bozuk veya okunamayan yerel kayıt varsa boş kuyrukla devam edilir.
    }
  }

  void _persist() {
    try {
      final encoded = jsonEncode(state.items.map((e) => e.toJson()).toList());
      _storage.write(storageKey, encoded);
    } catch (_) {
      // Sessizce yoksayılır.
    }
  }

  /// Yeni çevrimdışı işlemi kuyruğa ekler ve `localStorage`'a yazar.
  OfflineQueueItem enqueue({
    required AuthRole role,
    required OfflineQueueActionType actionType,
    required String title,
    required String detail,
  }) {
    _seq += 1;
    final now = DateTime.now();
    final item = OfflineQueueItem(
      id: 'lq_${now.millisecondsSinceEpoch}_$_seq',
      roleApiValue: role.apiValue,
      actionType: actionType,
      title: title,
      detail: detail,
      createdAt: now,
    );
    state = state.copyWith(items: [item, ...state.items]);
    _persist();
    return item;
  }

  /// Kuyruktaki tüm bekleyen işlemleri senkronize edilmiş sayarak temizler.
  /// Senkronize edilen işlem adedini döndürür.
  int syncAll() {
    final count = state.items.length;
    if (count == 0) return 0;
    state = state.copyWith(
      items: const [],
      lastSyncedCount: count,
      lastSyncedAt: DateTime.now(),
    );
    _persist();
    return count;
  }

  void removeItem(String id) {
    final next = state.items.where((i) => i.id != id).toList();
    state = state.copyWith(items: next);
    _persist();
  }

  void clear() {
    state = const LiteOfflineQueueState();
    _storage.delete(storageKey);
  }
}

final liteOfflineQueueProvider =
    StateNotifierProvider<LiteOfflineQueueNotifier, LiteOfflineQueueState>(
        (ref) {
  return LiteOfflineQueueNotifier();
});

/// Senkronizasyon başarı bildirimi mesajını üretir.
String buildOfflineSyncToastMessage(int syncedCount) =>
    'Bağlantı sağlandı, bekleyen $syncedCount işlem başarıyla senkronize edildi';
