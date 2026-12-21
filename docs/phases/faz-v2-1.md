# Faz V2-1: Çoklu Rol Mimarisi (RBAC) ve Kurumsal Portallar

**Amaç:** Mevcut Donör/Vatandaş deneyimini bozmadan **Hastane / Hekim Portalı** ve **Bakanlık / Ulusal Komuta Merkezi** rollerini, rol bazlı navigasyonu ve sunum/test için **Demo Rol Seçici**yi eklemek.

## Görev Listesi (TODO)

### 1. Rol ve Yetki Altyapısı (RBAC)
- [x] `AuthRole` modelini (`donor`, `patient`, `hospital`, `admin` -> `Bakanlık / Komuta`) kurumsal etiketler ve yetki yardımcılarıyla güncelle (`mobile/lib/features/auth/models/auth_models.dart`).
- [x] `AuthNotifier`'a sunum/test amaçlı güvenli `switchDemoRole(AuthRole role)` aksiyonu ekle (yalnızca oturum içi rol önizleme + gerçek giriş akışını koruyarak).
- [x] Giriş ekranına (`auth_page.dart`) ve ana kabuk üst çubuğuna (`home_page.dart`) şık, sade **Demo Rol Seçici** (Donör / Hastane-Hekim / Bakanlık Komuta) ekle.

### 2. Hastane / Hekim Portalı (`mobile/lib/features/hospital/`)
- [x] Modeller ve Riverpod provider (`hospital_models.dart`, `hospital_provider.dart`):
  - Hasta barkodu / protokol no ile doğrulanmış acil kan istemi modeli (KVKK: hasta adı maskeli, ör. `A*** Y***`).
  - Hastane içi kan stoku (8 grup, birim/ünite sayısı ve kritik eşik).
  - Çapraz eşleştirme (**Cross-Match**) durum yönetimi (`Bekliyor` -> `Uyumlu` -> `Uyumsuz` -> `Transfüzyona Hazır`).
- [x] `HospitalPortalPage` ekranını tasarla:
  - Özet KPI şeridi (Aktif İstem, Cross-Match Bekleyen, Kritik Grup).
  - Protokol No / Barkod doğrulamalı yeni acil istem formu (modal veya kart).
  - Cross-match durum güncelleme listesi ve hastane içi stok görünümü.

### 3. Bakanlık / Ulusal Komuta Merkezi (`mobile/lib/features/ministry/`)
- [x] Modeller ve Riverpod provider (`ministry_models.dart`, `ministry_provider.dart`):
  - İl bazlı kan stoku ısı haritası verisi (İstanbul, Ankara, İzmir, Bursa, Antalya, Adana, Konya, Trabzon vb. doluluk % ve kritik eşik alarmı).
  - Mobil kan bağış aracı (**Kan Otobüsü**) rota, konum, yoğunluk (%) ve aktiflik yönetimi.
- [x] `MinistryCommandPage` ekranını tasarla:
  - Ulusal özet KPI kartları ve kritik il alarmları.
  - İl bazlı kan stoku ısı haritası (interaktif il kartları + `flutter_map` üzerinde renk kodlu il/araç işaretçileri).
  - Kan Otobüsü rota ve yoğunluk yönetim paneli (durum değiştirme / rota güncelleme).

### 4. Navigasyon, Performans ve Doğrulama
- [x] `HomePage` yan menü ve alt navigasyonu aktif role göre dinamik ve lazy-loaded hale getir (Donör ekranları %100 korunur).
- [x] Birim ve widget testleri yaz (`mobile/test/v2_faz1_rbac_portals_test.dart`).
- [x] `flutter test` geçir, canlı Web (`http://127.0.0.1:8081`) ve Android APK uyumluluğunu doğrula.

### 5. İki Aşamalı Hastane Onayı (Doğrulama Katmanı)
- [x] Vatandaş/hasta yakını acil kan talebi açtığında talebin doğrudan yayına girmeyip **"Hastane Onayı Bekliyor (Pending)"** (`pendingHospitalApproval`) durumuna düşmesini sağla.
- [x] Acil talep formunda (Adım 2) **Hastane Adı**, **Bölüm / Servis** ve **Hasta Protokol/Barkod Numarası** alanlarını zorunlu hale getir (`step2_location_verify.dart`, `emergency_request_provider.dart`).
- [x] Hastane/Hekim Portalı'na (`hospital_portal_page.dart`) gelen bekleyen talepleri **Onayla ve Yayına Al** / **Reddet** onay kuyruğu ekranını ekle; onaylanan taleplerin aktif talep listesinde ve haritada **"Doğrulanmış Kurumsal Talep"** rozetiyle yayınlanmasını sağla.
- [x] Backend `/requests` akışına iki aşamalı onay durumu (`pending_hospital_approval` -> `verified_institutional` / `rejected`) ve hastane inceleme uç noktasını (`POST /requests/{request_id}/review`) ekle.
