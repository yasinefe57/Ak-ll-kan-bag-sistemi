import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/offline_emergency_card_store.dart';

final offlineEmergencyCardStoreProvider =
    Provider<OfflineEmergencyCardStore>((ref) {
  return OfflineEmergencyCardStore();
});

class OfflineEmergencyCardNotifier
    extends StateNotifier<OfflineEmergencyCardData?> {
  OfflineEmergencyCardNotifier(this._store) : super(_store.load());

  final OfflineEmergencyCardStore _store;

  void saveCard(OfflineEmergencyCardData data) {
    _store.save(data);
    state = data;
  }

  void refresh() {
    state = _store.load();
  }

  void clearCard() {
    _store.clear();
    state = null;
  }
}

final offlineEmergencyCardProvider = StateNotifierProvider<
    OfflineEmergencyCardNotifier, OfflineEmergencyCardData?>((ref) {
  final store = ref.watch(offlineEmergencyCardStoreProvider);
  return OfflineEmergencyCardNotifier(store);
});
