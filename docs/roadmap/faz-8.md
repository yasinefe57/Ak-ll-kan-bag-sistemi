# Faz 8: Bağışçı Paneli, Rozet Sistemi ve Bildirim Merkezi

**Amaç:** Bağışçıların kendi uygunluk durumunu, geçmiş bağışlarını, rozetlerini ve gelen acil çağrıları yönetebileceği ekranları geliştirmek.

## Hedefler & Görevler
- [ ] **Bağışçı Paneli (`lib/features/donor/`):**
  - Son bağış tarihine göre kalan bekleme süresi (90/120 gün geri sayım göstergesi).
  - Bağış geçmişi listesi ve boş durumlar için bilgilendirici kartlar.
- [ ] **Rozet Sistemi (Gamification):**
  - İlk bağış, düzenli bağışçı, acil kahraman gibi rozetlerin kazanımı ve profilde sergilenmesi.
- [ ] **Bildirim Merkezi (`lib/features/notifications/`):**
  - `firebase_messaging 15.1.3` ve `flutter_local_notifications 18.0.1` entegrasyonu.
  - Gelen acil kan çağrılarını tek dokunuşla kabul/ret etme.

## Çıktı Kriterleri
- [ ] Push bildirimleri ön planda ve arka planda sorunsuz çalışır.
- [ ] Bağışçı paneli, bekleme süresi ve rozet durumunu anlık olarak yansıtır.

## Kalite ve İlke Kontrol Listesi
- [ ] **Güvenlik:** Bağışçı iletişim bilgileri yalnızca kullanıcı talebi onayladığında paylaşılır; bildirim token'ları güvenli şekilde güncellenir.
- [ ] **Performans/Hız:** Bildirim geçmişi ve rozet listesi önbelleklenir; Riverpod `select` ile yalnızca değişen kartlar yeniden render edilir.
- [ ] **UX:** Gelen acil çağrıyı onaylama akışı en fazla 2 dokunuşta tamamlanır; geçmiş bağış yoksa motive edici `Empty State` ve yüklemede `Skeleton Screen` gösterilir.
- [ ] **Front-End Tasarım Kalitesi:** Geri sayım göstergesi, rozetler ve bildirim kartları tutarlı tasarım sistemi, yüksek kontrast (>= 4.5:1) ve modüler widget yapısıyla inşa edilir.
