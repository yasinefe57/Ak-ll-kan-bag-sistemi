# Akıllı Kan Bağışı — Siber Güvenlik ve KVKK Denetim Raporu

**Denetim Tarihi:** 22 Aralık 2026  
**Kapsam:** Backend (`FastAPI`), Mobil & Web (`Flutter / Dart`), Android Yapılandırması (`APK / Gradle / Manifest`), Veritabanı & Altyapı (`Docker / Scripts / Bağımlılıklar`)  
**Standartlar:** OWASP Top 10 (Web & API), OWASP MASVS (Mobil), 6698 Sayılı KVKK Veri Minimizasyonu

---

## 1. Yönetici Özeti

Kod tabanı üzerinde yapılan uçtan uca güvenlik denetiminde toplam **18 bulgu** tespit edilmiş ve tamamı uygulanarak kapatılmıştır:

| Risk Seviyesi | Adet | Durum |
| :--- | :---: | :--- |
| **Kritik** | 6 | Çözüldü (6/6) |
| **Yüksek** | 5 | Çözüldü (5/5) |
| **Orta** | 4 | Çözüldü (4/4) |
| **Düşük** | 3 | Çözüldü (3/3) |

---

## 2. Bulgular ve Çözüm Durumu

### KRİTİK SEVİYE (Critical)

#### [KRITIK-01] Demo Rol Seçici ve Şifresiz Rol Yükseltme (Privilege Escalation) Canlı Derlemede Aktif
- **Konum:**
  - `mobile/lib/features/auth/presentation/auth_page.dart`
  - `mobile/lib/features/home/home_page.dart`
  - `mobile/lib/features/auth/providers/auth_provider.dart`
- **Uygulanan Çözüm:** `mobile/lib/core/security/app_security_config.dart` içinde `AppSecurityConfig.isDemoModeEnabled` (`kDebugMode || bool.fromEnvironment('ENABLE_DEMO_MODE')`) tanımlandı. Demo Rol Seçici bileşenleri (`_DemoRoleQuickBar`, `header_role_switcher`), `switchDemoRole`, `loginWithEdevletSimulation` ve kayıt ekranındaki `hospital` rolü seçeneği canlı (release) derlemede otomatik devre dışı bırakıldı.
- **Durum:** Çözüldü

#### [KRITIK-02] `/auth/register` Üzerinden Yetkisiz Kurumsal (`hospital`) Rol Kaydı ve Varsayılan Hesapların Canlıya Sızması
- **Konum:** `backend/app/routers/auth.py`
- **Uygulanan Çözüm:** `seed_default_users()` yalnızca `APP_ENV != "production"` ortamında çalışacak şekilde kısıtlandı. `RegisterRequest` içinde `UserRole.ADMIN` ve `UserRole.HOSPITAL` rolleri kendi kendine kayıt (self-registration) akışında reddedildi (`422`). `test_security_hardening.py` ile doğrulandı.
- **Durum:** Çözüldü

#### [KRITIK-03] Bağışçı İletişim Bilgilerinin (Telefon & Adres) IDOR ile Sızdırılması
- **Konum:** `backend/app/routers/requests.py`, `backend/app/routers/matches.py`
- **Uygulanan Çözüm:** `DonorRecord` modeline `email` sahiplik alanı eklendi ve `POST /requests/{request_id}/respond` uç noktasında `donor.email.lower() == user.email.lower()` doğrulaması zorunlu kılındı (uyuşmazlıkta `403 Forbidden`). `test_faz9_e2e_and_security.py` ile doğrulandı.
- **Durum:** Çözüldü

#### [KRITIK-04] Kimlik Doğrulamasız Eşleştirme Uç Noktası (`GET /requests/{request_id}/matches`)
- **Konum:** `backend/app/routers/matches.py`
- **Uygulanan Çözüm:** `get_request_matches` uç noktasına `Depends(require_roles(UserRole.HOSPITAL, UserRole.ADMIN))` yetki kontrolü eklendi. Anonim (`401`) ve `donor` (`403`) erişimleri `test_security_hardening.py` ile test edildi.
- **Durum:** Çözüldü

#### [KRITIK-05] Varsayılan Zayıf `JWT_SECRET_KEY` ve Üretim Ortamında Başlangıç Doğrulaması Eksikliği
- **Konum:** `backend/app/core/config.py`, `backend/app/main.py`
- **Uygulanan Çözüm:** `Settings.validate_production_security()` eklendi ve `main.py` başlangıcında çağrıldı; `APP_ENV=production` iken zayıf/varsayılan veya 32 karakterden kısa `JWT_SECRET_KEY` ile başlatma `RuntimeError` ile engellendi. `test_security_hardening.py` ile doğrulandı.
- **Durum:** Çözüldü

#### [KRITIK-06] İstemci Kodunda Gömülü Düz Metin Parolalar, Sabit OTP Kodu ve Çevrimdışı Sahte Oturum
- **Konum:**
  - `mobile/lib/features/auth/repositories/auth_repository.dart`
  - `backend/app/routers/requests.py`
- **Uygulanan Çözüm:** Canlı derlemede (`!AppSecurityConfig.isDemoModeEnabled`) `_loginLocally` ve `_registerLocally` geri düşüşleri kapatıldı. Backend'de `SIMULATED_SMS_OTP` yalnızca `APP_ENV != "production" && ENABLE_SIMULATED_OTP` iken geçerli olacak şekilde `_verify_sms_otp` fonksiyonu ile sınırlandırıldı ve sabit zamanlı (`secrets.compare_digest`) karşılaştırma eklendi.
- **Durum:** Çözüldü

---

### YÜKSEK SEVİYE (High)

#### [YUKSEK-01] Aşırı İzinli CORS Politikası (`allow_origins=["*"]`)
- **Konum:** `backend/app/main.py`, `backend/app/core/config.py`
- **Uygulanan Çözüm:** `CORS_ORIGINS` yapılandırması `config.py` içine alındı; `allow_methods` ve `allow_headers` yalnızca gerekli değerlerle sınırlandırıldı.
- **Durum:** Çözüldü

#### [YUKSEK-02] Eksik HTTP Güvenlik Başlıkları (CSP, HSTS, X-Frame-Options, X-Content-Type-Options)
- **Konum:** `backend/app/main.py`, `mobile/web/index.html`
- **Uygulanan Çözüm:** Backend'e `SecurityHeadersMiddleware` (`X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`, `Referrer-Policy`, `Permissions-Policy`, `Content-Security-Policy`, `Cache-Control: no-store`, üretimde `Strict-Transport-Security`) eklendi; `mobile/web/index.html` içine güvenlik meta etiketleri eklendi. `test_security_hardening.py` ile doğrulandı.
- **Durum:** Çözüldü

#### [YUKSEK-03] Mobil ve Web'de Hassas Sağlık Verilerinin Şifresiz Depolanması
- **Konum:**
  - `mobile/lib/features/health_record/services/offline_card_kv_io.dart`
  - `mobile/lib/features/health_record/services/offline_card_kv_web.dart`
- **Uygulanan Çözüm:** Mobilde `Directory.systemTemp` dizinine düz metin JSON yazımı tamamen kaldırıldı (yalnızca bellek içi saklama). Web'de kalıcı `localStorage` yerine oturum sonu temizlenen `sessionStorage` kullanımına geçildi.
- **Durum:** Çözüldü

#### [YUKSEK-04] Brute-Force Koruması Eksikliği ve Sınırsız Bellek İçi Rate Limiter
- **Konum:** `backend/app/core/security.py`, `backend/app/routers/auth.py`
- **Uygulanan Çözüm:** `AccountLockoutTracker` (5 hatalı denemede 15 dakika kilit, `429`) eklendi; `auth_rate_limiter` 10 istek/dk olarak sıkılaştırıldı ve `SlidingWindowRateLimiter` içine `max_keys` + eski kayıt temizliği eklendi. `test_security_hardening.py` ile doğrulandı.
- **Durum:** Çözüldü

#### [YUKSEK-05] Android Release APK İmzalama, Yedekleme (`allowBackup`) ve Ağ Güvenliği Yapılandırması
- **Konum:**
  - `mobile/android/app/src/main/AndroidManifest.xml`
  - `mobile/android/app/src/main/res/xml/network_security_config.xml`
  - `mobile/android/app/build.gradle.kts`
- **Uygulanan Çözüm:** `AndroidManifest.xml` içinde `android:allowBackup="false"` ve `android:networkSecurityConfig="@xml/network_security_config"` tanımlandı; release'de cleartext HTTP kapatıldı. `build.gradle.kts` içinde `key.properties` tabanlı release imzalama ve R8 (`isMinifyEnabled = true`, `isShrinkResources = true`) etkinleştirildi.
- **Durum:** Çözüldü

---

### ORTA SEVİYE (Medium)

#### [ORTA-01] Üretim Ortamında Açık Swagger (`/docs`, `/openapi.json`) ve Kimlik Doğrulamasız `/metrics`
- **Konum:** `backend/app/main.py`
- **Uygulanan Çözüm:** `APP_ENV=production` iken `docs_url=None`, `redoc_url=None`, `openapi_url=None` yapıldı; `/metrics` uç noktası `UserRole.ADMIN` ile korundu. `test_security_hardening.py` ile doğrulandı.
- **Durum:** Çözüldü

#### [ORTA-02] Zayıf Parola Politikası ve Doğrulama Hatalarında Ham Girdi Yansıması
- **Konum:** `backend/app/routers/auth.py`, `backend/app/main.py`
- **Uygulanan Çözüm:** Parolada en az 1 büyük harf, 1 küçük harf ve 1 rakam zorunluluğu eklendi; `turkish_validation_exception_handler` içinde `input` ve `ctx` alanları yanıttan çıkarıldı. `test_security_hardening.py` ile doğrulandı.
- **Durum:** Çözüldü

#### [ORTA-03] Denetim Günlüklerinde (Audit Log) Maskelenmemiş E-posta ve Sınırsız Liste
- **Konum:** `backend/app/routers/requests.py`, `backend/app/core/security.py`
- **Uygulanan Çözüm:** `mask_email` yardımcısı eklendi; `_record_audit` içinde `actor_email` KVKK uyumlu maskelenerek `deque(maxlen=1000)` yapısında tutulmaya başlandı.
- **Durum:** Çözüldü

#### [ORTA-04] İstemci Varsayılan `http://` Adresi ve HTTPS Zorunluluğu Eksikliği
- **Konum:** `mobile/lib/core/network/api_client.dart`
- **Uygulanan Çözüm:** `kReleaseMode` altında uzak `API_BASE_URL` değerinin `https://` ile başlaması zorunlu kılındı.
- **Durum:** Çözüldü

---

### DÜŞÜK SEVİYE (Low)

#### [DUSUK-01] `backend/requirements.txt` Geçersiz/Bakımsız Paket Sürümleri
- **Konum:** `backend/requirements.txt`
- **Uygulanan Çözüm:** `cryptography>=44.0.0,<45.0.0` ve `bcrypt>=4.2.0,<5.0.0` olarak düzeltildi.
- **Durum:** Çözüldü

#### [DUSUK-02] `docker-compose.yml` İçinde Varsayılan Zayıf DB Şifre Fallback'leri
- **Konum:** `docker-compose.yml`
- **Uygulanan Çözüm:** `MYSQL_PASSWORD` ve `MYSQL_ROOT_PASSWORD` için zorunlu ortam değişkeni kontrolü (`:?`) eklendi.
- **Durum:** Çözüldü

#### [DUSUK-03] `config.py` Varsayılan `DEBUG=True`
- **Konum:** `backend/app/core/config.py`
- **Uygulanan Çözüm:** Varsayılan `DEBUG: bool = False` yapıldı.
- **Durum:** Çözüldü

---

## 3. Doğrulama Sonuçları
- **Backend Testleri (`python -m pytest -q`):** **27/27 test başarılı** (`test_security_hardening.py` dahil tüm mevcut ve yeni güvenlik testleri).
- **Mobil / Flutter Testleri:** Flutter SDK bu çalışma ortamının `PATH` değişkeninde bulunmadığı için `flutter test` otomatik çalıştırılamadı; değişiklikler statik olarak doğrulandı.
