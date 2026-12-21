# Faz V2-2: Hemovijilans ve "Kanım Nerede?" Yaşam Döngüsü

**Amaç:** Donörün yaptığı her bağışın uçtan uca tıbbi izlenebilirliğini (**hemovijilans**) şeffaf 5 aşamalı canlı takip çizelgesiyle sunmak ve doğrulanabilir QR kodlu dijital **"Hayat Kurtaran Sertifikası"** (PDF dışa aktarım destekli) sağlamak.

## Görev Listesi (TODO)

### 1. Hemovijilans Veri Modeli ve Servisi (`mobile/lib/features/hemovigilance/`)
- [x] 5 aşamalı yaşam döngüsü modeli (`hemovigilance_models.dart`):
  1. `Bağış Alındı` (Merkez, tarih, ünite barkodu / ISBT-128 formatlı maskeli kod)
  2. `Laboratuvar Tarama` (HIV, HBV, HCV, Sifiliz — NAT & seroloji sonucu)
  3. `Bileşenlere Ayrıldı` (Eritrosit Süspansiyonu / Trombosit / Taze Donmuş Plazma)
  4. `Soğuk Zincir Transferi` (`2–6 °C` sıcaklık doğrulaması & transfer zamanı)
  5. `Hastaya Ulaştı` (KVKK uyumlu anonim teşekkür bildirimi: *"Bağışınız bir hastaya umut oldu"*)
- [x] `HemovigilanceNotifier` / deterministik yaşam döngüsü üreticisi ile her bağış kaydı için canlı aşama verisi ve doğrulama kodu üretimi.

### 2. "Kanım Nerede?" Canlı Takip Ekranı
- [x] `DonationHistoryList` (`mobile/lib/features/donor/widgets/donation_history_list.dart`) öğelerine tıklandığında açılan `BloodJourneySheet` / `BloodJourneyPage` zaman çizelgesi ekranını tasarla.
- [x] Aşamalar arası durum renkleri, zaman damgaları, soğuk zincir sıcaklık rozeti ve anonim hasta teşekkür kartı ekle.

### 3. QR Kodlu Dijital "Hayat Kurtaran Sertifikası" & PDF Dışa Aktarım
- [x] Hafif ve APK/Web uyumlu deterministik QR kod çizici (`CustomPainter` — `QrCodeBox`) ile doğrulama kodu içeren **Hayat Kurtaran Sertifikası** kartı oluştur.
- [x] Sertifikayı PDF olarak dışa aktarma akışı ekle (Web ve Android APK'da sorunsuz çalışan standart PDF 1.4 üreticisi).

### 4. Test ve Doğrulama
- [x] `mobile/test/v2_faz2_hemovigilance_test.dart` birim ve widget testlerini yaz.
- [x] `flutter test`, canlı Web ve Android APK uyumluluğunu doğrula.
