#!/usr/bin/env python3
"""
Generates crisp glossy cartoon 2D shop icons for the 6 NEW Shoe & Wing tiers
(SepatuPetir, SepatuNaga, SepatuDewa, SayapKupu, SayapJet, SayapDewa)
and installs them into assets/ui_textures/ AND Roblox Studio content/textures/boing/.
"""
import math
import shutil
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

PROJECT_DIR = Path("/home/pramudyanuar/roblox-games/boing-bounce-to-space")
OUT_DIR = PROJECT_DIR / "assets" / "ui_textures"
STUDIO_TEX_DIR = Path(
    "/home/pramudyanuar/.var/app/org.vinegarhq.Vinegar/data/vinegar/versions/"
    "version-f5b76192db064e09/content/textures/boing"
)
OUT_DIR.mkdir(parents=True, exist_ok=True)
STUDIO_TEX_DIR.mkdir(parents=True, exist_ok=True)

SIZE = 256


def make_bg(c_top, c_bot, glow_col):
    img = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for y in range(SIZE):
        t = y / (SIZE - 1)
        r = int(c_top[0] * (1 - t) + c_bot[0] * t)
        g = int(c_top[1] * (1 - t) + c_bot[1] * t)
        b = int(c_top[2] * (1 - t) + c_bot[2] * t)
        d.line([(0, y), (SIZE, y)], fill=(r, g, b, 255))
    # Radial center glow
    glow = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([32, 32, SIZE - 32, SIZE - 32], fill=(*glow_col, 130))
    glow = glow.filter(ImageFilter.GaussianBlur(28))
    img = Image.alpha_composite(img, glow)
    # Glossy top highlight arc
    gloss = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    gld = ImageDraw.Draw(gloss)
    gld.ellipse([18, -40, SIZE - 18, 118], fill=(255, 255, 255, 58))
    img = Image.alpha_composite(img, gloss)
    return img


def draw_boot_silhouette(d: ImageDraw.ImageDraw, body_col, sole_col, acc_col, outline=(24, 20, 48)):
    # Chunky high-top boot polygon
    boot = [(58, 66), (126, 66), (138, 128), (206, 146), (212, 182), (52, 182), (54, 120)]
    d.polygon(boot, fill=body_col, outline=outline)
    d.line(boot + [boot[0]], fill=outline, width=8)
    # Thick sole
    d.rounded_rectangle([46, 174, 218, 204], radius=14, fill=sole_col, outline=outline, width=7)
    # Collar & stripe
    d.rounded_rectangle([54, 58, 134, 82], radius=10, fill=acc_col, outline=outline, width=6)
    d.polygon([(74, 146), (176, 152), (172, 168), (70, 162)], fill=acc_col)


def save_icon(name: str, img: Image.Image):
    p = OUT_DIR / f"{name}.png"
    img.save(p)
    shutil.copy2(p, STUDIO_TEX_DIR / p.name)
    print(f"[ICON] Saved {p.name}")


def build_icons():
    # 1. SepatuPetir (Volt-Striker Electric Boot!)
    img = make_bg((26, 36, 92), (16, 18, 48), (64, 232, 255))
    d = ImageDraw.Draw(img)
    draw_boot_silhouette(d, (54, 72, 168), (44, 240, 255), (255, 238, 56))
    # Bright zigzag lightning bolt overlay
    bolt = [(150, 42), (112, 110), (144, 110), (108, 174), (178, 96), (142, 96)]
    d.polygon(bolt, fill=(255, 242, 68), outline=(24, 20, 48))
    d.line(bolt + [bolt[0]], fill=(24, 20, 48), width=5)
    save_icon("icon_shoe_petir", img)

    # 2. SepatuNaga (Crimson Dragon-Claw Boot!)
    img = make_bg((96, 18, 36), (36, 12, 28), (255, 118, 36))
    d = ImageDraw.Draw(img)
    draw_boot_silhouette(d, (218, 36, 58), (255, 112, 32), (255, 204, 56))
    # 3 Sharp ivory/gold dragon claws at toe!
    for dy in (-14, 0, 14):
        claw = [(198, 158 + dy), (236, 150 + dy), (206, 176 + dy)]
        d.polygon(claw, fill=(255, 242, 205), outline=(24, 20, 48))
    save_icon("icon_shoe_naga", img)

    # 3. SepatuDewa (Divine Seraphim Golden Boot!)
    img = make_bg((74, 48, 128), (32, 24, 68), (255, 224, 96))
    d = ImageDraw.Draw(img)
    draw_boot_silhouette(d, (255, 250, 236), (92, 248, 255), (255, 208, 62))
    # Mini angel wing sweeping off ankle + golden halo
    wing = [(82, 92), (26, 46), (44, 112), (24, 126), (78, 134)]
    d.polygon(wing, fill=(255, 224, 92), outline=(24, 20, 48))
    d.line(wing + [wing[0]], fill=(24, 20, 48), width=5)
    d.ellipse([66, 26, 144, 50], outline=(255, 236, 112), width=7)
    save_icon("icon_shoe_dewa", img)

    # 4. SayapKupu (Crystal Monarch Butterfly Wings!)
    img = make_bg((64, 22, 98), (28, 16, 56), (255, 96, 182))
    d = ImageDraw.Draw(img)
    for sx in (-1, 1):
        cx = 128
        # Upper wing
        u = [(cx, 126), (cx + sx * 96, 52), (cx + sx * 104, 126), (cx + sx * 42, 142)]
        d.polygon(u, fill=(255, 92, 168), outline=(28, 20, 56))
        d.line(u + [u[0]], fill=(28, 20, 56), width=7)
        # Lower wing
        lw = [(cx, 138), (cx + sx * 76, 142), (cx + sx * 64, 212), (cx + sx * 18, 182)]
        d.polygon(lw, fill=(255, 208, 68), outline=(28, 20, 56))
        d.line(lw + [lw[0]], fill=(28, 20, 56), width=7)
        d.ellipse([cx + sx * 56 - 16, 86, cx + sx * 56 + 16, 118], fill=(72, 240, 255), outline=(28, 20, 56), width=4)
    d.rounded_rectangle([118, 92, 138, 178], radius=9, fill=(42, 30, 82), outline=(255, 215, 72), width=4)
    save_icon("icon_wing_kupu", img)

    # 5. SayapJet (Cyber Mecha Aero Jet-Wings!)
    img = make_bg((20, 42, 86), (14, 20, 46), (52, 244, 255))
    d = ImageDraw.Draw(img)
    for sx in (-1, 1):
        cx = 128
        w = [(cx, 112), (cx + sx * 106, 62), (cx + sx * 92, 132), (cx + sx * 22, 148)]
        d.polygon(w, fill=(214, 226, 245), outline=(24, 28, 56))
        d.line(w + [w[0]], fill=(24, 28, 56), width=7)
        # Cyan glowing strip + thruster flame
        d.line([(cx + sx * 20, 118), (cx + sx * 92, 84)], fill=(50, 244, 255), width=9)
        fl = [(cx + sx * 32, 148), (cx + sx * 54, 148), (cx + sx * 44, 218)]
        d.polygon(fl, fill=(50, 244, 255))
    d.rounded_rectangle([108, 86, 148, 168], radius=12, fill=(36, 44, 86), outline=(50, 244, 255), width=5)
    save_icon("icon_wing_jet", img)

    # 6. SayapDewa (6-Winged Golden Celestial Archangel Wings + Halo!)
    img = make_bg((86, 48, 142), (34, 22, 68), (255, 224, 96))
    d = ImageDraw.Draw(img)
    # Golden Halo behind top
    d.ellipse([74, 24, 182, 66], outline=(255, 232, 92), width=10)
    for sx in (-1, 1):
        cx = 128
        for idx, (y0, reach, col) in enumerate([(88, 108, (255, 252, 240)), (128, 96, (255, 210, 62)), (164, 78, (104, 248, 255))]):
            wing = [(cx, y0 + 18), (cx + sx * reach, y0 - 26), (cx + sx * (reach - 14), y0 + 22), (cx + sx * 16, y0 + 36)]
            d.polygon(wing, fill=col, outline=(30, 24, 58))
            d.line(wing + [wing[0]], fill=(30, 24, 58), width=5)
    d.regular_polygon((128, 134, 22), 6, fill=(104, 248, 255), outline=(255, 210, 62))
    save_icon("icon_wing_dewa", img)


if __name__ == "__main__":
    build_icons()
