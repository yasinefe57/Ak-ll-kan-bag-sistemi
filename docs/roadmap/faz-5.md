# Faz 5: Acil Kan Talebi Yaşam Döngüsü ve Bildirim Servisi

**Amaç:** Acil kan talebi oluşturma, eşleştirilen bağışçılara anlık bildirim gönderme ve talep yaşam döngüsünü yönetmek.

## Hedefler & Görevler
- [x] **Talep Yaşam Döngüsü API'leri (`app/api/v1/requests.py`):**
  - `POST /requests`: Acil kan talebi oluşturma (3 adım kuralına uygun sade payload).
  - `PATCH /requests/{id}/status`: Durum güncelleme (`open` -> `fulfilled` / `cancelled`).
  - `POST /requests/{id}/respond`: Bağışçının talebi kabul/ret yanıtı.
- [x] **Anlık Bildirim Servisi (`app/services/notifications.py`):**
  - Firebase Cloud Messaging (FCM) entegrasyonu ile yalnızca tıbbi uygunluğu ve bekleme süresi (90/120 gün) uygun olan en yüksek skorlu bağışçılara bildirim gönderimi.
  - Bildirim geçmişi ve okundu/yanıtlandı takibi.

## Çıktı Kriterleri
- [x] Talep oluşturulduğunda uygun bağışçılara asenkron olarak bildirim tetiklenir.
- [x] Talep kapatıldığında (`fulfilled`/`cancelled`) ek bildirim gönderimi durur.

## Kalite ve İlke Kontrol Listesi
- [x] **Güvenlik:** Bağışçının açık iletişim bilgisi yalnızca `POST /requests/{id}/respond` ile onay verildikten sonra paylaşılır; talep uç noktalarında rate-limiting uygulanır.
- [x] **Performans/Hız:** FCM push bildirimleri ana HTTP isteğini bloklamadan asenkron arka plan kuyruğu üzerinden düşük gecikmeyle gönderilir.
- [x] **UX:** Talep oluşturma ve bağış onaylama payload'ları en fazla 2-3 adımda tamamlanacak şekilde sade tutulur; anlaşılır Türkçe durum mesajları döner.
- [x] **Front-End Tasarım Kalitesi:** Bildirim payload'ları mobil bildirim kartı ve aciliyet rozetleriyle uyumlu alanları içerir.
