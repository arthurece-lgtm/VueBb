"""Prototype Python du modèle de vision de bébé de VueBb.

Mêmes formules que Packages/VueBbCore/Sources/VueBbCore/BabyVisionModel.swift.
Sert à (1) vérifier les valeurs numériques du README, (2) produire des planches de
référence visuelles pour calibrer le rendu sur appareil.

Usage :  python3 baby_vision_proto.py [intensité=3] [champ_côté_court_deg=38] [dossier_sortie=.]
Dépendances : numpy non requis, Pillow requis.
"""
import math
import os
import sys

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont

# --- Modèle (statuts S/H : voir README) -------------------------------------------------------
ACUITY_BIRTH = 1 / 30          # S : « environ 1/30e de celle d'un adulte »
ACUITY_12M = 1.0               # H : « se rapproche de celle d'un adulte »
ADULT_CPD = 30.0               # 20/20 = 30 cycles par degré
K = math.sqrt(math.log(10) / (2 * math.pi ** 2))   # H : σ = K / f_c  (≈ 0,3415)
SAT_KEYS = [(0, 0.10), (1, 0.20), (2, 0.30), (3, 0.55), (4, 0.70), (5, 0.85), (6, 0.92), (12, 1.0)]  # H


def acuity(months):
    t = max(0, min(12, months)) / 12
    return ACUITY_BIRTH * (ACUITY_12M / ACUITY_BIRTH) ** t


def saturation(months):
    months = max(0, min(12, months))
    for (a, sa), (b, sb) in zip(SAT_KEYS, SAT_KEYS[1:]):
        if months <= b:
            return sa + (sb - sa) * (months - a) / (b - a)
    return 1.0


def sigma_degrees(a):
    return K / (ADULT_CPD * a)


# --- Scène synthétique ------------------------------------------------------------------------
def scene(w=540, h=720):
    im = Image.new("RGB", (w, h), (214, 206, 190))
    d = ImageDraw.Draw(im)
    for y in range(h):
        c = int(200 + 30 * y / h)
        d.line([(0, y), (w, y)], fill=(c, c - 8, c - 24))
    d.rectangle([0, int(h * .72), w, h], fill=(150, 110, 80))
    for x in range(0, w, 36):
        d.line([(x, int(h * .72)), (x - 60, h)], fill=(120, 85, 60), width=3)
    cx, cy, r = w // 2, int(h * .30), 110                     # visage
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(236, 185, 150), outline=(120, 70, 50), width=4)
    for ex in (-42, 42):
        d.ellipse([cx + ex - 20, cy - 44, cx + ex + 20, cy - 16], fill=(255, 255, 255), outline=(60, 40, 30), width=3)
        d.ellipse([cx + ex - 8, cy - 38, cx + ex + 8, cy - 22], fill=(40, 70, 120))
    d.arc([cx - 55, cy + 5, cx + 55, cy + 70], 20, 160, fill=(170, 40, 50), width=8)
    d.ellipse([40, 430, 170, 560], fill=(220, 30, 35))        # primaires
    d.rectangle([200, 440, 320, 560], fill=(30, 60, 210))
    d.polygon([(380, 560), (450, 430), (520, 560)], fill=(30, 170, 60))
    d.ellipse([60, 590, 150, 680], fill=(250, 210, 30))       # secondaires
    d.rectangle([210, 600, 300, 690], fill=(240, 130, 30))
    d.ellipse([350, 600, 440, 690], fill=(150, 60, 170))
    d.rectangle([450, 600, 520, 690], fill=(240, 140, 180))
    for i in range(10):                                       # détails fins
        for j in range(4):
            if (i + j) % 2 == 0:
                d.rectangle([20 + i * 12, 330 + j * 12, 32 + i * 12, 342 + j * 12], fill=(0, 0, 0))
    try:
        font = ImageFont.load_default(size=22)
    except TypeError:
        font = ImageFont.load_default()
    d.text((300, 345), "Bonjour bebe", fill=(0, 0, 0), font=font)
    for k in range(8):
        d.line([(300, 385 + k * 6), (500, 385 + k * 6)], fill=(0, 0, 0), width=1 if k % 2 else 2)
    return im


def baby_view(im, months, fov_short_deg, intensity=1.0, work_w=720):
    w, h = im.size
    big = im.resize((work_w, int(h * work_w / w)), Image.BILINEAR)
    sigma_px = sigma_degrees(acuity(months)) * (work_w / fov_short_deg) * intensity
    out = big.filter(ImageFilter.GaussianBlur(sigma_px)) if sigma_px > 0.05 else big
    return ImageEnhance.Color(out).enhance(saturation(months)), sigma_px


def main():
    intensity = float(sys.argv[1]) if len(sys.argv) > 1 else 3.0
    fov = float(sys.argv[2]) if len(sys.argv) > 2 else 38.0
    out_dir = sys.argv[3] if len(sys.argv) > 3 else "."
    base = scene()
    ages = [0, 1, 2, 3, 4, 6, 9, 12]
    tiles = []
    for m in ages:
        tile, sigma_px = baby_view(base, m, fov, intensity)
        tile = tile.resize((270, 360), Image.LANCZOS)
        d = ImageDraw.Draw(tile)
        d.rectangle([0, 0, 270, 22], fill=(0, 0, 0))
        d.text((4, 4), f"{m} mois A={acuity(m):.3f} (20/{20 / acuity(m):.0f}) s={sigma_px:.1f}px sat={saturation(m):.2f}",
               fill=(255, 255, 255))
        tiles.append(tile)
        print(f"{m:>2} mois  acuité={acuity(m):.4f}  snellen=20/{20 / acuity(m):.0f}  "
              f"sigma={sigma_degrees(acuity(m)):.3f}°  sat={saturation(m):.2f}  sigma_px(720px)={sigma_px:.1f}")
    sheet = Image.new("RGB", (270 * 4, 360 * 2))
    for i, tile in enumerate(tiles):
        sheet.paste(tile, ((i % 4) * 270, (i // 4) * 360))
    path = os.path.join(out_dir, f"proto_intensity_x{intensity:g}.png")
    sheet.save(path)
    print("→", path)


if __name__ == "__main__":
    main()
