# 02 — Performans ve Hız Standartları

1. **Düşük Gecikmeli Bildirimler:** Acil kan bildirimleri ana HTTP isteğini bloklamadan asenkron kuyruk / arka plan görevi üzerinden push notification (FCM) ile iletilir.
2. **Veritabanı İndeksleme & Uzamsal Sorgu:** `blood_group`, `status`, `is_eligible` ve konum (`latitude`, `longitude`) sütunları indekslenir. Acil aramalarda tüm tabloyu taramak yerine Bounding-Box ön filtrelemesi + Haversine formülü kullanılır.
3. **Asenkron I/O & Hafif Payload:** Backend'de tüm G/Ç işlemleri `async/await` ile çalışır. Liste uç noktalarında sayfalama (pagination) uygulanır; gereksiz alanlar yanıt payload'ına dahil edilmez.
4. **Önbellekleme (Caching) & Re-render Önleme:** Flutter tarafında sık değişmeyen veriler (kan uyumluluk matrisi, profil özeti) yerel olarak önbelleklenir. Riverpod `select` kullanılarak yalnızca ilgili state değiştiğinde widget yeniden çizilir.
