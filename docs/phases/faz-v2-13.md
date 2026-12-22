# Faz V2-13: Sosyal Etki, Canlı Paylaşım, Şehirler Arası Takas ve Toparlanma Koçu

**Amaç:** Mevcut bordo-beyaz kurumsal tasarım dilini (`#C8102E`, `#4A0B16`, `#221419`, `#F5F3F7`), çalışan tüm v2.0 ekranlarını ve Web + Android APK uyumluluğunu **kesinlikle bozmadan**; sahadaki sosyal etkiyi ve hasta/donör deneyimini güçlendiren **Canlı Acil Paylaşım Kartı**, **Şehirler Arası Planlı Ameliyat & Takas Bağışı**, **Onkoloji & Lösemi Hastaları İçin "Umut Nöbeti" (Sürekli Trombosit Takvimi)** ve **Donör Mini Check-Up Özeti + 72 Saatlik Toparlanma Koçu** modüllerini eklemek.

> **Zorunlu Standartlar:** Tüm yeni bileşenlerde **lazy loading** (sekme/alt görünüm bazlı tembel yükleme), Riverpod `select` ile gereksiz render önleme, **RBAC** (`hospital`, `donor`, `patient` rollerine uygun yetkilendirme), **KVKK** veri minimizasyonu ve otomatik maskeleme/gizleme (hedef ünite dolduğunda iletişim ve konum bilgisinin otomatik kapatılması, anonimleştirilmiş donör/hasta kodları) ve hem mobil (`360x640`, `390x844`) hem web (`1280x800+`) için taşmasız responsive yerleşim zorunludur.

---

## Görev Listesi (TODO)

### 1. Canlı Acil Paylaşım Kartı — WhatsApp / Sosyal Medya Kaosunu Bitirme (`request/` & `hospital/`)
- [x] **Dinamik Paylaşım Linki & Canlı Durum Servisi** (`mobile/lib/features/request/models/live_share_models.dart`, `mobile/lib/features/request/services/live_share_service.dart`):
  - Yalnızca **hastane onaylı** (`Doğrulanmış Kurumsal Talep`) acil kan talepleri için tek tıkla benzersiz **Dinamik Paylaşım Linki** (`https://kanbagisi.saglik.gov.tr/acil/<talep-kodu>`) üret.
  - **Anlık Doluluk Durumu:** Talep ilerlemesini canlı göster (*"4 üniteden 3'ü bulundu, son 1 ünite kaldı"* veya hedefe ulaşıldığında *"İhtiyaç Karşılandı — Artık Aramayın"*).
  - **Otomatik Kapanma & KVKK Gizleme:** Hedeflenen ünite sayısına ulaşıldığı saniye talep durumunu otomatik `Kapandı (Karşılandı)` durumuna çek; hasta yakınının iletişim numarası, açık isim ve konum/oda detaylarını anında maskeleyip gizle.
- [x] **Otomatik Instagram/WhatsApp Hikaye Görseli (İndirilebilir/Paylaşılabilir Kart)** (`mobile/lib/features/request/widgets/live_share_card_sheet.dart`):
  - 9:16 dikey hikaye önizleme kartı (bordo-beyaz kurumsal şablon, kan grubu rozeti, hastane adı, canlı doluluk çubuğu, QR/dinamik link).
  - `RepaintBoundary` üzerinden PNG olarak **Hikaye Görseli İndir / Paylaş** (Web indirme + Mobil paylaşım uyumlu) ve **Linki Kopyala** butonları; talep kapandığında kart otomatik olarak *"İhtiyaç Karşılandı — Artık Aramayın"* mührüne dönüşsün.

### 2. Şehirler Arası "Planlı Ameliyat & Takas Bağışı" Sistemi (`hospital/`, `donor/`, `blood_bank/`)
- [x] **Ameliyat Takas Kodu & Ulusal Stok Dengeleme Motoru** (`mobile/lib/features/hospital/models/surgery_exchange_models.dart`, `mobile/lib/features/hospital/services/surgery_exchange_service.dart`):
  - **Hastane/Hekim Paneli (`hospital/`):** Planlı ameliyatlar için ameliyat tarihi, kan grubu, gereken ünite sayısı ve maskeli hasta protokol bilgisine göre aileye özel **Ameliyat Takas Kodu** (`TKS-ANK-2026-XXXX`) üretme.
  - **Şehirler Arası Eşleştirme (`donor/` & `blood_bank/`):** Başka bir şehirdeki akraba/gönüllü kendi şehrindeki kan merkezinde randevu alırken veya bağış kaydı oluştururken bu takas kodunu girdiğinde:
    - Geçerlilik ve kalan kota kontrolü yap,
    - Bağışı ilgili hastanın ameliyat kotasından otomatik düş (`kalan ünite - 1`),
    - **Ulusal Stok Dengeleme Kaydı**na (`Kaynak Şehir Kan Merkezi → Hedef Ameliyat Hastanesi`) otomatik mahsuplaşma satırı işle.
- [x] **Takas Kodu Üretim & Kullanım Arayüzleri** (`mobile/lib/features/hospital/widgets/surgery_exchange_panel.dart`, `mobile/lib/features/donor/widgets/exchange_code_redeem_sheet.dart`):
  - Hastane/Hekim Portalı içinde lazy-loaded **"Planlı Ameliyat & Takas"** sekmesi/bölümü;
  - Donör randevu/bağış akışında opsiyonel **"Ameliyat Takas Kodu Gir"** alanı ve anlık doğrulama kartı.

### 3. Onkoloji & Lösemi Hastaları İçin "Umut Nöbeti" — Sürekli Trombosit Takvimi (`hospital/`, `donor/`, `notifications/`)
- [x] **Aylık Nöbet Takvimi & Hatırlatma Planlayıcı** (`mobile/lib/features/donor/models/platelet_vigil_models.dart`, `mobile/lib/features/donor/services/platelet_vigil_service.dart`):
  - Hastane onaylı, düzenli trombosit (aferez) ihtiyacı olan kronik/onkoloji hastaları için KVKK uyumlu anonim hasta kodlu (`ONK-2026-104`) **Aylık Nöbet Takvimi**.
  - Gönüllü donörler takvimden uygun oldukları günleri (*"10 Ocak'ta ben, 15 Ocak'ta ben"*) seçerek bağış zincirine katılabilsin (aferez uygunluk/bekleme süresi kontrolü ile).
  - Sırası gelen donöre bağış gününden **2 gün önce** otomatik hatırlatma bildirimi (simülasyon) planla ve bildirim merkezinde/önizlemede göster.
- [x] **Umut Nöbeti Takvim Ekranı** (`mobile/lib/features/donor/widgets/platelet_vigil_calendar_panel.dart`):
  - Hastane tarafında hasta için aylık trombosit nöbet günü tanımlama; Donör tarafında takvim üzerinden boş günleri görüp tek dokunuşla nöbet üstlenme ve **"2 Gün Önce Hatırlatma Planlandı"** rozeti.

### 4. Donör "Mini Check-Up Özeti" ve 72 Saatlik Toparlanma Koçu (`health_record/`, `donor/`)
- [x] **Kişisel Sağlık Özeti (Mini Check-Up) Kartı** (`mobile/lib/features/health_record/models/mini_checkup_models.dart`, `mobile/lib/features/health_record/widgets/mini_checkup_card.dart`):
  - Her bağışta ölçülen **hemoglobin (g/dL)**, **tansiyon (Sistolik/Diyastolik mmHg)**, **nabız (bpm)** ve temel tarama sonuçlarını Sağlık Dosyası ekranında renk kodlu referans aralıklarıyla görsel, anlaşılır bir özet karta dönüştür.
- [x] **72 Saatlik Toparlanma Koçu** (`mobile/lib/features/donor/models/recovery_coach_models.dart`, `mobile/lib/features/donor/widgets/recovery_coach_card.dart`):
  - Bağış tamamlandığında otomatik aktifleşen 72 saatlik interaktif takip kartı:
    - **Sıvı Alımı (Su Takibi):** Günlük hedef bardak/litre sayacı (+250 ml hızlı artırma),
    - **Demir Destekli Beslenme Önerileri:** Günlük öğün/besin öneri kartları ve işaretleme,
    - **Dinlenme & Aktivite Hatırlatmaları:** İlk 24–72 saat ağır egzersiz/kol koruma kontrol listesi ve ilerleme yüzdesi.

### 5. Performans, Güvenlik, Test ve Platform Doğrulaması
- [x] **Lazy Loading & Riverpod `select`:** Tüm yeni sekme/kart bileşenleri yalnızca görüntülendiğinde yüklensin; state güncellemelerinde hedefli `select` kullanılsın.
- [x] **RBAC & KVKK Doğrulaması:** Paylaşım kartında talep kapandığı anda hasta yakını iletişim/konum bilgisinin maskelendiği/gizlendiği; Takas Kodu ve Umut Nöbeti kayıtlarında hasta PII verisinin sızmadığı doğrulansın.
- [x] **Birim & Widget Testleri (`mobile/test/v2_faz13_social_impact_test.dart`):**
  - Canlı Paylaşım Kartı doluluk mesajı (*"son 1 ünite kaldı"*) ve hedef dolunca otomatik kapanma + iletişim/konum gizleme testi,
  - Ameliyat Takas Kodu üretme, başka şehirden bağışta kotadan düşme ve ulusal stok dengeleme kaydı testi,
  - Umut Nöbeti aylık takvim günü seçimi ve 2 gün önce otomatik hatırlatma planlama testi,
  - Mini Check-Up özeti ve 72 Saatlik Toparlanma Koçu su/beslenme/dinlenme etkileşim testi.
- [x] `flutter test` (tüm mevcut + yeni testler) %100 yeşil doğrulaması.
- [x] Web (`http://127.0.0.1:8081` veya `flutter build web --no-tree-shake-icons`) ve mobil responsive (`360x640`, `390x844`, `1280x800`) kontrolü.
- [x] Android APK derleme (`scripts/build_apk.ps1`) ve `MaterialIcons-Regular.otf` + `FontManifest.json` doğrulaması.
