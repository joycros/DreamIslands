"""Yedek yazı tiplerini oyunda geçen harflere göre kırpar (Rusça, Arapça, Japonca, Korece).

Çeviriler (locale/*.csv) değişince çalıştır:
    python3 tools/fonts_subset.py <kaynak_klasör>

Kaynak fontlar (Google Fonts, OFL lisanslı) kaynak klasörde olmalı:
    Nunito[wght].ttf               github.com/google/fonts/tree/main/ofl/nunito
    BalooBhaijaan2[wght].ttf       github.com/google/fonts/tree/main/ofl/baloobhaijaan2
    MPLUSRounded1c-ExtraBold.ttf   github.com/google/fonts/tree/main/ofl/mplusrounded1c
    Jua-Regular.ttf                github.com/google/fonts/tree/main/ofl/jua
Gerekenler: pip install fonttools
"""
import csv, glob, os, sys
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer
from fontTools import subset

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
src = sys.argv[1] if len(sys.argv) > 1 else "."
chars = set()
for p in glob.glob(os.path.join(ROOT, "locale", "*.csv")):
    for row in csv.reader(open(p, encoding="utf-8")):
        for cell in row[1:]:
            chars |= set(cell)
base = TTFont(os.path.join(ROOT, "assets/fonts/Baloo2-ExtraBold.ttf")).getBestCmap()
want = {c for c in chars if ord(c) not in base and not c.isspace()}
want |= {chr(c) for c in list(range(0x0400, 0x0460)) + list(range(0x0600, 0x06FF)) + list(range(0x3041, 0x3097)) + list(range(0x30A1, 0x30FB))}
jobs = [
    ("Nunito[wght].ttf", {"wght": 900}, "fallback_cyrillic.ttf"),
    ("BalooBhaijaan2[wght].ttf", {"wght": 800}, "fallback_arabic.ttf"),
    ("MPLUSRounded1c-ExtraBold.ttf", None, "fallback_ja.ttf"),
    ("Jua-Regular.ttf", None, "fallback_ko.ttf"),
]
for name, axes, out in jobs:
    f = TTFont(os.path.join(src, name))
    if axes:
        f = instancer.instantiateVariableFont(f, axes)
    cmap = f.getBestCmap()
    keep = [ord(c) for c in want if ord(c) in cmap]
    opt = subset.Options()
    opt.layout_features = ["*"]
    opt.name_IDs = ["*"]
    s = subset.Subsetter(opt)
    s.populate(unicodes=keep)
    s.subset(f)
    f.save(os.path.join(ROOT, "assets/fonts", out))
    print(out, len(keep), "harf")

# Satır yüksekliklerini dengele (yazılar alanında tam ortalı dursun)
import subprocess, sys
subprocess.run([sys.executable, os.path.join(ROOT, "tools/font_metrics.py")], check=True)
