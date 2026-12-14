# Faz 4: Konum Filtreleme ve Yapay Zeka Bağışçı Skorlama Algoritması

**Amaç:** Uzamsal filtreleme ile yakın bağışçıları hızlıca bulmak ve Scikit-learn tabanlı çok kriterli skorlama ile en uygun bağışçıları sıralamak.

## Hedefler & Görevler
- [ ] **Uzamsal Filtreleme (`app/services/geo.py`):**
  - Tüm veritabanını taramak yerine **Bounding-Box** ön filtrelemesi ve **Haversine** formülü ile mesafe (km) hesaplama.
- [ ] **Yapay Zeka Bağışçı Skorlama (`app/services/ai_matcher.py`):**
  - `Scikit-learn==1.5.2`, `NumPy==1.26.4`, `Pandas==2.2.3` kullanarak çok kriterli skorlama modeli.
  - Özellikler: Mesafe (km), son bağıştan geçen süre, geçmiş bağış yanıt oranı, aciliyet seviyesi.
  - Bağışçıları 0–100 arası uygunluk skoruna göre sıralama.
- [ ] **Eşleştirme API'si:**
  - `GET /requests/{id}/matches` uç noktası ile en uygun bağışçıların sayfalı (pagination) döndürülmesi.

## Çıktı Kriterleri
- [ ] Uzamsal sorgular yüksek performansla çalışır.
- [ ] Yapay zeka skorlama motoru, tıbbi olarak uygun ve en yakın/en güvenilir bağışçıları en üstte listeler.

## Kalite ve İlke Kontrol Listesi
- [ ] **Güvenlik:** Eşleştirme listesinde bağışçının açık telefonu ve adresi gizlenir; yalnızca yaklaşık mesafe ve skor döndürülür.
- [ ] **Performans/Hız:** Bounding-Box + Haversine sorgusu indekslenmiş sütunlar üzerinden çalışır; sonuçlar sayfalı (pagination) ve hafif payload ile döner.
- [ ] **UX:** Eşleşen bağışçı bulunamadığında kullanıcıya yarıçapı genişletme önerisi sunan boş durum bilgisi hazırlanır.
- [ ] **Front-End Tasarım Kalitesi:** Skor ve mesafe verileri mobil kart bileşenlerinde doğrudan okunabilir formatta döndürülür.
