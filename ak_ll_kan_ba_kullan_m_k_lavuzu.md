# 🩸 Akıllı Kan Bağışı — Kullanım Kılavuzu

**Akıllı Kan Bağışı**, kan bağışçılarını, hastaneleri ve ulusal kan komuta merkezini tek bir dijital ekosistemde buluşturan rol tabanlı bir kan bağışı ve stok yönetim platformudur.

---

## 📋 İçindekiler
1. [Sisteme Giriş ve Rol Değiştirme](#1-sisteme-giriş-ve-rol-değiştirme)
2. [Genel Arayüz Araçları](#2-genel-arayüz-araçları)
3. [Bağışçı Portalı](#3-bağışçı-portalı)
4. [Hastane / Hekim Portalı](#4-hastane--hekim-portalı)
5. [Bakanlık / Ulusal Komuta Portalı](#5-bakanlık--ulusal-komuta-portalı)
6. [KVKK, Güvenlik ve Simülasyon Notları](#6-kvkk-güvenlik-ve-simülasyon-notları)

---

## 1. Sisteme Giriş ve Rol Değiştirme

Uygulama üç farklı kullanıcı rolüyle çalışır:
* **Bağışçı:** Bireysel kan bağışı yapmak, randevu almak ve acil çağrılara yanıt vermek isteyen kullanıcılar.
* **Hastane / Hekim:** Hastane içi kan bankası stoğunu yöneten, cross-match takibi yapan ve acil kan talebi oluşturan yetkili hekimler.
* **Bakanlık / Ulusal Komuta:** Ülke genelindeki kan stoklarını, yapay zeka tahminlerini ve bölgeler arası soğuk zincir sevkiyatlarını yöneten merkez.

> **İpucu:** Üst gezinme çubuğunda (sağ üstte) bulunan **Rol Değiştirme** butonunu (`Bağışçı` / `Hastane / Hekim` / `Bakanlık / Komuta`) kullanarak demo ortamında roller arasında anında geçiş yapabilirsiniz.

---

## 2. Genel Arayüz Araçları

Tüm rollerde üst çubukta bulunan ortak araçlar şunlardır:
* **⚡ Lite Mod:** Düşük internet bağlantısı veya düşük donanımlı cihazlar için animasyonları azaltan hafif görünüm modu.
* **🌐 Dil Seçimi (`TR`):** Uygulama dili ayarları.
* **♿ Erişilebilirlik:** Yüksek kontrast ve okunabilirlik odaklı erişilebilirlik ayarları.
* **🔔 Bildirimler:** Acil kan çağrıları, stok uyarıları ve randevu hatırlatmaları.

---

## 3. Bağışçı Portalı

Bağışçı rolüyle giriş yapıldığında sol menüden aşağıdaki modüllere erişilebilir:

* **Ana Sayfa:** Bağış uygunluk durumunuzu, kalan bekleme sürenizi ve hızlı randevu kısayollarını gösterir.
* **Kan Merkezleri:** Size en yakın sabit ve mobil kan bağış noktalarını listeler.
* **Acil Talepler:** Hastaneler tarafından oluşturulan doğrulanmış acil kan taleplerini kan grubuna göre filtrelemenizi ve bağış randevusu almanızı sağlar.
* **Bağış Geçmişim:** Daha önce yaptığınız kan bağışlarının tarih, merkez ve ünite bilgilerini görüntüler.
* **Bağış Rehberi & İhtiyaç:**
  * *Halka Açık İhtiyaç Durumu:* Kendi kan grubunuzun anlık ihtiyaç seviyesini görüp doğrudan randevu alabilir, diğer kan gruplarındaki acil ihtiyaçları ise çevrenizle paylaşabilirsiniz.
  * *Kan Grubu Uyumluluk Tablosu:* Eritrosit (tam kan) uyumluluğunu etkileşimli olarak inceleyebilirsiniz.
* **Sağlık Dosyam:** Tıbbi uygunluk tarama durumunuzu ve temel bağışçı sağlık bilgilerinizi içerir.
* **Kampanyalar:** Aktif kan bağışı kampanyalarını ve topluluk etkinliklerini listeler.
* **Profilim & Ayarlar:** Kişisel bilgilerinizi (KVKK maskeli), bağışçı güven puanınızı ve bildirim tercihlerinizi yönetmenizi sağlar.

---

## 4. Hastane / Hekim Portalı

Hastane ve transfüzyon merkezi yetkilileri için tasarlanan bu portalda aşağıdaki işlemler yapılır:

* **Hastane Portalı (Ana Ekran):**
  * *Cross-Match & Güvenlik Kilidi:* Antikor uyuşmazlığı (ör. Anti-Kell) tespit edildiğinde sistem transfüzyona geçişi otomatik olarak kilitler. Hasta başı doğrulama ve 5070 e-İmza onay simülasyonu içerir.
  * *Kontrollü Kan Bankası Stoku:* Stoklar rastgele değiştirilemez. Her stok girişi (Kızılay teslimatı / transfer + ISBT 128 DIN barkod + SKT) ve her stok çıkışı (Hasta transfüzyonu / başka hastaneye transfer / miat firesi) zorunlu gerekçe ile kaydedilir ve **Denetim İzi (Audit Log)** altında saklanır.
  * *FEFO Stok Sıralaması & ISBT 128:* Son kullanma tarihi en yakın üniteler (First Expired, First Out) en üstte sıralanarak kritik fire riski uyarısı verir.
* **Acil Talepler:**
  * Kendi hastanenizin oluşturduğu talepleri yönetebilir veya karşılandı olarak işaretleyebilirsiniz.
  * Diğer hastanelerin acil taleplerine **Stoktan Transfer Teklif Et** seçeneğiyle destek olabilirsiniz.
  * Sağ alttaki **Acil Kan Talebi** butonuyla yeni kurumsal talep oluşturabilirsiniz.
* **Kurumsal Hekim Profili:** Hekimin unvanı, uzmanlık alanı, bağlı olduğu hastane/yerleşke, SBYS kurum kodu, maskeli ÇKYS sicil numarası ve kurumsal talep istatistiklerini gösterir.

---

## 5. Bakanlık / Ulusal Komuta Portalı

Ulusal düzeyde kriz ve stok yönetimi için kullanılan merkez ekranıdır:

* **Ulusal Komuta:**
  * *Bölgeler Arası Kan Sevkiyatı:* Stoğu fazla olan illerden kritik seviyedeki illere soğuk zincir transfer emri verilebilir.
  * *Afet / Kırmızı Alarm Modu:* Olağanüstü durumlarda seçilen il için toplu bağışçı çağrısı ve komşu illerden kan mobilizasyonu başlatılır.
  * *Aktif Soğuk Zincir Takibi:* Yoldaki sevkiyatların sıcaklık değerleri (`+2°C / +6°C`) ve tahmini varış süreleri izlenir.
* **Ulusal Stok & AI Tahmin:** Türkiye genelindeki kan grubu bazlı stok dağılımını ve yapay zeka destekli gelecek dönem talep tahminlerini sunar.
* **Kan Merkezleri & Acil Talepler:** Ülke çapındaki tüm merkezlerin ve kritik taleplerin anlık durumunu denetler.

---

## 6. KVKK, Güvenlik ve Simülasyon Notları

* **Veri Gizliliği (KVKK):** E-posta adresleri, protokol numaraları ve sicil bilgileri arayüzde maskelenerek gösterilir.
* **Demo / Simülasyon Modu:** Uygulamadaki e-İmza onayı, barkod okutma, soğuk zincir sevkiyatı ve randevu akışları eğitim/prototip amaçlı simülasyon olarak çalışmaktadır.