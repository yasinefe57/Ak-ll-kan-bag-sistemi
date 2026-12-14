[proje_makalesi (1).md](https://github.com/user-attachments/files/36318031/proje_makalesi.1.md)
# Akıllı Kan Bağışı ve Donör Eşleştirme Uygulaması (PROJE MAKALESİ)

## 1. Proje Özeti ve Amaç
Acil kan ihtiyacı durumlarında doğru kan grubuna sahip, uygun sağlık koşullarında ve hastaya en yakın konumdaki gönüllü bağışçılara hızlıca ulaşmak hayati önem taşımaktadır. Geleneksel yöntemlerde (sosyal medya duyuruları, manuel telefon aramaları veya statik duyuru panoları) yaşanan zaman kaybı, yanlış kan grubu yönlendirmeleri ve bağışçı uygunluk durumunun bilinememesi kritik gecikmelere yol açmaktadır.

Bu projenin amacı; yapay zeka destekli akıllı eşleştirme algoritmaları, konum bazlı filtreleme ve anlık bildirim sistemleri kullanarak acil kan ihtiyacı olan hastalar/sağlık kurumları ile uygun gönüllü bağışçıları en kısa sürede ve en güvenli şekilde buluşturan bir **mobil uygulama** geliştirmektir.

---

## 2. Problem Tanımı
Mevcut kan tedarik ve acil duyuru süreçlerinde karşılaşılan temel sorunlar şunlardır:
* **Zaman Kaybı ve Erişim Zorluğu:** Acil durum duyurularının düzensiz kanallardan yayılması nedeniyle hedef kitleye ulaşma süresinin uzaması.
* **Konum ve Mesafe Uyumsuzluğu:** Kan ihtiyacı olan hastaneye çok uzak mesafedeki kişilere ulaşılması ve lojistik gecikmeler yaşanması.
* **Bağışçı Uygunluk Belirsizliği:** Potansiyel donörlerin son bağış tarihlerinin (bekleme süresinin dolup dolmadığının) veya genel bağış uygunluk durumlarının anlık takip edilememesi.
* **Doğrulanmamış İletişim:** Acil durumlarda yanlış, güncel olmayan veya mükerrer iletişim bilgileri üzerinden yürütülen süreçlerin yarattığı koordinasyon eksikliği.

---

## 3. Çözüm Mimarisi ve Temel Özellikler
Geliştirilen mobil uygulama, kullanıcı deneyimini (UX) ve hızı merkeze alan modern bir istemci-sunucu mimarisi üzerine kurgulanmıştır:

### 3.1. Akıllı Eşleştirme ve Önceliklendirme Motoru (AI)
* **Kan Grubu Uyumluluk Matrisi:** Alıcının kan grubuna göre tam uyumlu ve genel verici grupları otomatik hesaplar.
* **Çok Kriterli Skorlama:** Bağışçının hastaneye olan kuş uçuşu/yol mesafesi, son bağış üzerinden geçen süre, geçmiş bağış yanıt hızı ve aktiflik durumuna göre en yüksek dönüş ihtimali olan donörleri önceliklendirir.

### 3.2. Uygulama Ekranları ve Kullanıcı Akışı
* **Kayıt ve Donör Profili Ekranı:** Kullanıcının kan grubu, kronik rahatsızlık beyanı, son bağış tarihi ve konum izinlerinin tanımlandığı güvenli profil yapısı.
* **Acil Kan Talebi Oluşturma Ekranı:** Hasta yakını veya yetkili personel tarafından kan grubu, ünite sayısı, hastane konumu ve aciliyet seviyesinin girildiği hızlı talep formu.
* **Harita ve Yakındaki Talepler Ekranı:** Kullanıcının mevcut konumuna göre yakınındaki aktif kan ihtiyaçlarını listeleyen ve hastane navigasyonu sunan etkileşimli arayüz.
* **Anlık Bildirim (Push Notification) Akışı:** Kriterlere uyan donörlere yalnızca ilgili acil durumlarda düşük gecikmeli anlık bildirim gönderimi.

---

## 4. Hedef Kitle
* **Gönüllü Kan Bağışçıları:** Düzenli veya acil durumlarda kan bağışı yapmak isteyen, uygunluk takibini kolayca yönetmek isteyen bireyler.
* **Hasta Yakınları ve Bireysel Talep Sahipleri:** Acil ameliyat, kaza veya tedavi süreçlerinde hızlı ve doğrulanmış donör arayışında olan kişiler.
* **Sağlık Kurumları ve Kan Merkezleri:** Bölgesel kan stoğu kritik seviyeye düştüğünde hızlı gönüllü çağrısı yapmaya ihtiyaç duyan birimler.

---

## 5. Güvenlik, Performans ve Veri Gizliliği
* **Veri Mahremiyeti:** Bağışçıların açık adres ve telefon bilgileri, bağışçı talebi onaylayana kadar gizli tutulur; KVKK ilkelerine uygun veri minimizasyonu uygulanır.
* **Yetkilendirme ve Doğrulama:** Sahte veya mükerrer kan taleplerini önlemek amacıyla hesap doğrulama ve talep onay mekanizmaları kullanılır.
* **Düşük Gecikme ve Yüksek Performans:** Acil bildirimlerin saniyeler içinde iletilmesi için asenkron kuyruk yapısı ve optimize edilmiş veritabanı indeksleri tercih edilir.

---

## 6. Beklenen Çıktılar ve Katkılar
* Acil kan ihtiyaçlarında ilk gönüllü donöre ulaşma süresinin önemli ölçüde kısaltılması.
* Konum ve uygunluk filtrelemesi sayesinde gereksiz bildirim kirliliğinin önlenmesi ve bağışçı dönüş oranının artırılması.
* Düzenli kan bağışı bilincinin mobil uygulama hatırlatıcıları ile sürdürülebilir hale getirilmesi.
