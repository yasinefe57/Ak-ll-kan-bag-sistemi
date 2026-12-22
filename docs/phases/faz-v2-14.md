# Faz V2-14: Kaynak & Sarf Malzeme Yönetimi, ISO 15189 Kalibrasyon Denetimi ve İş Sürekliliği (DR)

**Amaç:** Mevcut bordo-beyaz kurumsal tasarım dilini (`#C8102E`, `#4A0B16`, `#221419`, `#F5F3F7`), çalışan tüm v2.0 ekranlarını ve Web + Android APK uyumluluğunu **kesinlikle bozmadan**; T.C. Sağlık Bakanlığı operasyonel süreklilik standartlarını kapsayan **Kaynak & Sarf Malzeme Yönetimi**, **ISO 15189 Merkez Akreditasyon ve Cihaz Kalibrasyon Denetimi** ve **Aktif-Aktif Veri Merkezi İş Sürekliliği & Felaket Kurtarma (DR) Monitörü** modüllerini eklemek.

> **Zorunlu Standartlar:** Tüm yeni bileşenlerde **lazy loading** (sekme/alt görünüm bazlı tembel yükleme), Riverpod `select` ile gereksiz render önleme, **RBAC** (`hospital` ve `ministry` rollerine özel erişim; `donor` ve `patient` ekranlarına müdahalesiz izolasyon), **KVKK** veri minimizasyonu ve anonimleştirilmiş operasyonel/denetim kayıtları (Audit Log) ve hem mobil (`360x640`, `390x844`) hem web (`1280x800+`) için taşmasız responsive yerleşim zorunludur.

---

## Görev Listesi (TODO)

### 1. Sarf Malzeme, Reaktif ve Cihaz Kapasite Yönetimi (`hospital/` & `ministry/`)
- [x] **Kaynak & Sarf Planlama Modelleri ve Servisi** (`mobile/lib/features/hospital/models/resource_consumable_models.dart`, `mobile/lib/features/hospital/services/resource_consumable_service.dart`):
  - **Bağış Koltuğu & Cihaz Kapasitesi:** Kan merkezlerindeki bağış koltuğu doluluk/aktiflik oranı, aferez ve santrifüj cihazlarının anlık durumu (`Aktif`, `Bakımda`, `Arızalı`).
  - **Kritik Sarf Malzemesi & Reaktif Stokları:** **Boş Kan Torbası**, **NAT/ELISA Test Kiti / Reaktif** ve **Aferez Seti** stok miktarları, günlük tüketim hızı ve kritik eşik tanımları.
  - **Otomatik Kırmızı Uyarı & Tek Tıkla Tedarik Talebi:** Herhangi bir sarf malzeme veya test kiti kritik eşiğin altına düştüğünde otomatik kırmızı uyarı üret; tek tıkla **Merkezi Tedarik / Lojistik Talebi** oluştur ve talep durumunu (`Beklemede`, `Onaylandı`, `Sevkiyatta`) takip et.
- [x] **Kaynak & Sarf Planlama Paneli** (`mobile/lib/features/hospital/widgets/resource_consumable_panel.dart`):
  - Hastane/Hekim Portalı (`hospital_portal_page.dart`) ve Komuta Merkezi (`ministry_command_page.dart`) içine **lazy-loaded** sekme/bölüm olarak ekle.
  - Kapasite özet KPI kartları, cihaz durum rozetleri, sarf malzeme stok çubukları ve kritik eşik altı kalemlerde **"Tek Tıkla Merkezi Tedarik Talebi Oluştur"** aksiyonu.

### 2. Merkez Akreditasyon ve Cihaz Kalibrasyon Denetimi — ISO 15189 (`hospital/` & `ministry/`)
- [x] **ISO 15189 Kalibrasyon & EQA Denetim Servisi** (`mobile/lib/features/hospital/models/iso15189_calibration_models.dart`, `mobile/lib/features/hospital/services/iso15189_calibration_service.dart`):
  - **Cihaz Envanteri:** Kan bankaları ve bölge laboratuvarlarındaki **Soğutucu Dolap**, **Santrifüj** ve **Tarama Cihazı** (NAT/ELISA) kayıtları; periyodik kalibrasyon tarihleri, bakım geçmişi ve **Dış Kalite Kontrol (EQA)** puanları (`%` ve `Geçti/Sınırda/Başarısız`).
  - **Otomatik Uyarı & Kullanım Kısıtlama Motoru:**
    - Kalibrasyon tarihi yaklaşan cihazlar (ör. <= 15 gün) için **Sarı Uyarı** (`Kalibrasyon Yaklaşıyor`),
    - Kalibrasyon süresi geçen cihazlar için **otomatik kullanım kısıtlaması / Kırmızı Blokaj Uyarısı** (`Kullanım Kısıtlı - Kalibrasyon Süresi Geçti`) ve değiştirilemez **Audit Log** kaydı üret.
- [x] **Kalite, Akreditasyon & Kalibrasyon Denetimi Paneli** (`mobile/lib/features/hospital/widgets/iso15189_calibration_panel.dart`):
  - Bakanlık ve Hastane panellerine **lazy-loaded** sekme/bölüm olarak ekle.
  - Merkez ISO 15189 akreditasyon skoru, cihaz bazlı kalibrasyon/EQA durum kartları, kırmızı blokajlı cihazlar için bakım/kalibrasyon yenileme kaydı ve denetim günlüğü (Audit Log) görüntüleyici.

### 3. İş Sürekliliği ve Felaket Kurtarma (Disaster Recovery) Monitörü (`ministry/`)
- [x] **Aktif-Aktif Veri Merkezi & Failover Simülasyon Servisi** (`mobile/lib/features/ministry/models/disaster_recovery_models.dart`, `mobile/lib/features/ministry/services/disaster_recovery_service.dart`):
  - **Aktif-Aktif Çoklu Veri Merkezi Durumu:** `Ankara Ana Veri Merkezi` ↔ `İstanbul/İzmir Yedek Veri Merkezi` canlı replikasyon sağlığı, gecikme (ms) ve senkronizasyon yüzdesi.
  - **Anlık RPO & RTO Metrikleri:** Canlı **RPO (Veri Kaybı Hedefi)** ve **RTO (Kurtarma Süresi Hedefi)** göstergeleri + SLA eşik kontrolü.
  - **Tek Tıkla Failover Tatbikatı / Testi:** Komuta yöneticisinin afet/kesinti senaryosunu doğrulayabilmesi için tek tıkla **"Felaket Kurtarma (Failover) Tatbikatı Başlat"** aksiyonu; birincil/ikincil merkez geçişini simüle edip ölçülen gerçek geçiş süresini (RTO) ve veri tutarlılığı sonucunu Audit Log'a kaydet.
- [x] **Altyapı İş Sürekliliği & DR Monitörü Sekmesi** (`mobile/lib/features/ministry/widgets/disaster_recovery_panel.dart`):
  - **Ulusal Komuta Merkezi** (`ministry_command_page.dart`) içinde yalnızca `ministry` rolüne açık **lazy-loaded** sekme olarak ekle.
  - Veri merkezi topoloji/durum kartları, RPO/RTO canlı KPI şeridi, **"Felaket Kurtarma (Failover) Tatbikatı Başlat"** butonu ve tatbikat geçmişi log listesi.

### 4. Performans, Güvenlik, Test ve Platform Doğrulaması
- [x] **Lazy Loading & Riverpod `select`:** Kaynak/Sarf, ISO 15189 ve DR Monitörü panelleri yalnızca ilgili sekme açıldığında yüklensin; hedefli `select` kullanılsın.
- [x] **RBAC & KVKK Doğrulaması:** `donor` ve `patient` rollerinin Faz V2-14 operasyonel/DR ekranlarına erişemediği, tüm Audit Log kayıtlarında yetkili personel bilgilerinin maskeli olduğu doğrulansın.
- [x] **Birim & Widget Testleri (`mobile/test/v2_faz14_operations_dr_test.dart`):**
  - Kritik eşik altındaki sarf malzeme/test kiti için otomatik kırmızı uyarı ve tek tıkla Merkezi Tedarik Talebi oluşturma testi,
  - ISO 15189 kalibrasyon tarihi yaklaşan cihazda sarı uyarı, süresi geçen cihazda otomatik kırmızı blokaj + kullanım kısıtlaması + Audit Log üretimi testi,
  - DR Monitörü Aktif-Aktif senkronizasyon metrikleri (RPO/RTO) ve tek tıkla Failover Tatbikatı başlatma + geçiş süresi loglama testi,
  - RBAC rol izolasyonu (`donor` / `patient` erişim engeli).
- [x] `flutter test` (tüm mevcut + yeni testler) %100 yeşil doğrulaması (Faz V2-14: 8/8 yeşil; genel paketteki 3 önceden mevcut kırık test hariç 108/108 yeşil).
- [x] Web (`flutter build web --no-tree-shake-icons`) ve mobil responsive (`360x640`, `390x844`, `1280x800`) kontrolü.
- [x] Android APK derleme (`scripts/build_apk.ps1`) ve `MaterialIcons-Regular.otf` + `FontManifest.json` doğrulaması.
