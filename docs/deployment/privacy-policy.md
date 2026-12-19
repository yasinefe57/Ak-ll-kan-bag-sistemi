# Gizlilik Politikası ve KVKK Aydınlatma Metni

**Son Güncelleme:** 19.12.2026  
**Uygulama:** Yapay Zeka Destekli Akıllı Kan Bağışı Uygulaması

## 1. Veri Sorumlusu
Bu uygulama kapsamında işlenen kişisel veriler, 6698 sayılı Kişisel Verilerin Korunması Kanunu (KVKK) uyarınca veri minimizasyonu ve amaçla sınırlılık ilkelerine uygun olarak işlenir.

## 2. İşlenen Kişisel Veriler
- **Kimlik ve İletişim:** Ad-soyad, e-posta adresi, telefon numarası (yalnızca açık bağış onayı sonrasında yetkili hastane ile paylaşılır).
- **Sağlık ve Bağış Uygunluğu:** Kan grubu, son bağış tarihi ve uygunluk durumu.
- **Konum Verisi:** Acil kan taleplerine mesafe bazlı eşleştirme yapmak amacıyla yaklaşık/anlık koordinat bilgisi.

## 3. KVKK Veri Minimizasyonu İlkesi
- Bağışçının açık telefon numarası ve adresi, bağışçı ilgili acil çağrıyı açıkça onaylayana kadar hastane veya üçüncü kişilerle paylaşılmaz.
- Sistem loglarında ve hata takip kayıtlarında (Sentry/JSON log) parola, erişim belirteci (JWT), telefon numarası veya açık adres tutulmaz (`send_default_pii=False`).

## 4. Veri Güvenliği Tedbirleri
- Parolalar tek yönlü `bcrypt` algoritmasıyla saklanır.
- Rol Tabanlı Erişim Kontrolü (RBAC: `donor`, `hospital`, `admin`) uygulanır.
- Tüm API iletişimi TLS (HTTPS) üzerinden şifrelenir ve hız sınırlaması (rate-limiting) ile korunur.
- Veritabanı yedekleri günlük olarak şifreli/bütünlük kontrollü (`SHA-256`) biçimde alınır ve belirlenen saklama süresi sonunda silinir.

## 5. Kullanıcı Hakları
Kullanıcılar KVKK'nın 11. maddesi uyarınca verilerine erişme, düzeltme, silme ve açık rızasını geri çekme haklarına sahiptir.
