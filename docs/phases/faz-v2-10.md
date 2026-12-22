# Faz V2-10: Bakanlık Karar Destek, Kamu Ekonomisi (ROI) ve Ulusal Entegrasyon Köprüleri

**Amaç:** Mevcut bordo-beyaz kurumsal tasarım dilini (`#C8102E`, `#4A0B16`, `#221419`, `#F5F3F7`), çalışan tüm v2.0 ekranlarını ve Web + Android APK uyumluluğunu **kesinlikle bozmadan**; Sağlık Bakanlığı karar vericilerine ve kamu standartlarına yönelik son kurumsal halka olan **Kamu Ekonomisi (ROI) & SGK/MEDULA SUT eşleştirme**, **Devlet Ekosistemi Köprüleri (MHRS, 112 ASOS & AFAD)**, **Epidemiyolojik Erken Uyarı Radarı**, **Ulusal Hemovijilans Transfüzyon Reaksiyon Bildirimi (PDF) + Veri Egemenliği & Güvenlik Denetim Özeti** ve **Üst Yönetim Özeti (Executive Dashboard)** modüllerini devreye almak.

> **Zorunlu Standartlar:** Tüm yeni bileşenlerde **lazy loading** (sekme/alt sayfa bazlı yükleme), Riverpod `select` ile gereksiz render önleme, **RBAC** (`donor`, `hospital`, `ministry`), **KVKK** veri minimizasyonu ve tam anonimleştirme (özellikle epidemiyoloji radarında donör kimliklerinin sıfır ifşası), ayrıca mobil (`360x640`, `390x844`) ve web (`1280x800+`) taşmasız responsive yerleşim zorunludur.

---

## Görev Listesi (TODO)

### 1. Maliyet Tasarrufu ve Fire Ekonomisi Paneli (ROI) (`hospital/` & `ministry/`)
- [x] **Kamu Ekonomisi (ROI) Hesaplama Motoru** (`mobile/lib/features/ministry/services/roi_economy_service.dart` & modeller):
  - FEFO ve hastaneler arası takas sayesinde imha edilmekten kurtarılan kan ünitesi sayısını ve varsayılan kamu birim maliyet simülasyonu üzerinden **TL bazında aylık/yıllık kamu tasarrufunu** hesapla.
  - Aylık kurtarılan ünite ve TL tasarrufu trendini hafif `CustomPainter` grafik bileşeniyle görselleştir (harici ağır grafik paketi kullanmadan, APK dostu).
- [x] **Ekonomik Etki & Fire Tasarrufu Kartı** (`roi_economy_card.dart`):
  - Hem **Bakanlık Komuta Merkezi** hem de **Hastane/Hekim Portalı** içinde RBAC'ye uygun kapsamda (Bakanlık: ulusal toplam; Hastane: kurum bazlı tasarruf) göster.
- [x] **SGK / MEDULA (SUT Kodu) Eşleştirme ve Faturalandırma Özeti** (`mobile/lib/features/hospital/services/medula_sut_service.dart` & `medula_billing_card.dart`):
  - Hastane panelindeki kan bileşeni çıkışlarına (`Eritrosit Süspansiyonu`, `Trombosit Süspansiyonu`, `Taze Donmuş Plazma / TDP`, `Aferez Trombosit`) resmi **SGK SUT kodu** ve birim fiyat simülasyonu eşleştir.
  - Dönemsel/kurumsal faturalandırma maliyet özetini hastane panelinde kart + detay alt sayfası (bottom sheet) olarak sun.

### 2. Devlet Ekosistemi Köprüleri (MHRS, 112 ASOS & AFAD) (`blood_bank/`, `ministry/` & `hospital/`)
- [x] **MHRS Randevu Senkronizasyonu (Simülasyon)** (`mobile/lib/features/blood_bank/widgets/appointment_booking_sheet.dart`):
  - Randevu alma ekranına **"MHRS ile Senkronize Et (Simülasyon)"** anahtarı ekle.
  - Etkinleştirildiğinde benzersiz, doğrulanabilir formatta **MHRS Randevu Kodu** (ör. `MHRS-KB-2026-XXXXXX`) üret, randevu özet kartında göster ve `.ics` takvim çıktısına da işle.
- [x] **112 Acil (ASOS) & AFAD Köprüsü** (`mobile/lib/features/ministry/services/asos_afad_bridge_service.dart`, `asos_afad_bridge_card.dart` & hastane bildirimi):
  - Komuta Merkezi'ne ve Hastane Portalı'na **112 ASOS & AFAD Köprüsü** paneli ekle.
  - Simüle edilmiş bir **"Büyük Trafik Kazası"** veya **"Afet Vakası"** tetiklendiğinde, ambulans/ekip yoldayken en yakın travma merkezine otomatik **"Ön Hazırlık Acil Kan İstemi" (O Rh- stok ayırma)** kaydı ve yüksek öncelikli bildirim düşmesini sağla.
  - Hastane panelinde gelen 112/AFAD ön hazırlık istemi için **"Stok Ayır ve Onayla"** tek tık aksiyonu ve **Audit Log** kaydı ekle.

### 3. Epidemiyolojik Erken Uyarı Radarı (Halk Sağlığı) (`ministry/`)
- [x] **Anonim Epidemiyoloji Analiz Motoru** (`mobile/lib/features/ministry/services/epidemiology_radar_service.dart`):
  - Laboratuvar tarama sonuçlarında (`HBV`, `HCV`, `HIV`, `Sifiliz`) il/ilçe bazlı pozitiflik oranlarını değerlendir ve normal eşik üzeri artışlarda istatistiksel risk uyarısı (`Normal`, `İzlem`, `Erken Uyarı`) üret.
  - **KVKK Tam Anonimleştirme:** Çıktı modelinde hiçbir donör adı, TCKN, telefon veya bağışçı ID'si bulundurma; yalnızca agrega il/ilçe, enfeksiyon parametresi, oran (%) ve z-skoru/trend verisi taşı.
- [x] **Halk Sağlığı Erken Uyarı Radarı Sekmesi** (`epidemiology_radar_card.dart` & `ministry_command_page.dart`):
  - Komuta Merkezi'ne **Halk Sağlığı Radarı** sekmesi/görünümü (lazy-loaded) ekle.
  - Bölgesel risk uyarı kartları, enfeksiyon filtresi (`Tümü / HBV / HCV / HIV / Sifiliz`), simülasyon tetikleyici ("Bölgesel Artış Simüle Et") ve haftalık trend grafiği (`CustomPainter`) sun.

### 4. Ulusal Hemovijilans Rehberi ve Mevzuat Uyumluluğu (`hospital/`, `ministry/` & Ayarlar)
- [x] **Transfüzyon Reaksiyon Bildirim Formu (Ulusal Hemovijilans Rehberi)** (`mobile/lib/features/hospital/services/hemovigilance_reaction_service.dart`, `reaction_report_sheet.dart` & PDF üretici):
  - Hastane/Hekim paneline tek tıkla açılabilen, 2–3 adımda doldurulan resmi **Transfüzyon Reaksiyon Bildirim Formu** ekle (Reaksiyon tipi: *Febril Non-Hemolitik, Alerjik, Akut Hemolitik, TRALI, TACO*; Şiddet derecesi; ISBT 128 ünite no; alınan klinik aksiyon).
  - Form kaydedildiğinde **Audit Log** kaydı oluştur ve **Sağlık Bakanlığı Ulusal Hemovijilans Rehberi** formatında resmi özet + indirilebilir/yazdırılabilir **PDF çıktısı** (`pdf` paketi / mevcut export altyapısı) üret.
- [x] **Veri Egemenliği & Güvenlik Denetim Özeti Rozeti** (`mobile/lib/core/widgets/data_sovereignty_badge.dart`):
  - *"Yerli Veri Merkezi (Türkiye), KVKK, ISO 27001 ve Sağlık Bakanlığı Bilgi Güvenliği Politikaları Uyumluluk Durumu"*nu gösteren kurumsal rozeti ve tıklanınca açılan denetim özeti penceresini **Komuta Merkezi** ve **Ayarlar / Hesap** ekranına ekle.

### 5. Bakan / Üst Yönetim Tek Ekran Özeti (Executive Dashboard) (`ministry/`)
- [x] **Executive View Modu** (`mobile/lib/features/ministry/widgets/executive_dashboard_view.dart` & `ministry_provider.dart`):
  - Komuta Merkezi üst çubuğuna tek tıkla açılabilen **"Üst Yönetim Özeti (Executive View)"** geçişi ekle.
  - Karmaşık tablolardan arındırılmış, sade ve yüksek okunabilirlikli tek ekran özeti:
    - **Ulusal Kan Yeterlilik Endeksi:** Ülke genelinde kaç günlük stok kaldığı ve 8 kan grubu bazlı yeterlilik yüzdesi göstergeleri,
    - **81 İl Özet Durumu:** `Kritik` / `Normal` / `Fazla` il dağılımı ve tek bakışta durum şeridi,
    - **Üst Düzey Kamu Göstergeleri:** Yıllık kurtarılan hayat, fire tasarrufu (TL) ve vatandaş/donör memnuniyet skoru (**NPS**).

### 6. Test, Performans, Güvenlik ve Platform Doğrulaması
- [x] `mobile/test/v2_faz10_ministry_roi_bridges_test.dart` birim ve widget testlerini yaz:
  - ROI & Fire tasarrufu hesaplama ve SGK/MEDULA SUT kodu eşleştirme,
  - MHRS randevu kodu üretimi ve 112 ASOS / AFAD vakasında en yakın travma merkezine otomatik `O Rh-` ön hazırlık istemi düşmesi,
  - Epidemiyolojik Erken Uyarı Radarı eşik tespiti ve çıktıda donör PII (kimlik) bulunmadığının doğrulanması,
  - Ulusal Hemovijilans Transfüzyon Reaksiyon Formu doğrulama ve PDF byte üretimi,
  - Veri Egemenliği & Güvenlik Denetim Özeti ve Executive Dashboard yeterlilik endeksi + 81 il dağılımı.
- [x] `flutter test` (tüm mevcut + yeni testler) paketlerinin %100 yeşil olduğunu doğrula.
- [x] Web (`flutter build web --no-tree-shake-icons`) ve mobil responsive (`360x640`, `390x844`, `1280x800`) uyumluluğunu doğrula.
- [x] Android APK derleme (`scripts/build_apk.ps1`) ve `MaterialIcons-Regular.otf` + `FontManifest.json` doğrulamasını tamamla.
