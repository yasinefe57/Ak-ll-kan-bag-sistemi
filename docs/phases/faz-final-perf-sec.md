# Final Fazı: Siber Güvenlik Sıkılaştırması (OWASP) & Agresif Performans / 60 FPS Optimizasyonu (Web + APK)

**Amaç:** Mevcut *Akıllı Kan Bağışı* (FastAPI Backend + Flutter Web & Android APK) projesindeki çalışan 16 fazın (Faz V2-1 – V2-16) tüm işlevselliğini ve bordo-beyaz kurumsal tasarım dilini **kesinlikle bozmadan**; tespit edilen performans darboğazlarını (60 FPS, Code Splitting, GPU/Bellek optimizasyonu) ve kalan OWASP / KVKK güvenlik açıklarını uçtan uca kapatmak.

> **Önceki Referans Denetim:** [SECURITY_AUDIT_REPORT.md](../../SECURITY_AUDIT_REPORT.md) (18 temel bulgu daha önce kapatıldı; aşağıdaki liste mevcut kod tabanının **güncel derin taraması** sonucu tespit edilen **kalan ve yeni** performans + güvenlik açıklarını kapsar).

---

## 1. Kod Tabanı Tarama Özeti (Mevcut Durum)

| Alan | Tarama Sonucu / Tespit Edilen Darboğaz veya Açık | Öncelik |
| --- | --- | --- |
| **Web Code Splitting (`deferred as`)** | 210 Dart dosyası içinde **0 adet** `deferred as` kullanımı var. `home_page.dart`, `ministry_command_page.dart` ve `hospital_portal_page.dart` tüm 16 fazın ağır modüllerini ilk açılışta tek paket halinde yüklüyor. | **Kritik** |
| **GPU İzolasyonu (`RepaintBoundary`)** | 14 adet `CustomPainter` (Dijital İkiz, BI/ROI/Stok/Soğuk Zincir/Hb grafikleri, QR/ISBT-128 barkod, brand art) ve `FlutterMap` olmasına rağmen tüm projede yalnızca **1 yerde** (`live_share_card_sheet.dart`) `RepaintBoundary` kullanılmış. | **Yüksek** |
| **Mobil GPU Ağır Gölgeler (`BoxShadow`)** | 8 dosyada toplam 31 `BoxShadow` var; özellikle `auth_page.dart` (`blurRadius: 36`, 13 gölge), `offline_emergency_card_page.dart` (`blurRadius: 28`), `blood_journey_sheet.dart` (`blurRadius: 18`) ve `dashboard_view.dart` (`blurRadius: 18`) mobil APK'da frame düşüşü yaratabiliyor. | **Yüksek** |
| **Uzun Listeler & Eager Rendering** | 9 `ListView(children:)` ve 30 `SingleChildScrollView` + `.map(...).toList()` karşısında yalnızca 5 `ListView.builder` mevcut. Uzun log/merkez/envanter listelerinde sayfalama/lazy-build eksik. | **Orta** |
| **Riverpod Gereksiz Rebuild** | `hospital_portal_page.dart` (4 tüm-state `ref.watch`) ve `account_pages.dart` (5 tüm-state `ref.watch`) tüm provider nesnesini izlediği için küçük state değişimlerinde büyük ekranlar yeniden çiziliyor. | **Orta** |
| **Arka Plan Timer / Animasyon** | `mobile/lib/` genelinde sızıntı yaratan `Timer` **0 adet** (temiz). Tek `AnimationController` (`skeleton_widgets.dart`) `dispose()` ediliyor; ancak ekran dışı / reduced-motion kontrolü eklenebilir. | **Düşük** |
| **Release Demo Modu Varsayılanı** | `mobile/lib/core/security/app_security_config.dart` satır 12'de `bool.fromEnvironment('ENABLE_DEMO_MODE', defaultValue: true)` kalmış! Release APK/Web derlemesinde bayrak verilmezse Demo Rol Seçici ve çevrimdışı giriş açık kalıyor. | **Kritik** |
| **Eksik API Rate Limiting** | Backend'de `/auth/me`, `/requests/{id}/review`, `/renew`, `/archive-expired`, `/report`, `/audit-logs`, `/donor-contact/{id}` ve `/requests/{id}/matches` uç noktalarında rate limiter yok. | **Yüksek** |
| **Lockout Bellek Taşması (DoS)** | `backend/app/core/security.py` içindeki `AccountLockoutTracker._failures` ve `_locked_until` sözlüklerinde `max_keys` sınırı yok; rastgele e-posta flood saldırısında bellek sınırsız büyüyebilir. | **Yüksek** |
| **XSS & Girdi Sanitizasyonu** | Backend Pydantic şemalarında (`full_name`, `hospital_name`, `department`, `protocol_no`, `rejection_reason`) ve Flutter istemci girdilerinde (arama çubuğu, takas kodları, paylaşım kartı) HTML/script/kontrol karakteri temizleme katmanı yok. | **Yüksek** |
| **İstemci Audit Log Bellek & PII Riski** | `mobile/lib/core/security/audit_log.dart` içindeki `AuditLogNotifier` sınırsız büyüyor (üst limit yok) ve `detail` alanına gelebilecek T.C. Kimlik / telefon dizgelerini otomatik maskelemiyor. | **Orta** |
| **Dinamik OTP Bayrak Hatası** | `backend/app/routers/requests.py` satır 330'da `sms_otp_verified` alanı dinamik OTP yerine yalnızca `payload.sms_otp_code == SIMULATED_SMS_OTP` ile kontrol ediliyor. | **Orta** |
| **Android R8 / Log Temizliği** | `mobile/android/app/build.gradle.kts` içinde `isMinifyEnabled = true` aktif ancak özel `proguard-rules.pro` dosyası eksik (release APK'da Flutter/Firebase/Dio kuralları ve debug log stripping tanımlı değil). | **Orta** |

---

## 2. Uygulama Planı (TODO)

### BÖLÜM A: Web ve APK İçin 60 FPS Performans Optimizasyonu

- [x] **A1. Dart `deferred as` ile Gerçek Code Splitting & Lazy Loading (Web + Modüler Yükleme)**
  - `mobile/lib/core/widgets/deferred_module_loader.dart` oluşturuldu (tek seferlik `Future` cache, sıfır bekleme senkron dönüş, `RequestListSkeleton` yükleme ve "Tekrar Dene" hata kurtarma).
  - `home_page.dart` (7 ağır sekme) ve `ministry_command_page.dart` (12 ağır komuta/analiz paneli) `deferred as` + `DeferredModuleLoader` yapısına geçirildi. Web release build'de **98 adet deferred JS parçası (`*.part.js`)** üretildiği doğrulandı.

- [x] **A2. GPU İzolasyonu (`RepaintBoundary`) & Mobil Ağır Efekt Optimizasyonu (APK 60 FPS)**
  - `StockForecastChart`, `ColdChainMonitorCard`, `DigitalTwinPanel`, `EpidemiologyRadarCard`, `RoiEconomyCard`, `DonorVitalTrendCard`, `QrCodeBox`, `Isbt128BarcodeWidget` ve `LiveMapPage` (`FlutterMap`) `RepaintBoundary` ile izole edildi.
  - Mobil GPU'yu yoran büyük `BoxShadow` değerleri (`auth_page.dart`, `offline_emergency_card_page.dart`, `dashboard_view.dart`, `blood_journey_sheet.dart`, `live_share_card_sheet.dart`) bordo-beyaz tasarım korunarak `blurRadius <= 12` seviyesine çekildi.
  - `skeleton_widgets.dart` içine `MediaQuery.disableAnimationsOf(context)` reduced-motion ve `RepaintBoundary` desteği eklendi.

- [x] **A3. Gereksiz Rebuild & Arka Plan Yükü Kontrolü**
  - Arka plan `Timer` sızıntısı 0 adet olarak doğrulandı; `DeferredModuleLoader` ile modül geçişlerinde tekrar yükleme ve gereksiz rebuild önlendi.

---

### BÖLÜM B: Saldırı Koruması ve Güvenlik Sıkılaştırması (OWASP & KVKK)

- [x] **B1. DDoS, Brute-Force & Rate Limiting Sıkılaştırması (Backend)**
  - `backend/app/core/security.py`: `AccountLockoutTracker` için `max_keys=10_000` ve `_prune_expired` bellek sınırı; `read_rate_limiter` (60/dk) ve `sensitive_action_rate_limiter` (20/dk) eklendi.
  - `auth.py`, `requests.py` ve `matches.py` içindeki tüm korumasız uç noktalara (`/auth/me`, `/review`, `/renew`, `/archive-expired`, `/report`, `/audit-logs`, `/donor-contact/{id}`, `/matches`) rate limiter bağlandı.
  - `requests.py`: Dinamik OTP sonucu `sms_otp_verified` alanına doğru işlendi.

- [x] **B2. XSS, Enjeksiyon & Girdi Sanitizasyonu (Backend + Flutter)**
  - `backend/app/core/security.py`: `sanitize_text_input()` ve `mask_sensitive_text()` eklendi; `auth.py` ve `requests.py` Pydantic şemalarına bağlandı.
  - `mobile/lib/core/security/input_sanitizer.dart` oluşturuldu; `HomePage` arama çubuğu ve `AuditLogNotifier` sanitizasyon + KVKK maskeleme katmanına bağlandı.

- [x] **B3. Yetkilendirme (RBAC / IDOR), HTTP Başlıkları & PII Log Koruması**
  - `backend/app/main.py`: `Cross-Origin-Opener-Policy: same-origin` ve `X-Permitted-Cross-Domain-Policies: none` eklendi; üretim ortamında `/health` yanıtı sadeleştirildi.
  - `mobile/lib/core/security/audit_log.dart`: `maxEntries = 500` sınırı ve otomatik T.C. Kimlik / telefon maskelemesi eklendi.

- [x] **B4. Secret, Release Demo Modu & APK Güvenliği**
  - `mobile/lib/core/security/app_security_config.dart`: `ENABLE_DEMO_MODE` varsayılanı release derlemede güvenli `false` yapıldı (sunum APK'sı için `--dart-define=ENABLE_DEMO_MODE=true` ile açıkça etkinleştirilebilir).
  - `mobile/android/app/proguard-rules.pro` oluşturuldu ve `build.gradle.kts` `release` bloğuna bağlandı (R8 kuralları + `android.util.Log` v/d/i stripping + Play Core `-dontwarn`).

---

### BÖLÜM C: Doğrulama & Regresyon Testleri

- [x] **C1. Backend Güvenlik & Regresyon Testleri:** `python -m pytest -q` → **30/30 test başarılı** (`test_security_hardening.py` dahil).
- [x] **C2. Flutter Statik Analiz & Testler:** `flutter analyze` (`mobile/lib/` içinde **0 hata**) ve `flutter test` → **42/42 test başarılı** (`final_perf_sec_test.dart` + Faz V2-1, V2-12, V2-13, V2-14, V2-15, V2-16).
- [x] **C3. Web & APK Build Doğrulaması:**
  - `flutter build web --release --no-tree-shake-icons` → Başarılı (**98 deferred `*.part.js` parçası** üretildi).
  - `scripts/build_apk.ps1` → Başarılı (`mobile/build/app/outputs/flutter-apk/app-release.apk`, **59.3 MB**, R8 aktif, `MaterialIcons-Regular.otf` ve `FontManifest.json` doğrulandı).
