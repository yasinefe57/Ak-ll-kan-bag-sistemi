# Faz 0: Ortam Kurulumu, Git Yapısı ve Mimari Hazırlık

**Amaç:** Projenin geliştirme ortamını, sürüm kontrol yapısını ve temel klasör iskeletini kurmak.

## Hedefler & Görevler
- [x] **Klasör Yapısı:**
  - `backend/` (Python `3.11.9` / FastAPI `0.115.0`)
  - `mobile/` (Flutter `3.24.5` / Dart `3.5.4`)
  - `docs/roadmap/` (Faz dokümanları)
- [x] **Git & Güvenlik:**
  - `.gitignore` dosyasının Python, Flutter, IDE ve `.env` dosyalarını dışlayacak şekilde oluşturulması.
  - `.env.example` şablonunun hazırlanması (DB bağlantı bilgileri, JWT secret, Firebase anahtarları).
- [x] **Sanal Ortam ve Bağımlılıklar:**
  - Backend için `venv` oluşturulması ve `requirements.txt` hazırlanması (`fastapi==0.115.0`, `uvicorn==0.32.0`, `sqlalchemy==2.0.35`, `alembic==1.13.3`, `pyjwt==2.9.0`, `passlib[bcrypt]==1.7.4`, `scikit-learn==1.5.2`, `numpy==1.26.4`, `pandas==2.2.3`).
  - Flutter projesinin `flutter create` ile başlatılması ve `pubspec.yaml` bağımlılıklarının eklenmesi (`flutter_riverpod: 2.6.1`, `dio: 5.7.0`, `geolocator: 13.0.1`, `flutter_map: 7.0.2`).

## Çıktı Kriterleri
- [x] `uvicorn` test sunucusu hata vermeden ayağa kalkar.
- [ ] `flutter doctor` ve `flutter run` temel iskeletle sorunsuz çalışır.
- [x] Gizli anahtarlar repoya sızmaz.

## Kalite ve İlke Kontrol Listesi
- [x] **Güvenlik:** `.env` dosyası `.gitignore` içinde tanımlı; `.env.example` yalnızca yer tutucu değerler içerir.
- [x] **Performans/Hız:** Sanal ortam (`venv`) ve Flutter bağımlılıkları sabit sürümlerle temiz şekilde kurulur.
- [x] **UX:** Geliştirici ortamı kurulum adımları tek komutla çalıştırılabilir ve anlaşılır şekilde belgelenir.
- [x] **Front-End Tasarım Kalitesi:** `mobile/lib/` altında modüler klasör yapısı (`core/theme/`, `features/`) baştan oluşturulur.
