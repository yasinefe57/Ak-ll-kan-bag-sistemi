# Faz V2-12: Geriye Dönük İzleme (Lookback / Recall) ve Siber Güvenlik (SIEM / Zero-Trust) *(Final Faz)*

**Amaç:** Mevcut bordo-beyaz kurumsal tasarım dilini (`#C8102E`, `#4A0B16`, `#221419`, `#F5F3F7`), çalışan tüm v2.0 ekranlarını ve Web + Android APK uyumluluğunu **kesinlikle bozmadan**; ulusal hemovijilans ve siber güvenlik standartlarını tamamlayan final katmanını (**Geriye Dönük İzleme & Acil Geri Çağırma — Lookback/Recall** ve **SIEM / Zero-Trust Siber Güvenlik Merkezi**) eklemek.

> **Zorunlu Standartlar:** Tüm yeni bileşenlerde **lazy loading** (sekme/alt görünüm bazlı tembel yükleme), Riverpod `select` ile gereksiz render önleme, **RBAC** (`hospital` ve `ministry` rollerine özel erişim; `donor` ve `patient` ekranlarına müdahalesiz izolasyon), **KVKK** veri minimizasyonu ve tam anonimleştirme (maskeli donör/hasta kodları, ham PII sızıntısı olmaması) ve hem mobil (`360x640`, `390x844`) hem web (`1280x800+`) için taşmasız responsive yerleşim zorunludur.

---

## Görev Listesi (TODO)

### 1. Geriye Dönük İzleme ve Acil Geri Çağırma — Lookback & Recall (`hospital/` & `ministry/`)
- [x] **Lookback & Recall Modelleri ve İzleme Motoru** (`mobile/lib/features/hospital/models/lookback_recall_models.dart`, `mobile/lib/features/hospital/services/lookback_recall_service.dart`):
  - **Risk Tetikleyici Türleri:** Bağış sonrası saptanan bulaşıcı hastalık veya kritik riskler (`HBV Pozitifliği`, `HCV Pozitifliği`, `HIV Reaktif`, `Sifiliz / TPHA`, `Batı Nil Virüsü`, `Bakteriyel Kontaminasyon Şüphesi`).
  - **Bileşen İzleme Ağacı:** Donör kodu (maskeli: `DNR-****-8421`, isim: `A*** Y***`) üzerinden geçmişte bağışlanan tüm kan bileşenlerini (`Eritrosit Süspansiyonu`, `Trombosit Süspansiyonu`, `Taze Donmuş Plazma`, `Kriyopresipitat`) ISBT 128 ünite kodlarıyla (`TR-ANK-2026-XXXXXX`) geriye dönük listele.
  - **Bileşen Durum Takibi:** Her bileşen için mevcut konum ve durum:
    - `Stokta` → Tek tıkla otomatik **Karantina Kilidi** (`Karantinada - İmha Bekliyor`),
    - `Transfer Edildi` → Hedef hastane kan bankasına acil **Geri Çağırma (Recall) Uyarısı**,
    - `Transfüze Edildi` → Alıcı hasta bilgisi (KVKK maskeli protokol no: `PRT-***-904`, klinik birim ve sorumlu hekim) için **Acil Klinik Takip & Lookback Bildirimi**,
    - `İmha Edildi` → Kapalı kayıt.
  - **Tek Tıkla Acil Geri Çağırma (Recall) Protokolü:** Yetkili personelin tek tıkla (Zero-Trust Step-Up onaylı) tüm ilişkili stok/transfer ünitelerini karantinaya alması, alıcı hastanelere acil Lookback bildirimi üretmesi ve değiştirilemez **Audit Log / SHA-256 Hemovijilans Zinciri** kaydı düşmesi.
- [x] **Lookback & Recall Paneli** (`mobile/lib/features/hospital/widgets/lookback_recall_panel.dart`, `hospital_provider.dart`, `ministry_provider.dart`):
  - **Hastane/Hekim Portalı** (`hospital_portal_page.dart`) ve **Ulusal Komuta Merkezi** (`ministry_command_page.dart`) içine **lazy-loaded** sekme/bölüm olarak ekle.
  - Donör/ISBT 128 arama & hızlı risk vakası seçici, bileşen durum özet kartları (Stokta / Transfer / Transfüze / Karantina), renk kodlu etki ağacı listesi ve **"Tek Tıkla Acil Geri Çağırma (Recall) Başlat"** aksiyonu.

### 2. Ulusal Siber Güvenlik — SIEM & Zero-Trust Merkezi (`ministry/`)
- [x] **SIEM Olay Korelasyonu & Zero-Trust Doğrulama Servisi** (`mobile/lib/features/ministry/models/siem_zerotrust_models.dart`, `mobile/lib/features/ministry/services/siem_zerotrust_service.dart`):
  - **SIEM Güvenlik Olayları:** Başarısız giriş / brute-force denemeleri, yetkisiz RBAC uç nokta erişim girişimleri, olağan dışı API hız/veri çekme anomalileri, mesai dışı toplu protokol sorgusu ve e-İmza / token doğrulama anomalileri.
  - **Tehdit Skorlama & Müdahale:** Her olay için ciddiyet seviyesi (`Düşük`, `Orta`, `Yüksek`, `Kritik`), maskeli kaynak IP/oturum kimliği, hedef modül ve aksiyonlar: **"Oturumu Sonlandır / IP Karantinaya Al"** veya **"Yanlış Pozitif Olarak İşaretle"** (Audit Log destekli).
  - **Zero-Trust (Sıfır Güven) Politikaları & Adım-Yükseltme (Step-Up) Doğrulama:**
    - Kritik işlemlerde (Lookback Recall başlatma, SIEM IP bloklama, Afet Modu tetikleme) **Step-Up 6 Haneli OTP / e-İmza Onayı** doğrulama mekanizması,
    - Rol bazlı en az ayrıcalık (**Least Privilege**) erişim matrisi (`donor`, `patient`, `hospital`, `ministry`) ve canlı oturum güvenlik skoru / cihaz doğrulama durumu.
- [x] **SIEM & Zero-Trust Güvenlik Paneli** (`mobile/lib/features/ministry/widgets/siem_zerotrust_panel.dart`):
  - **Ulusal Komuta Merkezi**'ne (`ministry_command_page.dart`) **lazy-loaded** sekme olarak ekle (yalnızca `ministry` rolüne görünür).
  - Güvenlik Duruşu KPI şeridi (Aktif Tehdit, Karantinadaki Oturum, Zero-Trust Uyumluluk `%`, Son 24s Engellenen Anomali), canlı filtrelenebilir SIEM olay akışı, tek tıkla karantina/çözüm aksiyonları ve **Zero-Trust RBAC En Az Ayrıcalık Matrisi**.

### 3. Performans, Güvenlik, Test ve Platform Doğrulaması
- [x] **Lazy Loading & Riverpod `select`:** Lookback/Recall ve SIEM/Zero-Trust panelleri yalnızca ilgili sekme seçildiğinde yüklensin; `hospital_provider.dart` ve `ministry_provider.dart` içinde hedefli `select` kullanılsın.
- [x] **RBAC & KVKK Doğrulaması:** `donor` ve `patient` rollerinin Lookback ve SIEM ekranlarına erişemediği, tüm donör/hasta/IP verilerinin maskeli kaldığı ve kritik işlemlerde Zero-Trust Step-Up doğrulamasının çalıştığı doğrulansın.
- [x] **Birim & Widget Testleri (`mobile/test/v2_faz12_lookback_siem_test.dart`):**
  - Lookback motorunun donör bazlı tüm geçmiş kan bileşenlerini (eritrosit, trombosit, plazma) ISBT 128 kodlarıyla bulması,
  - Tek tıkla Recall başlatıldığında stok/transfer ünitelerinin karantinaya alınması, transfüze edilmiş alıcılar için Lookback bildirimi üretilmesi ve Audit Log kaydı oluşturulması,
  - SIEM olay filtreleme, tehdit skoru hesaplama ve oturum/IP karantina aksiyonu,
  - Zero-Trust Step-Up doğrulama akışı ve RBAC rol izolasyonu.
- [x] `flutter test` (tüm mevcut + yeni testler) %100 yeşil doğrulaması.
- [x] Web (`http://127.0.0.1:8081` veya `flutter build web --no-tree-shake-icons`) ve mobil responsive (`360x640`, `390x844`, `1280x800`) kontrolü.
- [x] Android APK derleme (`scripts/build_apk.ps1`) ve `MaterialIcons-Regular.otf` + `FontManifest.json` doğrulaması.
