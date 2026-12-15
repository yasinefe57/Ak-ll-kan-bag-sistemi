# Mağaza Yayın Kontrol Listesi (Google Play & App Store)

- **İmza Anahtarları:** Android `upload-keystore.jks` ve `key.properties` güvenli kasada saklanır (repoya eklenmez). iOS için Apple Developer Distribution sertifikası ve Provisioning Profile hazırlanır.
- **Gizlilik Politikası ve KVKK:** Açık telefon/adres verilerinin yalnızca bağış onayı sonrası paylaşıldığını açıklayan KVKK aydınlatma metni ve gizlilik politikası URL'si mağaza paneline eklenir.
- **Mağaza Görselleri:** Uygulama ikonu, ekran görüntüleri (telefon/tablet) ve kısa tanıtım metinleri Türkçe olarak hazırlanır.
- **Sürümleme:** `mobile/pubspec.yaml` içindeki `version: X.Y.Z+BUILD` her yayın öncesi güncellenir.
