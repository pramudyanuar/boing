#!/usr/bin/env python3
"""
Generates all 16 Glossy Stylized Cartoon 2D UI Assets (1024x1024 Transparent PNG)
for "BOING! Bounce to Space" matching the official Art Direction & Moodboard:
  - Sky Blue:      #4DA6FF
  - Warm Gold:     #FFB830
  - Coral Red:     #FF5757
  - Cosmic Purple: #7C4DFF
  - Warm Cream:    #FFF5E4
"""

import os
import subprocess
from pathlib import Path

OUT_DIR = Path("/home/pramudyanuar/roblox-games/boing-bounce-to-space/assets")
SVG_DIR = OUT_DIR / "svg"
OUT_DIR.mkdir(parents=True, exist_ok=True)
SVG_DIR.mkdir(parents=True, exist_ok=True)

OUTLINE = "#1E2233"


def render_svg(name: str, svg_content: str, width: int = 1024, height: int = 1024) -> Path:
    svg_path = SVG_DIR / f"{name}.svg"
    png_path = OUT_DIR / f"{name}.png"
    svg_path.write_text(svg_content.strip(), encoding="utf-8")
    subprocess.run(
        ["rsvg-convert", "-w", str(width), "-h", str(height), str(svg_path), "-o", str(png_path)],
        check=True,
    )
    return png_path


def make_card_frame(variant: str) -> str:
    if variant == "green":
        bg_top, bg_bot = "#66E07A", "#2EA84C"
        art_top, art_bot = "#2B8A4E", "#155431"
        border_accent = "#206B34"
        corner_deco = """
        <!-- Corner Cartoon Leaves -->
        <g stroke="#1E2233" stroke-width="10" stroke-linejoin="round">
          <path d="M135,95 C135,55 215,55 230,115 C185,135 135,125 135,95 Z" fill="#7CF06E"/>
          <path d="M889,95 C889,55 809,55 794,115 C839,135 889,125 889,95 Z" fill="#7CF06E"/>
          <path d="M135,929 C135,969 215,969 230,909 C185,889 135,899 135,929 Z" fill="#52D15A"/>
          <path d="M889,929 C889,969 809,969 794,909 C839,889 889,899 889,929 Z" fill="#52D15A"/>
        </g>
        """
    elif variant == "red":
        bg_top, bg_bot = "#FF7466", "#D93636"
        art_top, art_bot = "#B82924", "#5E1114"
        border_accent = "#8A1B1B"
        corner_deco = """
        <!-- Corner Cartoon Flames -->
        <g stroke="#1E2233" stroke-width="10" stroke-linejoin="round">
          <path d="M130,150 C105,95 145,45 190,75 C185,55 225,55 225,105 C200,130 155,140 130,150 Z" fill="#FFB830"/>
          <path d="M894,150 C919,95 879,45 834,75 C839,55 799,55 799,105 C824,130 869,140 894,150 Z" fill="#FFB830"/>
          <path d="M130,874 C105,929 145,979 190,949 C185,969 225,969 225,919 C200,894 155,884 130,874 Z" fill="#FF9430"/>
          <path d="M894,874 C919,929 879,979 834,949 C839,969 799,969 799,919 C824,894 869,884 894,874 Z" fill="#FF9430"/>
        </g>
        """
    else:  # purple
        bg_top, bg_bot = "#9A6BFF", "#5C2ED9"
        art_top, art_bot = "#3D1D8A", "#1C0C47"
        border_accent = "#3B188A"
        corner_deco = """
        <!-- Corner Golden Cosmic Sparkles + Stars inside art box -->
        <g fill="#FFB830" stroke="#1E2233" stroke-width="8" stroke-linejoin="round">
          <path d="M175,78 L187,108 L217,120 L187,132 L175,162 L163,132 L133,120 L163,108 Z"/>
          <path d="M849,78 L861,108 L891,120 L861,132 L849,162 L837,132 L807,120 L837,108 Z"/>
          <path d="M175,862 L187,892 L217,904 L187,916 L175,946 L163,916 L133,904 L163,892 Z"/>
          <path d="M849,862 L861,892 L891,904 L861,916 L849,946 L837,916 L807,904 L837,892 Z"/>
        </g>
        <g fill="#FFE899" opacity="0.85">
          <circle cx="290" cy="215" r="7"/>
          <circle cx="725" cy="240" r="9"/>
          <circle cx="330" cy="460" r="6"/>
          <circle cx="690" cy="445" r="7"/>
          <circle cx="512" cy="180" r="5"/>
        </g>
        """

    return f"""
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">
  <defs>
    <linearGradient id="cardBg" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="{bg_top}"/>
      <stop offset="100%" stop-color="{bg_bot}"/>
    </linearGradient>
    <radialGradient id="artBg" cx="50%" cy="40%" r="65%">
      <stop offset="0%" stop-color="{art_top}"/>
      <stop offset="100%" stop-color="{art_bot}"/>
    </radialGradient>
    <linearGradient id="creamBg" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#FFFDF8"/>
      <stop offset="100%" stop-color="#FFF0D6"/>
    </linearGradient>
    <linearGradient id="gloss" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#FFFFFF" stop-opacity="0.45"/>
      <stop offset="100%" stop-color="#FFFFFF" stop-opacity="0"/>
    </linearGradient>
  </defs>

  <!-- Outer Card Body -->
  <rect x="132" y="64" width="760" height="896" rx="72" fill="url(#cardBg)" stroke="{OUTLINE}" stroke-width="22"/>
  <!-- Inner Bevel Highlight -->
  <rect x="154" y="86" width="716" height="852" rx="56" fill="none" stroke="#FFFFFF" stroke-opacity="0.4" stroke-width="10"/>
  <!-- Top Glossy Sheen -->
  <path d="M180,94 L844,94 Q866,94 866,120 L866,165 Q512,210 158,165 L158,120 Q158,94 180,94 Z" fill="url(#gloss)"/>

  <!-- Top Art Window (Empty for Icon Overlay) -->
  <rect x="196" y="138" width="632" height="395" rx="40" fill="url(#artBg)" stroke="{border_accent}" stroke-width="14"/>
  <rect x="196" y="138" width="632" height="395" rx="40" fill="none" stroke="{OUTLINE}" stroke-width="10"/>

  <!-- Bottom Warm Cream (#FFF5E4) Empty Text Box -->
  <rect x="196" y="566" width="632" height="328" rx="38" fill="url(#creamBg)" stroke="{border_accent}" stroke-width="12"/>
  <rect x="196" y="566" width="632" height="328" rx="38" fill="none" stroke="{OUTLINE}" stroke-width="10"/>
  <rect x="214" y="584" width="596" height="292" rx="28" fill="none" stroke="#E8D2B5" stroke-width="6"/>

  {corner_deco}
</svg>
"""


def make_glossy_button(top_col: str, bot_col: str, shadow_col: str) -> str:
    return f"""
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 512">
  <defs>
    <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="{top_col}"/>
      <stop offset="100%" stop-color="{bot_col}"/>
    </linearGradient>
    <linearGradient id="shine" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#FFFFFF" stop-opacity="0.65"/>
      <stop offset="100%" stop-color="#FFFFFF" stop-opacity="0"/>
    </linearGradient>
  </defs>
  <!-- Bottom 3D Thickness -->
  <rect x="48" y="88" width="928" height="360" rx="110" fill="{shadow_col}" stroke="{OUTLINE}" stroke-width="24"/>
  <!-- Main Button Body -->
  <rect x="48" y="52" width="928" height="352" rx="108" fill="url(#bg)" stroke="{OUTLINE}" stroke-width="24"/>
  <!-- Glossy Top Highlight Pill -->
  <rect x="106" y="82" width="812" height="120" rx="60" fill="url(#shine)"/>
</svg>
"""


# 1. Render 3 Card Frames
for v in ("green", "red", "purple"):
    render_svg(f"card_frame_{v}", make_card_frame(v), 1024, 1024)

# 2. Render 6 Card Icons (1024x1024 transparent PNG)
# 2a. Golden Spring (Per Ekstra)
render_svg("icon_spring", f"""
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">
  <defs>
    <linearGradient id="gold" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0%" stop-color="#FFE680"/>
      <stop offset="50%" stop-color="#FFB830"/>
      <stop offset="100%" stop-color="#CC7A00"/>
    </linearGradient>
  </defs>
  <g transform="rotate(-18 512 512)" fill="none" stroke-linecap="round">
    <ellipse cx="512" cy="230" rx="220" ry="62" stroke="{OUTLINE}" stroke-width="84"/>
    <ellipse cx="512" cy="230" rx="220" ry="62" stroke="url(#gold)" stroke-width="50"/>
    <ellipse cx="512" cy="370" rx="220" ry="62" stroke="{OUTLINE}" stroke-width="84"/>
    <ellipse cx="512" cy="370" rx="220" ry="62" stroke="url(#gold)" stroke-width="50"/>
    <ellipse cx="512" cy="510" rx="220" ry="62" stroke="{OUTLINE}" stroke-width="84"/>
    <ellipse cx="512" cy="510" rx="220" ry="62" stroke="url(#gold)" stroke-width="50"/>
    <ellipse cx="512" cy="650" rx="220" ry="62" stroke="{OUTLINE}" stroke-width="84"/>
    <ellipse cx="512" cy="650" rx="220" ry="62" stroke="url(#gold)" stroke-width="50"/>
    <ellipse cx="512" cy="790" rx="220" ry="62" stroke="{OUTLINE}" stroke-width="84"/>
    <ellipse cx="512" cy="790" rx="220" ry="62" stroke="url(#gold)" stroke-width="50"/>
  </g>
</svg>
""")

# 2b. Fiery Flame (Bakar Kasur)
render_svg("icon_fire", f"""
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">
  <defs>
    <linearGradient id="flameOut" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#FFB830"/>
      <stop offset="55%" stop-color="#FF5757"/>
      <stop offset="100%" stop-color="#CC1E24"/>
    </linearGradient>
    <linearGradient id="flameIn" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#FFF7B2"/>
      <stop offset="100%" stop-color="#FFB830"/>
    </linearGradient>
  </defs>
  <path d="M512,96 C610,240 760,330 780,540 C800,745 675,904 512,904 C330,904 224,750 244,555 C258,420 330,340 360,265 C375,335 415,355 435,345 C420,230 465,155 512,96 Z"
        fill="url(#flameOut)" stroke="{OUTLINE}" stroke-width="26" stroke-linejoin="round"/>
  <path d="M518,370 C595,470 655,540 655,655 C655,775 590,842 512,842 C425,842 368,770 374,660 C380,565 445,510 518,370 Z"
        fill="url(#flameIn)" stroke="{OUTLINE}" stroke-width="18" stroke-linejoin="round"/>
</svg>
""")

# 2c. Mattress Shield (Tumpuk Kasur)
render_svg("icon_shield", f"""
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">
  <defs>
    <linearGradient id="sh" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#78C2FF"/>
      <stop offset="100%" stop-color="#2B7CE6"/>
    </linearGradient>
  </defs>
  <path d="M512,98 L828,216 L802,542 C785,725 660,845 512,922 C364,845 239,725 222,542 L196,216 Z"
        fill="url(#sh)" stroke="{OUTLINE}" stroke-width="26" stroke-linejoin="round"/>
  <path d="M512,162 L764,256 L744,524 C730,672 628,774 512,838 C396,774 294,672 280,524 L260,256 Z"
        fill="#FFF5E4" stroke="{OUTLINE}" stroke-width="18" stroke-linejoin="round"/>
  <!-- Cute Mattress Quilted Cross inside Shield -->
  <rect x="358" y="348" width="308" height="236" rx="46" fill="#4DA6FF" stroke="{OUTLINE}" stroke-width="18"/>
  <line x1="512" y1="366" x2="512" y2="566" stroke="#FFF5E4" stroke-width="14" stroke-linecap="round"/>
  <line x1="378" y1="466" x2="646" y2="466" stroke="#FFF5E4" stroke-width="14" stroke-linecap="round"/>
</svg>
""")

# 2d. Rocket Pillow (Bantal Roket)
render_svg("icon_rocket_pillow", f"""
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">
  <!-- Twin Thruster Nozzles -->
  <g stroke="{OUTLINE}" stroke-width="22" stroke-linejoin="round">
    <path d="M350,740 L450,740 L470,875 L330,875 Z" fill="#8A9AB2"/>
    <path d="M574,740 L674,740 L694,875 L554,875 Z" fill="#8A9AB2"/>
    <ellipse cx="400" cy="875" rx="70" ry="26" fill="#FF5757"/>
    <ellipse cx="624" cy="875" rx="70" ry="26" fill="#FF5757"/>
    <!-- Coral Red Side Fins -->
    <path d="M270,510 L145,670 L185,785 L310,695 Z" fill="#FF5757"/>
    <path d="M754,510 L879,670 L839,785 L714,695 Z" fill="#FF5757"/>
    <!-- Gold Straps -->
    <path d="M300,220 C210,160 190,340 270,400" fill="none" stroke="#FFB830" stroke-width="52" stroke-linecap="round"/>
    <path d="M724,220 C814,160 834,340 754,400" fill="none" stroke="#FFB830" stroke-width="52" stroke-linecap="round"/>
    <!-- Puffy Warm Cream Pillow Body -->
    <rect x="274" y="170" width="476" height="590" rx="150" fill="#FFF5E4"/>
  </g>
  <!-- Quilted Stitch Lines -->
  <g stroke="#D9C5A8" stroke-width="12" stroke-linecap="round" opacity="0.85">
    <line x1="512" y1="210" x2="512" y2="720"/>
    <line x1="318" y1="365" x2="706" y2="365"/>
    <line x1="318" y1="560" x2="706" y2="560"/>
  </g>
</svg>
""")

# 2e. Lightning Bolt (Overclock Pegas)
render_svg("icon_lightning", f"""
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">
  <defs>
    <linearGradient id="bolt" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#FFF299"/>
      <stop offset="50%" stop-color="#FFB830"/>
      <stop offset="100%" stop-color="#FF7F24"/>
    </linearGradient>
  </defs>
  <polygon points="575,92 250,545 485,545 410,932 778,448 538,448"
           fill="url(#bolt)" stroke="{OUTLINE}" stroke-width="28" stroke-linejoin="round"/>
</svg>
""")

# 2f. Lucky Star (Hoki Bintang)
render_svg("icon_lucky_star", f"""
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">
  <defs>
    <linearGradient id="starG" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#FFF299"/>
      <stop offset="55%" stop-color="#FFB830"/>
      <stop offset="100%" stop-color="#E5891A"/>
    </linearGradient>
  </defs>
  <polygon points="512,95 636,348 914,388 712,584 760,860 512,730 264,860 312,584 110,388 388,348"
           fill="url(#starG)" stroke="{OUTLINE}" stroke-width="26" stroke-linejoin="round"/>
  <circle cx="215" cy="195" r="24" fill="#7C4DFF" stroke="{OUTLINE}" stroke-width="10"/>
  <circle cx="820" cy="215" r="20" fill="#4DA6FF" stroke="{OUTLINE}" stroke-width="10"/>
  <circle cx="845" cy="765" r="24" fill="#FF5757" stroke="{OUTLINE}" stroke-width="10"/>
</svg>
""")

# 3. Render 3 HUD Icons (Coin, XP Star, Trophy Medal)
render_svg("hud_coin", f"""
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">
  <defs>
    <linearGradient id="coinG" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#FFE680"/>
      <stop offset="100%" stop-color="#F59B1A"/>
    </linearGradient>
  </defs>
  <circle cx="512" cy="512" r="410" fill="url(#coinG)" stroke="{OUTLINE}" stroke-width="28"/>
  <circle cx="512" cy="512" r="325" fill="#FFB830" stroke="#CC7A00" stroke-width="18"/>
  <polygon points="512,265 578,402 730,424 620,530 646,682 512,610 378,682 404,530 294,424 446,402"
           fill="#FFF5E4" stroke="{OUTLINE}" stroke-width="16" stroke-linejoin="round"/>
</svg>
""")

render_svg("hud_xp_star", f"""
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">
  <defs>
    <linearGradient id="xpG" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#B994FF"/>
      <stop offset="100%" stop-color="#6B35F5"/>
    </linearGradient>
  </defs>
  <polygon points="512,92 868,300 868,724 512,932 156,724 156,300"
           fill="url(#xpG)" stroke="{OUTLINE}" stroke-width="28" stroke-linejoin="round"/>
  <polygon points="512,250 582,395 742,418 626,530 654,688 512,612 370,688 398,530 282,418 442,395"
           fill="#FFF5E4" stroke="{OUTLINE}" stroke-width="18" stroke-linejoin="round"/>
</svg>
""")

render_svg("hud_trophy", f"""
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">
  <!-- Red Ribbon Tails -->
  <polygon points="355,610 280,920 430,835 512,920 512,610" fill="#FF5757" stroke="{OUTLINE}" stroke-width="24" stroke-linejoin="round"/>
  <polygon points="669,610 744,920 594,835 512,920 512,610" fill="#E03B3B" stroke="{OUTLINE}" stroke-width="24" stroke-linejoin="round"/>
  <!-- Gold Medal -->
  <circle cx="512" cy="400" r="290" fill="#FFB830" stroke="{OUTLINE}" stroke-width="26"/>
  <circle cx="512" cy="400" r="220" fill="#FFE07D" stroke="#CC7A00" stroke-width="16"/>
  <polygon points="512,225 562,330 676,346 594,426 614,540 512,486 410,540 430,426 348,346 462,330"
           fill="#FFB830" stroke="{OUTLINE}" stroke-width="16" stroke-linejoin="round"/>
</svg>
""")

# 4. Render 4 Glossy Rounded Buttons (Green, Sky Blue, Warm Gold, Coral Red)
render_svg("btn_green", make_glossy_button("#66E07A", "#2EA84C", "#1F7A36"), 1024, 512)
render_svg("btn_blue", make_glossy_button("#7AC2FF", "#328CEB", "#1F62B5"), 1024, 512)
render_svg("btn_gold", make_glossy_button("#FFD666", "#F29B18", "#B86E08"), 1024, 512)
render_svg("btn_red", make_glossy_button("#FF7A7A", "#E03B3B", "#A12020"), 1024, 512)

print("Generated 16 transparent glossy cartoon PNG assets in:", OUT_DIR)
