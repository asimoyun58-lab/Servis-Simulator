# Türkiye Servis Simülatör — Geliştirilmiş Prototip

Bu proje Godot 4.x için hazırlanmış, Android tablette oynanması hedeflenen tek oyunculu başlangıç sürümüdür.

## Bu sürümde
- 3D yol, kaldırımlar, apartmanlar, durak ve terminal
- Daha detaylı geçici servis aracı modeli
- Dokunmatik gaz, fren, sol ve sağ kontrolleri
- Hız göstergesi, toplam mesafe, para, altın ve sefer sayısı
- Sarı duraktan yolcu alıp yeşil terminale götürme görevi
- Sefer bitince 1.000 TL ve 2 altın ödül
- Manuel/otomatik vites modu; manuelde vites artırma/azaltma
- İç/dış kamera değiştirme
- Trafik yoğunluğu menüsü (şimdilik ayar arayüzü; gerçek trafik araçları henüz yok)
- Para, altın, tamamlanan sefer ve toplam mesafeyi cihazda kaydetme

## Godot'ta açma
1. ZIP dosyasını bir klasöre çıkart.
2. Godot 4 Project Manager'ı aç.
3. Import / İçe Aktar seçeneğine bas.
4. Bu klasördeki `project.godot` dosyasını seç.
5. Projeyi açıp çalıştır.

## Kontroller
- Ekrandaki SOL / SAĞ: yön
- GAZ / FREN: sürüş
- VİTES: OTOMATİK / MANUEL: vites modunu değiştirir
- VİTES + / VİTES -: manuel modda vites seçer
- KAMERA: iç/dış görünümü değiştirir
- YENİ SEFER: görevi baştan başlatır
- KAYDET: ilerlemeyi kaydeder
- Bilgisayarda ayrıca yön tuşlarıyla sürüş yapılabilir.

## Dürüst geliştirme notu
Bu hâlâ erken prototiptir. Gerçekçi araç modelleri, gerçek trafik yapay zekâsı, sesler, 81 ilin haritası, 30 araç, şirket/şoför yönetimi, modifiye ve hediye kodu henüz tamamlanmış değildir. Trafik menüsü şimdilik arayüzdür. Sonraki aşamada önce araç fiziği ve küçük bir şehir rotası test edilmeli; sonra özellikler sırayla eklenmelidir.

Android APK oluşturmak için Godot Android dışa aktarma şablonları, Android SDK ve JDK kurulumu gerekir. APK henüz bu ZIP'in içinde değildir.
