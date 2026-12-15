# Faz 1: MySQL Veritabanı Şeması ve Temel Backend Çekirdeği

**Amaç:** Asenkron FastAPI çekirdeğini ve MySQL `8.0.39` veritabanı şemasını oluşturmak.

## Hedefler & Görevler
- [x] **Veritabanı Bağlantısı (`app/core/database.py`):**
  - SQLAlchemy `2.0.35` asenkron motor (`create_async_engine`, `async_sessionmaker`) yapılandırması.
  - Alembic `1.13.3` ile migrasyon altyapısının kurulması.
- [x] **Temel Tablolar ve Modeller (`app/models/`):**
  - `users`: Kimlik bilgileri, rol (`donor`, `patient`, `hospital`, `admin`), aktiflik durumu.
  - `donor_profiles`: Kan grubu, cinsiyet, son bağış tarihi, tıbbi uygunluk durumu, konum (`latitude`, `longitude`).
  - `blood_requests`: Talep eden kurum/kişi, gereken kan grubu, ünite sayısı, aciliyet seviyesi, durum (`open`, `fulfilled`, `cancelled`), konum.
  - `donations`: Bağış geçmişi, tarih, doğrulama durumu.
- [x] **Temel Yapılandırma (`app/core/config.py`):**
  - `.env` üzerinden ayarların `pydantic-settings` ile okunması.
  - `/health` sağlık kontrolü uç noktasının eklenmesi.

## Çıktı Kriterleri
- [x] İlk Alembic migrasyonu (`alembic upgrade head`) MySQL üzerinde hatasız uygulanır.
- [x] Tüm G/Ç işlemleri `async/await` ile bloklamadan çalışır.

## Kalite ve İlke Kontrol Listesi
- [x] **Güvenlik:** Bağışçı açık telefonu ve açık adresi ayrı/korumalı alanlarda tutulur; DB bağlantı bilgileri yalnızca `.env` üzerinden okunur.
- [x] **Performans/Hız:** `blood_group`, `status`, `is_eligible` ve konum (`latitude`, `longitude`) sütunlarına veritabanı indeksleri eklenir.
- [x] **UX:** `/health` uç noktası sistem durumunu sade ve anlaşılır JSON yanıtıyla döndürür.
- [x] **Front-End Tasarım Kalitesi:** API şemaları mobil arayüzün ihtiyaç duyacağı hafif ve tutarlı alan adlarıyla tasarlanır.
