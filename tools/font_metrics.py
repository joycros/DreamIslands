"""Yazı tiplerinin satır yüksekliğini büyük harf ortasına göre dengeler.

Godot bir yazıyı dikey ortalarken satır kutusunu (ascent+descent) ortalar. Baloo2'nin üst payı
çok büyük olduğu için kutu 1.6 em oluyor, etiket kendi alanından taşıp aşağı kayıyordu.
Bu betik her yazı tipinde satır kutusunu, büyük harfin ortası tam satırın ortasına gelecek şekilde
simetrik ve daha dar yapar. Tekrar çalıştırmak güvenlidir (değerler harf ölçülerinden hesaplanır).
Kullanım: python3 tools/font_metrics.py
"""
import os
from fontTools.ttLib import TTFont
from fontTools.pens.boundsPen import BoundsPen

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# dosya, ortası ölçülecek harf, satır yarı yüksekliği (em)
JOBS = [
    ("Baloo2-ExtraBold.ttf", "H", 0.625),
    ("fallback_cyrillic.ttf", "Н", 0.625),
    ("fallback_ja.ttf", "日", 0.6),
    ("fallback_ko.ttf", "한", 0.6),
    ("fallback_arabic.ttf", "ا", 0.7),
]


def fix(path, ch, half):
    f = TTFont(path)
    upm = f["head"].unitsPerEm
    gs = f.getGlyphSet()
    g = f.getBestCmap().get(ord(ch))
    if g is None:
        print(os.path.basename(path), "harf yok, atlandı")
        return
    p = BoundsPen(gs)
    gs[g].draw(p)
    c = (p.bounds[1] + p.bounds[3]) / 2
    asc = round(c + half * upm)
    desc = round(half * upm - c)
    h = f["hhea"]
    o = f["OS/2"]
    h.ascent, h.descent, h.lineGap = asc, -desc, 0
    o.sTypoAscender, o.sTypoDescender, o.sTypoLineGap = asc, -desc, 0
    o.usWinAscent, o.usWinDescent = max(asc, 0), max(desc, 0)
    o.fsSelection |= 1 << 7  # USE_TYPO_METRICS
    f.save(path)
    print(os.path.basename(path), "satır", asc, -desc)


if __name__ == "__main__":
    for name, ch, half in JOBS:
        fix(os.path.join(ROOT, "assets/fonts", name), ch, half)
