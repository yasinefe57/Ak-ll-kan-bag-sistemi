# Faz V2-3: Çok Yönlü Bağış ve Nadir Kan Grubu Sistemi

**Amaç:** Platformu yalnızca "Tam Kan" bağışından çıkarıp **Tam Kan, Trombosit (Aferez), Plazma ve Kök Hücre (TÜRKÖK uyumlu)** bağış türlerini destekleyen çok yönlü bir sisteme dönüştürmek; her tür için ayrı tıbbi bekleme motoru ve **Nadir Kan Grubu / Alt Grup** önceliği eklemek.

## Görev Listesi (TODO)

### 1. Çoklu Bağış Türü ve Dinamik Bekleme Motoru
- [x] `DonationType` enum ve tıbbi kural motoru (`mobile/lib/features/eligibility/models/donation_types.dart`):
  - **Tam Kan:** Erkek 90 gün, Kadın 120 gün
  - **Trombosit (Aferez):** 14 gün (yılda en fazla 24 kez)
  - **Plazma (Plazmaferez):** 14 gün
  - **Kök Hücre (TÜRKÖK Uyumlu):** Gönüllü kayıt & doku tipleme (HLA) uygunluk durumu (18–35 yaş kriteri)
- [x] Her bağış türü için ayrı son bağış tarihi, kalan gün ve uygunluk durumunu hesaplayan dinamik geri sayım paneli (`donor_dashboard_page.dart`).
- [x] Randevu alma akışına bağış türü seçimi ekle (`appointment_booking_sheet.dart`).

### 2. Nadir Kan Grubu / Alt Grup Sistemi
- [x] Profil ve Sağlık Dosyası bölümüne **Nadir Kan Alt Grubu** seçimi ve kaydı ekle (`Kell (K-)`, `Duffy (Fy(a-b-))`, `Kidd (Jk(a-b-))`, `Rh null`, `Bombay (Oh)`, `Lutheran`).
- [x] Nadir alt grup sahibi donörler için Dijital Bağışçı Kartı'nda özel **Nadir Donör Öncelik Rozeti** işaretlemesi ekle.
- [x] Sağlık Dosyam bölümüne **TÜRKÖK Kök Hücre Gönüllü Beyanı** kartı ekle.

### 3. Test ve Doğrulama
- [x] `mobile/test/v2_faz3_multidonation_rare_test.dart` (4 bağış türü bekleme hesapları, TÜRKÖK yaş kriteri, nadir alt grup önceliği).
- [x] `flutter test`, canlı Web ve Android APK uyumluluğunu doğrula.
