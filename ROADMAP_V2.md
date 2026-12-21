# Ulusal Kan, Aferez ve Hemovijilans Koordinasyon Ekosistemi — Yol Haritası (v2.0)

> **Hedef:** Mevcut *Akıllı Kan Bağışı* web ve mobil (Android APK) uygulamasının bordo-beyaz kurumsal tasarım dilini (`#C8102E`, `#4A0B16`, `#221419`, `#F5F3F7`), çalışan ekranlarını ve APK uyumluluğunu **kesinlikle bozmadan**, T.C. Sağlık Bakanlığı ve Türk Kızılay iş birliğine uygun çok yönlü bir ulusal koordinasyon ekosistemine (v2.0) dönüştürmek.

---

## 1. Mevcut Teknoloji Yığını ve Mimari Analizi

| Katman | Teknoloji / Yapı | Konum |
|---|---|---|
| **Mobil & Web İstemci** | Flutter 3.50.3 (Dart 3.x), `flutter_riverpod 2.6.1`, `dio 5.7.0`, `flutter_map 7.0.2`, `geolocator 13.0.1` | `mobile/lib/` |
| **Tasarım Sistemi** | Material 3, 8px grid (`AppSpacing`), WCAG AA (>= 4.5:1), >= 48x48 dp dokunma alanı | `mobile/lib/core/theme/app_theme.dart` |
| **Mevcut Modüller** | `auth`, `home`, `map`, `request`, `donor`, `notifications`, `eligibility`, `blood_bank`, `health_record` | `mobile/lib/features/` |
| **Backend API** | FastAPI, Pydantic v2, SQLAlchemy + Alembic, bcrypt/JWT, Rate Limiting, Prometheus `/metrics` | `backend/app/` |
| **Test & APK Derleme** | `pytest` (18 test), `flutter test` (18 test), `scripts/build_apk.ps1` (ASCII sürücü eşleme + `--no-tree-shake-icons` + font doğrulama) | `backend/tests/`, `mobile/test/`, `scripts/` |

---

## 2. Zorunlu Mühendislik Standartları (Tüm Fazlarda Geçerli)

- **Güvenlik, Doğrulama & KVKK:**
  - Rol tabanlı erişim kontrolü (**RBAC**): `donor`, `hospital`, `ministry` (`admin`), `patient`.
  - **İki Aşamalı Hastane Onayı:** Vatandaş/hasta yakını talepleri doğrudan yayına girmez (`Hastane Onayı Bekliyor (Pending)`); Hastane/Hekim Paneli onayı sonrası `"Doğrulanmış Kurumsal Talep"` rozetiyle yayınlanır.
  - **Anti-Spam & Kimlik Doğrulama Katmanı:** Yalnızca e-Devlet/e-Nabız (simülasyon) doğrulanmış hesaplar 6 haneli SMS OTP (simülasyon) ile talep açabilir; kullanıcı başına maks. 1 aktif talep, kullanıcı/protokol no için 24 saat cooldown, 24 saat yenilenmeyen taleplerde otomatik TTL arşivleme, 3 şüpheli bildirimde otomatik gizleme ve tüm aksiyonlarda **Audit Log** kaydı.
  - Hasta/donör kimlik, protokol ve telefon verilerinde **veri maskeleme** (ör. `A*** Y***`, `05** *** ** 42`).
  - Tüm yeni API uç noktalarında Pydantic doğrulama ve rate-limiting; gizli anahtarlar yalnızca `.env` üzerinden.
- **Performans:**
  - Riverpod `select` ile hedefli yeniden çizim (gereksiz re-render yok).
  - Sayfa/sekme bazlı **lazy loading** ve `LocalCache` ile TTL tabanlı önbellekleme.
- **Tasarım & Erişilebilirlik:**
  - Mevcut bordo-beyaz tasarım sistemine %100 sadakat; mobil (`360x640`, `390x844`) ve masaüstü (`1280x800+`) taşmasız responsive yerleşim.
- **Doğrulama Kapısı (Her Faz Sonunda):**
  - `flutter test` + ilgili yeni testler yeşil,
  - Canlı Web (`http://127.0.0.1:8081`) hot-restart doğrulaması,
  - Android APK uyumluluğu (`scripts/build_apk.ps1` + `MaterialIcons-Regular.otf` doğrulaması),
  - Bir sonraki faza geçmeden kullanıcı onayı.

---

## 3. Fazlar ve İlerleme Takibi

| Faz | Başlık | Kapsam Özeti | Durum | TODO Dosyası |
|---|---|---|---|---|
| **Faz V2-1** | Çoklu Rol Mimarisi (RBAC), Kurumsal Portallar ve İki Aşamalı Hastane Onayı | Hastane/Hekim Portalı, Bakanlık/Ulusal Komuta Merkezi, Demo Rol Seçici, Pending→Kurumsal Onay Kuyruğu ve Zorunlu Protokol/Bölüm Formu | ✅ Tamamlandı | [faz-v2-1.md](docs/phases/faz-v2-1.md) |
| **Faz V2-2** | Hemovijilans ve "Kanım Nerede?" Yaşam Döngüsü | 5 aşamalı canlı takip çizelgesi, QR kodlu Hayat Kurtaran Sertifikası, PDF dışa aktarım | ✅ Tamamlandı | [faz-v2-2.md](docs/phases/faz-v2-2.md) |
| **Faz V2-3** | Çok Yönlü Bağış ve Nadir Kan Grubu Sistemi | Tam Kan, Aferez (Trombosit), Plazma, Kök Hücre (TÜRKÖK); dinamik geri sayım; Nadir alt gruplar | ✅ Tamamlandı | [faz-v2-3.md](docs/phases/faz-v2-3.md) |
| **Faz V2-4** | Yapay Zeka Stok Tahmin ve Akıllı Eşleştirme Motoru | 7–14 günlük stok tükenme tahmini grafikleri; çok kriterli donör puanlama & kademeli dalga çağrısı | ✅ Tamamlandı | [faz-v2-4.md](docs/phases/faz-v2-4.md) |
| **Faz V2-5** | Afet/Kriz Modu ve Çevrimdışı (Offline) Acil Kart | Tek tıkla Ulusal Afet/Kriz Modu şeridi; çevrimdışı önbellekli QR Kodlu Acil Sağlık Kartı | ✅ Tamamlandı | [faz-v2-5.md](docs/phases/faz-v2-5.md) |
| **Faz V2-6** | Sağlık Bakanlığı Standartları, Anti-Spam Güvenlik Katmanı ve APK Hazırlığı | e-Devlet/e-Nabız giriş & SMS OTP simülasyonu, 1 aktif talep/24s cooldown/24s TTL, 3 raporda gizleme, Audit Log, KVKK maskeleme & final APK | ✅ Tamamlandı | [faz-v2-6.md](docs/phases/faz-v2-6.md) |
| **Faz V2-7** | İleri Hemovijilans, Akıllı Asistan, Kurumsal Kampanyalar ve Kamu Standartları | Soğuk zincir sıcaklık grafiği & ihlal alarmı, 24s bağış sonrası yan etki bildirimi, Akıllı Uygunluk Asistanı, Sessiz Saatler, Üniversite/Kurum Kampanyaları & Mobil Kan Otobüsü talebi, WCAG Erişilebilirlik (Yüksek Kontrast & Yazı Boyutu) ve TR/EN i18n | ✅ Tamamlandı | [faz-v2-7.md](docs/phases/faz-v2-7.md) |

---

## 4. Planlanan Yeni Modül Yapısı (`mobile/lib/features/`)

```text
mobile/lib/features/
├── auth/            (Güncelleme: ministry/admin rolü, Demo Rol Seçici, e-Devlet/e-Nabız simülasyonu)
├── hospital/        (Faz V2-1 & V2-7: Hastane/Hekim Portalı, protokol istemi, hastane stoku, cross-match, Soğuk Zincir sıcaklık takibi)
├── ministry/        (Faz V2-1, V2-5 & V2-7: Ulusal Komuta Merkezi, il ısı haritası, kan otobüsü talepleri, Afet Modu, Soğuk Zincir ihlal alarmları)
├── hemovigilance/   (Faz V2-2 & V2-7: "Kanım Nerede?" 5 aşamalı izleme, QR sertifika, PDF dışa aktarım, 24s bağış sonrası yan etki bildirimi)
├── eligibility/     (Faz V2-3 & V2-7: Çoklu bağış türü bekleme motoru, nadir alt grup profili, Akıllı Uygunluk Asistanı)
├── notifications/   (Faz V2-7: Sessiz Saatler — 23:00–08:00 susturma & kendi kan grubunda Kritik/Afet önceliği)
├── campaigns/       (Faz V2-7: Üniversite/Kurum Kodu ile katılım, kurumlar arası liderlik tablosu, Mobil Kan Otobüsü talep formu)
├── blood_bank/      (Faz V2-4: 7–14 günlük AI stok tahmin grafikleri & kritik uyarılar)
├── request/         (Faz V2-4: Akıllı donör puanlama & kademeli 1./2. dalga çağrı simülasyonu)
└── health_record/   (Faz V2-3, V2-5, V2-6: Nadir alt grup, çevrimdışı QR acil kart, e-Nabız sync)
```

> **Not (`core/` güncellemeleri — Faz V2-7):** `mobile/lib/core/theme/` (Yüksek Kontrast Modu & Yazı Boyutu ölçekleme: Normal / Büyük / Çok Büyük) ve `mobile/lib/core/l10n/` (TR / EN anlık çoklu dil altyapısı).
