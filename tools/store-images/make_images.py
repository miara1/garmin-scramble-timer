"""Obrazki do Connect IQ Store: okładka 500x500 i ekrany zegarka (vivoactive 5, 390x390).

Ekrany są odtworzone z kodu aplikacji (Layout.mc, MainView.mc, Ui.mc): te same pozycje
w procentach ekranu, kolory Garmina i szerokości czcionek zmierzone w symulatorze.
Czcionka to Roboto zamiast czcionek zegarka, więc wygląd jest bardzo zbliżony, ale nie
identyczny ze zrzutem z symulatora.

    python tools/store-images/make_images.py     ->  store/*.png
"""
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "store"
FONT = "C:/Windows/Fonts/Roboto-Regular.ttf"
SS = 4  # rysujemy w 4x większej skali i zmniejszamy (gładkie krawędzie)

# Kolory Garmina (Graphics.COLOR_*)
WHITE, BLACK = (255, 255, 255), (0, 0, 0)
LT_GRAY, DK_GRAY = (0xAA, 0xAA, 0xAA), (0x55, 0x55, 0x55)
ORANGE = (0xFF, 0x55, 0x00)

# Kolory kostki z ikony aplikacji
CUBE = ["#ffffff", "#e8312f", "#2f6fe8",
        "#f7d417", "#ffffff", "#f28a1e",
        "#2cb34a", "#2f6fe8", "#e8312f"]

# Czcionki zegarka zmierzone w symulatorze vivoactive 5:
# wysokość komórki, ascent i szerokość wzorcowego tekstu (do dobrania rozmiaru Roboto).
DEVICE_FONTS = {
    "xtiny": dict(height=32, ascent=25, probe="R U", width=42),
    "tiny": dict(height=41, ascent=32, probe="R U", width=51),
    "mild": dict(height=74, ascent=54, probe="12.34", width=130),
    "hot": dict(height=144, ascent=105, probe="12.34", width=253),
}
# Szerokości znaków scrambla w czcionce TINY (z symulatora), żeby zawijać linie jak zegarek.
TINY_GLYPHS = {"R": 21, "U": 22, "F": 19, "D": 22, "L": 18, "B": 21, "'": 6, "2": 19, " ": 8}


def font(name):
    spec = DEVICE_FONTS[name]
    size = 40
    for _ in range(3):  # dopasuj rozmiar do zmierzonej szerokości
        f = ImageFont.truetype(FONT, size * SS)
        size = size * spec["width"] * SS / f.getlength(spec["probe"])
    return ImageFont.truetype(FONT, round(size * SS)), spec


def pct(value, percent):
    return value * percent // 100


class Watch:
    """Ekran 390x390 rysowany w skali SS, w układzie współrzędnych zegarka."""

    def __init__(self, size=390):
        self.size = size
        self.img = Image.new("RGB", (size * SS, size * SS), BLACK)
        self.d = ImageDraw.Draw(self.img)

    def s(self, v):
        return v * SS

    # dc.drawText(x, y, font, text, JUSTIFY_CENTER | JUSTIFY_VCENTER)
    def text_vcenter(self, x, y, name, text, color):
        f, spec = font(name)
        baseline = y - spec["height"] / 2 + spec["ascent"]
        self.d.text((self.s(x), self.s(baseline)), text, font=f, fill=color, anchor="ms")

    # dc.drawText(x, y, font, text, JUSTIFY_CENTER): y to góra komórki
    def text_top(self, x, y, name, text, color):
        f, spec = font(name)
        self.d.text((self.s(x), self.s(y + spec["ascent"])), text, font=f, fill=color, anchor="ms")

    def finish(self, path):
        # okrągły ekran: poza kołem czarno
        mask = Image.new("L", self.img.size, 0)
        ImageDraw.Draw(mask).ellipse([0, 0, self.img.size[0] - 1, self.img.size[1] - 1], fill=255)
        out = Image.new("RGB", self.img.size, BLACK)
        out.paste(self.img, mask=mask)
        out = out.resize((self.size, self.size), Image.LANCZOS)
        out.save(path, optimize=True)
        return path


def wrap_tiny(scramble, max_width):
    def width(t):
        return sum(TINY_GLYPHS[c] for c in t)
    lines, line = [], ""
    for w in scramble.split():
        cand = w if not line else line + " " + w
        if line and width(cand) > max_width:
            lines.append(line)
            line = w
        else:
            line = cand
    if line:
        lines.append(line)
    return lines


def main_screen(scramble):
    w = h = 390
    cx = w // 2
    v = Watch()
    # scramble: Layout.timerScrambleBox()
    bx, by, bw, bh = pct(w, 16), pct(h, 12), pct(w, 68), pct(h, 33)
    lines = wrap_tiny(scramble, bw)
    line_h = DEVICE_FONTS["tiny"]["height"]
    assert len(lines) * line_h <= bh, "scramble musi mieścić się w czcionce TINY"
    y = by + (bh - line_h * len(lines)) // 2
    for i, line in enumerate(lines):
        v.text_top(cx, y + i * line_h, "tiny", line, WHITE)
    # ostatni czas, średnie
    v.text_vcenter(cx, pct(h, 55), "mild", "11.87", WHITE)
    v.text_vcenter(cx, pct(h, 67), "xtiny", "ao5 12.43    ao12 13.05", LT_GRAY)
    # rząd +2 / DNF / X: Ui.drawActions
    ay = pct(h, 77)
    bw2 = pct(w, 20) - 8
    bh2 = h * 17 // 200
    for i in range(3):
        x = pct(w, 30 + 20 * i)
        v.d.rounded_rectangle([v.s(x - bw2 / 2), v.s(ay - bh2 / 2), v.s(x + bw2 / 2), v.s(ay + bh2 / 2)],
                              radius=v.s(bh2 / 3), fill=DK_GRAY)
        if i == 2:
            s = bh2 / 5
            for a, b in (((x - s, ay - s), (x + s, ay + s)), ((x - s, ay + s), (x + s, ay - s))):
                v.d.line([v.s(a[0]), v.s(a[1]), v.s(b[0]), v.s(b[1])], fill=WHITE, width=v.s(3))
        else:
            v.text_vcenter(x, ay, "xtiny", "+2" if i == 0 else "DNF", WHITE)
    # strzałki prev / next
    s, y = pct(w, 5), pct(h, 88)
    px, nx = pct(w, 32), pct(w, 68)
    v.d.polygon([(v.s(px - s), v.s(y)), (v.s(px + s), v.s(y - s)), (v.s(px + s), v.s(y + s))], fill=WHITE)
    v.d.polygon([(v.s(nx + s), v.s(y)), (v.s(nx - s), v.s(y - s)), (v.s(nx - s), v.s(y + s))], fill=WHITE)
    return v.finish(OUT / "screen-main.png")


def inspection_screen():
    w = h = 390
    cx = w // 2
    v = Watch()
    v.text_vcenter(cx, pct(h, 24), "tiny", "Inspection", LT_GRAY)
    v.text_vcenter(cx, h // 2, "hot", "11", ORANGE)
    v.text_vcenter(cx, pct(h, 76), "xtiny", "Hold, then release", LT_GRAY)
    return v.finish(OUT / "screen-inspection.png")


def cover():
    size = 500
    img = Image.new("RGB", (size * SS, size * SS), (18, 18, 18))
    d = ImageDraw.Draw(img)
    c = size * SS / 2
    # pierścień jak tarcza timera: ciemny tor i zielony łuk
    r, stroke = 206 * SS, 14 * SS
    box = [c - r, c - r, c + r, c + r]
    d.ellipse(box, outline=(42, 42, 42), width=stroke)
    d.arc(box, start=-90, end=170, fill="#2cb34a", width=stroke)
    # ścianka kostki 3x3
    tile, gap = 74 * SS, 10 * SS
    total = 3 * tile + 2 * gap
    x0 = y0 = c - total / 2
    plate = 16 * SS
    d.rounded_rectangle([x0 - plate, y0 - plate, x0 + total + plate, y0 + total + plate],
                        radius=26 * SS, fill=(30, 30, 30))
    for i, color in enumerate(CUBE):
        x = x0 + (i % 3) * (tile + gap)
        y = y0 + (i // 3) * (tile + gap)
        d.rounded_rectangle([x, y, x + tile, y + tile], radius=12 * SS, fill=color)
    img = img.resize((size, size), Image.LANCZOS)
    path = OUT / "cover.png"
    img.save(path, optimize=True)
    return path


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    scramble = json.loads((ROOT / "resources/pool/pool_00.json").read_text(encoding="utf-8"))[0]
    for p in (cover(), main_screen(scramble), inspection_screen()):
        print(f"{p.relative_to(ROOT)}  {p.stat().st_size // 1024} KB")
