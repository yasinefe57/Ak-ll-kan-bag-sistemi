# Faz V2-5: Afet/Kriz Modu ve Çevrimdışı (Offline) Acil Kart

**Amaç:** Komuta Merkezi tarafından tek tıkla tetiklenebilen **Ulusal Afet / Kriz Modu**nu devreye almak ve internet erişimi olmadan da görüntülenebilen **QR Kodlu Çevrimdışı Acil Sağlık & Donör Kartı** sunmak.

## Görev Listesi (TODO)

### 1. Ulusal Afet / Kriz Modu (`mobile/lib/features/ministry/` & `home/`)
- [x] Global `crisisModeProvider` (aktiflik durumu, etkilenen bölge/il, acil duyuru mesajı, öncelikli kan grupları, aktivasyon zamanı).
- [x] Bakanlık / Ulusal Komuta Merkezi paneline tek tıkla **"Ulusal Afet / Kriz Modunu Başlat / Sonlandır"** kontrolü (onay diyaloglu).
- [x] Afet Modu aktif olduğunda:
  - Tüm kullanıcı ekranlarının en üstünde yüksek kontrastlı kırmızı acil durum şeridi belirir.
  - Ana sayfada ve haritada en yakın acil kan toplama noktaları ve mobil kan otobüsleri öncelikli olarak öne çıkarılır.

### 2. Çevrimdışı (Offline) QR Kodlu Acil Sağlık & Donör Kartı
- [x] Web (`localStorage` uyumlu) ve Mobil (`shared_preferences` veya hafif dosya/bellek önbelleği) için çevrimdışı kalıcı kayıt katmanı (`offline_emergency_card_store.dart`).
- [x] İnternet yokken bile açılabilen tam ekran **QR Kodlu Acil Sağlık & Donör Kartı**:
  - Ad Soyad, Kan Grubu & Nadir Alt Grup,
  - Bilinen Alerjiler, Kronik Hastalıklar, Düzenli İlaçlar,
  - Acil Durumda Aranacak Kişi (ICE),
  - Tarandığında okunabilir yapılandırılmış özet QR kodu ve "Çevrimdışı Hazır" rozeti.
- [x] Giriş ekranından dahi tek dokunuşla (varsa kaydedilmiş yerel kart için) hızlı erişim seçeneği.

### 3. Test ve Doğrulama
- [x] `mobile/test/v2_faz5_crisis_and_offline_card_test.dart` (afet şeridi görünürlüğü, kriz aktivasyon/kapatma, çevrimdışı kart kalıcılığı ve QR üretimi).
- [x] `flutter test`, canlı Web ve Android APK uyumluluğunu doğrula.
