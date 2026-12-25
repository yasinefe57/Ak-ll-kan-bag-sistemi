# Faz V2-16: Gönüllü Kan Elçisi, Sadakat Ekosistemi, Kriz İletişimi ve Sınır Ötesi Köprü

**Amaç:** Mevcut bordo-beyaz kurumsal tasarım dilini (`#C8102E`, `#4A0B16`, `#221419`, `#F5F3F7`), çalışan tüm v2.0 ekranlarını ve Web + Android APK uyumluluğunu **kesinlikle bozmadan**; toplumsal yaygınlaştırmayı, düzenli bağışçı sadakatini ve ulusal/uluslararası kriz koordinasyonunu üst seviyeye taşıyan **Gönüllü Kan Elçisi Paneli**, **Sağlık & Sosyal Teşvik Puanı (Sadakat Ekosistemi)**, **Kriz İletişimi & Kamu Spotu Merkezi** ve **Sınır Ötesi Afet ve Kan Köprüsü** modüllerini eklemek.

> **Zorunlu Standartlar:** Tüm yeni bileşenlerde **lazy loading** (sekme/alt görünüm bazlı tembel yükleme), Riverpod `select` ile gereksiz render önleme, **RBAC** (`ambassador`/`donor` elçi ve sadakat alanları, `ministry` Kriz İletişimi ve Sınır Ötesi Köprü yetkisi; yetkisiz rollerde erişim izolasyonu), **KVKK** veri minimizasyonu ve maskeleme (elçi davet linki/etki metriklerinde donör PII verisi gösterilmez; sınır ötesi taleplerde anonim ünite/seroloji kodları kullanılır) ve hem mobil (`360x640`, `390x844`) hem web (`1280x800+`) için taşmasız responsive yerleşim zorunludur.

---

## Görev Listesi (TODO)

### 1. Gönüllü Kan Elçisi (Muhtar / Kulüp / Temsilci) Paneli (`campaigns/`)
- [x] **Kan Elçisi Modelleri & Etki Takip Servisi** (`mobile/lib/features/campaigns/models/ambassador_models.dart`, `mobile/lib/features/campaigns/services/ambassador_service.dart`):
  - Mahalle muhtarları, üniversite kulüpleri veya STK temsilcileri için **Gönüllü Kan Elçisi** yetkisi/profili (`Muhtarlık`, `Üniversite Kulübü`, `STK Temsilcisi`).
  - Bölge/kurum için aylık bağış hedefi belirleme/güncelleme, benzersiz **özel davet linki ve kısa davet kodu** (`ELCI-ANK-2026`) üretme.
  - Bu kodla tamamlanan bağışların toplam etkisini (**kaç ünite toplandı**, **kaç hayat kurtarıldı [1 bağış = 3 hayat]**, hedef gerçekleşme `%`) KVKK uyumlu anonim sayaçlarla canlı hesaplama.
- [x] **Gönüllü Kan Elçisi Paneli** (`mobile/lib/features/campaigns/widgets/ambassador_panel.dart`):
  - Kampanyalar / Elçi sekmesi içine **lazy-loaded** olarak ekle.
  - Aylık hedef ilerleme çubuğu, hedef düzenleme modalı, **"Özel Davet Linki/Kodu Oluştur & Kopyala"** butonu ve canlı etki KPI kartları.

### 2. Sağlık & Sosyal Teşvik Puanı (Sadakat Ekosistemi) (`donor/`)
- [x] **Teşvik Puanı & Avantaj Kuponu Servisi** (`mobile/lib/features/donor/models/loyalty_reward_models.dart`, `mobile/lib/features/donor/services/loyalty_reward_service.dart`):
  - Bağış türüne göre puan kazanım motoru (ör. Tam Kan `+100 puan`, Aferez/Trombosit `+150 puan`, Plazma `+120 puan`, Kök Hücre `+250 puan`).
  - Kamu/sponsor iş birlikleri kapsamında ödül kataloğu (simülasyon): **Ücretsiz Yıllık Check-Up**, **Tamamlayıcı Sağlık Sigortası İndirimi**, **Kültür/Müze Kartı & Toplu Ulaşım Teşvik Kuponu**.
  - Puan bakiyesi yeterli olduğunda kupon talep etme, benzersiz **QR kodlu kupon** (`KPN-2026-XXXX`) üretme ve kullanılmış/aktif kupon geçmişini saklama.
- [x] **Teşvik Puanı & Avantajlar Ekranı/Sekmesi** (`mobile/lib/features/donor/widgets/loyalty_rewards_panel.dart`):
  - Donör profili içine **lazy-loaded** **"Teşvik Puanı & Avantajlar"** bölümü/sekmesi olarak ekle.
  - Toplam puan bakiyesi, son puan hareketleri, kategori filtreli avantaj kartları ve tek tıkla **QR Kodlu Kupon Talep Et / Görüntüle** modalı.

### 3. Kriz İletişimi & Kamu Spotu Merkezi — Bakanlık / Komuta Merkezi (`ministry/`)
- [x] **Kriz İletişimi & Duyuru Üretim Servisi** (`mobile/lib/features/ministry/models/crisis_communication_models.dart`, `mobile/lib/features/ministry/services/crisis_communication_service.dart`):
  - İl/bölge, kan grubu (`0 Rh-`, `A Rh+`, vb.) ve aciliyet seviyesi (`Kritik Stok`, `Afet Alarmı`, `Bölgesel Çağrı`) seçimine göre otomatik, kurumsal üsluplu 3 kanal metni üretimi:
    - **Bölgesel SMS** (160 karakter uyumlu kısa çağrı),
    - **Sosyal Medya (X / Instagram)** (etiketli ve görsel çağrı formatı),
    - **Resmi Basın Bülteni** (T.C. Sağlık Bakanlığı / Kızılay resmi duyuru formatı).
  - Tek tıkla **Yayın Simülasyonu** başlatma, tahmini erişim sayısı hesaplama ve tüm yayınları değiştirilemez **Audit Log** kaydına ekleme.
- [x] **Kriz İletişimi & Duyuru Merkezi Sekmesi** (`mobile/lib/features/ministry/widgets/crisis_communication_panel.dart`):
  - Yalnızca `ministry` rolüne açık **Ulusal Komuta Merkezi** (`ministry_command_page.dart`) içinde **lazy-loaded** sekme olarak ekle.
  - İl/kan grubu/aciliyet seçicileri, 3 sekmeli/kartlı canlı önizleme & düzenleme alanı, kopyalama ve **"Tek Tıkla Yayın Simülasyonu Başlat"** aksiyonu.

### 4. Sınır Ötesi Afet ve Kan Köprüsü — Global Dayanışma (`ministry/`)
- [x] **Sınır Ötesi Kan & Plazma Köprüsü Servisi** (`mobile/lib/features/ministry/models/cross_border_bridge_models.dart`, `mobile/lib/features/ministry/services/cross_border_bridge_service.dart`):
  - Partner ağlar: **Komşu Ülkeler**, **Avrupa Birliği (AB)** ve **Türk Devletleri Teşkilatı (TDT)** ile uluslararası kan/plazma takviyesi için **Talep** veya **Teklif** oluşturma.
  - **Gümrük Hızlı Geçiş Evrak Durumu** (simülasyon: `Hazırlanıyor`, `Onaylandı - Diplomatik/Sağlık Koridoru`, `Sınır Geçişi Tamamlandı`).
  - **Soğuk Zincir Lojistik Takibi** (anlık sıcaklık `2.4°C` / `-25°C`, taşıma modu, tahmini varış süresi) ve **Ortak Stok Koordinasyon** tablosu.
- [x] **Sınır Ötesi Kan & Plazma Köprüsü Paneli** (`mobile/lib/features/ministry/widgets/cross_border_bridge_panel.dart`):
  - Yalnızca `ministry` rolüne açık **Ulusal Komuta Merkezi** içinde **lazy-loaded** sekme olarak ekle.
  - Ortak stok koordinasyon kartları, yeni uluslararası talep/teklif oluşturma formu, gümrük hızlı geçiş evrak adımları ve soğuk zincir lojistik takip kartları.

### 5. Performans, Güvenlik, Test ve Platform Doğrulaması
- [x] **Lazy Loading & Riverpod `select`:** Tüm yeni sekme/panel bileşenleri yalnızca görüntülendiğinde yüklensin; hedefli `select` kullanılsın.
- [x] **RBAC & KVKK Doğrulaması:** Kriz İletişimi ve Sınır Ötesi Köprü ekranlarına yalnızca `ministry` rolünün erişebildiği; Elçi ve Sadakat ekranlarında donör/vatandaş PII verisinin maskelendiği doğrulansın.
- [x] **Birim & Widget Testleri (`mobile/test/v2_faz16_ambassador_global_test.dart`):**
  - Gönüllü Kan Elçisi aylık hedef belirleme, özel davet kodu/linki üretme ve kodla bağış sonrası ünite/hayat etki sayacı güncelleme testi,
  - Teşvik Puanı bağış türüne göre puan birikimi ve QR kodlu kupon talep etme (yetersiz puanda engel) testi,
  - Kriz İletişimi Merkezi il/kan grubu/aciliyet seçimiyle SMS, Sosyal Medya ve Basın Bülteni üretimi + yayın simülasyonu + Audit Log testi,
  - Sınır Ötesi Afet ve Kan Köprüsü talep/teklif oluşturma, gümrük hızlı geçiş evrak durumu ve soğuk zincir lojistik takibi + RBAC izolasyonu testi.
- [x] `flutter test` (tüm mevcut + yeni testler) yeşil doğrulaması.
- [x] Canlı Web (`flutter build web --no-tree-shake-icons` / `http://127.0.0.1:8081`) ve mobil responsive (`360x640`, `390x844`, `1280x800`) kontrolü.
- [x] Android APK derleme (`scripts/build_apk.ps1`) ve `MaterialIcons-Regular.otf` + `FontManifest.json` doğrulaması.
