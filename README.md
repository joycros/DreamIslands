# Dream Islands: Lantern Quest

Rüya Adaları: Fener Yolculuğu — Joycros'un ada keşfi temalı match-3 bulmaca oyunu.

- Motor: Godot 4.5 (GL Compatibility)
- Paket adı: `com.joycros.dreamislands`
- Yayıncı: Joycros · joycros.com

## Durum

**v0.1.0 — ilk deneme**

- 8x8 tahta, 5 taş (yıldız, kristal, yaprak, ay, alev)
- Kaydırarak ya da iki taşa dokunarak yer değiştirme
- Eşleşme, düşme, zincirleme
- Hamle sınırı (25) ve hedef (20 yıldız, 20 yaprak)
- 5 saniye boşta kalınca ipucu, hamle kalmazsa karıştırma
- Kazanma / kaybetme ekranı

## Sıradaki aşamalar

1. Güçlendiriciler: roket, TNT, ışık topu ve birleşimleri
2. Tek ada haritası, 10-15 bölüm, bölüm dosyaları
3. Ses, animasyon, menüler, Puf'un tepkileri
4. Yeni adalar ve engeller
5. Harita etkinlikleri

## Test

```
godot --headless --path . -- --autotest
```

Otomatik test tahtada rastgele geçerli hamleler yapar ve tahta bütünlüğünü kontrol eder.

Yazı tipi: Baloo 2 (SIL Open Font License, `assets/fonts/Baloo2-OFL.txt`).
