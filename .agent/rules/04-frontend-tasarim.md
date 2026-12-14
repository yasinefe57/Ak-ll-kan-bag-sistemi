# 04 — Front-End Tasarım Kalitesi Standartları

1. **Tutarlı Tasarım Sistemi:** Renk paleti (`#D32F2F` Acil Kırmızı, `#1E293B` Koyu Lacivert, `#F8FAFC` Yumuşak Arka Plan), tipografi ölçeği ve 4px/8px katları boşluk standartları merkezi tema (`lib/core/theme/`) üzerinden yönetilir.
2. **Responsive Tasarım:** Tüm ekranlar farklı mobil ekran boyutlarına tam uyumludur.
3. **Erişilebilirlik (Accessibility):** Metin-arka plan kontrastı WCAG AA (>= 4.5:1) standardını sağlar; dokunma alanları (touch target) en az `48x48 dp` boyutundadır.
4. **Modüler Bileşen Mimarisi:** UI bileşenleri küçük, tekrar kullanılabilir ve iş mantığından ayrılmış modüler Flutter widget'ları olarak yazılır.
