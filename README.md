# Dream Islands: Mystery Puzzles

Rüya Adaları: Gizemli Bulmacalar — Joycros'un ada keşfi temalı match-3 bulmaca oyunu.

- Motor: Godot 4.5 (GL Compatibility)
- Paket adı: `com.joycros.dreamislands`
- Yayıncı: Joycros · joycros.com

## Durum (v0.8.0)

- 9x9 tahta, 5 taş; özel taşlar: Roket, Bomba, Uçan Top, Kâşif Küresi ve birleşimleri
- Engeller: sandık, rüya sisi, rüya kavanozu, altın; oyun içi güçlendiriciler: Çekiç, Zıpkın, Çapa, Sihirli Zar
- Tek tasarım ailesi: turkuaz pencere, altın başlık şeridi, yeşil/kırmızı/turkuaz butonlar (`scripts/ui_kit.gd`, `scripts/ui_popup.gd`)
- Ana menü: bölgenin açılan sahnesi, alt menü (Mağaza, Koleksiyonlar, Ana Menü, Sıralama, Takım), Kâşif Günlüğü
- 14 dil (`locale/strings.csv`, `locale/levels.csv`); telefonun dili otomatik seçilir, yoksa İngilizce

## Bölümler

Her bölüm `levels/level_NN.json` içinde kendi dosyası (biçim ve harfler: `scripts/levels.gd` başındaki açıklama).
Denetim: `godot --headless --path . --script tools/check_levels.gd`

## Bölgeler ve sahneler

Her bölge `regions/region_NN.json`: bölge adı, ilk/son bölüm ve sahneler (`from` bölümünde açılır;
`menu` = ana menü resmi, karakterli; `level` = bölüm arka planı, karaktersiz ve bulanık; `thumb` = günlük resmi).
Sahne sayısı bölgeye göre değişebilir. Resimler `assets/scenes/`.

## Çeviriler ve yazı tipleri

Yazılar `locale/strings.csv` (sütunlar: tr, en, fr, de, pt, es, it, nl, pl, id, ru, ja, ko, ar).
Rusça, Arapça, Japonca, Korece harfleri yedek yazı tiplerinden gelir (`assets/fonts/fallback_*.ttf`), oyunda
geçen harflere göre kırpılmıştır. Çeviri değişince: `python3 tools/fonts_subset.py <kaynak_font_klasörü>`.

## Test

```
godot --path . -- --autotest              # 20 bölümü oynar, tahta bütünlüğünü kontrol eder
godot --path . -- --chaos=L               # karmaşa testi
godot --path . -- --menu-shot=out.png     # menü ekranlarının görüntüleri
godot --path . -- --flow-shot=out.png     # bölüm akışı ekranlarının görüntüleri
```

Yazı tipleri: Baloo 2, Baloo Bhaijaan 2, Nunito, M PLUS Rounded 1c, Jua (SIL Open Font License,
`assets/fonts/Baloo2-OFL.txt`, `assets/fonts/OFL-fallbacks.txt`).
