# 01 — Güvenlik ve KVKK Standartları

1. **KVKK Veri Minimizasyonu:** Bağışçının açık telefon numarası ve açık adresi, bağışçı talebi onaylayana kadar API yanıtlarında ve arayüzde kesinlikle gizli tutulur (yalnızca yaklaşık mesafe/semt bilgisi paylaşılır).
2. **Kimlik Doğrulama & Yetkilendirme (RBAC):** Parolalar düz metin tutulmaz; `bcrypt` (`passlib`) ile hashlenir. Kişisel sağlık verileri ve anlık GPS koordinatları yalnızca yetkili roller (`donor`, `hospital`, `admin`) ile sınırlandırılır; yetkisiz erişimde `403 Forbidden` döndürülür.
3. **API Rate-Limiting:** Auth (`/auth/*`), acil talep (`/requests`) ve bildirim uç noktalarında brute-force ve spam'i önlemek için hız sınırlaması uygulanır.
4. **Girdi Doğrulama (Input Validation):** Tüm backend uç noktalarında `Pydantic` şemaları ile katı tip, uzunluk ve aralık doğrulaması yapılır; SQL sorguları parametreli ORM üzerinden çalıştırılır.
5. **Gizli Anahtarlar:** DB şifreleri, JWT secret ve Firebase anahtarları yalnızca `.env` dosyasında tutulur; kod içine gömülmez ve `.gitignore` ile repodan dışlanır.
