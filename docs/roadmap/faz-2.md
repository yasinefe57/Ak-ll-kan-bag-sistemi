# Faz 2: Kimlik Doğrulama (JWT), RBAC ve Kullanıcı Profil API'leri

**Amaç:** Güvenli kimlik doğrulama, rol tabanlı erişim kontrolü (RBAC) ve profil yönetimi API'lerini geliştirmek.

## Hedefler & Görevler
- [x] **Güvenlik ve Şifreleme (`app/core/security.py`):**
  - Parolaların `passlib` (`bcrypt==1.7.4`) ile tuzlanarak hashlenmesi (düz metin kesinlikle tutulmaz).
  - `PyJWT==2.9.0` ile Access Token ve Refresh Token üretimi ve doğrulaması.
- [x] **RBAC (Rol Tabanlı Erişim Kontrolü):**
  - Kişisel sağlık verileri ve anlık GPS koordinatlarının yalnızca yetkili roller (`donor`, `hospital`, `admin`) tarafından erişilebilir olması.
- [x] **API Uç Noktaları (`app/api/v1/`):**
  - `POST /auth/register`, `POST /auth/login`, `POST /auth/refresh`
  - `GET /users/me`, `PUT /users/me/profile` (kan grubu, konum güncelleme)
  - Tüm uç noktalarda `Pydantic` ile katı veri doğrulaması ve anlaşılır Türkçe hata mesajları.

## Çıktı Kriterleri
- [x] Kayıt, giriş ve token yenileme akışları çalışır.
- [x] Yetkisiz roller hassas sağlık/konum verilerine erişemez (403 Forbidden).

## Kalite ve İlke Kontrol Listesi
- [x] **Güvenlik:** `/auth/*` uç noktalarında rate-limiting uygulanır; KVKK gereği açık telefon/adres bilgisi yetkisiz rollere döndürülmez.
- [x] **Performans/Hız:** Token doğrulama ve profil sorguları asenkron çalışır; gereksiz kullanıcı alanları yanıt payload'ına eklenmez.
- [x] **UX:** Hatalı giriş veya geçersiz girdi durumlarında teknik kodlar yerine sade Türkçe hata mesajları döndürülür.
- [x] **Front-End Tasarım Kalitesi:** Profil ve auth API yanıtları mobil form doğrulama ve durum yönetimiyle uyumlu standart formatta sunulur.
