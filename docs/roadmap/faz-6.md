# Faz 6: Flutter Uygulama İskeleti, Tema Sistemi ve Auth Ekranları

**Amaç:** Flutter `3.24.5` ile temiz mimari (clean architecture) iskeletini, tıbbi güven veren tema sistemini ve kimlik doğrulama ekranlarını oluşturmak.

## Hedefler & Görevler
- [ ] **Tema ve Tasarım Sistemi (`lib/core/theme/`):**
  - Renk paleti: Acil Kırmızı (`#D32F2F`), Koyu Lacivert (`#1E293B`), Yumuşak Arka Plan (`#F8FAFC`).
  - Responsive bileşenler ve `Skeleton Screen` (iskelet yükleme) widget'ları.
- [ ] **Ağ ve Durum Yönetimi:**
  - `Dio 5.7.0` ile JWT token ekleyen ve `401` durumunda otomatik refresh token çalıştıran interceptor.
  - `flutter_riverpod 2.6.1` ile auth state yönetimi.
- [ ] **Ekranlar:**
  - Giriş (Login), Kayıt (Register — rol ve kan grubu seçimi), Şifre Sıfırlama.
  - Sade, yönlendirici Türkçe hata mesajları.

## Çıktı Kriterleri
- [ ] Kullanıcı kayıt olup giriş yapabilir; token güvenli depolamada saklanır.
- [ ] Tüm ekranlar farklı ekran boyutlarına uyumludur.

## Kalite ve İlke Kontrol Listesi
- [ ] **Güvenlik:** JWT token'lar cihazda güvenli depolamada (`flutter_secure_storage`) saklanır; form alanlarında istemci tarafı doğrulama uygulanır.
- [ ] **Performans/Hız:** Riverpod `select` kullanılarak gereksiz widget yeniden çizimleri (re-render) önlenir; statik veriler önbelleklenir.
- [ ] **UX:** Giriş/kayıt hatalarında sade Türkçe geri bildirimler, yükleme anlarında `Skeleton Screen` ve boş durum kartları gösterilir.
- [ ] **Front-End Tasarım Kalitesi:** Renk paleti (`#D32F2F`, `#1E293B`, `#F8FAFC`), tipografi ve 8px grid boşlukları merkezi temada tanımlanır; WCAG AA kontrast ve `48x48 dp` dokunma alanı sağlanır.
