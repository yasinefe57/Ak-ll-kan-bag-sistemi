// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:convert';
import 'dart:html' as html;

import '../models/blood_bank_models.dart';

const _storageKey = 'akb_donor_trust_profile_v1';

DonorTrustProfile? loadTrustProfileImpl() {
  try {
    final raw = html.window.localStorage[_storageKey];
    if (raw == null || raw.isEmpty) return null;
    final map = jsonDecode(raw);
    if (map is! Map<String, dynamic>) return null;
    final trustScore = (map['trustScore'] as num?)?.toInt() ?? 100;
    final noShowCount = (map['noShowCount'] as num?)?.toInt() ?? 0;
    final restrictedStr = map['restrictedUntil'] as String?;
    final restrictedUntil =
        restrictedStr != null ? DateTime.tryParse(restrictedStr) : null;
    return DonorTrustProfile(
      trustScore: trustScore.clamp(0, 100),
      noShowCount: noShowCount < 0 ? 0 : noShowCount,
      restrictedUntil: restrictedUntil,
    );
  } catch (_) {
    return null;
  }
}

void saveTrustProfileImpl(DonorTrustProfile profile) {
  try {
    final payload = <String, dynamic>{
      'trustScore': profile.trustScore,
      'noShowCount': profile.noShowCount,
      'restrictedUntil': profile.restrictedUntil?.toIso8601String(),
    };
    html.window.localStorage[_storageKey] = jsonEncode(payload);
  } catch (_) {
    // Depolama kısıtlı tarayıcı modlarında sessizce bellek içi state ile devam et.
  }
}

void clearTrustProfileImpl() {
  try {
    html.window.localStorage.remove(_storageKey);
  } catch (_) {
    // Sessizce yoksay.
  }
}
