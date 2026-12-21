import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/health_record/services/offline_card_kv_stub.dart'
    if (dart.library.html) '../../features/health_record/services/offline_card_kv_web.dart'
    if (dart.library.io) '../../features/health_record/services/offline_card_kv_io.dart';

/// WCAG yazı boyutu ölçekleme seçenekleri.
enum TextScaleOption {
  normal(1.0, 'Normal', 'Normal'),
  large(1.15, 'Büyük', 'Large'),
  extraLarge(1.30, 'Çok Büyük', 'Extra Large');

  const TextScaleOption(this.factor, this.labelTr, this.labelEn);

  final double factor;
  final String labelTr;
  final String labelEn;

  static TextScaleOption fromName(String? name) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return TextScaleOption.normal;
  }
}

class AccessibilitySettings {
  const AccessibilitySettings({
    this.highContrast = false,
    this.textScale = TextScaleOption.normal,
  });

  final bool highContrast;
  final TextScaleOption textScale;

  AccessibilitySettings copyWith({
    bool? highContrast,
    TextScaleOption? textScale,
  }) {
    return AccessibilitySettings(
      highContrast: highContrast ?? this.highContrast,
      textScale: textScale ?? this.textScale,
    );
  }

  Map<String, dynamic> toJson() => {
        'high_contrast': highContrast,
        'text_scale': textScale.name,
      };

  factory AccessibilitySettings.fromJson(Map<String, dynamic> json) {
    return AccessibilitySettings(
      highContrast: (json['high_contrast'] as bool?) ?? false,
      textScale: TextScaleOption.fromName(json['text_scale'] as String?),
    );
  }
}

class AccessibilityNotifier extends StateNotifier<AccessibilitySettings> {
  AccessibilityNotifier({PlatformKeyValueStorage? storage})
      : _storage = storage ?? createPlatformKeyValueStorage(),
        super(const AccessibilitySettings()) {
    _hydrate();
  }

  static const _storageKey = 'akb_accessibility_settings_v1';
  final PlatformKeyValueStorage _storage;

  void _hydrate() {
    try {
      final raw = _storage.read(_storageKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        state = AccessibilitySettings.fromJson(decoded);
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

  void setHighContrast(bool enabled) {
    if (state.highContrast == enabled) return;
    state = state.copyWith(highContrast: enabled);
    _persist();
  }

  void toggleHighContrast() => setHighContrast(!state.highContrast);

  void setTextScale(TextScaleOption option) {
    if (state.textScale == option) return;
    state = state.copyWith(textScale: option);
    _persist();
  }

  void reset() {
    state = const AccessibilitySettings();
    _persist();
  }
}

final accessibilityProvider =
    StateNotifierProvider<AccessibilityNotifier, AccessibilitySettings>((ref) {
  return AccessibilityNotifier();
});
