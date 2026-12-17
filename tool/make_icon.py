"""Génère l'icône « Mes listes » (valise + coches) pour Android."""
import os
import sys
from PIL import Image, ImageDraw

OUT = sys.argv[1]
S = 1024  # dessin en haute résolution puis réduction
TEAL = (0, 121, 107)
TEAL_DARK = (0, 77, 64)
WHITE = (255, 255, 255)
AMBER = (255, 193, 7)


def foreground(size_px):
    """Motif centré dans la zone sûre (66 % du carré) d'une icône adaptative."""
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Feuille de liste
    x0, y0, x1, y1 = 330, 290, 694, 760
    d.rounded_rectangle((x0, y0, x1, y1), radius=40, fill=WHITE)
    # Pince en haut
    d.rounded_rectangle((440, 250, 584, 320), radius=24, fill=AMBER)
    # Trois lignes : case cochée + trait
    for k, y in enumerate((400, 520, 640)):
        d.rounded_rectangle((372, y - 34, 440, y + 34), radius=12,
                            outline=TEAL, width=12)
        if k < 2:
            d.line((384, y, 402, y + 20, 432, y - 22), fill=TEAL, width=16,
                   joint="curve")
        d.rounded_rectangle((470, y - 12, 650, y + 12), radius=12,
                            fill=(176, 190, 197))
    return img.resize((size_px, size_px), Image.LANCZOS)


def legacy(size_px):
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((40, 40, S - 40, S - 40), radius=220, fill=TEAL)
    d.rounded_rectangle((40, S // 2, S - 40, S - 40), radius=220,
                        fill=TEAL_DARK)
    d.rectangle((40, S // 2, S - 40, S // 2 + 240), fill=TEAL_DARK)
    fg = foreground(S)
    # Agrandir un peu le motif pour l'icône classique
    fg = fg.resize((int(S * 1.25), int(S * 1.25)), Image.LANCZOS)
    off = (S - fg.width) // 2
    img.alpha_composite(fg, (off, off))
    return img.resize((size_px, size_px), Image.LANCZOS)


DENS = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}
for name, f in DENS.items():
    folder = os.path.join(OUT, f"mipmap-{name}")
    os.makedirs(folder, exist_ok=True)
    legacy(int(48 * f)).save(os.path.join(folder, "ic_launcher.png"))
    foreground(int(108 * f)).save(
        os.path.join(folder, "ic_launcher_foreground.png"))

any_dpi = os.path.join(OUT, "mipmap-anydpi-v26")
os.makedirs(any_dpi, exist_ok=True)
with open(os.path.join(any_dpi, "ic_launcher.xml"), "w") as fh:
    fh.write('<?xml version="1.0" encoding="utf-8"?>\n'
             '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
             '    <background android:drawable="@color/ic_launcher_background"/>\n'
             '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n'
             '    <monochrome android:drawable="@mipmap/ic_launcher_foreground"/>\n'
             '</adaptive-icon>\n')
values = os.path.join(OUT, "values")
os.makedirs(values, exist_ok=True)
with open(os.path.join(values, "ic_launcher_background.xml"), "w") as fh:
    fh.write('<?xml version="1.0" encoding="utf-8"?>\n<resources>\n'
             '    <color name="ic_launcher_background">#00796B</color>\n'
             '</resources>\n')
legacy(512).save(os.path.join(OUT, "..", "apercu_icone.png"))
print("icônes générées")
