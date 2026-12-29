#!/usr/bin/env python3
"""
Generates 6 Glossy Stylized Cartoon 1024x1024 Mattress Top Textures
matching the official BOING! Art Direction & Moodboard, and installs them
into both assets/ and Vinegar Roblox Studio's content/textures/boing/.
"""

import shutil
import subprocess
from pathlib import Path

ASSETS_DIR = Path("/home/pramudyanuar/roblox-games/boing-bounce-to-space/assets")
SVG_DIR = ASSETS_DIR / "svg"
STUDIO_TEX_DIR = Path(
    "/home/pramudyanuar/.var/app/org.vinegarhq.Vinegar/data/vinegar/versions/version-f5b76192db064e09/content/textures/boing"
)

ASSETS_DIR.mkdir(parents=True, exist_ok=True)
SVG_DIR.mkdir(parents=True, exist_ok=True)
STUDIO_TEX_DIR.mkdir(parents=True, exist_ok=True)


def render(name: str, svg: str) -> None:
    svg_p = SVG_DIR / f"{name}.svg"
    png_p = ASSETS_DIR / f"{name}.png"
    svg_p.write_text(svg.strip(), encoding="utf-8")
    subprocess.run(["rsvg-convert", "-w", "1024", "-h", "1024", str(svg_p), "-o", str(png_p)], check=True)
    shutil.copy2(png_p, STUDIO_TEX_DIR / f"{name}.png")


# 1. Kasur Kapuk: Warm Cream (#FFF5E4) + Sky Blue (#4DA6FF) classic mattress stripes + quilted buttons
render("mattress_kapuk", """
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">
  <rect width="1024" height="1024" fill="#FFF5E4"/>
  <g fill="#4DA6FF" opacity="0.28">
    <rect x="64" y="0" width="76" height="1024"/>
    <rect x="260" y="0" width="76" height="1024"/>
    <rect x="474" y="0" width="76" height="1024"/>
    <rect x="688" y="0" width="76" height="1024"/>
    <rect x="884" y="0" width="76" height="1024"/>
  </g>
  <rect x="28" y="28" width="968" height="968" rx="70" fill="none" stroke="#4DA6FF" stroke-width="24"/>
  <rect x="62" y="62" width="900" height="900" rx="50" fill="none" stroke="#D8C2A6" stroke-width="10" stroke-dasharray="28 18"/>
  <!-- Cute quilted tufts -->
  <g fill="#4DA6FF" stroke="#1E2233" stroke-width="10">
    <circle cx="256" cy="256" r="24"/><circle cx="768" cy="256" r="24"/>
    <circle cx="512" cy="512" r="34"/>
    <circle cx="256" cy="768" r="24"/><circle cx="768" cy="768" r="24"/>
  </g>
</svg>
""")

# 2. Springbed Emas: Luxury Warm Cream (#FFF5E4) diamond quilting + Warm Gold (#FFB830) trim & royal emblem
render("mattress_springbed", """
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">
  <defs>
    <radialGradient id="sb" cx="50%" cy="50%" r="70%">
      <stop offset="0%" stop-color="#FFFDF8"/>
      <stop offset="100%" stop-color="#F7E4C4"/>
    </radialGradient>
  </defs>
  <rect width="1024" height="1024" fill="url(#sb)"/>
  <!-- Diamond Quilt Grid -->
  <g stroke="#E3C494" stroke-width="10" opacity="0.75">
    <line x1="0" y1="256" x2="256" y2="0"/><line x1="0" y1="512" x2="512" y2="0"/>
    <line x1="0" y1="768" x2="768" y2="0"/><line x1="0" y1="1024" x2="1024" y2="0"/>
    <line x1="256" y1="1024" x2="1024" y2="256"/><line x1="512" y1="1024" x2="1024" y2="512"/>
    <line x1="768" y1="1024" x2="1024" y2="768"/>
    <line x1="0" y1="768" x2="256" y2="1024"/><line x1="0" y1="512" x2="512" y2="1024"/>
    <line x1="0" y1="256" x2="768" y2="1024"/><line x1="0" y1="0" x2="1024" y2="1024"/>
    <line x1="256" y1="0" x2="1024" y2="768"/><line x1="512" y1="0" x2="1024" y2="512"/>
    <line x1="768" y1="0" x2="1024" y2="256"/>
  </g>
  <rect x="30" y="30" width="964" height="964" rx="72" fill="none" stroke="#FFB830" stroke-width="32"/>
  <rect x="74" y="74" width="876" height="876" rx="52" fill="none" stroke="#1E2233" stroke-width="10"/>
  <!-- Gold Crown Star Center -->
  <circle cx="512" cy="512" r="155" fill="#FFB830" stroke="#1E2233" stroke-width="16"/>
  <polygon points="512,385 552,470 646,484 578,550 594,644 512,600 430,644 446,550 378,484 472,470"
           fill="#FFF5E4" stroke="#1E2233" stroke-width="12" stroke-linejoin="round"/>
</svg>
""")

# 3. Trampolin Sirkus: Coral Red (#FF5757) & Warm Gold (#FFB830) radial circus stripes + big star center!
render("mattress_sirkus", """
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">
  <rect width="1024" height="1024" fill="#FF5757"/>
  <!-- Radial Circus Sunburst -->
  <g fill="#FFB830">
    <polygon points="512,512 360,0 664,0"/>
    <polygon points="512,512 1024,360 1024,664"/>
    <polygon points="512,512 664,1024 360,1024"/>
    <polygon points="512,512 0,664 0,360"/>
  </g>
  <rect x="26" y="26" width="972" height="972" rx="90" fill="none" stroke="#FFF5E4" stroke-width="34"/>
  <circle cx="512" cy="512" r="245" fill="#1E2233"/>
  <circle cx="512" cy="512" r="222" fill="#FF5757"/>
  <polygon points="512,320 572,445 710,465 610,562 634,700 512,635 390,700 414,562 314,465 452,445"
           fill="#FFB830" stroke="#1E2233" stroke-width="16" stroke-linejoin="round"/>
</svg>
""")

# 4. Pegas Hidrolik: Industrial Steel + Yellow/Black Hazard Stripes + Hydraulic Target!
render("mattress_hidrolik", """
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">
  <rect width="1024" height="1024" fill="#5D687A"/>
  <!-- Hazard Border -->
  <rect x="24" y="24" width="976" height="976" rx="48" fill="none" stroke="#FFB830" stroke-width="48"/>
  <rect x="24" y="24" width="976" height="976" rx="48" fill="none" stroke="#1E2233" stroke-width="48" stroke-dasharray="60 60"/>
  <rect x="96" y="96" width="832" height="832" rx="36" fill="#465062" stroke="#1E2233" stroke-width="16"/>
  <!-- Rivets -->
  <g fill="#9AA8BD" stroke="#1E2233" stroke-width="8">
    <circle cx="150" cy="150" r="22"/><circle cx="874" cy="150" r="22"/>
    <circle cx="150" cy="874" r="22"/><circle cx="874" cy="874" r="22"/>
  </g>
  <!-- Center Hydraulic Pad -->
  <circle cx="512" cy="512" r="220" fill="#2E3544" stroke="#FFB830" stroke-width="20"/>
  <circle cx="512" cy="512" r="120" fill="#FFB830" stroke="#1E2233" stroke-width="16"/>
</svg>
""")

# 5. Kasur Awan Petir: Fluffy Sky-Blue Cloud Swirls + Neon Lightning Center!
render("mattress_awan", """
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">
  <defs>
    <radialGradient id="cl" cx="50%" cy="50%" r="65%">
      <stop offset="0%" stop-color="#FFFFFF"/>
      <stop offset="65%" stop-color="#D6EEFF"/>
      <stop offset="100%" stop-color="#78C2FF"/>
    </radialGradient>
  </defs>
  <rect width="1024" height="1024" fill="url(#cl)"/>
  <g fill="#FFFFFF" opacity="0.7" stroke="#4DA6FF" stroke-width="12">
    <circle cx="200" cy="200" r="115"/><circle cx="824" cy="200" r="115"/>
    <circle cx="200" cy="824" r="115"/><circle cx="824" cy="824" r="115"/>
  </g>
  <polygon points="560,210 340,540 505,540 450,820 695,465 530,465"
           fill="#FFB830" stroke="#1E2233" stroke-width="22" stroke-linejoin="round"/>
</svg>
""")

# 6. Portal Gravitasi: Cosmic Purple (#7C4DFF) swirling galaxy vortex + glowing star rings!
render("mattress_portal", """
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">
  <defs>
    <radialGradient id="gal" cx="50%" cy="50%" r="55%">
      <stop offset="0%" stop-color="#FFFFFF"/>
      <stop offset="22%" stop-color="#D7A6FF"/>
      <stop offset="55%" stop-color="#7C4DFF"/>
      <stop offset="100%" stop-color="#1E0B4A"/>
    </radialGradient>
  </defs>
  <rect width="1024" height="1024" fill="url(#gal)"/>
  <g fill="none" stroke-linecap="round">
    <circle cx="512" cy="512" r="410" stroke="#C58AFF" stroke-width="18" stroke-dasharray="120 45"/>
    <circle cx="512" cy="512" r="300" stroke="#4DA6FF" stroke-width="16" stroke-dasharray="90 50"/>
    <circle cx="512" cy="512" r="185" stroke="#FFB830" stroke-width="14" stroke-dasharray="60 35"/>
  </g>
  <g fill="#FFF5E4">
    <circle cx="220" cy="250" r="14"/><circle cx="790" cy="290" r="18"/>
    <circle cx="270" cy="760" r="16"/><circle cx="760" cy="750" r="12"/>
  </g>
</svg>
""")

print("Generated & installed all 6 glossy bed textures!")
