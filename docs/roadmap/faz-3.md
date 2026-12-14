# Faz 3: Kan Grubu Uyumluluk Matrisi ve Tıbbi Uygunluk Motoru

**Amaç:** Tıbbi kurallara uygun kan grubu eşleştirme matrisini ve bağışçı uygunluk motorunu oluşturmak.

## Hedefler & Görevler
- [ ] **Kan Grubu Uyumluluk Matrisi (`app/services/compatibility.py`):**
  - Tam kan ve eritrosit süspansiyonu için alıcı-verici uyumluluk kuralları (ör. `0-` genel verici, `AB+` genel alıcı).
  - Verilen alıcı kan grubuna göre uygun verici kan gruplarının listelenmesi.
- [ ] **Tıbbi Bekleme Süresi ve Uygunluk Motoru (`app/services/eligibility.py`):**
  - **Bekleme Süresi Kuralı:** Erkeklerde son bağıştan itibaren **90 gün**, kadınlarda **120 gün** dolmadan bağışçıya acil bildirim gönderilmez.
  - Kronik hastalık, yaş (18-65) ve kilo (>=50 kg) gibi temel tıbbi uygunluk kontrolleri.
- [ ] **Birim Testleri:**
  - Tüm kan grubu kombinasyonları ve 90/120 gün sınır değerleri için `pytest` testleri.

## Çıktı Kriterleri
- [ ] Uygunluk motoru, bekleme süresi dolmamış bağışçıları otomatik olarak eler.
- [ ] Tüm uyumluluk ve uygunluk testleri %100 geçer.

## Kalite ve İlke Kontrol Listesi
- [ ] **Güvenlik:** Tıbbi uygunluk ve hastalık geçmişi verileri yalnızca anonimleştirilmiş uygunluk sonucu (`is_eligible`) üzerinden paylaşılır.
- [ ] **Performans/Hız:** Kan grubu uyumluluk matrisi bellek içi sabit sözlük/önbellek olarak tutularak O(1) sürede sorgulanır.
- [ ] **UX:** Uygun olmayan bağışçılara bildirim gönderilmez; bekleme süresi dolmayan kullanıcıya kalan gün sayısı net gösterilir.
- [ ] **Front-End Tasarım Kalitesi:** Uygunluk durumu ve kan grubu etiketleri arayüzde renk ve rozet standartlarına uygun dönecek şekilde yapılandırılır.
