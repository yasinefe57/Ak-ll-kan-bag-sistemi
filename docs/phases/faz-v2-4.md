# Faz V2-4: Yapay Zeka Stok Tahmin ve Akıllı Eşleştirme Motoru

**Amaç:** Kan Stoku ekranına **7–14 Günlük Stok Tükenme Tahmini** grafikleri ve kritik azalma uyarıları eklemek; Acil Kan Talebi akışını çok kriterli **Akıllı Donör Eşleştirme Skoru** ve **kademeli dalga çağrısı (1. dalga 0–5 km, 2. dalga 5–15 km)** ile güçlendirmek.

## Görev Listesi (TODO)

### 1. 7–14 Günlük Stok Tükenme Tahmini Servisi (`mobile/lib/features/blood_bank/`)
- [x] Mevsimsel/bölgesel tüketim katsayıları ve günlük tüketim hızına göre 7 ve 14 günlük projeksiyon üreten tahmin servisi (`stock_forecast_service.dart`).
- [x] Her kan grubu için tahmini kritik eşiğe düşüş günü (ör. *"0- stoğu 3 gün içinde kritik eşiğin altına inebilir"*) ve "Kritik Azalma Uyarısı" kartları.
- [x] Harici ağır grafik kütüphanesi gerektirmeden Web + APK'da yüksek performanslı çalışan özel `CustomPainter` **7–14 Günlük Stok Tahmin Çizgi Grafiği** (`stock_forecast_chart.dart`, 7G / 14G geçişli).

### 2. Akıllı Donör Eşleştirme Skoru ve Kademeli Dalga Çağrısı (`mobile/lib/features/request/` & `backend/`)
- [x] Çok kriterli donör puanlama motoru (`smart_matching_service.dart`):
  - Mesafe & tahmini ulaşım süresi (dakika),
  - Tıbbi uygunluk ve bekleme süresi dolmuş olma durumu,
  - Kan grubu / nadir alt grup tam uyumu,
  - Bildirim yorgunluğu (son 7 günde aldığı çağrı sayısı).
- [x] Kademeli çağrı simülasyonu:
  - **1. Dalga (0–5 km):** En yüksek skorlu yakın donörlere anında çağrı.
  - **2. Dalga (5–15 km):** 1. dalgada yeterli onay gelmezse genişletilmiş yarıçap çağrısı.
- [x] Acil Kan Talebi 3. adımında (veya talep detayında) eşleşen donör havuzu önizlemesi (KVKK: donör adları maskeli, yalnızca skor, yaklaşık mesafe, ETA ve dalga bilgisi görünür).

### 3. Test ve Doğrulama
- [x] `mobile/test/v2_faz4_forecast_and_matching_test.dart` (stok projeksiyon doğruluğu, puanlama sıralaması, 1./2. dalga dağılımı).
- [x] `flutter test`, `pytest`, canlı Web ve Android APK uyumluluğunu doğrula.
