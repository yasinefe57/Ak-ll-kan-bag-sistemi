# Yapay Zeka Destekli Akıllı Kan Bağışı Uygulaması — Proje Kuralları

Bu dosya, Google Antigravity için `.agent/rules/` klasörü altındaki detaylı kural dosyalarının özet referansıdır. Tüm geliştirme fazlarında aşağıdaki 4 ilke ve ilgili kural dosyaları zorunludur:

- **Güvenlik:** `.agent/rules/01-guvenlik.md`
- **Performans ve Hız:** `.agent/rules/02-performans-hiz.md`
- **Kullanıcı Deneyimi (UX):** `.agent/rules/03-kullanici-deneyimi-ux.md`
- **Front-End Tasarım Kalitesi:** `.agent/rules/04-frontend-tasarim.md`

## 1. Güvenlik
- **KVKK Veri Minimizasyonu:** Bağışçının açık telefonu ve adresi, onay verilene kadar gizli tutulur.
- **Kimlik Doğrulama & RBAC:** Parolalar `bcrypt` ile hashlenir; sağlık/konum verileri yalnızca yetkili rollere (`donor`, `hospital`, `admin`) açıktır.
- **Rate-Limiting & Doğrulama:** Auth, talep ve bildirim API'lerinde hız sınırlaması ve `Pydantic` girdi doğrulaması uygulanır.
- **Gizli Anahtarlar:** Tüm secret'lar `.env` üzerinden yönetilir, repoya eklenmez.

## 2. Performans ve Hız
- **Asenkron Bildirim:** Acil kan çağrıları asenkron arka plan kuyruğu / FCM push notification ile düşük gecikmeyle iletilir.
- **İndeksleme & Uzamsal Sorgu:** Konum, kan grubu ve durum alanları indekslenir; Bounding-Box + Haversine kullanılır.
- **Hafif Payload & Caching:** API yanıtları sayfalı (paginated) ve hafif tutulur; mobilde yerel önbellekleme ve Riverpod `select` ile gereksiz re-render önlenir.

## 3. Kullanıcı Deneyimi (UX)
- **2-3 Adım Kuralı:** Acil kan talebi oluşturma ve bağış onaylama en fazla 2-3 adımda tamamlanır.
- **Geri Bildirim:** Sade, yönlendirici Türkçe hata/başarı mesajları kullanılır.
- **Yükleme & Boş Durum:** Tüm listelerde `Skeleton Screen` ve bilgilendirici `Empty State` kartları bulunur.

## 4. Front-End Tasarım Kalitesi
- **Tasarım Sistemi:** `#D32F2F` (Acil Kırmızı), `#1E293B` (Koyu Lacivert), `#F8FAFC` (Arka Plan) renkleri, tutarlı tipografi ve 8px grid boşluk standardı.
- **Responsive & Erişilebilirlik:** Tüm mobil ekranlara uyumlu tasarım, >= 4.5:1 kontrast oranı ve en az `48x48 dp` dokunma alanı.
- **Modüler Bileşenler:** İş mantığından ayrılmış, tekrar kullanılabilir temiz Flutter widget mimarisi.
