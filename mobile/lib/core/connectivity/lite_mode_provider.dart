import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/health_record/services/offline_card_kv_stub.dart'
    if (dart.library.html) '../../features/health_record/services/offline_card_kv_web.dart'
    if (dart.library.io) '../../features/health_record/services/offline_card_kv_io.dart';

/// Düşük internet (2G / kırsal bölge) "Lite / Düşük Veri Modu" durumu.
class LiteModeState {
  const LiteModeState({
    this.enabled = false,
    this.lowBandwidthDetected = false,
    this.suggestionDismissed = false,
    this.estimatedKbps = 12000,
    this.lastLatencyMs = 45,
  });

  final bool enabled;
  final bool lowBandwidthDetected;
  final bool suggestionDismissed;
  final int estimatedKbps;
  final int lastLatencyMs;

  bool get shouldShowSuggestionBanner =>
      lowBandwidthDetected && !enabled && !suggestionDismissed;

  LiteModeState copyWith({
    bool? enabled,
    bool? lowBandwidthDetected,
    bool? suggestionDismissed,
    int? estimatedKbps,
    int? lastLatencyMs,
  }) {
    return LiteModeState(
      enabled: enabled ?? this.enabled,
      lowBandwidthDetected: lowBandwidthDetected ?? this.lowBandwidthDetected,
      suggestionDismissed: suggestionDismissed ?? this.suggestionDismissed,
      estimatedKbps: estimatedKbps ?? this.estimatedKbps,
      lastLatencyMs: lastLatencyMs ?? this.lastLatencyMs,
    );
  }

  Map<String, dynamic> toJson() => {
        'enabled': enabled,
        'low_bandwidth_detected': lowBandwidthDetected,
        'suggestion_dismissed': suggestionDismissed,
        'estimated_kbps': estimatedKbps,
        'last_latency_ms': lastLatencyMs,
      };

  factory LiteModeState.fromJson(Map<String, dynamic> json) {
    return LiteModeState(
      enabled: (json['enabled'] as bool?) ?? false,
      lowBandwidthDetected:
          (json['low_bandwidth_detected'] as bool?) ?? false,
      suggestionDismissed: (json['suggestion_dismissed'] as bool?) ?? false,
      estimatedKbps: (json['estimated_kbps'] as int?) ?? 12000,
      lastLatencyMs: (json['last_latency_ms'] as int?) ?? 45,
    );
  }
}

class LiteModeNotifier extends StateNotifier<LiteModeState> {
  LiteModeNotifier({PlatformKeyValueStorage? storage})
      : _storage = storage ?? createPlatformKeyValueStorage(),
        super(const LiteModeState()) {
    _hydrate();
  }

  static const _storageKey = 'akb_lite_mode_settings_v1';
  static const int slowLatencyThresholdMs = 900;
  static const int slowKbpsThreshold = 150;

  final PlatformKeyValueStorage _storage;

  void _hydrate() {
    try {
      final raw = _storage.read(_storageKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        state = LiteModeState.fromJson(decoded);
      }
    } catch (_) {
      // Varsayılan ayarlarla devam edilir.
    }
  }

  void _persist() {
    try {
      _storage.write(_storageKey, jsonEncode(state.toJson()));
    } catch (_) {
      // Sessizce yoksayılır.
    }
  }

  void setEnabled(bool value) {
    if (state.enabled == value) return;
    state = state.copyWith(
      enabled: value,
      suggestionDismissed: value ? true : state.suggestionDismissed,
    );
    _persist();
  }

  void toggle() => setEnabled(!state.enabled);

  /// Ağ gecikmesi veya bant genişliği ölçümüne göre yavaş bağlantıyı algılar.
  void reportConnectionQuality({
    required int latencyMs,
    int? estimatedKbps,
  }) {
    final kbps = estimatedKbps ?? state.estimatedKbps;
    final isSlow =
        latencyMs >= slowLatencyThresholdMs || kbps <= slowKbpsThreshold;
    state = state.copyWith(
      lowBandwidthDetected: isSlow,
      lastLatencyMs: latencyMs,
      estimatedKbps: kbps,
      suggestionDismissed: isSlow ? false : state.suggestionDismissed,
    );
    _persist();
  }

  /// Kırsal 2G bağlantıyı test etmek için simülasyon tetikleyicisi.
  void simulateSlowConnection() {
    reportConnectionQuality(latencyMs: 1450, estimatedKbps: 64);
  }

  void restoreNormalConnection() {
    reportConnectionQuality(latencyMs: 45, estimatedKbps: 12000);
  }

  void dismissSuggestion() {
    state = state.copyWith(suggestionDismissed: true);
    _persist();
  }

  void reset() {
    state = const LiteModeState();
    _persist();
  }
}

final liteModeProvider =
    StateNotifierProvider<LiteModeNotifier, LiteModeState>((ref) {
  return LiteModeNotifier();
});
