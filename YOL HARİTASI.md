Bu yol haritası, **Yapay Zeka Destekli Akıllı Kan Bağışı Uygulaması** projesinin sıfırdan canlı ortama kadar olan tüm geliştirme sürecini kapsamaktadır. Bağlam şişmesini (context bloat) önlemek ve yapay zeka destekli geliştirmeyi modüler tutmak amacıyla **11 ayrı token dostu faz dosyasına (`faz-0.md` — `faz-10.md`)** bölünmüştür.

---

## Proje Geliştirme İlkeleri

Projenin tüm fazlarında `.agent/rules/` (`01-guvenlik.md`, `02-performans-hiz.md`, `03-kullanici-deneyimi-ux.md`, `04-frontend-tasarim.md`) ve `GEMINI.md` dosyalarında tanımlanan aşağıdaki 4 temel ilke kesin ve ölçülebilir standartlarla uygulanır:

1. **(i) Güvenlik (KVKK ve Sistem Güvenliği):**
   * **KVKK Veri Minimizasyonu:** Bağışçının açık telefon numarası ve açık adresi, bağışçı talebi onaylayana kadar API yanıtlarında ve arayüzde kesinlikle gizli tutulur.
   * **Kimlik Doğrulama ve Yetkilendirme (RBAC):** Parolalar asla düz metin tutulmaz; `bcrypt` (`passlib`) ile hashlenir. Kişisel sağlık verileri ve anlık GPS koordinatları Rol Tabanlı Erişim Kontrolü (`donor`, `hospital`, `admin`) ile korunur.
   * **API Rate-Limiting ve Girdi Doğrulama:** Auth, acil talep ve bildirim uç noktalarında hız sınırlaması uygulanır; tüm API'lerde `Pydantic` ile katı girdi doğrulaması (Input Validation) yapılır.
   * **Gizli Anahtar Yönetimi:** DB şifreleri, JWT secret ve Firebase anahtarları yalnızca `.env` dosyasında saklanır.
2. **(ii) Performans ve Hız:**
   * **Düşük Gecikmeli Bildirimler:** Acil kan bildirimleri asenkron arka plan kuyruğu / push notification (FCM) ile ana isteği bloklamadan iletilir.
   * **Veritabanı İndeksleme ve Uzamsal Sorgu:** Konum, kan grubu, uygunluk ve durum sütunları indekslenir; acil aramalarda Bounding-Box ön filtrelemesi + Haversine formülü kullanılır.
   * **Hafif Payload, Önbellekleme ve Re-render Önleme:** Backend'de `async/await` ve sayfalama (pagination) uygulanır; mobilde yerel önbellekleme ve Riverpod `select` ile gereksiz yeniden render önlenir.
3. **(iii) Kullanıcı Deneyimi (UX):**
   * **2-3 Adım Kuralı:** Acil kan talebi oluşturma ve bağış onaylama akışları en fazla 2-3 adımda tamamlanır.
   * **Anlaşılır Geri Bildirim:** Teknik hata kodları yerine sade, yönlendirici Türkçe hata/başarı mesajları sunulur.
   * **Yükleme ve Boş Durumlar:** Veri yüklenirken `Skeleton Screen` (iskelet ekran) ve boş durumlar için bilgilendirici `Empty State` kartları eksiksiz tasarlanır.
4. **(iv) Front-End Tasarım Kalitesi:**
   * **Tutarlı Tasarım Sistemi:** Renk paleti (`#D32F2F` Acil Kırmızı, `#1E293B` Koyu Lacivert, `#F8FAFC` Yumuşak Arka Plan), tipografi ölçeği ve 8px grid boşluk standartları merkezi tema üzerinden yönetilir.
   * **Responsive ve Erişilebilirlik:** Tüm mobil ekran boyutlarına tam uyumluluk, WCAG AA (>= 4.5:1) kontrast ve en az `48x48 dp` dokunma alanı standartları sağlanır.
   * **Modüler Bileşen Mimarisi:** Temiz, tekrar kullanılabilir ve iş mantığından ayrılmış Flutter widget yapısı kurulur.

---

## 1. Teknoloji Yığını ve Kesin Sürümler

Projede kararlılık ve uyumluluk sağlamak amacıyla aşağıdaki teknoloji ve kütüphane sürümleri sabitlenmiştir:

| Katman | Teknoloji / Kütüphane | Kesin Sürüm | Kullanım Amacı |
| :--- | :--- | :--- | :--- |
| **Mobil / Uygulama Arayüzü** | Flutter (Dart) | `3.24.5` (`Dart 3.5.4`) | Cross-platform (Android / iOS / Masaüstü) uygulama geliştirme |
| **Durum Yönetimi (State)** | Riverpod (`flutter_riverpod`) | `2.6.1` | Reaktif ve öngörülebilir uygulama durum yönetimi |
| **Ağ İletişimi (HTTP)** | Dio | `5.7.0` | Interceptor destekli REST API istemcisi |
| **Harita ve Konum** | Geolocator / Flutter Map | `13.0.1` / `7.0.2` | GPS konum alma ve OpenStreetMap tabanlı canlı harita |
| **Backend API** | Python / FastAPI / Uvicorn | `3.11.9` / `0.115.0` / `0.32.0` | Yüksek performanslı asenkron RESTful servis mimarisi |
| **Veritabanı ve ORM** | MySQL / SQLAlchemy / Alembic | `8.0.39` / `2.0.35` / `1.13.3` | İlişkisel veri depolama, asenkron ORM ve şema migrasyonu |
| **Yapay Zeka & Veri Bilimi** | Scikit-learn / NumPy / Pandas | `1.5.2` / `1.26.4` / `2.2.3` | Çok kriterli bağışçı skorlama ve akıllı eşleştirme algoritması |
| **Güvenlik ve Yetkilendirme** | PyJWT / Passlib (`bcrypt`) | `2.9.0` / `1.7.4` | Access/Refresh JWT üretimi ve tuzlanmış parola şifreleme |
| **Anlık Bildirimler** | Firebase Messaging / Local Notif | `15.1.3` / `18.0.1` | Acil kan çağrıları için gerçek zamanlı push bildirimleri |

---

## 2. Token Dostu Faz Mimarisi ve Klasör Yapısı

Her bir faz, yapay zeka asistanında ayrı bir sohbet oturumunda çalıştırılmak üzere bağımsız `.md` dosyalarına ayrılmıştır:

```text
docs/roadmap/
├── ROADMAP.md       <-- (Bu ana yol haritası dosyası)
├── faz-0.md         <-- Ortam Kurulumu, Git Yapısı ve Mimari Hazırlık
├── faz-1.md         <-- MySQL Veritabanı Şeması ve Temel Backend Çekirdeği
├── faz-2.md         <-- Kimlik Doğrulama (JWT), RBAC ve Kullanıcı Profil API'leri
├── faz-3.md         <-- Kan Grubu Uyumluluk Matrisi ve Tıbbi Uygunluk Motoru
├── faz-4.md         <-- Konum Filtreleme ve Yapay Zeka Bağışçı Skorlama Algoritması
├── faz-5.md         <-- Acil Kan Talebi Yaşam Döngüsü ve Bildirim Servisi
├── faz-6.md         <-- Flutter Uygulama İskeleti, Tema Sistemi ve Auth Ekranları
├── faz-7.md         <-- Canlı Harita ve 3 Adımda Acil Kan Talebi Arayüzü
├── faz-8.md         <-- Bağışçı Paneli, Rozet Sistemi ve Bildirim Merkezi
├── faz-9.md         <-- Uçtan Uca (E2E) Testler, Optimizasyon ve Final Sürüm
└── faz-10.md        <-- CI/CD, İzleme (Monitoring) ve Canlı Ortam Operasyonları
