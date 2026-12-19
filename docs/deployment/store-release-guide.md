# Google Play & App Store Yayın Hazırlık Kılavuzu

Bu doküman, **Yapay Zeka Destekli Akıllı Kan Bağışı** Flutter mobil uygulamasının Google Play Store ve Apple App Store yayın öncesi teknik ve operasyonel hazırlık adımlarını tanımlar.

## 1. Uygulama Kimliği ve Sürümleme
- **Uygulama Adı:** Akıllı Kan Bağışı
- **Paket / Bundle ID:** `org.kanbagisi.akilli` (üretim hesabı açıldığında doğrulanır)
- **Sürüm Formatı:** `MAJOR.MINOR.PATCH+BUILD` (`mobile/pubspec.yaml` -> `1.0.0+1`)
- **Minimum SDK:** Android API 24 (Android 7.0), iOS 14.0

## 2. Android Yayın İmzası (Google Play)
> **Güvenlik Kuralı:** `.jks` / `.keystore` dosyaları ve `key.properties` **asla** Git deposuna eklenmez.

1. Upload Keystore üretimi:
   ```bash
   keytool -genkey -v -keystore akilli-kan-bagisi-upload.jks \
     -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
2. `mobile/android/key.properties` şablonu (yalnızca CI secrets / yerel güvenli kasa):
   ```properties
   storePassword=<GIZLI_PAROLA>
   keyPassword=<GIZLI_PAROLA>
   keyAlias=upload
   storeFile=../akilli-kan-bagisi-upload.jks
   ```
3. Release App Bundle (`.aab`) derlemesi:
   ```bash
   cd mobile
   flutter build appbundle --release --obfuscate --split-debug-info=build/debug-info
   ```
4. Play App Signing etkinleştirilir ve ilk yayın **Internal Testing -> Closed Testing -> Production (kademeli %10 -> %50 -> %100)** akışıyla çıkarılır.

## 3. iOS Yayın İmzası (App Store Connect)
1. Apple Developer hesabında `App ID` oluşturulur ve **Push Notifications** + **Location Services** yetenekleri etkinleştirilir.
2. `Info.plist` konum izin açıklamaları (Türkçe, sade ve KVKK uyumlu):
   - `NSLocationWhenInUseUsageDescription`: *"Yakınınızdaki acil kan bağışı çağrılarını ve kan merkezlerini gösterebilmek için konum iznine ihtiyaç duyulur."*
3. Archive ve IPA üretimi:
   ```bash
   cd mobile
   flutter build ipa --release --obfuscate --split-debug-info=build/ios-debug-info
   ```
4. TestFlight üzerinden dahili test tamamlandıktan sonra App Store incelemesine gönderilir.

## 4. Mağaza Görselleri ve Meta Veriler
- **Uygulama İkonu:** 1024x1024 px PNG (şeffaflık yok, `#D32F2F` Acil Kırmızı vurgu + `#1E293B` Koyu Lacivert kontrast).
- **Öne Çıkan Grafik (Google Play Feature Graphic):** 1024x500 px PNG.
- **Ekran Görüntüleri (En az 4 adet — 6.7" & 6.5" iPhone + Android 1080x1920):**
  1. Canlı Kan Haritası ve Acil İhtiyaç Noktaları
  2. 3 Adımda Acil Kan Talebi Oluşturma Sihirbazı
  3. Bağışçı Paneli, Rozetler ve Bağış Geçmişi
  4. Anlık Bildirim Merkezi ve 2 Adımda Bağış Onayı
- **Gizlilik Politikası Bağlantısı:** `docs/deployment/privacy-policy.md` içeriği canlı web URL'si üzerinden yayınlanır ve her iki mağaza formuna eklenir.
- **Veri Güvenliği (Data Safety / App Privacy):** Konum (yalnızca eşleştirme için), iletişim bilgisi (onay sonrası KVKK minimizasyonu), sağlık verisi (kan grubu ve son bağış tarihi).
