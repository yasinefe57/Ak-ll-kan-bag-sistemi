# Faz V2-15: Kırsal Erişim (Lite Mod), Otolog Bağış, Canlı Merkez Sırası ve Aile Ağı

**Amaç:** Mevcut bordo-beyaz kurumsal tasarım dilini (`#C8102E`, `#4A0B16`, `#221419`, `#F5F3F7`), çalışan tüm v2.0 ekranlarını ve Web + Android APK uyumluluğunu **kesinlikle bozmadan**; düşük bağlantılı kırsal bölgelerden klinik ameliyat hazırlığına kadar erişilebilirliği ve kişisel/aile güvenliğini güçlendiren **Düşük İnternet (2G / Kırsal) "Lite" Modu**, **Canlı Merkez Yoğunluğu ve Online Sıra Sistemi**, **Aile & Yakın Çevre Kan Ağı** ve **Otolog (Kendi Kendine) Kan Bağışı Takibi** modüllerini eklemek.

> **Zorunlu Standartlar:** Tüm yeni bileşenlerde **lazy loading** (sekme/alt görünüm bazlı tembel yükleme), Riverpod `select` ile gereksiz render önleme, **RBAC** (`donor`, `patient`, `hospital`, `ministry` rollerine uygun yetkilendirme), **KVKK** veri minimizasyonu, açık rıza onayı ve maskeleme (aile ağı verilerinde KVKK onayı olmadan paylaşım yok; otolog ünite/hasta kodlarında maskeli protokol gösterimi) ve hem mobil (`360x640`, `390x844`) hem web (`1280x800+`) için taşmasız responsive yerleşim zorunludur.

---

## Görev Listesi (TODO)

### 1. Düşük İnternet (2G / Kırsal) "Lite" Modu (`core/` & `home/`)
- [x] **Bağlantı & Lite Mod Durum Sağlayıcısı** (`mobile/lib/core/connectivity/lite_mode_provider.dart`):
  - Tek tıkla açılıp kapatılabilen `Lite / Düşük Veri Modu` durumu (`LocalCache` üzerinde kalıcı tercih).
  - Yavaş bağlantı (2G / yüksek gecikme veya simüle edilmiş düşük bant genişliği) algılandığında otomatik **"Yavaş bağlantı algılandı — Lite Moduna geçilsin mi?"** öneri bandı tetikleme.
- [x] **Üst Menü & Ayarlar Hızlı Geçişi + Ultra Hafif Lite Görünüm** (`mobile/lib/features/home/widgets/lite_mode_shell.dart`):
  - Üst menüye (AppBar) ve Ayarlar bölümüne tek tıkla açılabilen **Lite Mod** anahtarı ekle.
  - Lite Mod aktifken ağır görselleri, animasyonları (`Duration.zero`) ve harita katmanlarını kapat; yalnızca metin tabanlı, ultra hafif **Acil Kan Çağrıları**, **En Yakın Kan Merkezleri (mesafe + açık/kapalı + sıra özeti)** ve **Temel Randevu Al** ekranlarıyla minimum veri tüketimiyle çalışmasını sağla.

### 2. Canlı Merkez Yoğunluğu ve Online Sıra Sistemi (`blood_bank/` & `notifications/`)
- [x] **Canlı Merkez Yoğunluğu & Online Sıra Servisi** (`mobile/lib/features/blood_bank/models/center_queue_models.dart`, `mobile/lib/features/blood_bank/services/center_queue_service.dart`):
  - Her kan merkezi için anlık yoğunluk durumu (`Düşük`, `Orta`, `Yoğun`), öndeki kişi sayısı ve tahmini bekleme süresi (*"Şu an ~6 dk bekleme var"*).
  - Merkeze gitmeden mobil/web üzerinden **Online Sıra Numarası** (`SIRA-ANK-042`) alma, anlık sıra ilerlemesini takip etme, sıra iptali ve sıraya `<= 2` kişi kaldığında otomatik bildirim tetikleme (simülasyon).
- [x] **Kan Merkezleri Yoğunluk & Online Sıra Arayüzü** (`mobile/lib/features/blood_bank/widgets/center_queue_panel.dart`):
  - Kan Merkezleri ekranına her merkez için renk kodlu yoğunluk rozeti (`Düşük`/`Orta`/`Yoğun`) ve tahmini bekleme süresi etiketi ekle.
  - **"Online Sıra Al"** butonu, canlı sıra takip kartı (aktif sıra no, tahmini kalan dakika, öndeki kişi sayısı) ve sıra yaklaştığında bildirim önizleme/tetikleme aksiyonu (lazy-loaded).

### 3. Aile & Yakın Çevre Kan Ağı (`health_record/` & `notifications/`)
- [x] **Aile Kan Ağı Modeli, KVKK Onayı & Acil Çağrı Servisi** (`mobile/lib/features/health_record/models/family_network_models.dart`, `mobile/lib/features/health_record/services/family_network_service.dart`):
  - Aile/yakın çevre bireyleri için kayıt yapısı: ad (maskeli önizleme seçeneği), yakınlık derecesi (`Eş`, `Anne/Baba`, `Kardeş`, `Çocuk`, `Yakın`), kan grubu, kronik durum/alerji notu ve **KVKK Açık Rıza Onayı** (`kvkkConsentGranted`, onay tarihi).
  - Onaylı aile bireylerini tek panelde ekleme, düzenleme ve kaldırma.
  - Acil durumda tek tıkla tüm onaylı aile ağına **konum + acil kan çağrısı bildirimi** (simülasyon) gönderme ve gönderim zaman damgasını Audit/Bildirim geçmişine işleme.
- [x] **Aile & Yakın Çevre Kan Ağı Sekmesi** (`mobile/lib/features/health_record/widgets/family_network_tab.dart`):
  - Profil / Sağlık Dosyam (`health_record`) bölümüne **lazy-loaded** **"Aile & Yakın Çevre Kan Ağı"** sekmesi olarak ekle.
  - KVKK onay kutusu olmadan aile bireyi eklenemez/acil bildirim gönderilemez doğrulaması; tek tıkla **"Tüm Aile Ağına Acil Konum & Kan Çağrısı Gönder"** aksiyonu.

### 4. Otolog (Kendi Kendine) Kan Bağışı Takibi (`hospital/` & `donor/`)
- [x] **Otolog Kan Bağışı Modeli & Rezervasyon Kilidi Servisi** (`mobile/lib/features/hospital/models/autologous_donation_models.dart`, `mobile/lib/features/hospital/services/autologous_donation_service.dart`):
  - Nadir kan grubuna sahip veya planlı büyük ameliyat geçirecek hastalar için otolog bağış kaydı: maskeli hasta kodu, kan grubu, **planlanan ameliyat tarihi**, ayrılan **ISBT 128 ünite barkodu**, kan alım tarihi, **saklama süresi geri sayımı** (örn. 35/42 gün raf ömrü kalan gün) ve **Rezervasyon Kilidi** (`Kilitli - Sadece İlgili Hastaya Ayrıldı`).
  - Kilidin başka bir hasta için kullanımını engelleyen güvenlik kontrolü ve hekim/hastane onay akışı (`hospital` rolü oluşturur/yönetir, `donor`/`patient` yalnızca kendi otolog kaydını salt okunur takip eder — RBAC).
- [x] **Otolog Bağış Panelleri** (`mobile/lib/features/hospital/widgets/autologous_donation_panel.dart`, `mobile/lib/features/donor/widgets/donor_autologous_card.dart`):
  - Hastane/Hekim Portalı içinde lazy-loaded **"Otolog Bağışlar"** sekmesi/bölümü (yeni otolog rezervasyon kilidi oluşturma, barkod/saklama geri sayımı takibi).
  - Donör/Hasta panelinde kendi otolog ünitesinin ameliyat tarihini, ünite barkodunu, saklama geri sayımını ve kilit durumunu gösteren sade takip kartı.

### 5. Performans, Güvenlik, Test ve Platform Doğrulaması
- [x] **Lazy Loading & Riverpod `select`:** Tüm yeni sekme/panel bileşenleri yalnızca açıldığında yüklensin; state dinlemelerinde `select` kullanılsın.
- [x] **RBAC & KVKK Doğrulaması:** Aile ağında KVKK açık rıza onayı zorunluluğu ve maskeleme; otolog bağış oluşturma/kilit yönetiminin yalnızca `hospital` rolüne açık olması, `donor`/`patient` tarafında salt okunur izolasyon.
- [x] **Birim & Widget Testleri (`mobile/test/v2_faz15_rural_autologous_test.dart`):**
  - Lite Mod açma/kapama, yavaş bağlantıda otomatik öneri ve ağır harita/animasyonların devre dışı kalması testi,
  - Canlı Merkez Yoğunluğu, Online Sıra Numarası alma ve sıra yaklaşınca bildirim simülasyonu testi,
  - Aile Kan Ağı KVKK onay kontrolü, birey ekleme ve tek tıkla acil konum + kan çağrısı gönderimi testi,
  - Otolog Kan Bağışı ünite barkodu, saklama süresi geri sayımı, rezervasyon kilidi ve RBAC rol testi.
- [x] `flutter test` (tüm mevcut + yeni testler) yeşil doğrulaması.
- [x] Canlı Web (`flutter build web --no-tree-shake-icons` / `http://127.0.0.1:8081`) ve mobil responsive (`360x640`, `390x844`, `1280x800`) kontrolü.
- [x] Android APK derleme (`scripts/build_apk.ps1`) ve `MaterialIcons-Regular.otf` + `FontManifest.json` doğrulaması.
