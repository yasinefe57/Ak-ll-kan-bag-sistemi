# Faz 7: Canlı Harita ve 3 Adımda Acil Kan Talebi Arayüzü

**Amaç:** OpenStreetMap tabanlı canlı harita ve "3 Adım Kuralı"na uygun acil kan talebi oluşturma akışını geliştirmek.

## Hedefler & Görevler
- [ ] **Canlı Harita (`lib/features/map/`):**
  - `geolocator 13.0.1` ile GPS konum alma ve izin yönetimi.
  - `flutter_map 7.0.2` ile OpenStreetMap üzerinde yakın hastaneler, kan merkezleri ve aktif acil çağrıların gösterimi.
- [ ] **3 Adımda Acil Kan Talebi (`lib/features/request/`):**
  - **Adım 1:** Kan grubu ve aciliyet seviyesi seçimi.
  - **Adım 2:** Konum doğrulama (otomatik GPS veya haritadan seçim).
  - **Adım 3:** Onay ve acil çağrıyı başlatma.
- [ ] **Performans:**
  - Yerel önbellekleme (caching) ve liste görünümlerinde sayfalama (pagination).

## Çıktı Kriterleri
- [ ] Kullanıcı en fazla 3 dokunuşla acil kan talebi başlatabilir.
- [ ] Harita ve liste verileri yüklenirken `Skeleton Screen` gösterilir.

## Kalite ve İlke Kontrol Listesi
- [ ] **Güvenlik:** Harita üzerinde bağışçıların tam konumu yerine yalnızca hastane/kan merkezi ve yaklaşık bölge bilgisi gösterilir; konum izni açık rıza ile alınır.
- [ ] **Performans/Hız:** Harita işaretçileri ve talep listeleri sayfalı (pagination) yüklenir, yerel önbellekleme ve hafif API payload'ları kullanılır.
- [ ] **UX:** Acil kan talebi oluşturma akışı kesinlikle en fazla 3 adımda tamamlanır; veri yokken bilgilendirici `Empty State` kartı gösterilir.
- [ ] **Front-End Tasarım Kalitesi:** Harita ve adım bileşenleri tüm mobil ekran boyutlarına uyumlu (responsive), modüler ve `48x48 dp` dokunma alanına sahip şekilde tasarlanır.
