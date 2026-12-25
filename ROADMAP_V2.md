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
| **Faz V2-8** | Uluslararası Standartlar (ISBT 128 & FEFO), Kurumsal BI ve Sistem Sağlığı | ISBT 128 Barkod Üretici/Doğrulayıcı, FEFO stok sıralama & Hastaneler Arası Acil Transfer/Takas öneri motoru, Resmi PDF/CSV/Excel BI Raporlama, 5070 sayılı kanun e-İmza simülasyonu, DevOps Entegrasyon & Sistem Sağlığı paneli, KVKK Veri Taşınabilirliği (JSON/PDF & hesap dondurma/silme), Resmi Madalya Sistemi (10/25/35/45) ve `.ics` Takvim + Bağış Öncesi Hazırlık Kontrol Listesi | ✅ Tamamlandı | [faz-v2-8.md](docs/phases/faz-v2-8.md) |
| **Faz V2-9** | İleri Klinik Güvenlik, Ulusal Kriz Simülatörü ve Kriptografik Hemovijilans | Hasta Başı Çift Barkod Doğrulama (Bedside Verification), Kan Bileşeni İhtiyaç Hesaplayıcı, Antikor & Geçmiş Reaksiyon kontrolü, "What-If" Ulusal Kriz Simülatörü, Canlı Acil Transfer Takibi (ETA & sıcaklık), Bölge Laboratuvarı İş Yükü Dengeleme (NAT/ELISA), Donör Hemoglobin/Vital Trend Analizi & Churn Tahmini, SHA-256 Hemovijilans Zinciri (Ledger) ve Dijital Donör Sorgulama Formu (QR/PDF) | ✅ Tamamlandı | [faz-v2-9.md](docs/phases/faz-v2-9.md) |
| **Faz V2-10** | Bakanlık Karar Destek, Kamu Ekonomisi (ROI) ve Ulusal Entegrasyon Köprüleri | Maliyet Tasarrufu & Fire Ekonomisi (ROI) + SGK/MEDULA SUT Kodu faturalandırma özeti, MHRS Randevu Senkronizasyonu + 112 ASOS & AFAD Ön Hazırlık Acil Kan İstemi Köprüsü, Epidemiyolojik Erken Uyarı Radarı (anonimleştirilmiş il/ilçe tarama trendi), Ulusal Hemovijilans Transfüzyon Reaksiyon Bildirim Formu (PDF) & Veri Egemenliği/Güvenlik Denetim Özeti (KVKK/ISO 27001/Yerli DC) ve Bakan/Üst Yönetim Tek Ekran Özeti (Executive Dashboard) | ✅ Tamamlandı | [faz-v2-10.md](docs/phases/faz-v2-10.md) |
| **Faz V2-11** | Dijital İkiz, Genotipik Eşleştirme, Federe Öğrenme ve Uluslararası Nadir Kan Ağı (Ar-Ge Katmanı) | Ulusal Kan Tedarik Zinciri Canlı Dijital İkizi & 72 saatlik darboğaz tespitiyle tek tıkla onaylanabilir Otonom Lojistik Emirleri, Kronik Hastalar (Talasemi & Orak Hücre) için Genotipik Eşleştirme (Rh, Kell, Kidd, Duffy, MNS) & Alloimmünizasyon Risk Analizi, Sıfır Veri Paylaşımlı Federe Öğrenme (Federated Learning & Differential Privacy) Mimari/Güvenlik İzleme Paneli ve WHO/IRDP Uluslararası Nadir Kan Ağı (Bombay fenotipi, Rh null vb.) sınır ötesi talep & kriyoprezervasyon stok köprüsü | ✅ Tamamlandı | [faz-v2-11.md](docs/phases/faz-v2-11.md) |
| **Faz V2-12** | Geriye Dönük İzleme (Lookback / Recall) ve Siber Güvenlik (SIEM / Zero-Trust) | Bağış sonrası risk tespitinde tüm kan bileşenlerinin (eritrosit, trombosit, plazma) ISBT 128 üzerinden geriye dönük izlenmesi, tek tıkla Acil Geri Çağırma (Recall) & karantina kilidi, alıcı hastane/hekim Lookback bildirimi; Komuta Merkezi SIEM canlı tehdit/anomali izleme, Zero-Trust adım-yükseltme (Step-Up) doğrulaması ve en az ayrıcalık denetim matrisi | ✅ Tamamlandı | [faz-v2-12.md](docs/phases/faz-v2-12.md) |
| **Faz V2-13** | Sosyal Etki, Canlı Paylaşım, Şehirler Arası Takas ve Toparlanma Koçu | Hastane onaylı talepler için tek tıkla Dinamik Paylaşım Linki & indirilebilir/paylaşılabilir Hikaye Kartı (doluluk dolunca otomatik kapanma + KVKK gizleme), Şehirler Arası Planlı Ameliyat & Takas Kodu sistemi, Onkoloji/Lösemi hastaları için "Umut Nöbeti" Aylık Trombosit Takvimi (2 gün önceden hatırlatma simülasyonu), Donör "Mini Check-Up Özeti" ve 72 Saatlik Toparlanma Koçu | ✅ Tamamlandı | [faz-v2-13.md](docs/phases/faz-v2-13.md) |
| **Faz V2-14** | Kaynak & Sarf Malzeme Yönetimi, ISO 15189 Kalibrasyon Denetimi ve İş Sürekliliği (DR) | Bağış koltuğu, aferez/santrifüj cihazı ve kritik sarf malzeme (kan torbası, NAT/ELISA kiti, aferez seti) stok takibi + tek tıkla Merkezi Tedarik Talebi; ISO 15189 Merkez Akreditasyon, kalibrasyon & EQA denetimi (süresi geçen cihazda otomatik kırmızı blokaj + Audit Log); Komuta Merkezi Aktif-Aktif Veri Merkezi RPO/RTO & tek tıkla Failover Tatbikatı DR Monitörü | ✅ Tamamlandı | [faz-v2-14.md](docs/phases/faz-v2-14.md) |
| **Faz V2-15** | Kırsal Erişim (Lite Mod), Otolog Bağış, Canlı Merkez Sırası ve Aile Ağı | Tek tıkla / yavaş bağlantıda otomatik önerilen "Lite / Düşük Veri Modu" (ağır görsel/animasyon/harita olmadan metin tabanlı ultra hafif acil çağrı, en yakın merkez & temel randevu); Kan Merkezleri anlık yoğunluk (Düşük/Orta/Yoğun), tahmini bekleme süresi ve Online Sıra Numarası + sıra yaklaşınca bildirim simülasyonu; KVKK onaylı Aile & Yakın Çevre Kan Ağı (tek tıkla tüm ağa konum + acil kan çağrısı); Hastane/Donör Otolog (kendi kendine) kan bağışı takibi (ameliyat tarihi, ünite barkodu, saklama geri sayımı, rezervasyon kilidi) | ✅ Tamamlandı | [faz-v2-15.md](docs/phases/faz-v2-15.md) |
| **Faz V2-16** | Gönüllü Kan Elçisi, Sadakat Ekosistemi, Kriz İletişimi ve Sınır Ötesi Köprü | Gönüllü Kan Elçisi (Muhtar/Kulüp/STK) paneli, aylık hedef, özel davet linki/kodu ve canlı etki takibi; Sağlık & Sosyal Teşvik Puanı (Sadakat Ekosistemi) & QR kodlu check-up/sigorta/kültür-ulaşım kuponları (simülasyon); Bakanlık Kriz İletişimi & Kamu Spotu Merkezi (il/kan grubu/aciliyet seçimiyle tek tıkla SMS, X/Instagram ve Basın Bülteni metni + yayın simülasyonu); Sınır Ötesi Afet ve Kan Köprüsü (komşu ülkeler/AB/TDT talep-teklif, gümrük hızlı geçiş evrakı, soğuk zincir lojistik & ortak stok koordinasyonu) | ✅ Tamamlandı | [faz-v2-16.md](docs/phases/faz-v2-16.md) |

---

## 4. Planlanan Yeni Modül Yapısı (`mobile/lib/features/`)

```text
mobile/lib/features/
├── auth/            (Güncelleme: ministry/admin rolü, Demo Rol Seçici, e-Devlet/e-Nabız simülasyonu)
├── hospital/        (Faz V2-1, V2-7, V2-8, V2-9, V2-10, V2-11, V2-12, V2-13, V2-14, V2-15: Hastane/Hekim Portalı, protokol istemi, hastane stoku, cross-match, Soğuk Zincir, ISBT 128 & FEFO, Acil Transfer/Takas, BI Rapor, 5070 e-İmza, Bedside Verification, İhtiyaç Hesaplayıcı, Antikor Kontrolü, ROI & Fire Tasarrufu, SGK/MEDULA SUT Kodu, 112 ASOS Ön Hazırlık İstemi, Ulusal Hemovijilans Transfüzyon Reaksiyon Formu PDF, Talasemi/Orak Hücre Genotipik Eşleştirme & Kişiye Özel Donör Havuzu, IRDP/WHO Nadir Kan Talebi, Lookback & Acil Geri Çağırma / Recall, Şehirler Arası Planlı Ameliyat Takas Kodu Üretimi, Umut Nöbeti Trombosit Takvimi Onayı, Kaynak & Sarf Planlama, ISO 15189 Kalibrasyon & EQA Denetimi, Otolog Kan Bağışı Yönetimi & Rezervasyon Kilidi)
├── ministry/        (Faz V2-1, V2-5, V2-7, V2-8, V2-9, V2-10, V2-11, V2-12, V2-14, V2-16: Ulusal Komuta Merkezi, il ısı haritası, kan otobüsü, Afet Modu, BI Raporlama, DevOps Sistem Sağlığı, "What-If" Kriz Simülatörü, Canlı Transfer Takibi, Bölge Lab İş Yükü Dengeleme, Kamu Ekonomisi ROI, 112 ASOS & AFAD Köprüsü, Epidemiyolojik Erken Uyarı Radarı, Veri Egemenliği & Güvenlik Denetim Özeti, Bakan/Üst Yönetim Tek Ekran Özeti, Canlı Dijital İkiz & Otonom Lojistik Emirleri, Federe Öğrenme & Differential Privacy İzleme Paneli, IRDP/WHO Uluslararası Kriyoprezervasyon Stok Köprüsü, Ulusal Lookback/Recall Koordinasyonu, SIEM / Zero-Trust Güvenlik Merkezi, Ulusal Sarf/Tedarik & ISO 15189 Akreditasyon Denetimi, İş Sürekliliği & DR Failover Monitörü, Kriz İletişimi & Kamu Spotu Merkezi, Sınır Ötesi Afet & Kan Köprüsü)
├── hemovigilance/   (Faz V2-2, V2-7, V2-8, V2-9: "Kanım Nerede?" 5 aşamalı izleme, QR sertifika, PDF dışa aktarım, 24s yan etki, ISBT 128 doğrulama, SHA-256 Hemovijilans Zinciri / Ledger)
├── donor/           (Faz V2-3, V2-8, V2-9, V2-13, V2-15, V2-16: Donör profili, Resmi Madalya ilerleme çubuğu 10/25/35/45, Randevu .ics + Hazırlık Kontrol Listesi, Hemoglobin/Vital Trend Analizi & Churn Tahmini, Dijital Sorgulama Formu QR/PDF, Şehirler Arası Takas Kodu ile Bağış/Randevu, Umut Nöbeti Trombosit Takvimi Katılımı, 72 Saatlik Toparlanma Koçu, Otolog Bağış Takibi, Sağlık & Sosyal Teşvik Puanı / Sadakat Kuponları)
├── eligibility/     (Faz V2-3 & V2-7: Çoklu bağış türü bekleme motoru, nadir alt grup profili, Akıllı Uygunluk Asistanı)
├── notifications/   (Faz V2-7, V2-13, V2-15: Sessiz Saatler — 23:00–08:00 susturma & kendi kan grubunda Kritik/Afet önceliği, Umut Nöbeti 2 gün önce otomatik hatırlatma simülasyonu, Online Sıra Yaklaşma & Aile Ağı Acil Çağrı bildirimleri)
├── campaigns/       (Faz V2-7, V2-16: Üniversite/Kurum Kodu ile katılım, kurumlar arası liderlik tablosu, Mobil Kan Otobüsü talep formu, Gönüllü Kan Elçisi Paneli & Özel Davet Kodu/Linki)
├── blood_bank/      (Faz V2-4, V2-10, V2-13, V2-15: 7–14 günlük AI stok tahmin grafikleri, kritik uyarılar, MHRS Randevu Senkronizasyonu, Ulusal Stok Dengeleme & Takas Kaydı, Canlı Merkez Yoğunluğu & Online Sıra Sistemi)
├── request/         (Faz V2-4, V2-13: Akıllı donör puanlama & kademeli 1./2. dalga çağrı simülasyonu, Canlı Acil Paylaşım Kartı & Dinamik Link / Hikaye Görseli)
└── health_record/   (Faz V2-3, V2-5, V2-6, V2-8, V2-13, V2-15: Nadir alt grup, çevrimdışı QR acil kart, e-Nabız sync, KVKK Veri Taşınabilirliği JSON/PDF & hesap dondurma/silme, Kişisel Sağlık Özeti Mini Check-Up Kartı, Aile & Yakın Çevre Kan Ağı)
```

> **Not (`core/` güncellemeleri — Faz V2-7 & V2-15):** `mobile/lib/core/theme/` (Yüksek Kontrast Modu & Yazı Boyutu ölçekleme: Normal / Büyük / Çok Büyük), `mobile/lib/core/l10n/` (TR / EN anlık çoklu dil altyapısı) ve `mobile/lib/core/connectivity/` (2G / Kırsal Düşük İnternet algılama + tek tıkla "Lite / Düşük Veri Modu" durum yönetimi).
