# Faz 10: CI/CD, İzleme (Monitoring) ve Canlı Ortam Operasyonları

**Amaç:** Projenin sürdürülebilirliğini sağlamak için otomatik test/dağıtım (CI/CD) hatlarını, merkezi loglama/hata takibini ve canlı ortam (production) bakım süreçlerini kurmak.

## Hedefler & Görevler
- [x] **CI/CD Otomasyonu (`.github/workflows/`):**
  - Backend için her push/PR'da otomatik `pytest`, linter (`ruff`/`black`) ve Docker build kontrolleri.
  - Flutter için otomatik `flutter analyze` ve `flutter test` pipeline'ı.
- [x] **İzleme, Loglama ve Hata Takibi:**
  - FastAPI için yapılandırılmış JSON loglama ve istek izleme (request ID).
  - Hata takibi (Sentry veya eşdeğeri) ve `/health` + `/metrics` uç noktalarıyla sistem sağlığı izleme.
- [x] **Veritabanı Yedekleme ve Canlıya Alma:**
  - MySQL otomatik günlük yedekleme (backup) ve geri yükleme (restore) betiği.
  - Google Play / App Store yayın hazırlığı (imza anahtarları, gizlilik politikası, mağaza görselleri).

## Çıktı Kriterleri
- [x] GitHub Actions üzerinde tüm CI adımları yeşil (başarılı) geçer.
- [x] Canlı ortamdaki hatalar ve performans metrikleri anlık olarak izlenebilir.
- [x] Veritabanı yedekleme ve geri yükleme testi başarıyla doğrulanır.
