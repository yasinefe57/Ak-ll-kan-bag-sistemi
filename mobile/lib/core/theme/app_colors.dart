import 'package:flutter/material.dart';

/// Merkezi renk paleti.
/// Tüm renkler WCAG AA (>= 4.5:1) kontrast oranı gözetilerek tanımlanmıştır.
abstract final class AppColors {
  /// Acil Kırmızı — birincil aksiyon ve acil durum vurgusu
  static const Color primary = Color(0xFFD32F2F);
  static const Color primaryRed = primary;
  static const Color primaryDark = Color(0xFFB71C1C);
  static const Color primaryLight = Color(0xFFFFEBEE);

  /// Koyu Lacivert — başlıklar, ikincil vurgular ve metinler
  static const Color secondary = Color(0xFF1E293B);
  static const Color secondaryLight = Color(0xFF334155);

  /// Yumuşak Arka Plan
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF1F5F9);

  /// Metin renkleri
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  /// Durum renkleri
  static const Color success = Color(0xFF15803D);
  static const Color successLight = Color(0xFFDCFCE7);
  static const Color warning = Color(0xFFB45309);
  static const Color warningLight = Color(0xFFFEF3C7);
  static const Color error = Color(0xFFB91C1C);
  static const Color errorLight = Color(0xFFFEE2E2);

  /// Kenarlık ve ayırıcılar
  static const Color border = Color(0xFFCBD5E1);
  static const Color divider = Color(0xFFE2E8F0);
}
