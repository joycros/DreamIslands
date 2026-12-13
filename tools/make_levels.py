"""Dream Islands bölüm üretici (v0.5): ekran görüntülerinden okunan dizilimlerden levels/*.json yazar.
Kullanım: python3 tools/make_levels.py

Düzen harfleri: x boşluk (tahta dışı), A ateş, E elmas, Y yaprak, S yıldız, M mor ay,
B sandık (1 kat), D sandık (2 kat), V kavanoz, G altın para, K Kâşif Küresi, O bomba,
R roket, F ateşböceği, . başta boş hücre.
"""
import json, os, csv

KEYS = ["yildiz", "kristal", "yaprak", "ay", "alev"]
COL = {"S": 0, "E": 1, "Y": 2, "M": 3, "A": 4}
BOARD_CH = {"B": "B", "D": "C", "V": "V", "G": "G", "K": "L", "O": "b", "R": "r", "F": "f", "x": "x"}

L = {}

def lv(n, **kw):
    L[n] = kw

C4 = ["alev", "yildiz", "kristal", "yaprak"]

lv(1, moves=22, colors=C4, intro_obstacle="box", layout=[
    "YEAYAYSEA", "YSAEYESAE", "AESYAEYSY", "EYYASASAS", "ASBBBBBYY",
    "YYBBBBBAE", "SABBBBBSS", "AYBBBBBES", "YSBBBBBAE"],
    tutorial=[{"text": "Yanındaki SANDIĞI eşleştirerek kır!", "swap": [[4, 2], [4, 3]], "expect": "match"}])
lv(2, moves=26, colors=C4, layout=[
    "SESAYAYEA", "ASSYSYSYY", "SAYEYSAEA", "ASSYYAEYE", "EAEYBEAAS",
    "ASSBBBEAS", "ASBBBBBSY", "SBBBBBBBY", "BBBBBBBBB"])
lv(3, moves=27, colors=C4, layout=[
    "BBSYSSEBB", "BBESYEEBB", "BBEEASSBB", "BBYYASEBB", "BBSAYAABB",
    "BBBBBBBBB", "BBBBBBBBB", "BBBBBBBBB"])
lv(4, moves=22, colors=C4, intro_obstacle="shadow", fog="inner1", layout=[
    "xYSYYEYYx", "YSSYASYAA", "AYYAEAEYE", "EYSESSYYS", "ASAYEASAA",
    "ASSYSASEA", "YYSEYEEYY", "EYEEAYSAS", "xAAYEAEEx"])
lv(5, moves=24, colors=C4, fog="all", layout=[
    "xxAESYAxx", "xxYYEYYxx", "AYEEYEESY", "SYASASESA", "ASAYYSSAY",
    "YAESAESSE", "SEEASSAEY", "xxAYSEExx", "xxAYEESxx"])
lv(6, moves=23, colors=["alev", "yildiz", "kristal"], fog="all", layout=[
    "SASEAAESS", "ESSASSAEA", "SAASESEES", "ESAEAESSA", "xxxxxxxxx",
    "ASSEEAEAS", "ASEESAAEE", "SASSAEEAA", "ASAEEASES"])
lv(7, moves=28, colors=C4, fog="rows4", layout=[
    "BBBBBBBB", "BBBBBBBB", "BBBBBBBB", "BBBBBBBB", "BBBROBBB",
    "BBBBBBBB", "BBBBBBBB", "BBBBBBBB", "BBBBBBBB"])
lv(8, moves=25, colors=C4, booster_tut="start", fog="l8", layout=[
    "SESEASSES", "YSSEAAYAS", "AEASSEAYE", "YSSAYYAYE", "BBBBDBBBB",
    "....D....", "....D....", "....D....", "....D...."])
lv(9, moves=24, colors=C4, layout=[
    "BBBESEBBB", "BBBSESBBB", "BBBESEBBB", "AYADDDYAY", "YAYDDDAYA",
    "AYADDDYAY", "BBBSESBBB", "BBBESEBBB", "BBBSESBBB"])
lv(10, moves=25, colors=["alev", "yaprak", "kristal"], fog="all", layout=[
    "AYAEEYEAE", "YAAYYEYAY", "YYEAAEEYA", "AAYYAAYYE", "EYAEDYYEA",
    "EYYDDDAAE", "AEDDDDDAY", "ADDDDDDDY", "DDDDDDDDD"])
lv(11, moves=27, colors=["yildiz", "alev", "kristal"], fog="boxes", layout=[
    "SABxxxBSE", "ASBBDBBES", "SABBDBBSE", "ASBBDBBES", "SABBDBBSE",
    "ASBBDBBES", "SABBDBBSE", "ASBBDBBES", "SABxxxBSE"])
lv(12, moves=26, colors=C4, booster_tut="asa", layout=[
    "BBAAxAABB", "BBEAEAEBB", "BBEYSYEBB", "BBASYSABB", "BBYYBYYBB",
    "BBBBKBBBB", "BBBBBBBBB", "BBBBBBBBB", "DDDDxDDDD"])
lv(13, moves=24, colors=C4, intro_obstacle="jar", layout=[
    "AEAVVVYYS", "EAYVVVSEY", "YSYVVVAEY", "EESVVVYAS", "YSEVVVAYS",
    "SASVVVEAY", "AEAVVVYAE", "YASVVVSSE", "SAAVVVYEA"])
lv(14, moves=22, colors=["yildiz", "kristal", "alev"], fog="jars", layout=[
    "xSEESEESx", "AVVVVVVVS", "AVVVVVVVS", "SVVVVVVVE", "AVVVVVVVA",
    "EVVVVVVVS", "AVVVVVVVA", "AVVVVVVVA", "xASSAESAx"])
lv(15, moves=24, colors=C4, booster_tut="isin", layout=[
    "YAESESSAY", "AYEEYEEYA", "VVBBBBBVV", "VVBBBBBVV", "VVBBBBBVV",
    "VVBBBBBVV", "VVBBBBBVV", "VVVVVVVVV", "VVVVVVVVV"])
lv(16, moves=25, colors=C4, layout=[
    "BBBBBBBBB", "DODDDDDOD", "DDODODODD", "DDDODODDD", "DDODRDODD",
    "DDDODODDD", "DDODODODD", "DODDDDDOD", "DDDDDDDDD"])
lv(17, moves=25, colors=C4, booster_tut="oklar", fog="l17", layout=[
    "AEASBVVVV", "SASYBVVVV", "EASSBVVVV", "BBBBBBBBB", "VVVVB....",
    "VVVVB....", "VVVVB....", "VVVVB....", "VVVVB...."])
lv(18, moves=25, colors=C4, fog="rows4", layout=[
    "VVVVVVVV", "VVVVVVVV", "VVVVVVVV", "FFFFFFFF", "BBBBBBBB",
    "BBBBBBBB", "DDDDDDDD", "........", "........"])
lv(19, moves=25, colors=["alev", "kristal"], booster_tut="ruzgar", fog="all", layout=[
    "EBEAEAEBE", "EBAEAEABE", "ABEAEAEBA", "EBAEAEABE", "ADDDDDDDA",
    "AD.....DA", "ED.....DE", "AD.....DA"])
lv(20, moves=20, colors=C4, gold_level=True, layout=[
    "xxGGGGGxx", "xGGGGGGGx", "GGGGGGGGG", "GGGGKGGGG", "GGGGKGGGG",
    "GGGGGGGGG", "GGGGGGGGG", "xGGGGGGGx", "xxGGGGGxx"])


def fog_mask(kind, lay):
    R, Cn = len(lay), len(lay[0])
    m = [[0] * Cn for _ in range(R)]
    for y in range(R):
        for x in range(Cn):
            ch = lay[y][x]
            if ch == "x":
                continue
            on = {
                "all": True,
                "inner1": 1 <= y <= R - 2 and 1 <= x <= Cn - 2,
                "rows4": y >= 4,
                "l8": y >= 5 and x != 4,
                "boxes": ch in "BD",
                "jars": ch == "V",
                "l17": not (y <= 2 and x <= 3),
            }[kind]
            m[y][x] = 1 if on else 0
    return m


STARS = {"1": [4000, 6500, 9500], "2": [4300, 6900, 12800], "3": [5000, 8000, 12400], "4": [4500, 7200, 10200], "5": [4100, 6600, 8800], "6": [5500, 8800, 12800], "7": [5900, 9500, 19200], "8": [4800, 7600, 12200], "9": [5100, 8200, 11000], "10": [10000, 16000, 21900], "11": [7900, 12700, 19500], "12": [6000, 9600, 13700], "13": [4400, 7000, 10800], "14": [8000, 12700, 21900], "15": [7000, 11300, 15400], "16": [3300, 5300, 7200], "17": [7400, 11800, 17300], "18": [7400, 11900, 15100], "19": [18800, 30000, 47700], "20": [80, 130, 155]}

EN = {
    "Yanındaki SANDIĞI eşleştirerek kır!": "Break the CRATE by matching next to it!",
}

if __name__ == "__main__":
    os.makedirs("levels", exist_ok=True)
    rows = [["keys", "tr", "en"]]
    for n in sorted(L):
        d = dict(L[n])
        lay = d.pop("layout")
        R, Cn = len(lay), max(len(r) for r in lay)
        lay = [r.ljust(Cn, "x") for r in lay]
        board, pieces = [], []
        cnt = {"box": 0, "jar": 0, "gold": 0}
        for y, row in enumerate(lay):
            b = p = ""
            for ch in row:
                if ch in COL:
                    b += "."; p += str(COL[ch])
                elif ch == ".":
                    b += "."; p += "-"
                else:
                    b += BOARD_CH[ch]; p += "."
                    if ch in "BD": cnt["box"] += 1
                    if ch == "V": cnt["jar"] += 1
                    if ch == "G": cnt["gold"] += 1
            board.append(b); pieces.append(p)
        out = {"name": f"Bölüm {n}", "moves": d.pop("moves"), "colors": d.pop("colors"),
               "board": board, "pieces": pieces}
        goals = {}
        if cnt["box"]: goals["box"] = cnt["box"]
        if cnt["jar"]: goals["jar"] = cnt["jar"]
        fk = d.pop("fog", None)
        if fk:
            fm = fog_mask(fk, lay)
            out["fog"] = ["".join(str(v) for v in r) for r in fm]
            goals["shadow"] = sum(map(sum, fm))
        if d.pop("gold_level", False):
            out["gold_level"] = True
            goals = {"gold": 0}
        out["goals"] = goals
        if "tutorial" in d:
            steps = []
            for j, st in enumerate(d.pop("tutorial"), 1):
                st = dict(st); k = f"TUT_{n:02d}_{j}"
                rows.append([k, st["text"], EN[st["text"]]]); st["text"] = k; steps.append(st)
            out["tutorial"] = steps
        out["stars"] = STARS[str(n)] if str(n) in STARS else STARS.get(n)
        out.update(d)
        with open(f"levels/level_{n:02d}.json", "w", encoding="utf-8") as f:
            json.dump(out, f, ensure_ascii=False, indent=1)
        print(n, R, "x", Cn, out["goals"], "hamle", out["moves"])
    with open("locale/levels.csv", "w", encoding="utf-8", newline="") as f:
        csv.writer(f).writerows(rows)
