#!/usr/bin/env python3
"""
Generates 20 Glossy Stylized Cartoon 512x512 Transparent PNGs matching the
BOING! Bed to Space Art Direction & Asset Production Bible:
  - 6 Bed Tier Shop Icons (3D chunky isometric/front-angle style)
  - 5 Shoe Tier Shop Icons
  - 5 Wing Tier Shop Icons
  - 4 Circular Ending Badge Stickers
Installs directly into assets/ and Vinegar Roblox Studio content/textures/boing/.
"""

import shutil
import subprocess
from pathlib import Path

ASSETS_DIR = Path("/home/pramudyanuar/roblox-games/boing-bounce-to-space/assets")
SVG_DIR = ASSETS_DIR / "svg"
STUDIO_TEX_DIR = Path(
    "/home/pramudyanuar/.var/app/org.vinegarhq.Vinegar/data/vinegar/versions/version-f5b76192db064e09/content/textures/boing"
)
OUTLINE = "#1E1B3A"


def render(name: str, svg: str) -> None:
    svg_p = SVG_DIR / f"{name}.svg"
    png_p = ASSETS_DIR / f"{name}.png"
    svg_p.write_text(svg.strip(), encoding="utf-8")
    subprocess.run(["rsvg-convert", "-w", "512", "-h", "512", str(svg_p), "-o", str(png_p)], check=True)
    shutil.copy2(png_p, STUDIO_TEX_DIR / f"{name}.png")


# =============================================================================
# 1. 6 TIER KASUR (Chunky 3D-Style Cartoon Bed Illustrations!)
# =============================================================================
render("shop_bed_kapuk", f"""
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512">
  <g stroke="{OUTLINE}" stroke-width="14" stroke-linejoin="round">
    <!-- Wooden Legs & Base -->
    <rect x="76" y="340" width="40" height="82" rx="14" fill="#B8763C"/>
    <rect x="396" y="340" width="40" height="82" rx="14" fill="#B8763C"/>
    <rect x="58" y="302" width="396" height="62" rx="22" fill="#D99B52"/>
    <!-- Headboard -->
    <rect x="74" y="135" width="364" height="90" rx="28" fill="#C48344"/>
    <!-- Puffy Striped Mattress -->
    <rect x="52" y="218" width="408" height="106" rx="42" fill="#FFF5E4"/>
    <!-- Sky Blue Stripes -->
    <rect x="128" y="226" width="36" height="90" fill="#4DA6FF" stroke="none" opacity="0.5"/>
    <rect x="238" y="226" width="36" height="90" fill="#4DA6FF" stroke="none" opacity="0.5"/>
    <rect x="348" y="226" width="36" height="90" fill="#4DA6FF" stroke="none" opacity="0.5"/>
    <rect x="52" y="218" width="408" height="106" rx="42" fill="none" stroke="{OUTLINE}" stroke-width="14"/>
    <!-- Puffy Pillow -->
    <rect x="132" y="162" width="248" height="68" rx="34" fill="#FFFFFF"/>
  </g>
</svg>
""")

render("shop_bed_springbed", f"""
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512">
  <g stroke="{OUTLINE}" stroke-width="14" stroke-linejoin="round">
    <!-- Gold Base Platform -->
    <rect x="58" y="356" width="396" height="58" rx="22" fill="#FFB830"/>
    <!-- Row of 4 Shiny Gold Coiled Springs -->
    <g fill="none" stroke-linecap="round">
      <path d="M108,298 L142,315 L108,332 L142,349" stroke="{OUTLINE}" stroke-width="26"/>
      <path d="M108,298 L142,315 L108,332 L142,349" stroke="#FFD75E" stroke-width="12"/>
      <path d="M198,298 L232,315 L198,332 L232,349" stroke="{OUTLINE}" stroke-width="26"/>
      <path d="M198,298 L232,315 L198,332 L232,349" stroke="#FFD75E" stroke-width="12"/>
      <path d="M288,298 L322,315 L288,332 L322,349" stroke="{OUTLINE}" stroke-width="26"/>
      <path d="M288,298 L322,315 L288,332 L322,349" stroke="#FFD75E" stroke-width="12"/>
      <path d="M378,298 L412,315 L378,332 L412,349" stroke="{OUTLINE}" stroke-width="26"/>
      <path d="M378,298 L412,315 L378,332 L412,349" stroke="#FFD75E" stroke-width="12"/>
    </g>
    <!-- Luxury Quilted Cream Top -->
    <rect x="48" y="182" width="416" height="122" rx="46" fill="#FFF5E4"/>
    <rect x="48" y="256" width="416" height="48" rx="22" fill="#FFB830"/>
    <!-- Gold Crown Star -->
    <polygon points="256,110 278,156 328,164 292,198 300,248 256,224 212,248 220,198 184,164 234,156" fill="#FFB830"/>
  </g>
</svg>
""")

render("shop_bed_sirkus", f"""
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512">
  <g stroke="{OUTLINE}" stroke-width="14" stroke-linejoin="round">
    <!-- Gold Corner Posts -->
    <rect x="78" y="150" width="28" height="150" rx="12" fill="#FFB830"/>
    <rect x="406" y="150" width="28" height="150" rx="12" fill="#FFB830"/>
    <circle cx="92" cy="142" r="24" fill="#FFD75E"/>
    <circle cx="420" cy="142" r="24" fill="#FFD75E"/>
    <!-- Red/Yellow Circus Base Drum -->
    <path d="M64,270 L448,270 L432,395 C432,425 80,425 80,395 Z" fill="#FF5757"/>
    <rect x="148" y="275" width="48" height="130" fill="#FFB830" stroke="none"/>
    <rect x="316" y="275" width="48" height="130" fill="#FFB830" stroke="none"/>
    <path d="M64,270 L448,270 L432,395 C432,425 80,425 80,395 Z" fill="none" stroke="{OUTLINE}" stroke-width="14"/>
    <!-- Round Trampoline Top -->
    <ellipse cx="256" cy="264" rx="200" ry="62" fill="#2A4EA8"/>
    <ellipse cx="256" cy="264" rx="125" ry="34" fill="#FFB830"/>
    <ellipse cx="256" cy="264" rx="58" ry="16" fill="#FF5757"/>
  </g>
</svg>
""")

render("shop_bed_hidrolik", f"""
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512">
  <g stroke="{OUTLINE}" stroke-width="14" stroke-linejoin="round">
    <!-- Heavy Steel Base with Hazard Stripes -->
    <rect x="52" y="346" width="408" height="72" rx="20" fill="#4E586B"/>
    <rect x="86" y="362" width="54" height="40" rx="8" fill="#FFB830"/>
    <rect x="229" y="362" width="54" height="40" rx="8" fill="#FFB830"/>
    <rect x="372" y="362" width="54" height="40" rx="8" fill="#FFB830"/>
    <!-- Twin Hydraulic Pistons -->
    <rect x="116" y="240" width="56" height="114" rx="12" fill="#FFB830"/>
    <rect x="340" y="240" width="56" height="114" rx="12" fill="#FFB830"/>
    <rect x="222" y="250" width="68" height="104" rx="14" fill="#9AA8BD"/>
    <!-- Thick Industrial Steel Top -->
    <rect x="44" y="168" width="424" height="88" rx="26" fill="#6F7D94"/>
    <rect x="86" y="186" width="340" height="42" rx="14" fill="#323947"/>
  </g>
</svg>
""")

render("shop_bed_awan", f"""
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512">
  <g stroke="{OUTLINE}" stroke-width="14" stroke-linejoin="round">
    <!-- Glowing Crystal Base -->
    <rect x="86" y="362" width="340" height="52" rx="24" fill="#4DA6FF"/>
    <!-- Neon Lightning Coils -->
    <polygon points="150,290 120,336 154,336 136,374 186,320 154,320" fill="#7CF4FF"/>
    <polygon points="362,290 332,336 366,336 348,374 398,320 366,320" fill="#7CF4FF"/>
    <!-- Fluffy Cloud Mattress -->
    <circle cx="132" cy="246" r="68" fill="#FFFFFF"/>
    <circle cx="380" cy="246" r="68" fill="#FFFFFF"/>
    <circle cx="204" cy="212" r="78" fill="#FFFFFF"/>
    <circle cx="308" cy="212" r="78" fill="#FFFFFF"/>
    <rect x="122" y="226" width="268" height="88" rx="40" fill="#E6F4FF" stroke="none"/>
    <!-- Big Gold Lightning Emblem -->
    <polygon points="274,158 214,254 256,254 236,332 308,232 266,232" fill="#FFB830"/>
  </g>
</svg>
""")

render("shop_bed_portal", f"""
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512">
  <defs>
    <radialGradient id="pVortex" cx="50%" cy="50%" r="50%">
      <stop offset="0%" stop-color="#FFFFFF"/>
      <stop offset="35%" stop-color="#FF4FD8"/>
      <stop offset="75%" stop-color="#7C4DFF"/>
      <stop offset="100%" stop-color="#1E0B4A"/>
    </radialGradient>
  </defs>
  <g stroke="{OUTLINE}" stroke-width="14" stroke-linejoin="round">
    <!-- Floating Anti-Gravity Energy Ring -->
    <ellipse cx="256" cy="382" rx="158" ry="34" fill="none" stroke="#7CF4FF" stroke-width="18"/>
    <!-- Futuristic Dark Metal Ring Base -->
    <ellipse cx="256" cy="280" rx="206" ry="86" fill="#251D3A"/>
    <!-- Glowing Galaxy Vortex Top -->
    <ellipse cx="256" cy="268" rx="164" ry="62" fill="url(#pVortex)"/>
    <!-- Orbiting Mini Planets -->
    <circle cx="96" cy="176" r="30" fill="#FFB830"/>
    <circle cx="418" cy="188" r="24" fill="#53F6C8"/>
    <circle cx="256" cy="134" r="20" fill="#FF4FD8"/>
  </g>
</svg>
""")

# =============================================================================
# 2. 5 TIER SEPATU (Glossy Cartoon Sneakers!)
# =============================================================================
def make_shoe_svg(main_col: str, accent_col: str, sole_col: str, extra: str = "") -> str:
    return f"""
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512">
  <g stroke="{OUTLINE}" stroke-width="16" stroke-linejoin="round">
    <!-- Chunky Sneaker Body -->
    <path d="M92,164 L224,164 L268,248 L412,268 C446,274 458,314 446,356 L78,356 C62,318 68,224 92,164 Z" fill="{main_col}"/>
    <!-- Glossy Side Stripe -->
    <path d="M168,262 L322,292 L308,332 L152,302 Z" fill="{accent_col}"/>
    <!-- Thick Bouncy Sole -->
    <rect x="64" y="346" width="392" height="62" rx="28" fill="{sole_col}"/>
    <!-- Laces -->
    <line x1="224" y1="200" x2="262" y2="188" stroke="#FFF5E4" stroke-width="16" stroke-linecap="round"/>
    <line x1="248" y1="232" x2="286" y2="220" stroke="#FFF5E4" stroke-width="16" stroke-linecap="round"/>
    {extra}
  </g>
</svg>
"""

render("shop_shoe_sandal", f"""
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512">
  <g stroke="{OUTLINE}" stroke-width="16" stroke-linejoin="round">
    <rect x="64" y="316" width="384" height="72" rx="34" fill="#FFF5E4"/>
    <rect x="64" y="352" width="384" height="36" rx="18" fill="#4DA6FF"/>
    <path d="M165,316 C185,205 310,205 358,316" fill="none" stroke="#FF5757" stroke-width="34" stroke-linecap="round"/>
    <path d="M165,316 C185,205 310,205 358,316" fill="none" stroke="{OUTLINE}" stroke-width="8" stroke-linecap="round"/>
  </g>
</svg>
""")
render("shop_shoe_olahraga", make_shoe_svg("#4DA6FF", "#FFF5E4", "#FFF5E4"))
render("shop_shoe_per", make_shoe_svg("#FFB830", "#FF5757", "#FFF5E4",
    '<path d="M140,410 L190,432 L140,454 L190,474" fill="none" stroke="#FFB830" stroke-width="18" stroke-linecap="round"/>'
    '<path d="M320,410 L370,432 L320,454 L370,474" fill="none" stroke="#FFB830" stroke-width="18" stroke-linecap="round"/>'
))
render("shop_shoe_roket", make_shoe_svg("#FF5757", "#FFB830", "#FFF5E4",
    '<polygon points="74,256 26,288 74,322" fill="#FFB830"/>'
    '<polygon points="108,162 152,110 184,162" fill="#FFB830"/>'
))
render("shop_shoe_kosmik", make_shoe_svg("#7C4DFF", "#53F6C8", "#FFD75E",
    '<circle cx="145" cy="128" r="18" fill="#FFD75E"/><circle cx="385" cy="186" r="14" fill="#7CF4FF"/>'
))

# =============================================================================
# 3. 5 TIER SAYAP (Glossy Cartoon Wings!)
# =============================================================================
def make_wings_svg(col1: str, col2: str, center_col: str) -> str:
    return f"""
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512">
  <g stroke="{OUTLINE}" stroke-width="16" stroke-linejoin="round">
    <!-- Left Wing -->
    <path d="M236,270 C180,150 62,120 44,195 C32,245 78,295 110,308 C82,340 102,386 156,374 C196,364 224,332 236,304 Z" fill="{col1}"/>
    <path d="M220,274 C178,200 104,185 94,230 C88,258 122,292 162,306 Z" fill="{col2}"/>
    <!-- Right Wing -->
    <path d="M276,270 C332,150 450,120 468,195 C480,245 434,295 402,308 C430,340 410,386 356,374 C316,364 288,332 276,304 Z" fill="{col1}"/>
    <path d="M292,274 C334,200 408,185 418,230 C424,258 390,292 350,306 Z" fill="{col2}"/>
    <!-- Center Emblem -->
    <circle cx="256" cy="280" r="42" fill="{center_col}"/>
  </g>
</svg>
"""

render("shop_wing_none", f"""
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512">
  <circle cx="256" cy="256" r="165" fill="#E2E8F0" stroke="{OUTLINE}" stroke-width="18"/>
  <line x1="150" y1="150" x2="362" y2="362" stroke="#FF5757" stroke-width="30" stroke-linecap="round"/>
</svg>
""")
render("shop_wing_kertas", make_wings_svg("#FFF5E4", "#D8E8F8", "#4DA6FF"))
render("shop_wing_malaikat", make_wings_svg("#FFFFFF", "#FFE899", "#FFB830"))
render("shop_wing_naga", make_wings_svg("#FF5757", "#FFB830", "#FFD75E"))
render("shop_wing_galaksi", make_wings_svg("#7C4DFF", "#FF4FD8", "#7CF4FF"))

# =============================================================================
# 4. 4 STIKER BADGE ENDING (Circular Glossy Cartoon Stickers 512x512!)
# =============================================================================
def make_ending_sticker(bg_col: str, rim_col: str, inner_art: str) -> str:
    return f"""
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512">
  <circle cx="256" cy="256" r="224" fill="{rim_col}" stroke="{OUTLINE}" stroke-width="20"/>
  <circle cx="256" cy="256" r="186" fill="{bg_col}" stroke="{OUTLINE}" stroke-width="14"/>
  {inner_art}
</svg>
"""

render("ending_mager", make_ending_sticker("#4DA6FF", "#FFF5E4", f"""
  <!-- Pillow + Zzz Sleeping Icon -->
  <rect x="128" y="258" width="256" height="96" rx="46" fill="#FFF5E4" stroke="{OUTLINE}" stroke-width="14"/>
  <text x="256" y="218" text-anchor="middle" font-family="sans-serif" font-weight="900" font-size="92" fill="#FFB830" stroke="{OUTLINE}" stroke-width="8">Zzz</text>
"""))

render("ending_gosong", make_ending_sticker("#FF5757", "#FFB830", f"""
  <!-- Charred Silhouette + Flame -->
  <path d="M256,115 C315,195 365,240 365,315 C365,380 315,415 256,415 C195,415 148,378 148,315 C148,255 198,205 256,115 Z" fill="#FFB830" stroke="{OUTLINE}" stroke-width="14"/>
  <circle cx="256" cy="295" r="56" fill="#2A2433" stroke="{OUTLINE}" stroke-width="12"/>
  <circle cx="238" cy="285" r="10" fill="#FFFFFF"/><circle cx="274" cy="285" r="10" fill="#FFFFFF"/>
"""))

render("ending_pesawat", make_ending_sticker("#78C7FF", "#FF5757", f"""
  <!-- Cartoon Mini Plane -->
  <g stroke="{OUTLINE}" stroke-width="14" stroke-linejoin="round">
    <ellipse cx="256" cy="264" rx="118" ry="52" fill="#FFF5E4"/>
    <polygon points="210,224 270,138 308,224" fill="#FF5757"/>
    <polygon points="210,304 270,382 308,304" fill="#FF5757"/>
    <circle cx="310" cy="258" r="24" fill="#4DA6FF"/>
  </g>
"""))

render("ending_semesta", make_ending_sticker("#1E0B4A", "#FFD75E", f"""
  <!-- Galaxy Portal + Golden Star -->
  <circle cx="256" cy="256" r="134" fill="none" stroke="#7C4DFF" stroke-width="24" stroke-dasharray="55 24"/>
  <circle cx="256" cy="256" r="92" fill="none" stroke="#53F6C8" stroke-width="16" stroke-dasharray="40 20"/>
  <polygon points="256,136 286,208 364,218 306,270 322,348 256,308 190,348 206,270 148,218 226,208" fill="#FFD75E" stroke="{OUTLINE}" stroke-width="14" stroke-linejoin="round"/>
"""))

print("Generated & installed all 20 Shop & Ending PNGs!")
