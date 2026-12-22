# Faz V2-9: İleri Klinik Güvenlik, Ulusal Kriz Simülatörü ve Kriptografik Hemovijilans

**Amaç:** Mevcut bordo-beyaz kurumsal tasarım dilini (`#C8102E`, `#4A0B16`, `#221419`, `#F5F3F7`), çalışan tüm v2.0 ekranlarını ve Web + Android APK uyumluluğunu **kesinlikle bozmadan**; hasta başı transfüzyon güvenliği, klinik karar destek araçları, Bakanlık **"What-If" Ulusal Kriz Simülatörü**, canlı acil transfer & laboratuvar yük dengeleme, proaktif AI donör sağlık/churn analitiği ve **SHA-256 Kriptografik Hemovijilans Zinciri** ile kağıtsız merkez deneyimini devreye almak.

> **Zorunlu Standartlar:** Tüm modüllerde **lazy loading**, Riverpod `select` ile gereksiz render önleme, **RBAC** (`donor`, `hospital`, `ministry`), **KVKK** veri maskeleme ve mobil (`360x640`, `390x844`) + web (`1280x800+`) taşmasız responsive yerleşim zorunludur.

---

## Görev Listesi (TODO)

### 1. Klinik Transfüzyon Güvenliği ve Karar Destek (Hastane / Hekim)
- [x] **Hasta Başı Çift Barkod Doğrulama (Bedside Verification)** (`mobile/lib/features/hospital/`):
  - [x] Transfüzyon öncesi 2 adımlı güvenlik ekranı oluştur: (1) Hasta bilekliği barkodu taratma/giriş (simülasyon), (2) Kan torbası **ISBT 128** barkodu taratma/giriş (simülasyon).
  - [x] Hasta kan grubu/protokol no ile torba kan grubu/cross-match onayı uyuşmadığında **kırmızı tam blokaj ekranı** (transfüzyonu durdurma uyarısı + sesli/görsel alarm) göster; uyuştuğunda yeşil onay ve **Audit Log** kaydı oluştur.
- [x] **Kan Bileşeni İhtiyaç Hesaplayıcı** (`mobile/lib/features/hospital/`):
  - [x] Hasta kilosu (kg), mevcut Hemoglobin (`Hb g/dL`), hedef `Hb` ve klinik senaryoya (`Akut Travma`, `Majör Ameliyat`, `Kronik Anemi`) göre tahmini **Eritrosit Süspansiyonu**, **Trombosit** ve **TDP (Taze Donmuş Plazma)** ünite ihtiyacını hesaplayan klinik karar destek aracı ekle (tıbbi sorumluluk/hekim kararı notuyla).
- [x] **Antikor & Geçmiş Reaksiyon Uyarısı** (`mobile/lib/features/hospital/`):
  - [x] Çapraz eşleştirme (`Cross-Match`) ekranına hastanın maskelenmiş geçmiş transfüzyon reaksiyonları (ör. febril, alerjik, hemolitik) ve alt grup antikor profilini (`Anti-Kell`, `Anti-D`, `Anti-E`, `Anti-c` vb.) entegre et.
  - [x] Antijen uyumu olmayan üniteleri otomatik olarak kırmızı uyarıyla işaretle ve *"Transfüzyona Hazır"* onayını engelleyen güvenlik kilidi ekle.

### 2. Ulusal Kriz Simülatörü ve İleri Lojistik (Bakanlık / Komuta Merkezi)
- [x] **"What-If" Ulusal Kriz Simülatörü** (`mobile/lib/features/ministry/`):
  - [x] Komuta Merkezi'ne etkileşimli simülasyon paneli ekle: senaryo tipi (`Büyük Deprem`, `Toplu Kaza`, `Bayram Tatili / Mevsimsel Düşüş`) ve bağış düşüş oranı (`%20 – %50` kaydırıcı) seçilebilsin.
  - [x] Seçilen senaryoya göre hangi illerin stokunun kaç saatte kritik eşiğe düşeceğini, tahmini ünite açığını ve hangi güvenli illerden ne kadar takviye kaydırılması gerektiğini tablo ve harita üzerinde hesaplayıp göster.
- [x] **Canlı Acil Transfer Takibi** (`mobile/lib/features/ministry/` & `hospital/`):
  - [x] Kritik kan sevkiyatlarını (`Ambulans`, `Soğuk Zincir Kurye`, `Acil İHA/Drone`) harita (`flutter_map`) üzerinde canlı rota çizgisi, anlık ilerleme yüzdesi, **tahmini varış süresi (ETA)** ve anlık **kutu içi sıcaklık (`°C`)** telemetrisiyle izle.
- [x] **Bölge Laboratuvarı İş Yükü Dengeleme (NAT / ELISA)** (`mobile/lib/features/ministry/`):
  - [x] Bölge tarama laboratuvarlarının (Ankara, İstanbul, İzmir, Adana, Erzurum vb.) anlık numune yoğunluğunu (%) ve bekleme süresini izleyen kapasite yönetim ekranı ekle.
  - [x] Kapasite eşiği (`>= %85`) aşılan darboğaz merkezlerdeki numuneleri en müsait komşu bölge laboratuvarına tek tıkla yönlendirme ("Yük Dengele") aksiyonu ve **Audit Log** kaydı ekle.

### 3. Proaktif Yapay Zeka ve Kişisel Sağlık Analitiği
- [x] **Donör Sağlık & Hemoglobin Trend Analizi** (`mobile/lib/features/donor/` & `health_record/`):
  - [x] Donörün bağış öncesi **Hemoglobin (`g/dL`)**, **Tansiyon (`mmHg`)** ve **Nabız (`bpm`)** ölçümlerini zaman çizelgesi üzerinde hafif `CustomPainter` grafik kartıyla görselleştir.
  - [x] Hemoglobin değerinde ardışık düşüş eğilimi veya alt sınıra yaklaşma tespit edildiğinde proaktif, sade Türkçe bilgilendirme ve hekim danışma önerisi göster.
- [x] **Donör Kayıp (Churn) Tahmini ve Geri Kazanım Modülü** (`mobile/lib/features/ministry/` & `notifications/`):
  - [x] Düzenli bağış yaparken son bağışının üzerinden uzun süre geçmiş (ör. >= 180 gün) donörleri risk skoruna göre (`Düşük / Orta / Yüksek Kayıp Riski`) tespit eden AI simülasyon motoru oluştur (KVKK: donör kimlikleri komuta görünümünde maskeli).
  - [x] Uygun saat penceresinde (Sessiz Saatler kurallarına saygılı) kişiselleştirilmiş geri kazanım bildirimi planlama ve etki önizlemesi sun.

### 4. Kriptografik Şeffaflık ve Kağıtsız Merkez Deneyimi
- [x] **Değiştirilemez Hemovijilans Zinciri (SHA-256 Ledger)** (`mobile/lib/features/hemovigilance/`):
  - [x] Her kan torbasının geçtiği 5+ yaşam döngüsü aşamasını (`Bağış Alındı` -> `NAT/ELISA Tarama` -> `Stok/Soğuk Zincir` -> `Cross-Match` -> `Transfüzyon`) önceki bloğun özetiyle zincirleyen gerçek **SHA-256** özet (`hash`) motoru oluştur.
  - [x] Hemovijilans ekranında her aşamanın blok özetini, zaman damgasını ve tek tıkla **"Zincir Bütünlüğünü Doğrula"** kontrolünü (değiştirilmemiş/geçerli rozetiyle) göster.
- [x] **Dijital Donör Sorgulama Formu (QR / PDF)** (`mobile/lib/features/donor/` & `eligibility/`):
  - [x] Bağışçıların kan merkezine gitmeden önce resmi tıbbi sorgulama sorularını uygulama üzerinden adım adım (2–3 adım kuralına uygun) doldurabilmesini sağla.
  - [x] Tamamlanan formu zaman damgalı **QR Kod** (hızlı merkez girişi için) ve yazdırılabilir/indirilebilir **PDF** olarak üret; KVKK kapsamında hassas yanıtları maskeli özetle.

### 5. Test, Kalite ve Platform Doğrulaması
- [x] `mobile/test/v2_faz9_clinical_crisis_ledger_test.dart` birim ve widget testlerini yaz:
  - Bedside Verification çift barkod eşleşme onayı ve uyuşmazlıkta kırmızı blokaj,
  - Kan Bileşeni İhtiyaç Hesaplayıcı klinik formül çıktıları,
  - Antikor & geçmiş reaksiyon profili uyumsuz ünite kilidi,
  - "What-If" Ulusal Kriz Simülatörü stok tükenme ve takviye öneri hesaplaması,
  - Canlı acil transfer ETA/sıcaklık ve NAT/ELISA laboratuvar yük dengeleme,
  - Donör hemoglobin trend düşüş uyarısı ve churn riski tespiti,
  - SHA-256 Hemovijilans Zinciri bütünlük doğrulaması ve Dijital Sorgulama Formu QR/PDF üretimi.
- [x] `flutter test` (tüm mevcut + yeni testler) ve `pytest` paketlerinin %100 yeşil olduğunu doğrula.
- [x] Canlı Web (`flutter build web --no-tree-shake-icons`) derleme ve responsive uyumluluğunu doğrula.
- [x] Android APK derleme (`scripts/build_apk.ps1`) ve `MaterialIcons-Regular.otf` + `FontManifest.json` doğrulamasını tamamla.
