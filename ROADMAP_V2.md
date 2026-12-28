# Ulusal Kan, Aferez ve Hemovijilans Koordinasyon Ekosistemi — Yol Haritası (v2.0)

> **Hedef:** Mevcut *Akıllı Kan Bağışı* web ve mobil (Android APK) uygulamasının bordo-beyaz kurumsal tasarım dilini (`#C8102E`, `#4A0B16`, `#221419`, `#F5F3F7`), çalışan ekranlarını ve APK uyumluluğunu **kesinlikle bozmadan**, T.C. Sağlık Bakanlığı ve Türk Kızılay iş birliğine uygun çok yönlü bir ulusal koordinasyon ekosistemine (v2.0) dönüştürmek.

---

## Proje Durum Özeti

| Gösterge | Değer |
|---|---|
| **Toplam Faz Sayısı** | **17 Faz** (Faz V2-1 – Faz V2-16 + Final Fazı) |
| **Tamamlanma Oranı** | **16 / 17 Faz %100 Tamamlandı**, Final Fazı **%73** (OWASP/KVKK Güvenlik 18/18 %100; Web Code Splitting & 60 FPS ince ayar planlandı) — **Genel İlerleme: ~%97** |
| **Desteklenen Platformlar** | **Web** (Responsive Masaüstü & Mobil Tarayıcı) & **Android APK** (`scripts/build_apk.ps1`, R8 sıkıştırmalı release) |
| **Güvenlik Denetimi** | **18 / 18 Bulgu Çözüldü** (6 Kritik, 5 Yüksek, 4 Orta, 3 Düşük) — [SECURITY_AUDIT_REPORT.md](SECURITY_AUDIT_REPORT.md) |
| **Test Kapsamı** | **Backend:** 6 test dosyası (`27/27 pytest` yeşil) • **Mobil/Web:** 23 Flutter birim & widget test dosyası (`mobile/test/`) |

---

## 1. Mevcut Teknoloji Yığını ve Mimari Analizi

| Katman | Teknoloji / Yapı | Konum |
|---|---|---|
| **Mobil & Web İstemci** | Flutter 3.50.3 (Dart 3.x), `flutter_riverpod 2.6.1`, `dio 5.7.0`, `flutter_map 7.0.2`, `geolocator 13.0.1` | `mobile/lib/` |
| **Tasarım Sistemi & Çekirdek** | Material 3, 8px grid (`AppSpacing`), WCAG AA (>= 4.5:1), >= 48x48 dp dokunma alanı, `security`, `connectivity` (Lite Mod), `l10n` (TR/EN), `cache` | `mobile/lib/core/` |
| **Aktif Modüller (14 Modül)** | `auth`, `blood_bank`, `campaigns`, `donor`, `eligibility`, `health_record`, `hemovigilance`, `home`, `hospital`, `map`, `medical`, `ministry`, `notifications`, `request` | `mobile/lib/features/` |
| **Backend API** | FastAPI, Pydantic v2, SQLAlchemy + Alembic, bcrypt/JWT, `AccountLockoutTracker`, `SecurityHeadersMiddleware`, Rate Limiting, Prometheus `/metrics` (Admin korumalı) | `backend/app/` |
| **Test & APK Derleme** | `pytest` (27 test / 6 dosya), `flutter test` (23 test dosyası), `scripts/build_apk.ps1` (ASCII sürücü eşleme + R8 + `--no-tree-shake-icons` + font doğrulama) | `backend/tests/`, `mobile/test/`, `scripts/` |

---

## 2. Zorunlu Mühendislik Standartları (Tüm Fazlarda Geçerli)

- **Güvenlik, Doğrulama & KVKK:**
  - Rol tabanlı erişim kontrolü (**RBAC**): `donor`, `hospital`, `ministry` (`admin`), `patient`.
  - **İki Aşamalı Hastane Onayı:** Vatandaş/hasta yakını talepleri doğrudan yayına girmez (`Hastane Onayı Bekliyor (Pending)`); Hastane/Hekim Paneli onayı sonrası `"Doğrulanmış Kurumsal Talep"` rozetiyle yayınlanır.
  - **Anti-Spam & Kimlik Doğrulama Katmanı:** Yalnızca e-Devlet/e-Nabız (simülasyon) doğrulanmış hesaplar 6 haneli SMS OTP (simülasyon) ile talep açabilir; kullanıcı başına maks. 1 aktif talep, kullanıcı/protokol no için 24 saat cooldown, 24 saat yenilenmeyen taleplerde otomatik TTL arşivleme, 3 şüpheli bildirimde otomatik gizleme ve tüm aksiyonlarda **Audit Log** kaydı.
  - Hasta/donör kimlik, protokol ve telefon verilerinde **veri maskeleme** (ör. `A*** Y***`, `05** *** ** 42`).
  - Tüm yeni API uç noktalarında Pydantic doğrulama, brute-force kilit mekanizması ve rate-limiting; gizli anahtarlar yalnızca `.env` üzerinden.
- **Performans:**
  - Riverpod `select` ile hedefli yeniden çizim (gereksiz re-render yok).
  - Sayfa/sekme bazlı **lazy loading**, sıfır arka plan timer sızıntısı ve `LocalCache` ile TTL tabanlı önbellekleme.
- **Tasarım & Erişilebilirlik:**
  - Mevcut bordo-beyaz tasarım sistemine %100 sadakat; mobil (`360x640`, `390x844`) ve masaüstü (`1280x800+`) taşmasız responsive yerleşim.
- **Doğrulama Kapısı (Her Faz Sonunda):**
  - `flutter test` + `pytest` testleri yeşil,
  - Canlı Web (`http://127.0.0.1:8081` / `flutter build web --no-tree-shake-icons`) doğrulaması,
  - Android APK uyumluluğu (`scripts/build_apk.ps1` + `MaterialIcons-Regular.otf` doğrulaması),
  - Bir sonraki faza geçmeden kullanıcı onayı.

---

## 3. Fazlar ve İlerleme Takibi

| Faz | Başlık | Kapsam Özeti | Durum | TODO / Rapor Dosyası |
|---|---|---|---|---|
| **Faz V2-1** | Çoklu Rol Mimarisi (RBAC), Kurumsal Portallar ve İki Aşamalı Hastane Onayı | Hastane/Hekim Portalı, Bakanlık/Ulusal Komuta Merkezi, Demo Rol Seçici, Pending→Kurumsal Onay Kuyruğu ve Zorunlu Protokol/Bölüm Formu | ✅ Tamamlandı | [faz-v2-1.md](docs/phases/faz-v2-1.md) |
| **Faz V2-2** | Hemovijilans ve "Kanım Nerede?" Yaşam Döngüsü | 5 aşamalı canlı takip çizelgesi, QR kodlu Hayat Kurtaran Sertifikası, PDF dışa aktarım | ✅ Tamamlandı | [faz-v2-2.md](docs/phases/faz-v2-2.md) |
| **Faz V2-3** | Çok Yönlü Bağış ve Nadir Kan Grubu Sistemi | Tam Kan, Aferez (Trombosit), Plazma, Kök Hücre (TÜRKÖK); dinamik geri sayım; Nadir alt gruplar | ✅ Tamamlandı | [faz-v2-3.md](docs/phases/faz-v2-3.md) |
| **Faz V2-4** | Yapay Zeka Stok Tahmin ve Akıllı Eşleştirme Motoru | 7–14 günlük stok tükenme tahmini grafikleri; çok kriterli donör puanlama & kademeli dalga çağrısı | ✅ Tamamlandı | [faz-v2-4.md](docs/phases/faz-v2-4.md) |
| **Faz V2-5** | Afet/Kriz Modu ve Çevrimdışı (Offline) Acil Kart | Tek tıkla Ulusal Afet/Kriz Modu şeridi; çevrimdışı önbellekli QR Kodlu Acil Sağlık Kartı | ✅ Tamamlandı | [faz-v2-5.md](docs/phases/faz-v2-5.md) |
| **Faz V2-6** | Sağlık Bakanlığı Standartları, Anti-Spam Güvenlik Katmanı ve APK Hazırlığı | e-Devlet/e-Nabız giriş & SMS OTP simülasyonu, 1 aktif talep/24s cooldown/24s TTL, 3 raporda gizleme, Audit Log, KVKK maskeleme & final APK | ✅ Tamamlandı | [faz-v2-6.md](docs/phases/faz-v2-6.md) |
| **Faz V2-7** | İleri Hemovijilans, Akıllı Asistan, Kurumsal Kampanyalar ve Kamu Standartları | Soğuk zincir sıcaklık grafiği & ihlal alarmı, 24s bağış sonrası yan etki bildirimi, Akıllı Uygunluk Asistanı, Sessiz Saatler, Üniversite/Kurum Kampanyaları & Mobil Kan Otobüsü talebi, WCAG Erişilebilirlik (Yüksek Kontrast & Yazı Boyutu) ve TR/EN i18n | ✅ Tamamlandı | [faz-v2-7.md](docs/phases/faz-v2-7.md) |
| **Faz V2-8** | Uluslararası Standartlar (ISBT 128 & FEFO), Kurumsal BI ve Sistem Sağlığı | ISBT 128 Barkod Üretici/Doğrulayıcı, FEFO stok sıralama & Hastaneler Arası Acil Transfer/Takas öneri motoru, Resmi PDF/CSV/Excel BI Raporlama, 5070 sayılı kanun e-İmza simülasyonu, DevOps Entegrasyon & Sistem Sağlığı paneli, KVKK Veri Taşınabilirliği (JSON/PDF & hesap dondurma/silme), Resmi Madalya Sistemi (10/25/35/45) ve `.ics` Takvim + Bağış Öncesi Hazırlık Kontrol Listesi | ✅ Tamamlandı | [faz-v2-8.md](docs/phases/faz-v2-8.md) |
| **Faz V2-9** | İleri Klinik Güvenlik, Ulusal Kriz Simülatörü ve Kriptografik Hemovijilans | Hasta Başı Çift Barkod Doğrulama (Bedside Verification), Kan Bileşeni İhtiyaç Hesaplayıcı, Antikor & Geçmiş Reaksiyon kontrolü, "What-If" Ulusal Kriz Simülatörü, Canlı Acil Transfer Takibi (ETA & sıcaklık), Bölge Laboratuvarı İş Yükü Dengeleme (NAT/ELISA), Donör Hemoglobin/Vital Trend Analizi & Churn Tahmini, SHA-256 Hemovijilans Zinciri (Ledger) ve Dijital Donör Sorgulama Formu (QR/PDF) | ✅ Tamamlandı | [faz-v2-9.md](docs/phases/faz-v2-9.md) |
| **Faz V2-10** | Bakanlık Karar Destek & Ulusal Köprüler | Fire Ekonomisi / ROI Paneli, SGK/MEDULA (SUT) uyumu, MHRS & 112 ASOS / AFAD köprüleri, Epidemiyolojik Erken Uyarı Radarı, Ulusal Hemovijilans Reaksiyon Bildirim Formu (PDF), Veri Egemenliği rozeti (KVKK/ISO 27001/Yerli DC) ve Üst Yönetim Özeti (Executive View) | ✅ Tamamlandı | [faz-v2-10.md](docs/phases/faz-v2-10.md) |
| **Faz V2-11** | Ar-Ge & İleri Teknolojiler | Ulusal Kan Tedarik Zinciri Dijital İkizi (Otonom Dengeleme & 72s darboğaz tespiti), Talasemi/Orak Hücre Genotipik Eşleştirme (Rh, Kell, Kidd, Duffy, MNS), Federe Öğrenme (Federated Learning & Differential Privacy) Mimari Paneli ve Uluslararası Nadir Kan Ağı (IRDP / WHO) sınır ötesi kriyoprezervasyon stok köprüsü | ✅ Tamamlandı | [faz-v2-11.md](docs/phases/faz-v2-11.md) |
| **Faz V2-12** | Hemovijilans & Siber Güvenlik | Geriye Dönük İzleme ve Acil Geri Çağırma (Lookback / Recall Protokolü — ISBT 128 bileşen ağacı, karantina kilidi, alıcı hastane bildirimi), Siber Güvenlik & Veri Sızıntısı Önleme (SIEM / DLP / Zero-Trust Step-Up doğrulama ve en az ayrıcalık matrisi) | ✅ Tamamlandı | [faz-v2-12.md](docs/phases/faz-v2-12.md) |
| **Faz V2-13** | Sosyal Etki & Saha Çözümleri | Canlı Acil Paylaşım Kartı (dinamik link & hikaye görseli, dolunca otomatik kapanma), Şehirler Arası Planlı Ameliyat & Takas Bağışı Kodu, Onkoloji/Lösemi "Umut Nöbeti" Trombosit Takvimi (2 gün önce hatırlatma), Donör Mini Check-Up Özeti & 72 Saatlik Toparlanma Koçu | ✅ Tamamlandı | [faz-v2-13.md](docs/phases/faz-v2-13.md) |
| **Faz V2-14** | Operasyonel Süreklilik & Kalite | Sarf Malzeme/Reaktif ve Cihaz Kapasite Yönetimi (tek tıkla merkezi tedarik), ISO 15189 Akreditasyon & Kalibrasyon Denetimi (süresi geçen cihazda kırmızı blokaj + Audit Log), İş Sürekliliği ve Felaket Kurtarma (DR) Monitörü (Aktif-Aktif RPO/RTO & Failover tatbikatı) | ✅ Tamamlandı | [faz-v2-14.md](docs/phases/faz-v2-14.md) |
| **Faz V2-15** | Erişilebilirlik & Vatandaş Deneyimi | Düşük İnternet (2G/Kırsal) Lite Modu (ultra hafif metin tabanlı arayüz), Canlı Merkez Yoğunluğu & Online Sıra Sistemi (bekleme süresi & sıra bildirimi), Aile & Yakın Çevre Kan Ağı (KVKK onaylı tek tık acil çağrı) ve Otolog (Kendi Kendine) Kan Bağışı Takibi | ✅ Tamamlandı | [faz-v2-15.md](docs/phases/faz-v2-15.md) |
| **Faz V2-16** | Toplumsal Yaygınlaştırma & Global Koordinasyon | Gönüllü Kan Elçisi Paneli (Muhtar/Kulüp/STK hedef & davet linki/kodu), Sağlık & Sosyal Teşvik Puanı (Sadakat Ekosistemi & QR kuponlar), Kriz İletişimi & Kamu Spotu Merkezi (SMS/Sosyal Medya/Basın Bülteni) ve Sınır Ötesi Afet ve Kan Köprüsü (AB/TDT/Komşu Ülkeler) | ✅ Tamamlandı | [faz-v2-16.md](docs/phases/faz-v2-16.md) |
| **Final Fazı** | Performans (60 FPS) & Güvenlik Sıkılaştırması | OWASP Top 10 / MASVS / KVKK güvenlik sıkılaştırması (18/18 bulgu çözüldü, 27/27 backend güvenlik testi) ve Web + APK 60 FPS optimizasyonu (Lazy Loading, 144 `.select()`, timer temizliği, R8 tamamlandı; Web `deferred as` Code Splitting & sistematik `RepaintBoundary` profili planlandı) | 🟡 Kısmen Tamamlandı (Güvenlik %100) | [faz-final-perf-sec.md](docs/phases/faz-final-perf-sec.md) • [SECURITY_AUDIT_REPORT.md](SECURITY_AUDIT_REPORT.md) |

---

## 4. Faz Bazlı Hızlı Kontrol Listesi

- [x] **Faz V2-1:** Çoklu Rol Mimarisi (RBAC), Kurumsal Portallar ve İki Aşamalı Hastane Onayı
- [x] **Faz V2-2:** Hemovijilans ve "Kanım Nerede?" Yaşam Döngüsü
- [x] **Faz V2-3:** Çok Yönlü Bağış ve Nadir Kan Grubu Sistemi
- [x] **Faz V2-4:** Yapay Zeka Stok Tahmin ve Akıllı Eşleştirme Motoru
- [x] **Faz V2-5:** Afet/Kriz Modu ve Çevrimdışı (Offline) Acil Kart
- [x] **Faz V2-6:** Sağlık Bakanlığı Standartları, Anti-Spam Güvenlik Katmanı ve APK Hazırlığı
- [x] **Faz V2-7:** İleri Hemovijilans, Akıllı Asistan, Kurumsal Kampanyalar ve Kamu Standartları
- [x] **Faz V2-8:** Uluslararası Standartlar (ISBT 128 & FEFO), Kurumsal BI ve Sistem Sağlığı
- [x] **Faz V2-9:** İleri Klinik Güvenlik, Ulusal Kriz Simülatörü ve Kriptografik Hemovijilans
- [x] **Faz V2-10:** Bakanlık Karar Destek & Ulusal Köprüler (ROI, SGK/MEDULA SUT, MHRS, 112 ASOS/AFAD, Epidemiyoloji Radarı, Executive View)
- [x] **Faz V2-11:** Ar-Ge & İleri Teknolojiler (Dijital İkiz, Genotipik Eşleştirme, Federe Öğrenme, IRDP/WHO)
- [x] **Faz V2-12:** Hemovijilans & Siber Güvenlik (Lookback/Recall Protokolü, SIEM / DLP / Zero-Trust)
- [x] **Faz V2-13:** Sosyal Etki & Saha Çözümleri (Canlı Paylaşım Kartı, Şehirler Arası Takas Kodu, Umut Nöbeti, Mini Check-Up & 72s Toparlanma Koçu)
- [x] **Faz V2-14:** Operasyonel Süreklilik & Kalite (Sarf/Reaktif & Cihaz Kapasitesi, ISO 15189 Kalibrasyon Denetimi, DR Monitörü)
- [x] **Faz V2-15:** Erişilebilirlik & Vatandaş Deneyimi (2G/Kırsal Lite Modu, Canlı Merkez Yoğunluğu & Online Sıra, Aile Kan Ağı, Otolog Bağış Takibi)
- [x] **Faz V2-16:** Toplumsal Yaygınlaştırma & Global Koordinasyon (Gönüllü Kan Elçisi, Sadakat Ekosistemi, Kriz İletişimi & Kamu Spotu, Sınır Ötesi Afet Köprüsü)
- [x] **Final Fazı (Bölüm 1 — Güvenlik):** OWASP / MASVS / KVKK Güvenlik Sıkılaştırması (`SECURITY_AUDIT_REPORT.md`, 18/18 bulgu & 27/27 pytest)
- [ ] **Final Fazı (Bölüm 2 — 60 FPS İnce Ayar):** Web `deferred as` Code Splitting, sistematik `RepaintBoundary` / 60 FPS frame profili ve final Flutter SDK regresyon doğrulaması (`docs/phases/faz-final-perf-sec.md`)

---

## 5. Modül Yapısı (`mobile/lib/features/` & `mobile/lib/core/`)

```text
mobile/lib/features/
├── auth/            (RBAC roller, Demo Rol Seçici [sadece debug/demo], e-Devlet/e-Nabız simülasyonu)
├── hospital/        (Faz V2-1, V2-7..V2-15: Hastane/Hekim Portalı, protokol istemi, hastane stoku, cross-match, Soğuk Zincir, ISBT 128 & FEFO, Acil Transfer/Takas, BI Rapor, 5070 e-İmza, Bedside Verification, İhtiyaç Hesaplayıcı, Antikor Kontrolü, ROI & Fire Tasarrufu, SGK/MEDULA SUT Kodu, 112 ASOS Ön Hazırlık İstemi, Ulusal Hemovijilans Transfüzyon Reaksiyon Formu PDF, Talasemi/Orak Hücre Genotipik Eşleştirme, IRDP/WHO Nadir Kan Talebi, Lookback & Recall, Şehirler Arası Planlı Ameliyat Takas Kodu, Umut Nöbeti Trombosit Takvimi Onayı, Kaynak & Sarf Planlama, ISO 15189 Kalibrasyon & EQA Denetimi, Otolog Kan Bağışı Yönetimi)
├── ministry/        (Faz V2-1, V2-5, V2-7..V2-12, V2-14, V2-16: Ulusal Komuta Merkezi, il ısı haritası, kan otobüsü, Afet Modu, BI Raporlama, DevOps Sistem Sağlığı, "What-If" Kriz Simülatörü, Canlı Transfer Takibi, Bölge Lab İş Yükü Dengeleme, Kamu Ekonomisi ROI, 112 ASOS & AFAD Köprüsü, Epidemiyolojik Erken Uyarı Radarı, Veri Egemenliği & Güvenlik Denetim Özeti, Üst Yönetim Özeti, Canlı Dijital İkiz & Otonom Lojistik Emirleri, Federe Öğrenme & Differential Privacy İzleme Paneli, IRDP/WHO Kriyoprezervasyon Stok Köprüsü, Ulusal Lookback/Recall Koordinasyonu, SIEM / Zero-Trust Güvenlik Merkezi, Ulusal Sarf/Tedarik & ISO 15189 Akreditasyon Denetimi, İş Sürekliliği & DR Failover Monitörü, Kriz İletişimi & Kamu Spotu Merkezi, Sınır Ötesi Afet & Kan Köprüsü)
├── hemovigilance/   (Faz V2-2, V2-7, V2-8, V2-9: "Kanım Nerede?" 5 aşamalı izleme, QR sertifika, PDF dışa aktarım, 24s yan etki, ISBT 128 doğrulama, SHA-256 Hemovijilans Zinciri / Ledger)
├── donor/           (Faz V2-3, V2-8, V2-9, V2-13, V2-15, V2-16: Donör profili, Resmi Madalya 10/25/35/45, Randevu .ics + Hazırlık Kontrol Listesi, Hemoglobin/Vital Trend & Churn Tahmini, Dijital Sorgulama Formu QR/PDF, Şehirler Arası Takas Kodu, Umut Nöbeti Katılımı, 72 Saatlik Toparlanma Koçu, Otolog Bağış Takibi, Sağlık & Sosyal Teşvik Puanı / Sadakat Kuponları)
├── eligibility/     (Faz V2-3 & V2-7: Çoklu bağış türü bekleme motoru, nadir alt grup profili, Akıllı Uygunluk Asistanı)
├── notifications/   (Faz V2-7, V2-13, V2-15: Sessiz Saatler 23:00–08:00 & Kritik/Afet önceliği, Umut Nöbeti 2 gün önce hatırlatma, Online Sıra Yaklaşma & Aile Ağı Acil Çağrı bildirimleri)
├── campaigns/       (Faz V2-7, V2-16: Üniversite/Kurum Kodu ile katılım, liderlik tablosu, Mobil Kan Otobüsü talep formu, Gönüllü Kan Elçisi Paneli & Özel Davet Kodu/Linki)
├── blood_bank/      (Faz V2-4, V2-10, V2-13, V2-15: 7–14 günlük AI stok tahmin grafikleri, kritik uyarılar, MHRS Randevu Senkronizasyonu, Ulusal Stok Dengeleme & Takas Kaydı, Canlı Merkez Yoğunluğu & Online Sıra Sistemi)
├── request/         (Faz V2-4, V2-13: Akıllı donör puanlama & kademeli 1./2. dalga çağrı simülasyonu, Canlı Acil Paylaşım Kartı & Dinamik Link / Hikaye Görseli)
├── health_record/   (Faz V2-3, V2-5, V2-6, V2-8, V2-13, V2-15: Nadir alt grup, çevrimdışı QR acil kart [bellek içi / sessionStorage], e-Nabız sync, KVKK Veri Taşınabilirliği JSON/PDF & hesap dondurma/silme, Mini Check-Up Özeti, Aile & Yakın Çevre Kan Ağı)
├── home/            (Ana kabuk, dinamik rol navigasyonu, LiteModeShell, hesap sayfaları)
├── map/             (Canlı harita, en yakın kan merkezleri ve yoğunluk göstergeleri)
└── medical/         (Tıbbi uygunluk ve kan grubu uyumluluk yardımcıları)
```

> **Çekirdek Katman Güncellemeleri (`mobile/lib/core/`):**
> - `core/security/`: `AppSecurityConfig` (release'de demo/simülasyon kilidi) ve `AuditLog` (değiştirilemez aksiyon günlüğü)
> - `core/theme/`: Yüksek Kontrast Modu & Yazı Boyutu ölçekleme (Normal / Büyük / Çok Büyük)
> - `core/l10n/`: TR / EN anlık çoklu dil altyapısı
> - `core/connectivity/`: 2G / Kırsal Düşük İnternet algılama + tek tıkla "Lite / Düşük Veri Modu" durum yönetimi
> - `core/network/`: `kReleaseMode` HTTPS zorunluluğu ve Dio istemcisi
