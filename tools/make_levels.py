"""Dream Islands bölüm üretici. Öğretici bölümlerin taş dizilimini doğrular ve levels/*.json yazar.
Kullanım: python3 tools/make_levels.py"""
import json, random, os, csv

COLS = ROWS = 8
KEYS = ["yildiz", "kristal", "yaprak", "ay", "alev"]
NONE, RH, RV, BOMB, FIRE, LANT = range(6)
SPC = {'r': RH, 'R': RV, 'b': BOMB, 'f': FIRE, 'L': LANT}
EXPECT = {"rocket": (RH, RV), "bomb": (BOMB,), "firefly": (FIRE,), "lantern": (LANT,), "match": (NONE,)}
FULL = ["........"] * 8


class Board:
    def __init__(self, board):
        self.valid = {}; self.box = {}; self.sp = {}; self.col = {}
        for y in range(ROWS):
            for x in range(COLS):
                ch = board[y][x]
                self.valid[x, y] = ch != 'x'
                self.box[x, y] = {'B': 1, 'C': 2, 'D': 3}.get(ch, 0)
                self.sp[x, y] = SPC.get(ch, NONE)
                self.col[x, y] = -1

    def matchable(self, p):
        x, y = p
        return 0 <= x < COLS and 0 <= y < ROWS and self.valid[p] and self.box[p] == 0 and self.sp[p] == NONE and self.col[p] >= 0

    def groups(self):
        marked = set()
        for y in range(ROWS):
            x = 0
            while x < COLS:
                if not self.matchable((x, y)): x += 1; continue
                t = self.col[x, y]; e = x
                while e + 1 < COLS and self.matchable((e + 1, y)) and self.col[e + 1, y] == t: e += 1
                if e - x + 1 >= 3: marked |= {(i, y) for i in range(x, e + 1)}
                x = e + 1
        for x in range(COLS):
            y = 0
            while y < ROWS:
                if not self.matchable((x, y)): y += 1; continue
                t = self.col[x, y]; e = y
                while e + 1 < ROWS and self.matchable((x, e + 1)) and self.col[x, e + 1] == t: e += 1
                if e - y + 1 >= 3: marked |= {(x, i) for i in range(y, e + 1)}
                y = e + 1
        for x in range(COLS - 1):
            for y in range(ROWS - 1):
                sq = [(x, y), (x + 1, y), (x, y + 1), (x + 1, y + 1)]
                if all(self.matchable(p) for p in sq) and len({self.col[p] for p in sq}) == 1:
                    marked |= set(sq)
        seen = set(); out = []
        for c in marked:
            if c in seen: continue
            t = self.col[c]; comp = []; st = [c]; seen.add(c)
            while st:
                p = st.pop(); comp.append(p)
                for d in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    n = (p[0] + d[0], p[1] + d[1])
                    if n in marked and n not in seen and self.col[n] == t: seen.add(n); st.append(n)
            out.append((comp, special_of(comp)))
        return out

    def swap(self, a, b):
        self.col[a], self.col[b] = self.col[b], self.col[a]
        self.sp[a], self.sp[b] = self.sp[b], self.sp[a]


def special_of(comp):
    cs = set(comp); mh = mv = 0; sq = False
    for (x, y) in comp:
        if (x - 1, y) not in cs:
            n = 0
            while (x + n, y) in cs: n += 1
            mh = max(mh, n)
        if (x, y - 1) not in cs:
            n = 0
            while (x, y + n) in cs: n += 1
            mv = max(mv, n)
        if {(x + 1, y), (x, y + 1), (x + 1, y + 1)} <= cs: sq = True
    if mh >= 5 or mv >= 5: return LANT
    if mh >= 3 and mv >= 3: return BOMB
    if mh >= 4: return RH
    if mv >= 4: return RV
    if sq: return FIRE
    return NONE


def fill_fixed(lv, seed):
    """Öğretici bölüm için tam taş dizilimi üretir; zorunlu hamle beklenen sonucu vermeli."""
    rnd = random.Random(seed)
    pal = [KEYS.index(k) for k in lv.get("colors", KEYS)]
    fixed = lv.pop("fixed", {})
    swaps = [s for s in lv.get("tutorial", []) if "swap" in s]
    first = swaps[0] if swaps else None
    for attempt in range(20000):
        b = Board(lv["board"])
        for (x, y), c in fixed.items(): b.col[x, y] = c
        cells = [(x, y) for y in range(ROWS) for x in range(COLS)]
        ok = True
        for p in cells:
            if p in fixed or not b.valid[p] or b.box[p] or b.sp[p] != NONE: continue
            opts = pal[:]; rnd.shuffle(opts)
            for t in opts:
                b.col[p] = t
                if not any(p in g[0] for g in b.groups()): break
            else:
                ok = False
        if not ok or b.groups(): continue
        if first and first.get("expect") is not None and b.sp[tuple(first["swap"][0])] == NONE and b.sp[tuple(first["swap"][1])] == NONE:
            a, c = tuple(first["swap"][0]), tuple(first["swap"][1])
            b.swap(a, c)
            gs = b.groups()
            b.swap(a, c)
            want = EXPECT[first["expect"]]
            if len(gs) != 1 or gs[0][1] not in want: continue
        lv["pieces"] = ["".join(str(b.col[x, y]) if b.col[x, y] >= 0 else "." for x in range(COLS)) for y in range(ROWS)]
        return lv
    raise SystemExit("dizilim bulunamadı: " + lv.get("name", "?"))


C = {k: i for i, k in enumerate(KEYS)}
L = []

# 1 - temel kaydırma
L.append({"name": "İlk adım", "moves": 20, "colors": ["yildiz", "kristal", "yaprak", "ay"], "goals": {"yaprak": 30},
  "board": FULL,
  "fixed": {(1, 5): C["yaprak"], (2, 5): C["yaprak"], (3, 4): C["yaprak"]},
  "tutorial": [
    {"text": "Bir taşı yanındaki taşla yer değiştir ve aynı renkten 3 taşı yan yana getir!", "swap": [[3, 4], [3, 5]], "expect": "match"},
    {"text": "Harika! 20 hamlede 30 yaprak topla. Kalan hamlelerin sağ üstte yazıyor."}]})
# 2 - roket
L.append({"name": "Roket", "moves": 22, "colors": ["yildiz", "kristal", "yaprak", "ay"], "goals": {"kristal": 35},
  "board": FULL,
  "fixed": {(2, 6): C["kristal"], (3, 6): C["kristal"], (5, 6): C["kristal"], (4, 5): C["kristal"]},
  "tutorial": [
    {"text": "4 taşı yan yana getir: bir Roket oluşur!", "swap": [[4, 5], [4, 6]], "expect": "rocket"},
    {"text": "Rokete dokun: bütün sırayı temizler!", "tap": [4, 6]},
    {"text": "Güçlendiricileri bir taşla yer değiştirerek de patlatabilirsin."}]})
# 3 - pratik
L.append({"name": "Gece pazarı", "moves": 22, "colors": ["yildiz", "kristal", "yaprak", "ay", "alev"], "goals": {"yildiz": 30, "ay": 30},
  "board": FULL, "intro": "İki hedef var!"})
# 4 - bomba
L.append({"name": "Bomba", "moves": 22, "colors": ["yildiz", "kristal", "yaprak", "ay", "alev"], "goals": {"ay": 40},
  "board": FULL,
  "fixed": {(2, 5): C["ay"], (3, 5): C["ay"], (4, 6): C["ay"], (4, 7): C["ay"], (5, 5): C["ay"]},
  "tutorial": [
    {"text": "Taşları L ya da T şeklinde eşleştir: Bomba oluşur!", "swap": [[4, 5], [5, 5]], "expect": "bomb"},
    {"text": "Bombaya dokun: çevresindeki her şeyi patlatır!", "tap": [4, 7]}]})
# 5 - sandık
L.append({"name": "Sandıklar", "moves": 24, "colors": ["yildiz", "kristal", "yaprak", "ay", "alev"], "goals": {"box": 16},
  "board": ["........", "........", "........", "........", "........", "........", "BBBBBBBB", "BBBBBBBB"],
  "tutorial": [{"text": "Sandıkların yanında eşleşme yap ya da güçlendiriciyle vur. Hepsini kır!",
                "cells": [[0, 6], [7, 7]]}]})
# 6 - ateşböceği
L.append({"name": "Ateşböceği", "moves": 22, "colors": ["yildiz", "kristal", "yaprak", "ay", "alev"], "goals": {"box": 10, "alev": 25},
  "board": ["BB....BB", "B......B", "........", "........", "........", "........", "........", "B......B"],
  "fixed": {(2, 6): C["alev"], (3, 6): C["alev"], (2, 7): C["alev"], (4, 7): C["alev"]},
  "tutorial": [
    {"text": "4 taşı kare şeklinde eşleştir: Ateşböceği oluşur!", "swap": [[3, 7], [4, 7]], "expect": "firefly"},
    {"text": "Ateşböceğine dokun: uçup bir hedefi vurur!", "tap": [3, 7]}]})
# 7
L.append({"name": "Eski iskele", "moves": 25, "colors": ["yildiz", "kristal", "yaprak", "ay", "alev"], "goals": {"box": 12, "kristal": 30},
  "board": ["........", "........", "........", "C.C..C.C", "........", "........", "........", "CCCCCCCC"]})
# 8 - fener
L.append({"name": "Fener", "moves": 22, "colors": ["yildiz", "kristal", "yaprak", "ay", "alev"], "goals": {"yildiz": 45},
  "board": FULL,
  "fixed": {(1, 6): C["yildiz"], (2, 6): C["yildiz"], (4, 6): C["yildiz"], (5, 6): C["yildiz"], (3, 5): C["yildiz"]},
  "tutorial": [
    {"text": "5 taşı yan yana getir: sihirli Fener oluşur!", "swap": [[3, 5], [3, 6]], "expect": "lantern"},
    {"text": "Feneri bir taşla yer değiştir: o renkteki bütün taşlar toplanır!", "swap": [[3, 6], [3, 7]]}]})
# 9 - birleşim
L.append({"name": "Süper birleşim", "moves": 22, "colors": ["yildiz", "kristal", "yaprak", "ay", "alev"], "goals": {"box": 14},
  "board": ["........", "........", "........", "........", "...rR...", "........", "BBB..BBB", "BBBBBBBB"],
  "tutorial": [
    {"text": "İki güçlendiriciyi birbirine kaydır: süper birleşim! İki roket artı şeklinde patlar.", "swap": [[3, 4], [4, 4]]},
    {"text": "Bomba, Ateşböceği ve Fener de birleşebilir. Hepsini dene!"}]})
# 10 - gölge
L.append({"name": "Gölgeler", "moves": 24, "colors": ["yildiz", "kristal", "yaprak", "ay", "alev"], "goals": {"shadow": 32},
  "board": ["........", "........", "........", "........", "ssssssss", "ssssssss", "ssssssss", "ssssssss"],
  "tutorial": [{"text": "Koyu kareler gölge. Üstlerinde eşleşme yap ya da güçlendirici patlat, ışık geri gelsin!",
                "cells": [[0, 4], [7, 7]]}]})
# 11
L.append({"name": "Kayalık", "moves": 25, "colors": ["yildiz", "kristal", "yaprak", "ay", "alev"], "goals": {"box": 16},
  "board": ["........", "........", "........", "........", "........", ".C.CC.C.", "C.C..C.C", "CCCCCCCC"]})
# 12
L.append({"name": "Ay ışığı", "moves": 24, "colors": ["yildiz", "kristal", "yaprak", "ay", "alev"], "goals": {"shadow": 24, "yaprak": 30},
  "board": ["........", "........", ".ssssss.", ".ssssss.", ".ssssss.", ".ssssss.", "........", "........"]})
# 13
L.append({"name": "Elmas ada", "moves": 23, "colors": ["yildiz", "kristal", "yaprak", "ay", "alev"], "goals": {"kristal": 35, "alev": 35},
  "board": ["xxx...xxx", "xx.....xx", "x.......x", ".........", ".........", ".........", "x.......x", "xx.....xx", "xxx...xxx"]})
# 14 - zincir
L.append({"name": "Zincirler", "moves": 22, "colors": ["yildiz", "kristal", "yaprak", "ay", "alev"], "goals": {"chain": 12},
  "board": ["........", "z.z..z.z", ".z.zz.z.", "........", "z.z..z.z", "........", ".z.zz.z.", "........"],
  "tutorial": [{"text": "Zincirli taşlar yer değiştiremez. Onları eşleşmeye kat ya da güçlendiriciyle vur!",
                "cells": [[1, 2], [6, 6]]}]})
# 15
L.append({"name": "Batık gemi", "moves": 26, "colors": ["yildiz", "kristal", "yaprak", "ay", "alev"], "goals": {"chain": 8, "box": 12},
  "board": ["........", "..zzzz..", "........", "..zzzz..", "........", "........", "C.C..C.C", "BBBBBBBB"]})
# 16
L.append({"name": "Derin gölge", "moves": 26, "colors": ["yildiz", "kristal", "yaprak", "ay", "alev"], "goals": {"shadow": 24},
  "board": ["........", "........", "sSssssSs", "........", "........", "sSssssSs", "sSSssSSs", "ssssssss"]})
# 17
L.append({"name": "Hazine odası", "moves": 28, "colors": ["yildiz", "kristal", "yaprak", "ay", "alev"], "goals": {"box": 14},
  "board": ["........", "........", "........", "........", "B......B", "........", "C.C..C.C", "DDDDDDDD"]})
# 18
L.append({"name": "Sisli orman", "moves": 27, "colors": ["yildiz", "kristal", "yaprak", "ay", "alev"], "goals": {"shadow": 16, "chain": 8, "yaprak": 30},
  "board": ["........", ".z....z.", "..ssss..", ".zssssz.", ".zssssz.", "..ssss..", ".z....z.", "........"]})
# 19
L.append({"name": "Kum saati", "moves": 27, "colors": ["yildiz", "kristal", "yaprak", "ay", "alev"], "goals": {"box": 10, "shadow": 12},
  "board": ["........", ".C.CC.C.", "x......x", "xx.ss.xx", "xx.ss.xx", "x.ssss.x", ".B.ss.B.", "BBssssBB"]})
# 20 - ada muhafızı
L.append({"name": "Ada muhafızı", "moves": 30, "colors": ["yildiz", "kristal", "yaprak", "ay", "alev"], "goals": {"box": 12, "chain": 8, "shadow": 16},
  "board": ["....x....", ".D..x..D.", ".zCsxsCz.", "..ssxss..", "..ssxss..", "xxx...xxx", ".zC...Cz.", "..sssss..", ".B.B.B.B.", "z.......z"]})

def starved_cells(board):
    """Sandık altında kalıp yukarıdan hiç beslenemeyen hücreler (bölüm tasarım hatası)."""
    ok = lambda x, y: 0 <= x < COLS and 0 <= y < ROWS and board[y][x] != 'x' and board[y][x] not in 'BCD'
    fed = set()
    for x in range(COLS):
        for y in range(ROWS):
            if board[y][x] != 'x' and (y == 0 or board[y - 1][x] == 'x') and ok(x, y):
                fed.add((x, y))
    for y in range(ROWS):
        for x in range(COLS):
            if not ok(x, y) or (x, y) in fed: continue
            if any((x + dx, y - 1) in fed for dx in (-1, 0, 1)):
                fed.add((x, y))
    return [(x, y) for y in range(ROWS) for x in range(COLS) if ok(x, y) and (x, y) not in fed]


# Test botuna göre ayarlanmış hamle sayıları (bot ortalama ~%30 hamle artırarak kazanacak şekilde).
MOVES = {1: 20, 2: 22, 3: 20, 4: 18, 5: 28, 6: 20, 7: 27, 8: 20, 9: 16, 10: 16,
         11: 30, 12: 15, 13: 21, 14: 18, 15: 26, 16: 19, 17: 28, 18: 19, 19: 19, 20: 28}


# Öğretici metinlerinin İngilizcesi (Türkçe metin -> İngilizce)
EN = {
    "Bir taşı yanındaki taşla yer değiştir ve aynı renkten 3 taşı yan yana getir!": "Swap a gem with its neighbor to line up 3 of the same color!",
    "Harika! 20 hamlede 30 yaprak topla. Kalan hamlelerin sağ üstte yazıyor.": "Great! Collect 30 leaves in 20 moves. Your remaining moves are shown at the top right.",
    "4 taşı yan yana getir: bir Roket oluşur!": "Line up 4 gems: a Rocket appears!",
    "Rokete dokun: bütün sırayı temizler!": "Tap the rocket: it clears the whole row!",
    "Güçlendiricileri bir taşla yer değiştirerek de patlatabilirsin.": "You can also fire power-ups by swapping them with a gem.",
    "İki hedef var!": "Two goals!",
    "Taşları L ya da T şeklinde eşleştir: Bomba oluşur!": "Match gems in an L or T shape: a Bomb appears!",
    "Bombaya dokun: çevresindeki her şeyi patlatır!": "Tap the bomb: it blasts everything around it!",
    "Sandıkların yanında eşleşme yap ya da güçlendiriciyle vur. Hepsini kır!": "Match next to the crates or hit them with a power-up. Break them all!",
    "4 taşı kare şeklinde eşleştir: Ateşböceği oluşur!": "Match 4 gems in a square: a Firefly appears!",
    "Ateşböceğine dokun: uçup bir hedefi vurur!": "Tap the firefly: it flies off and hits a target!",
    "5 taşı yan yana getir: sihirli Fener oluşur!": "Line up 5 gems: a magic Lantern appears!",
    "Feneri bir taşla yer değiştir: o renkteki bütün taşlar toplanır!": "Swap the lantern with a gem: every gem of that color is collected!",
    "İki güçlendiriciyi birbirine kaydır: süper birleşim! İki roket artı şeklinde patlar.": "Swipe two power-ups into each other: super combo! Two rockets blast in a cross.",
    "Bomba, Ateşböceği ve Fener de birleşebilir. Hepsini dene!": "Bombs, Fireflies and Lanterns can combine too. Try them all!",
    "Koyu kareler gölge. Üstlerinde eşleşme yap ya da güçlendirici patlat, ışık geri gelsin!": "Dark squares are shadows. Match on them or blast a power-up to bring the light back!",
    "Zincirli taşlar yer değiştiremez. Onları eşleşmeye kat ya da güçlendiriciyle vur!": "Chained gems can't be swapped. Include them in a match or hit them with a power-up!",
}


if __name__ == "__main__":
    os.makedirs("levels", exist_ok=True)
    rows = [["keys", "tr", "en"]]
    for i, lv in enumerate(L, 1):
        lv = dict(lv)
        globals()["COLS"] = max(len(r) for r in lv["board"])
        globals()["ROWS"] = len(lv["board"])
        lv["board"] = [r.ljust(COLS, "x") for r in lv["board"]]
        # Metinler çeviri tablosuna, bölüme anahtar yazılır.
        if "intro" in lv:
            k = f"INTRO_{i:02d}"
            rows.append([k, lv["intro"], EN[lv["intro"]]])
            lv["intro"] = k
        if "tutorial" in lv:
            steps = []
            for j, st in enumerate(lv["tutorial"], 1):
                st = dict(st)
                k = f"TUT_{i:02d}_{j}"
                rows.append([k, st["text"], EN[st["text"]]])
                st["text"] = k
                steps.append(st)
            lv["tutorial"] = steps
        lv["moves"] = MOVES.get(i, lv["moves"])
        # Engel hedefleri tahtadaki gerçek sayıya eşitlenir.
        cnt = {"box": 0, "chain": 0, "shadow": 0}
        for row in lv["board"]:
            for ch in row:
                if ch in "BCD": cnt["box"] += 1
                elif ch == "z": cnt["chain"] += 1
                elif ch in "sS": cnt["shadow"] += 1
        lv["goals"] = dict(lv["goals"])
        for k in cnt:
            if k in lv["goals"]:
                if lv["goals"][k] != cnt[k]:
                    print(f"seviye {i}: {k} hedefi {lv['goals'][k]} -> {cnt[k]}")
                lv["goals"][k] = cnt[k]
        st = starved_cells(lv["board"])
        if st:
            print(f"UYARI seviye {i}: beslenemeyen hücreler {st}")
        if "fixed" in lv:
            lv = fill_fixed(lv, i)
        lv.pop("fixed", None)
        with open(f"levels/level_{i:02d}.json", "w", encoding="utf-8") as f:
            json.dump(lv, f, ensure_ascii=False, indent=1)
    with open("locale/levels.csv", "w", encoding="utf-8", newline="") as f:
        csv.writer(f).writerows(rows)
    print(len(L), "bölüm yazıldı")
