import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/health_record/services/offline_card_kv_stub.dart'
    if (dart.library.html) '../../features/health_record/services/offline_card_kv_web.dart'
    if (dart.library.io) '../../features/health_record/services/offline_card_kv_io.dart';

/// Desteklenen uygulama dilleri (TR / EN).
enum AppLanguage {
  tr('TR', 'Türkçe'),
  en('EN', 'English');

  const AppLanguage(this.code, this.displayName);

  final String code;
  final String displayName;
}

/// Hafif, bağımlılıksız, Web + Android APK uyumlu TR / EN çoklu dil sözlüğü.
class AppLocalizations {
  const AppLocalizations(this.language);

  final AppLanguage language;

  bool get isEnglish => language == AppLanguage.en;

  static const Map<String, Map<AppLanguage, String>> _strings = {
    'app_title': {
      AppLanguage.tr: 'Akıllı Kan Bağışı',
      AppLanguage.en: 'Smart Blood Donation',
    },
    'app_title_multiline': {
      AppLanguage.tr: 'Akıllı\nKan Bağışı',
      AppLanguage.en: 'Smart Blood\nDonation',
    },
    'nav_home': {
      AppLanguage.tr: 'Ana Sayfa',
      AppLanguage.en: 'Home',
    },
    'nav_centers': {
      AppLanguage.tr: 'Kan Merkezleri',
      AppLanguage.en: 'Blood Centers',
    },
    'nav_centers_short': {
      AppLanguage.tr: 'Merkezler',
      AppLanguage.en: 'Centers',
    },
    'nav_requests': {
      AppLanguage.tr: 'Acil Talepler',
      AppLanguage.en: 'Emergency Requests',
    },
    'nav_requests_short': {
      AppLanguage.tr: 'Talepler',
      AppLanguage.en: 'Requests',
    },
    'nav_appointments': {
      AppLanguage.tr: 'Randevularım',
      AppLanguage.en: 'My Appointments',
    },
    'nav_appointments_short': {
      AppLanguage.tr: 'Randevular',
      AppLanguage.en: 'Bookings',
    },
    'nav_hospital_stock': {
      AppLanguage.tr: 'Hastane Stok & Tedarik Yönetimi',
      AppLanguage.en: 'Hospital Stock & Supply',
    },
    'nav_hospital_stock_short': {
      AppLanguage.tr: 'Stok',
      AppLanguage.en: 'Stock',
    },
    'nav_history': {
      AppLanguage.tr: 'Bağış Geçmişim',
      AppLanguage.en: 'Donation History',
    },
    'nav_history_short': {
      AppLanguage.tr: 'Geçmiş',
      AppLanguage.en: 'History',
    },
    'nav_notifications': {
      AppLanguage.tr: 'Bildirimler',
      AppLanguage.en: 'Notifications',
    },
    'nav_notifications_short': {
      AppLanguage.tr: 'Bildirim',
      AppLanguage.en: 'Alerts',
    },
    'nav_stock': {
      AppLanguage.tr: 'Bağış Rehberi & İhtiyaç',
      AppLanguage.en: 'Donation Guide & Needs',
    },
    'nav_stock_short': {
      AppLanguage.tr: 'Rehber',
      AppLanguage.en: 'Guide',
    },
    'nav_health': {
      AppLanguage.tr: 'Sağlık Dosyam',
      AppLanguage.en: 'Health Record',
    },
    'nav_health_short': {
      AppLanguage.tr: 'Sağlık',
      AppLanguage.en: 'Health',
    },
    'nav_campaigns': {
      AppLanguage.tr: 'Kampanyalar',
      AppLanguage.en: 'Campaigns',
    },
    'nav_profile': {
      AppLanguage.tr: 'Profilim',
      AppLanguage.en: 'My Profile',
    },
    'nav_profile_short': {
      AppLanguage.tr: 'Profil',
      AppLanguage.en: 'Profile',
    },
    'nav_settings': {
      AppLanguage.tr: 'Ayarlar',
      AppLanguage.en: 'Settings',
    },
    'nav_hospital_portal': {
      AppLanguage.tr: 'Hastane Portalı',
      AppLanguage.en: 'Hospital Portal',
    },
    'nav_hospital_short': {
      AppLanguage.tr: 'Portal',
      AppLanguage.en: 'Portal',
    },
    'nav_ministry_command': {
      AppLanguage.tr: 'Ulusal Komuta',
      AppLanguage.en: 'National Command',
    },
    'nav_ministry_short': {
      AppLanguage.tr: 'Komuta',
      AppLanguage.en: 'Command',
    },
    'nav_ministry_stock': {
      AppLanguage.tr: 'Ulusal Stok & AI Tahmin',
      AppLanguage.en: 'National Stock & AI Forecast',
    },
    'nav_ministry_stock_short': {
      AppLanguage.tr: 'Stok & AI',
      AppLanguage.en: 'Stock AI',
    },
    'search_center_hint': {
      AppLanguage.tr: 'En yakın kan merkezini ara...',
      AppLanguage.en: 'Search nearest blood center...',
    },
    'logout': {
      AppLanguage.tr: 'Çıkış Yap',
      AppLanguage.en: 'Sign Out',
    },
    'emergency_request_fab': {
      AppLanguage.tr: 'Acil Kan Talebi',
      AppLanguage.en: 'Emergency Request',
    },
    'accessibility_title': {
      AppLanguage.tr: 'Erişilebilirlik (WCAG)',
      AppLanguage.en: 'Accessibility (WCAG)',
    },
    'high_contrast': {
      AppLanguage.tr: 'Yüksek Kontrast Modu (AAA)',
      AppLanguage.en: 'High Contrast Mode (AAA)',
    },
    'high_contrast_desc': {
      AppLanguage.tr: 'Okunabilirliği artıran >= 7:1 yüksek kontrastlı tema ve belirgin odak çizgileri.',
      AppLanguage.en: 'High-readability >= 7:1 contrast theme with prominent focus borders.',
    },
    'text_size': {
      AppLanguage.tr: 'Yazı Boyutu',
      AppLanguage.en: 'Text Size',
    },
    'language_title': {
      AppLanguage.tr: 'Uygulama Dili',
      AppLanguage.en: 'App Language',
    },
    'language_desc': {
      AppLanguage.tr: 'Arayüz dilini anlık olarak Türkçe veya İngilizce yapın.',
      AppLanguage.en: 'Switch interface language instantly between Turkish and English.',
    },
    'assistant_title': {
      AppLanguage.tr: 'Akıllı Uygunluk Asistanı',
      AppLanguage.en: 'Smart Eligibility Assistant',
    },
    'quiet_hours_title': {
      AppLanguage.tr: 'Sessiz Saatler',
      AppLanguage.en: 'Quiet Hours',
    },
    'role_donor': {
      AppLanguage.tr: 'Bağışçı / Vatandaş',
      AppLanguage.en: 'Donor / Citizen',
    },
    'role_hospital': {
      AppLanguage.tr: 'Hastane / Hekim Portalı',
      AppLanguage.en: 'Hospital / Physician Portal',
    },
    'role_ministry': {
      AppLanguage.tr: 'Bakanlık / Ulusal Komuta',
      AppLanguage.en: 'Ministry / National Command',
    },
  };

  String t(String key) {
    final entry = _strings[key];
    if (entry == null) return key;
    return entry[language] ?? entry[AppLanguage.tr] ?? key;
  }
}

class LocaleNotifier extends StateNotifier<AppLanguage> {
  LocaleNotifier({PlatformKeyValueStorage? storage})
      : _storage = storage ?? createPlatformKeyValueStorage(),
        super(AppLanguage.tr) {
    _hydrate();
  }

  static const _storageKey = 'akb_locale_v1';
  final PlatformKeyValueStorage _storage;

  void _hydrate() {
    try {
      final raw = _storage.read(_storageKey);
      if (raw == 'en') {
        state = AppLanguage.en;
      } else if (raw == 'tr') {
        state = AppLanguage.tr;
      }
    } catch (_) {
      // Varsayılan Türkçe ile devam edilir.
    }
  }

  void _persist() {
    try {
      _storage.write(_storageKey, state.name);
    } catch (_) {
      // Sessizce yoksayılır.
    }
  }

  void setLanguage(AppLanguage lang) {
    if (state == lang) return;
    state = lang;
    _persist();
  }

  void toggleLanguage() {
    setLanguage(state == AppLanguage.tr ? AppLanguage.en : AppLanguage.tr);
  }
}

final localeProvider =
    StateNotifierProvider<LocaleNotifier, AppLanguage>((ref) {
  return LocaleNotifier();
});

final l10nProvider = Provider<AppLocalizations>((ref) {
  return AppLocalizations(ref.watch(localeProvider));
});
