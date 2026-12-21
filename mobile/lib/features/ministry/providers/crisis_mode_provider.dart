import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/crisis_mode_models.dart';

/// Ulusal Afet / Kriz Modu global durum yöneticisi.
class CrisisModeNotifier extends StateNotifier<CrisisModeState> {
  CrisisModeNotifier() : super(const CrisisModeState());

  static const String defaultRegion = 'Marmara Bölgesi / İstanbul';
  static const String defaultAnnouncement =
      'Acil afet protokolü devrede! En yakın Kızılay kan merkezleri ve mobil kan otobüslerine öncelikli bağış çağrısı yapılmaktadır.';
  static const List<String> defaultPriorityGroups = <String>['0-', 'A-', '0+'];

  /// Ulusal Afet / Kriz Modunu tek tıkla (veya özelleştirilmiş parametrelerle) başlatır.
  void activate({
    String? affectedRegion,
    String? announcement,
    List<String>? priorityBloodGroups,
    DateTime? now,
  }) {
    final region = (affectedRegion ?? '').trim().isEmpty
        ? defaultRegion
        : affectedRegion!.trim();
    final message = (announcement ?? '').trim().isEmpty
        ? defaultAnnouncement
        : announcement!.trim();
    final groups =
        (priorityBloodGroups == null || priorityBloodGroups.isEmpty)
            ? defaultPriorityGroups
            : List<String>.unmodifiable(priorityBloodGroups);

    state = CrisisModeState(
      isActive: true,
      affectedRegion: region,
      announcement: message,
      priorityBloodGroups: groups,
      activatedAt: now ?? DateTime.now(),
    );
  }

  /// Ulusal Afet / Kriz Modunu sonlandırır.
  void deactivate() {
    state = const CrisisModeState(isActive: false);
  }
}

final crisisModeProvider =
    StateNotifierProvider<CrisisModeNotifier, CrisisModeState>((ref) {
  return CrisisModeNotifier();
});
