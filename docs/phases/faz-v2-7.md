# Faz V2-7: İleri Hemovijilans, Akıllı Asistan, Kurumsal Kampanyalar ve Kamu Standartları

**Amaç:** Mevcut bordo-beyaz tasarım sistemini (`#C8102E`, `#4A0B16`, `#221419`, `#F5F3F7`), çalışan tüm v2.0 ekranlarını ve Web + Android APK uyumluluğunu bozmadan; ileri tıbbi hemovijilans (soğuk zincir takibi & bağış sonrası yan etki bildirimi), akıllı uygunluk asistanı & sessiz saatler, üniversite/kurumsal kampanya & mobil kan otobüsü talep ekosistemi ve kamu standartlarına uygun WCAG erişilebilirlik + TR/EN çoklu dil altyapısını devreye almak.

---

## Görev Listesi (TODO)

### 1. Soğuk Zincir & Bağış Sonrası Güvenlik (Tıbbi / Operasyonel)
- [x] **Soğuk Zincir Sıcaklık Takip Grafiği & İhlal Alarmı** (`mobile/lib/features/hemovigilance/`, `hospital/`, `ministry/`):
  - [x] Simüle edilmiş soğuk zincir telemetri modeli ve Riverpod provider'ı oluştur (eritrosit süspansiyonu için `2–6°C` hedef aralığı; saatlik/dakikalık sıcaklık serisi, transfer ünitesi, barkod no, hedef hastane).
  - [x] CustomPainter tabanlı hafif, bağımlılıksız **Soğuk Zincir Sıcaklık Takip Grafiği** widget'ı ekle (2–6°C yeşil güvenli bant, eşik çizgileri, anlık sıcaklık göstergesi, sınır aşımı simülasyon tetikleyicisi).
  - [x] Sıcaklık `2.0°C` altına düştüğünde veya `6.0°C` üstüne çıktığında otomatik **Sıcaklık İhlal Alarmı** üret; hem **Hastane Portalı** hem **Ulusal Komuta Merkezi** transfer aşamasında yüksek öncelikli uyarı kartı göster ve olayı **Audit Log** (`audit_log.dart`) kaydına yaz.
- [x] **Bağış Sonrası Durum / Yan Etki Bildirimi (24 Saat)** (`mobile/lib/features/hemovigilance/`, `donor/`, `home/`):
  - [x] Donör panelinde son bağıştan itibaren **24 saat** boyunca aktif görünen **"Bağış Sonrası Durum / Yan Etki Bildirimi"** kartı ekle (kalan 24s pencere göstergesiyle).
  - [x] Hızlı seçim çipleri (Baş dönmesi, Morarma/Hematom, Halsizlik, Bulantı/Bayılma hissi, İğne yerinde ağrı, "Kendimi iyi hissediyorum") + isteğe bağlı kısa not ve şiddet seviyesi (Hafif / Orta / Acil).
  - [x] Gönderimde tıbbi ekibe anlık bildirim düşür (Hastane Portalı / Tıbbi Güvenlik akışında görünür), kullanıcıya sade Türkçe yönlendirici tıbbi ilk yardım/uyarı mesajı göster ve **Audit Log** kaydı oluştur.

### 2. Akıllı Uygunluk Asistanı & Sessiz Saatler (AI / UX)
- [x] **Akıllı Uygunluk Asistanı** (`mobile/lib/features/eligibility/`):
  - [x] T.C. Sağlık Bakanlığı & Kızılay bağış uygunluk kriterlerine dayalı kural/anahtar kelime + bağlamsal eşleştirme motoru (`eligibility_assistant_engine.dart`) oluştur (antibiyotik, dövme/piercing, diş çekimi/kanal tedavisi, grip/ateş, ameliyat, gebelik/emzirme, aşı, seyahat, ilaç kullanımı, yaş/kilo/hemoglobin, son bağış aralığı).
  - [x] Donörlerin hızlı soru çipleriyle (*"Antibiyotik kullandım verebilir miyim?"*, *"Dövme yaptırdım kaç ay beklemeliyim?"*, *"Diş çektirdim uygun muyum?"* vb.) veya serbest metinle soru sorabileceği sohbet penceresi / hızlı soru-cevap modülü ekle; yanıtları **Uygun / Geçici Erteleme (süre) / Hekim Değerlendirmesi Gerekir** rozeti ve tıbbi sorumluluk notuyla sun.
  - [x] Ana sayfa ve Uygunluk ekranından tek dokunuşla erişilebilir hale getir.
- [x] **Bildirim Ayarları — Sessiz Saatler** (`mobile/lib/features/notifications/`):
  - [x] `quietHoursProvider` ile başlangıç/bitiş saati seçimi (varsayılan `23:00 – 08:00`), aç/kapa anahtarı ve **"Sadece kendi kan grubumda Kritik / Afet çağrısı varsa sessiz saatleri aş"** kuralı ekle.
  - [x] Bildirim filtreleme/teslim mantığına Sessiz Saatler karar motorunu entegre et (normal bildirimleri sustur/sessiz kutuya al, kendi kan grubundaki Kritik veya Afet Modu çağrılarını anında geçir) ve Bildirim Ayarları arayüzünde canlı önizleme/test et butonu sun.

### 3. Üniversite & Kurumsal Kampanya Modülü (Toplumsal Yaygınlaştırma)
- [x] **Kampanyalar Sekmesi & Kurum Liderlik Tablosu** (`mobile/lib/features/campaigns/`):
  - [x] Kullanıcıların **"Üniversite / Kurum Kodu"** (ör. `ITU-2026`, `ODTU-KAN`, `THY-GONULLU`) ile kurumsal gruplara katılabileceği, aktif grubunu ve kampanya hedef ilerlemesini görebileceği **Kampanyalar** sekmesi / ekranı ekle.
  - [x] Kurumlar arası **Bağış Liderlik Tablosu** (sıralama, kurum adı/türü, toplam ünite, katılımcı donör sayısı, rozetler, üniversite/kurum filtresi).
- [x] **Mobil Kan Otobüsü Talep Et Formu & Komuta Merkezi Entegrasyonu** (`campaigns/` & `ministry/`):
  - [x] Kurum yetkililerinin kurum adı, yetkili bilgisi (KVKK maskeleme uyumlu), şehir/kampüs adresi, hedef tarih ve tahmini bağışçı sayısıyla **"Mobil Kan Otobüsü Talep Et"** formunu (2–3 adım kuralına uygun, form doğrulamalı) doldurabilmesini sağla.
  - [x] Gönderilen taleplerin anında **Ulusal Komuta Merkezi (`ministry`)** panelindeki Mobil Kan Otobüsü Talepleri kuyruğuna düşmesini, Komuta Merkezi'nin talebi **Onayla / Planla / Reddet** aksiyonlarıyla yönetebilmesini ve tüm aksiyonların **Audit Log**'a yazılmasını sağla.

### 4. Kamu Standartları: Erişilebilirlik (WCAG) ve Çoklu Dil (TR / EN)
- [x] **WCAG Erişilebilirlik Kontrolleri** (`mobile/lib/core/theme/` & üst menü / ayarlar):
  - [x] `accessibilityProvider` ile **Yüksek Kontrast Modu** (bordo-beyaz kimliği koruyarak >= 7:1 AAA kontrastlı yüksek okunabilirlik teması, belirgin odak/kenarlık çizgileri) ekle.
  - [x] **Yazı Boyutu Büyütme** kontrolü (`Normal` 1.0x / `Büyük` 1.15x / `Çok Büyük` 1.30x) ekle; `MediaQuery.textScaler` üzerinden tüm uygulamaya taşma yapmadan uygulanmasını ve >= `48x48 dp` dokunma alanının korunmasını sağla.
  - [x] Hem üst menüden (hızlı erişilebilirlik menüsü) hem Ayarlar bölümünden anlık değiştirilebilir ve yerel önbellekte kalıcı olmasını sağla.
- [x] **Çoklu Dil Desteği (TR / EN — i18n)** (`mobile/lib/core/l10n/`):
  - [x] Hafif, bağımlılıksız, Web + APK uyumlu `AppLocalizations` + `localeProvider` (`tr` / `en`) altyapısı oluştur.
  - [x] Üst menüye tek dokunuşla anlık **TR / EN** dil değiştirici ekle; ana navigasyon, üst bar, giriş, ana sayfa, kampanyalar, uygunluk asistanı, bildirim/sessiz saatler, erişilebilirlik ayarları, hastane ve komuta merkezi temel başlık/etiketlerini TR ve EN olarak çevir.

### 5. Test, Kalite ve Platform Doğrulaması
- [x] `mobile/test/v2_faz7_advanced_features_test.dart` birim ve widget testlerini ekle:
  - Soğuk zincir 2–6°C aralık kontrolü, ihlal alarmı tetiklenmesi ve Audit Log kaydı,
  - Bağış sonrası 24 saat yan etki bildirimi görünürlüğü, gönderimi ve Audit Log kaydı,
  - Akıllı Uygunluk Asistanı tıbbi kural yanıtları (antibiyotik, dövme, diş çekimi vb.),
  - Sessiz Saatler filtreleme mantığı (normal bildirim susturma vs. kendi kan grubunda Kritik/Afet geçişi),
  - Üniversite/Kurum Kodu ile katılım, liderlik tablosu ve Mobil Kan Otobüsü talebinin Komuta Merkezi'ne düşmesi,
  - Yüksek Kontrast Modu, Yazı Boyutu ölçekleme ve TR/EN anlık dil değişimi.
- [x] `flutter test` (tüm mevcut + yeni testler) ve `pytest` paketlerinin %100 yeşil olduğunu doğrula.
- [x] Canlı Web (`flutter build web --no-tree-shake-icons`) derleme ve responsive uyumluluğunu doğrula.
- [x] Android APK derleme (`scripts/build_apk.ps1`) ve `MaterialIcons-Regular.otf` + `FontManifest.json` doğrulamasını tamamla.
