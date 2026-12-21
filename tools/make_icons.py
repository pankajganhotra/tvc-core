"""Flat TVC-style app icons: gradient background + white glyph.

python3 tools/make_icons.py <slug> <flutter app dir>
Writes apps/<slug>/icon.png (512, Play) and the app's Android launcher icons
(legacy mipmaps + adaptive foreground/background for API 26+).
"""
import math, os, sys
from PIL import Image, ImageDraw

S = 1024  # draw size; downsampled for anti-aliasing
STYLES = {
    "platewise": {"c1": (46, 160, 110), "c2": (22, 101, 72), "glyph": "plate"},
    "hisaab": {"c1": (46, 98, 232), "c2": (22, 52, 160), "glyph": "rupee"},
    "lifafa": {"c1": (226, 83, 61), "c2": (164, 30, 58), "glyph": "envelope"},
}

def gradient(size, c1, c2):
    img = Image.new("RGB", (size, size))
    px = img.load()
    for y in range(size):
        for x in range(size):
            t = (x + y) / (2 * (size - 1))
            px[x, y] = tuple(round(a + (b - a) * t) for a, b in zip(c1, c2))
    return img

def leaf(g, cx, cy, length, angle_deg, fill):
    """Symmetric leaf: the overlap of two circles, rotated, pasted onto g centred at (cx, cy)."""
    L = round(length)
    half = L / 2
    R = L * 0.75  # circle radius; offset so the overlap is L long
    off = math.sqrt(R * R - half * half)
    a = Image.new("L", (L, L), 0)
    b = Image.new("L", (L, L), 0)
    ImageDraw.Draw(a).ellipse([half - R, half - off - R, half + R, half - off + R], fill=255)
    ImageDraw.Draw(b).ellipse([half - R, half + off - R, half + R, half + off + R], fill=255)
    from PIL import ImageChops
    mask = ImageChops.multiply(a, b)
    piece = Image.new("RGBA", (L, L), fill + (255,))
    piece.putalpha(mask)
    ImageDraw.Draw(piece).line([L * 0.12, half, L * 0.88, half], fill="white", width=max(2, round(L * 0.045)))
    piece = piece.rotate(angle_deg, resample=Image.BICUBIC, expand=True)
    g.alpha_composite(piece, (round(cx - piece.width / 2), round(cy - piece.height / 2)))

def glyph(kind, accent):
    """White glyph on transparent, S x S, centred, about 62% of the canvas."""
    g = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(g)
    c = S / 2
    if kind == "plate":
        r1, w = S * 0.31, S * 0.045
        d.ellipse([c - r1, c - r1, c + r1, c + r1], outline="white", width=round(w))
        r2 = S * 0.215
        d.ellipse([c - r2, c - r2, c + r2, c + r2], fill="white")
        leaf(g, c, c, S * 0.30, 45, accent)
    elif kind == "rupee":
        from PIL import ImageFont
        r = S * 0.31
        d.ellipse([c - r, c - r, c + r, c + r], outline="white", width=round(S * 0.045))
        f = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", round(S * 0.40))
        d.text((c, c), "\u20b9", font=f, fill="white", anchor="mm")
    else:
        w, h = S * 0.56, S * 0.40
        x0, y0 = c - w / 2, c - h / 2 + S * 0.02
        d.rounded_rectangle([x0, y0, x0 + w, y0 + h], radius=S * 0.04, fill="white")
        lw = round(S * 0.022)
        d.line([x0 + S * 0.03, y0 + S * 0.03, c, y0 + h * 0.58, x0 + w - S * 0.03, y0 + S * 0.03], fill=accent, width=lw, joint="curve")
        r = S * 0.065
        sy = y0 + h * 0.58
        d.ellipse([c - r, sy - r, c + r, sy + r], fill=(246, 195, 67), outline="white", width=round(S * 0.012))
    return g

def store_icon(st):
    bg = gradient(S, st["c1"], st["c2"]).convert("RGBA")
    bg.alpha_composite(glyph(st["glyph"], st["c2"]))
    return bg.resize((512, 512), Image.LANCZOS)

DENSITIES = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}

def android(st, res):
    big = store_icon(st).resize((S, S), Image.LANCZOS)
    g = glyph(st["glyph"], st["c2"])
    for name, k in DENSITIES.items():
        d = os.path.join(res, f"mipmap-{name}")
        os.makedirs(d, exist_ok=True)
        big.resize((round(48 * k),) * 2, Image.LANCZOS).save(os.path.join(d, "ic_launcher.png"))
        # Adaptive foreground: 108 dp canvas, glyph kept inside the 66 dp safe zone.
        fg = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        inner = g.resize((round(S * 0.70),) * 2, Image.LANCZOS)
        fg.alpha_composite(inner, ((S - inner.width) // 2,) * 2)
        fg.resize((round(108 * k),) * 2, Image.LANCZOS).save(os.path.join(d, "ic_launcher_foreground.png"))
    a = os.path.join(res, "mipmap-anydpi-v26")
    os.makedirs(a, exist_ok=True)
    open(os.path.join(a, "ic_launcher.xml"), "w").write(
        '<?xml version="1.0" encoding="utf-8"?>\n<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@drawable/ic_launcher_background"/>\n'
        '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n</adaptive-icon>\n')
    dr = os.path.join(res, "drawable")
    os.makedirs(dr, exist_ok=True)
    hx = lambda c: "#%02X%02X%02X" % c
    open(os.path.join(dr, "ic_launcher_background.xml"), "w").write(
        '<?xml version="1.0" encoding="utf-8"?>\n<shape xmlns:android="http://schemas.android.com/apk/res/android">\n'
        f'    <gradient android:angle="315" android:startColor="{hx(st["c1"])}" android:endColor="{hx(st["c2"])}"/>\n</shape>\n')

if __name__ == "__main__":
    slug, app = sys.argv[1], sys.argv[2]
    st = STYLES[slug]
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    store_icon(st).save(os.path.join(root, "apps", slug, "icon.png"))
    android(st, os.path.join(app, "android/app/src/main/res"))
    print(f"{slug}: apps/{slug}/icon.png + launcher icons in {app}")
