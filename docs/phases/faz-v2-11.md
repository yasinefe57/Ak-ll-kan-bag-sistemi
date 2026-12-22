# Faz V2-11: Dijital İkiz, Genotipik Eşleştirme, Federe Öğrenme ve Uluslararası Nadir Kan Ağı (Ar-Ge Katmanı)

**Amaç:** Mevcut bordo-beyaz kurumsal tasarım dilini (`#C8102E`, `#4A0B16`, `#221419`, `#F5F3F7`), çalışan tüm v2.0 ekranlarını ve Web + Android APK uyumluluğunu **kesinlikle bozmadan**; projeye geleceğin sağlık teknolojilerini kapsayan ileri Ar-Ge katmanını (**Ulusal Tedarik Zinciri Dijital İkizi & Otonom Lojistik Emirleri**, **Kronik Hastalar İçin Genotipik Eşleştirme**, **Sıfır Veri Paylaşımlı Federe Öğrenme İzleme Paneli** ve **WHO/IRDP Uluslararası Nadir Kan Ağı Köprüsü**) eklemek.

> **Zorunlu Standartlar:** Tüm yeni bileşenlerde **lazy loading** (sekme/alt görünüm bazlı tembel yükleme), Riverpod `select` ile gereksiz render önleme, **RBAC** (`hospital`, `ministry` rollerine özel erişim; `donor` ekranlarına müdahalesiz izolasyon), **KVKK** veri minimizasyonu ve tam anonimleştirme (maskeli hasta protokolleri, ham hasta verisi dışarı çıkmadan Federe Öğrenme simülasyonu) ve hem mobil (`360x640`, `390x844`) hem web (`1280x800+`) için taşmasız responsive yerleşim zorunludur.

---

## Görev Listesi (TODO)

### 1. Ulusal Kan Tedarik Zinciri "Dijital İkizi" (Digital Twin) (`ministry/`)
- [x] **Dijital İkiz Modelleri ve Simülasyon Motoru** (`mobile/lib/features/ministry/models/digital_twin_models.dart`, `mobile/lib/features/ministry/services/digital_twin_service.dart`):
  - Düğüm tipleri: **Bölge Kan Merkezi (BKM)**, **Bölge Laboratuvarı**, **Hastane Transfüzyon Merkezi**; kenar parametreleri: mesafe, hava/trafik gecikme faktörü (`Normal`, `Yoğun Trafik`, `Olumsuz Hava`), soğuk zincir/raf ömrü bozulma hızı (`%/saat`).
  - **72 Saatlik Darboğaz Tahmini:** Mevcut stok, günlük tüketim hızı, raf ömrü kaybı ve hava/trafik gecikmesini birleştirerek 72 saat içinde kritik eşik altına düşecek şehirleri tespit et.
  - **Otonom Lojistik Emri Üretici:** Fazla stoku olan uygun komşu düğümden darboğaza girecek şehre *"X şehrindeki 40 ünite B+ eritrositi bugün 14:00 sevkiyatıyla Y şehrine kaydır"* formatında ölçülebilir, tek tıkla onaylanabilir **Otonom Lojistik Emirleri** üret.
- [x] **Canlı Dijital İkiz & Otonom Dengeleme Ekranı** (`mobile/lib/features/ministry/widgets/digital_twin_panel.dart` & `ministry_provider.dart`):
  - Komuta Merkezi'ne (`ministry_command_page.dart`) lazy-loaded sekme/bölüm olarak ekle.
  - Etkileşimli düğüm/akış harita modeli (`CustomPainter` veya hafif `flutter_map` katmanı — APK dostu), düğüm bazlı stok/raf ömrü/hava-trafik göstergeleri, zaman ufku seçici (`24s / 48s / 72s`) ve **"Tek Tıkla Onayla & Sevk Et"** / **"Ertele"** aksiyonlarıyla Audit Log kaydı.

### 2. Kronik Hastalar İçin Genotipik Eşleştirme — Hassas Tıp (`hospital/`)
- [x] **Genotipik Profil & Alloimmünizasyon Risk Motoru** (`mobile/lib/features/hospital/models/genotypic_matching_models.dart`, `mobile/lib/features/hospital/services/genotypic_matching_service.dart`):
  - Standart ABO/Rh dışında genişletilmiş moleküler/genotipik antijen profili: **Rh (C, c, E, e)**, **Kell (K, k)**, **Kidd (Jka, Jkb)**, **Duffy (Fya, Fyb)** ve **MNS (M, N, S, s)**.
  - **Talasemi (Akdeniz Anemisi) & Orak Hücre Anemisi** kronik hasta kayıtları (KVKK: maskeli hasta adı & protokol no) için uyum skoru (`%`), uyumsuz antijen uyarısı ve **Alloimmünizasyon Risk Skoru** (`Düşük`, `Orta`, `Yüksek`, `Kritik`) hesapla.
  - Her kronik hasta için donör havuzundan en uyumlu **Kişiye Özel Düzenli Donör Havuzu** oluştur (maskeli donör kodu, uyum yüzdesi, antijen eşleşme matrisi ve son bağış uygunluğu).
- [x] **Talasemi & Orak Hücre Genotipik Eşleştirme Modülü** (`mobile/lib/features/hospital/widgets/genotypic_matching_panel.dart` & `hospital_provider.dart`):
  - Hastane/Hekim Portalı'na (`hospital_portal_page.dart`) lazy-loaded sekme/kart olarak ekle.
  - Hasta seçici, genişletilmiş antijen profili rozetleri, **Alloimmünizasyon Risk Göstergesi** (renk kodlu risk çubuğu + uyumsuz antijen açıklaması) ve **Kişiye Özel Düzenli Donör Havuzu** rezervasyon/çağrı aksiyonu (Audit Log destekli).

### 3. Federe Öğrenme (Federated Learning) Mimari & Güvenlik Paneli (`ministry/`)
- [x] **Federe Öğrenme & Differential Privacy Simülasyon Servisi** (`mobile/lib/features/ministry/models/federated_learning_models.dart`, `mobile/lib/features/ministry/services/federated_learning_service.dart`):
  - Katılımcı hastane düğümleri (ör. Ankara Bilkent Şehir Hst., İstanbul Başakşehir Çam ve Sakura, İzmir Ege Üni., Adana Şehir Hst., Trabzon Farabi) için yerel eğitim turu (`Epoch/Round`), yerel veri seti büyüklüğü (dışarı çıkmadan), yerel doğruluk oranı (`%`), iletilen anonim ağırlık boyutu (`KB`) ve **Differential Privacy ($\epsilon$ gizlilik bütçesi)** metriklerini yönet.
  - Yeni eğitim turu simülasyonu (`runNextRound()`) ile küresel model doğruluk iyileşmesini ve gizlilik bütçesi tüketimini hesapla.
- [x] **Sıfır Veri Paylaşımlı AI İzleme Sekmesi** (`mobile/lib/features/ministry/widgets/federated_learning_panel.dart`):
  - Bakanlık/Komuta Merkezi'ne lazy-loaded sekme olarak ekle.
  - **Canlı Mimari Akış Diyagramı** (`Hastane Yerel Sunucusu [Ham Veri Dışarı Çıkmaz]` $\rightarrow$ `Anonim Ağırlık Güncellemesi + DP Gürültüsü` $\rightarrow$ `Ulusal Federe Toplayıcı`), eğitim turu KPI kartları, düğüm durum kartları ve "Yeni Eğitim Turu Çalıştır (Simülasyon)" butonu.

### 4. Uluslararası Nadir Kan Ağı (IRDP / WHO Köprüsü) (`hospital/` & `ministry/`)
- [x] **IRDP / WHO Nadir Kan Ağı Servisi ve Modelleri** (`mobile/lib/features/ministry/models/irdp_rare_network_models.dart`, `mobile/lib/features/ministry/services/irdp_rare_network_service.dart`):
  - Ultra nadir fenotip/genotip kataloğu: **Bombay fenotipi ($O_h$)**, **Rh null ("Altın Kan")**, **$Jk(a-b-)$**, **$Fy(a-b-)$**, **$k-$ (Cellano negatif)** ve **Vel negatif**.
  - Uluslararası **Kriyoprezervasyon (Dondurulmuş Kan, $-80^\circ\text{C}$ / $-196^\circ\text{C}$)** stok bankaları simülasyonu (WHO/IRDP referans merkezleri: İsviçre, Birleşik Krallık, Hollanda, Japonya, Almanya) — ünite adedi, çözünme/lojistik süresi (saat) ve soğuk zincir uyumluluğu.
  - **Sınır Ötesi Acil Talep Oluşturma:** Hastane veya Komuta Merkezi'nden ultra nadir grup için IRDP standartlarında talep kodu (`IRDP-TR-2026-XXXX`) üret, gümrük/soğuk zincir öncelik durumunu takip et ve **Audit Log** kaydet.
- [x] **IRDP / WHO Nadir Kan Ağı Paneli** (`mobile/lib/features/ministry/widgets/irdp_rare_network_panel.dart`):
  - Hem **Hastane/Hekim Portalı** (sınır ötesi talep oluşturma & takip) hem **Komuta Merkezi** (uluslararası kriyoprezervasyon stok sorgulama & sınır ötesi onay) içinde RBAC'ye uygun lazy-loaded görünüm olarak sun.

### 5. Performans, Güvenlik, Test ve Platform Doğrulaması
- [x] **Lazy Loading & Riverpod `select`:** Tüm yeni V2-11 sekmeleri yalnızca seçildiğinde yüklensin; `hospital_provider.dart` ve `ministry_provider.dart` içinde hedefli `select` kullanılsın.
- [x] **RBAC & KVKK Doğrulaması:** `donor` rolünün V2-11 ekranlarına erişemediği, hasta ve donör isimlerinin maskeli (`A*** Y***`) kaldığı ve Federe Öğrenme panelinde sıfır ham PII paylaşıldığı doğrulansın.
- [x] **Birim & Widget Testleri (`mobile/test/v2_faz11_rnd_layer_test.dart`):**
  - Dijital İkiz 72 saatlik darboğaz tespiti, otonom lojistik emri üretimi ve tek tıkla onaylama/audit kaydı,
  - Genotipik eşleştirme (Rh, Kell, Kidd, Duffy, MNS) uyum skoru, alloimmünizasyon risk sınıflandırması ve Kişiye Özel Donör Havuzu sıralaması,
  - Federe Öğrenme tur ilerlemesi, Differential Privacy $\epsilon$ bütçe güncellemesi ve sıfır ham PII doğrulaması,
  - IRDP/WHO ultra nadir kan grubu (Bombay, Rh null) kriyoprezervasyon stok sorgulama ve sınır ötesi talep oluşturma.
- [x] `flutter test` (tüm mevcut + yeni testler) %100 yeşil doğrulaması.
- [x] Web (`http://127.0.0.1:8081` veya `flutter build web --no-tree-shake-icons`) ve mobil responsive (`360x640`, `390x844`, `1280x800`) kontrolü.
- [x] Android APK derleme (`scripts/build_apk.ps1`) ve `MaterialIcons-Regular.otf` + `FontManifest.json` doğrulaması.
