# Faz V2-6: Sağlık Bakanlığı Standartları, Güvenlik ve APK Hazırlığı

**Amaç:** Giriş ekranına **e-Devlet / e-Nabız ile Giriş (Simülasyon)** akışını, Sağlık Dosyam'a **e-Nabız Tahlil Senkronizasyonu (Mock)** özelliğini eklemek; tüm ekosistemde KVKK veri maskeleme, RBAC güvenliği, performans ve final Web + Android APK doğrulamasını tamamlamak.

## Görev Listesi (TODO)

### 1. e-Devlet / e-Nabız Giriş Simülasyonu (`mobile/lib/features/auth/`)
- [x] Giriş ekranına kurumsal **"e-Devlet / e-Nabız ile Giriş (Simülasyon)"** butonu ve gerçekçi 2 adımlı doğrulama akışı (T.C. Kimlik format kontrolü + simüle edilmiş SMS/doğrulama onayı + açık "Simülasyon / Demo Entegrasyon" bilgilendirmesi).
- [x] Giriş sonrasında kullanıcı profiline doğrulanmış simülasyon kimlik rozeti ekle (gerçek Bakanlık/e-Devlet API'si çağrılmaz).

### 2. e-Nabız Tahlil Senkronizasyonu (Mock) (`mobile/lib/features/health_record/`)
- [x] Sağlık Dosyam sayfasına **"e-Nabız'dan Tahlilleri Senkronize Et"** aksiyonu ekle.
- [x] Yükleme durumu (Skeleton/Progress) sonrasında güncel hemogram (Hb, Htc, Trombosit, Ferritin) ve seroloji kayıtlarını tarih damgasıyla güncelle.

### 3. Güvenlik, KVKK Veri Maskeleme ve Denetim
- [x] Ortak `PrivacyMasker` yardımcı sınıfı (`mobile/lib/core/security/privacy_masker.dart`) ile tüm ekranlarda hasta adı, telefon, protokol no ve e-posta maskeleme tutarlılığını doğrula.
- [x] RBAC sınırlarını (Donör'ün Bakanlık/Hastane aksiyonlarına yetkisiz erişememesi) testlerle güvence altına al.
- [x] Backend `pytest` ve Flutter tüm test paketlerinin (`flutter test`) %100 yeşil olduğunu doğrula.

### 4. Final Web & Android APK Hazırlığı
- [x] Canlı Web (`http://127.0.0.1:8081`) son kontrolü (mobil & masaüstü responsive, sıfır taşma).
- [x] `scripts/build_apk.ps1` ile final v2.0 `app-release.apk` derle, `MaterialIcons-Regular.otf` + `FontManifest.json` varlığını doğrula ve masaüstüne güncel kopyasını hazırla.

### 5. Kimlik, Rate Limiting, TTL ve Yaptırım Katmanı (Anti-Spam)
- [x] Yalnızca **e-Devlet / e-Nabız (simülasyon)** ile doğrulanmış hesapların vatandaş acil kan talebi açabilmesini zorunlu kıl; talep onay adımında **6 haneli SMS OTP (simülasyon)** doğrulaması ekle.
- [x] **Rate Limiting & TTL Kuralları:**
  - Kullanıcı başına en fazla **1 aktif acil talep** sınırı.
  - Aynı kullanıcı veya aynı hasta protokol/barkod numarası için **24 saat bekleme süresi (cooldown)**.
  - 24 saat içinde hastane tarafından yenilenmeyen taleplerin **otomatik arşivlenmesi (TTL)** ve Hastane Portalı'nda "24 Saat Yenile (TTL)" aksiyonu.
- [x] **Şüpheli Talep Bildirimi & Audit Log:**
  - Donör ve Hastane ekranlarına **"Şüpheli Talep Bildir"** butonu ekle; **3 rapora** ulaşan talebin otomatik gizlenmesini (`hiddenSuspicious`) sağla.
  - Tüm talep açma, OTP doğrulama, hastane onay/ret, TTL yenileme/arşivleme, şüpheli bildirim ve otomatik gizleme işlemlerini **Audit Log** (`audit_log.dart` & backend `AUDIT_LOG_STORE`) kayıtlarına yaz.
- [x] Yeni anti-spam ve iki aşamalı onay kuralları için Flutter widget/birim testleri ile Backend `pytest` testlerini ekle ve tüm testlerin yeşil olduğunu doğrula.
