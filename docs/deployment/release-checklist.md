# Final Sürüm (v1.0.0) Dağıtım, Güvenlik ve Performans Denetim Raporu

## 1. Backend Production Dağıtımı (Docker + MySQL)
- **Container Yapılandırması:** `backend/Dockerfile` multi-stage `python:3.12-slim` imajı, `appuser` (non-root) kullanıcısı ve `/health` healthcheck ile yapılandırılmıştır.
- **Orkestrasyon:** `docker-compose.yml` dosyası `FastAPI` (`api`) ve `MySQL 8.0` (`mysql`) servislerini kalıcı volume (`mysql_data`), sağlık kontrolleri ve `.env` tabanlı gizli anahtar yönetimiyle ayağa kaldırır.
- **Başlatma Komutları:**
  ```bash
  cp .env.example .env
  # .env içerisindeki JWT_SECRET_KEY ve MySQL parolalarını güncelleyin
  docker compose up -d --build
  docker compose exec api alembic upgrade head
  ```

## 2. Veritabanı İndeks & Performans Denetimi
- `donor_profiles`: `ix_donor_profiles_location (latitude, longitude)` + `ix_donor_profiles_match_lookup (blood_group, is_eligible, latitude, longitude)`.
- `blood_requests`: `ix_blood_requests_location (latitude, longitude)` + `ix_blood_requests_active_lookup (status, blood_group, latitude, longitude)`.
- `users` & `donations`: `email` (unique), `role`, `donor_id`, `request_id`, `verification_status` indeksleri doğrulandı.
- **Asenkron Bildirim & Pagination:** Acil çağrılar `AsyncNotificationDispatcher` ile arka plan görevine alınır; tüm eşleşme ve harita listeleri sayfalı (`page`, `page_size`) döner.

## 3. Güvenlik & KVKK Denetimi
- **KVKK Veri Minimizasyonu:** Eşleşme sonuçlarında açık telefon/adres hariç tutulur; hastane/admin rolü dahi bağışçı onayı olmadan iletişim bilgisine erişemez (`403 Forbidden`).
- **Kimlik Doğrulama & RBAC:** Parolalar `bcrypt` ile hashlenir; `donor`, `patient`, `hospital`, `admin` rolleri JWT üzerinden doğrulanır ve kendi kendine `admin` kaydı engellenir.
- **Rate-Limiting & Pydantic:** Auth ve talep uç noktalarında kayan pencere hız sınırlaması (`429 Too Many Requests`) ve Türkçe doğrulama hata yanıtları (`422`) aktiftir.
- **Gizli Anahtar Hijyeni:** `.env` dosyası `.gitignore` içinde tanımlıdır; gizli anahtarlar repoya eklenmez.

## 4. Android & iOS Release Build Kontrol Listesi
### Android (APK / App Bundle)
- [x] `mobile/pubspec.yaml` sürüm ve bağımlılıkları doğrulandı (`flutter_riverpod 2.6.1`, `dio 5.7.0`, `geolocator 13.0.1`, `flutter_map 7.0.2`, `firebase_messaging 15.1.3`, `flutter_local_notifications 18.0.1`).
- [x] `API_BASE_URL` değeri derleme zamanında `--dart-define=API_BASE_URL=https://api.kanbagisi.org` ile enjekte edilecek şekilde yapılandırıldı.
- [x] Release imzalama (`key.properties` / `keystore.jks` `.gitignore` kapsamında) ve R8/ProGuard küçültme adımı:
  ```bash
  cd mobile
  flutter pub get
  flutter test
  flutter build appbundle --release --dart-define=API_BASE_URL=https://api.kanbagisi.org
  ```

### iOS (IPA)
- [x] Konum izin metinleri (`NSLocationWhenInUseUsageDescription`) ve Push Bildirim (APNs + FCM) arka plan modu kontrolleri belgelendi.
- [x] Release build komutu:
  ```bash
  cd mobile
  flutter pub get
  flutter test
  flutter build ipa --release --dart-define=API_BASE_URL=https://api.kanbagisi.org
  ```
