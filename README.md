# Dream Islands: Lantern Quest

Rüya Adaları: Fener Yolculuğu — Joycros'un ada keşfi temalı match-3 bulmaca oyunu.

- Motor: Godot 4.5 (GL Compatibility)
- Paket adı: `com.joycros.dreamislands`
- Yayıncı: Joycros · joycros.com

## Durum

**v0.2.0**

- 8x8 tahta, 5 taş; kaydırma ya da iki taşa dokunma ile yer değiştirme
- Güçlendiriciler: Roket (4'lü), Bomba (L/T), Ateşböceği (2x2 kare), Fener (5'li) ve birleşimleri
- Engeller: sandık (1-3 kat), gölge (1-2 kat), zincir
- Eğik düşme, zincirleme, ipucu, karıştırma, Fener Şöleni
- Ana ekran, bölüm seçme, telefonda ilerleme kaydı
- El işaretli öğretici
- Bölümler: her bölüm `levels/level_NN.json` içinde kendi dosyası (biçim ve harfler: `scripts/levels.gd` başındaki açıklama). Denetim: `godot --headless --path . --script tools/check_levels.gd`

## Sıradaki aşamalar

1. Gerçek grafikler (ChatGPT/Gemini)
2. Ses, müzik, titreşim, animasyon cilası
3. Ada haritası
4. Altın, can, yardımcılar
5. Yeni adalar ve engeller
6. Harita etkinlikleri
7. Firebase, bulut kaydı, reklam
8. Play Store

## Test

```
godot --headless --path . -- --autotest          # 20 bölümü bir kez oynar, tahta bütünlüğünü kontrol eder
godot --headless --path . -- --balance=4         # her bölümü 4 kez oynar, kazanma oranı ve kalan hamle
```

Otomatik test tahtada rastgele geçerli hamleler yapar ve tahta bütünlüğünü kontrol eder.

Yazı tipi: Baloo 2 (SIL Open Font License, `assets/fonts/Baloo2-OFL.txt`).
