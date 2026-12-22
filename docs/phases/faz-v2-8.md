# Faz V2-8: Uluslararası Standartlar (ISBT 128 & FEFO), Kurumsal BI ve Sistem Sağlığı

**Amaç:** Mevcut bordo-beyaz tasarım dilini (`#C8102E`, `#4A0B16`, `#221419`, `#F5F3F7`), çalışan tüm v2.0 ekranlarını ve Web + Android APK uyumluluğunu **kesinlikle bozmadan**; uluslararası kan bankacılığı standartlarını (**ISBT 128** ve **FEFO**), resmi **BI raporlama + 5070 sayılı kanun e-İmza simülasyonunu**, **DevOps Entegrasyon & Sistem Sağlığı** izleme panelini, **KVKK Veri Taşınabilirliği** haklarını ve **Resmi Madalya + Akıllı Randevu** deneyimini sisteme kazandırmak.

> **Zorunlu Standartlar:** Tüm modüllerde **lazy loading**, Riverpod `select` ile gereksiz render önleme, **RBAC** (`donor`, `hospital`, `ministry`), **KVKK** veri maskeleme ve mobil (`360x640`, `390x844`) + web (`1280x800+`) taşmasız responsive yerleşim zorunludur.

---

## Görev Listesi (TODO)

### 1. ISBT 128 Barkod ve FEFO Fire Önleme (Hastane & Hemovijilans)
- [x] **ISBT 128 Barkod Üretici ve Doğrulama Simülasyonu** (`mobile/lib/features/hemovigilance/` & `hospital/`):
  - [x] Uluslararası ISBT 128 formatına uygun (Bağış Kimlik Numarası `DIN`: ülke/merkez kodu + yıl + sıra no + kontrol karakteri, Ürün Kodu, Kan Grubu/Rh kodu ve Son Kullanma Tarihi) deterministik **ISBT 128 Barkod Üretici** ve ayrıştırıcı motoru oluştur.
  - [x] Bağış ünitesi kartlarında taranabilir barkod görselleştirmesi + kamera/manuel barkod giriş doğrulama simülasyonu ekle; hatalı/eksik formatta anlık Türkçe doğrulama uyarısı ver.
- [x] **FEFO Stok Sıralama ve Hastaneler Arası Acil Transfer / Takas Öneri Motoru** (`mobile/lib/features/hospital/`):
  - [x] Hastane stok paneline **FEFO (First-Expired, First-Out — Son Kullanma Tarihi Öncelikli)** otomatik sıralama ve ürün tipi bazlı raf ömrü takibi ekle (ör. Trombosit: 5 gün, Eritrosit Süspansiyonu: 42 gün, TDP: 365 gün).
  - [x] Raf ömrü kritik eşiğe düşen ürünler (ör. Trombosit <= 2 gün, Eritrosit <= 7 gün) için kırmızı yüksek öncelikli fire riski uyarısı göster.
  - [x] Fire riski taşıyan üniteler için yakındaki yoğun/ihtiyaç sahibi hastanelere mesafe, kan grubu ihtiyacı ve kalan raf ömrüne göre **"Hastaneler Arası Acil Transfer / Takas"** öneri motoru ekle; tek tıkla transfer teklifi oluştur ve **Audit Log** kaydına yaz.

### 2. Kurumsal Raporlama (BI) ve e-İmza Simülasyonu
- [x] **Resmi Antetli BI Rapor Oluşturucu (PDF ve CSV/Excel)** (`mobile/lib/features/hospital/` & `ministry/`):
  - [x] Bakanlık ve Hastane panellerine dönem seçicili (Aylık / Yıllık) BI özet görünümü ve **Resmi Rapor Oluşturucu** ekle:
    - Aylık/yıllık bağış hacmi,
    - Kan grubu bazlı karşılama oranı (%),
    - İmha (fire) oranı (%),
    - Ortalama acil yanıt süresi (dk).
  - [x] Verileri resmi T.C. Sağlık Bakanlığı / Kurum antetli **PDF** ve Türkçe karakter uyumlu (UTF-8 BOM) **CSV/Excel** formatında Web + Android APK uyumlu şekilde dışa aktar.
- [x] **5070 Sayılı Kanun Kapsamında e-İmza Simülasyonu** (`mobile/lib/features/hospital/`):
  - [x] Hekim acil kan istemini onayladığında veya çapraz eşleştirme (`Cross-Match`) sonucunu *"Uyumlu / Transfüzyona Hazır"* olarak mühürlediğinde güvenli onay diyaloğu ve ekranda kurumsal onay damgası oluştur:
    - *"5070 Sayılı Kanun Kapsamında e-İmza ile Onaylandı (Simülasyon) — Dr. [Ad Soyad] / [Zaman Damgası]"*.
  - [x] İmza zaman damgası, hekim unvanı ve doğrulama özetini istem/cross-match kartında ve **Audit Log**'da sakla.

### 3. Sistem Sağlığı (DevOps) ve KVKK Veri Taşınabilirliği
- [x] **Entegrasyon & Sistem Sağlığı İzleme Paneli** (`mobile/lib/features/ministry/`):
  - [x] Bakanlık / Ulusal Komuta Merkezi paneline yalnızca yetkili `ministry`/`admin` rolünün görebileceği **Entegrasyon & Sistem Sağlığı** sekmesi/bölümü ekle (lazy-loaded).
  - [x] *e-Nabız Servisi*, *Kızılay Ulusal Stok API*, *SMS OTP Ağ Geçidi* ve *Soğuk Zincir IoT Sensörleri* için anlık durum (`Çevrimiçi` / `Yavaşlama` / `Kesinti`), gecikme (`ms`), son kontrol zamanı ve `uptime (%)` metriklerini canlı yenileme ve arıza simülasyon anahtarıyla göster.
- [x] **KVKK Veri Taşınabilirliği & Hesap Yönetimi** (`mobile/lib/features/health_record/` & `settings` / `donor/`):
  - [x] Kullanıcı ayarlarına / Sağlık Kaydı ekranına KVKK Madde 11 kapsamında tüm bağış, uygunluk, yan etki ve sertifika geçmişini tek tıkla **JSON** ve **PDF** olarak indirme (Veri Taşınabilirliği) akışı ekle.
  - [x] Aynı ekrana çift onaylı **"Hesabı Dondur"** ve **"Hesabı ve Verileri Silme Talebi Oluştur"** akışını ekle; talebi **Audit Log**'a kaydet ve kullanıcıya açık Türkçe bilgilendirme sun.

### 4. Resmi Madalya Sistemi ve Akıllı Randevu Deneyimi
- [x] **Resmi Madalya İlerleme Çubuğu (10 / 25 / 35 / 45)** (`mobile/lib/features/donor/`):
  - [x] Donör profiline Türkiye'deki resmi kan bağışı ödül basamaklarına paralel **10. (Bronz Madalya)**, **25. (Gümüş Madalya)**, **35. (Altın Madalya)** ve **45. (Plaket)** bağış ilerleme çubuğu ve rozet vitrini ekle.
  - [x] Mevcut bağış sayısına göre bir sonraki madalyaya kalan bağış sayısını ve tahmini kazanım tarihini göster.
- [x] **Akıllı Randevu: `.ics` Takvim Dışa Aktarım & Bağış Öncesi Hazırlık Kontrol Listesi** (`mobile/lib/features/donor/` & `eligibility/`):
  - [x] Randevu onay kartına tek tıkla telefon/masaüstü takvimine eklenebilen standart RFC 5545 **`.ics` Takvim Dosyası** oluşturma ve indirme/paylaşma aksiyonu ekle (Web + Android uyumlu).
  - [x] Randevu öncesi interaktif **"Bağış Öncesi Hazırlık Kontrol Listesi"** (Tok karnına gelme, en az 500 ml su tüketimi, T.C. Kimlik Kartı kontrolü, son 24 saatte alkol/ağır egzersizden kaçınma, düzenli uyku) ve tamamlanma ilerleme göstergesi ekle.

### 5. Test, Kalite ve Platform Doğrulaması
- [x] `mobile/test/v2_faz8_standards_bi_test.dart` birim ve widget testlerini yaz:
  - ISBT 128 barkod üretimi, kontrol karakteri ve doğrulama simülasyonu,
  - FEFO sıralama mantığı, kritik raf ömrü uyarısı ve hastaneler arası acil transfer önerisi,
  - BI metrik hesaplama, PDF/CSV dışa aktarım ve 5070 sayılı kanun e-İmza damgası,
  - DevOps sistem sağlığı metrikleri (RBAC koruması dahil) ve KVKK JSON/PDF veri taşınabilirliği + hesap dondurma/silme talebi,
  - Resmi Madalya (10/25/35/45) ilerleme hesaplaması, `.ics` takvim çıktısı formatı ve hazırlık kontrol listesi etkileşimi.
- [x] `flutter test` (tüm mevcut + yeni testler) ve `pytest` paketlerinin %100 yeşil olduğunu doğrula.
- [x] Canlı Web (`flutter build web --no-tree-shake-icons`) derleme ve responsive uyumluluğunu doğrula.
- [x] Android APK derleme (`scripts/build_apk.ps1`) ve `MaterialIcons-Regular.otf` + `FontManifest.json` doğrulamasını tamamla.
