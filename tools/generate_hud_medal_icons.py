#!/usr/bin/env python3
"""
Generates 3 crisp vector-rendered HUD medal PNG icons matching hud_coin.png's
exact chunky toy-cartoon circular medal aesthetic using SVG + rsvg-convert:
  - hud_skill.png (Electric Blue Lightning Medal)
  - hud_power.png (Blazing Sunset-Orange Flame Medal)
  - hud_luck.png  (Emerald 4-Leaf Clover Medal)
"""
import shutil
import subprocess
from pathlib import Path

PROJECT_DIR = Path("/home/pramudyanuar/roblox-games/boing-bounce-to-space")
OUT_DIR = PROJECT_DIR / "assets" / "ui_textures"
STUDIO_TEX_DIR = Path(
    "/home/pramudyanuar/.var/app/org.vinegarhq.Vinegar/data/vinegar/versions/"
    "version-f5b76192db064e09/content/textures/boing"
)
OUT_DIR.mkdir(parents=True, exist_ok=True)


def base_medal_svg(rim_top: str, rim_bot: str, inner_ring: str, inner_top: str, inner_bot: str, emblem: str) -> str:
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="512" height="512">
  <defs>
    <linearGradient id="rimGrad" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="{rim_top}"/>
      <stop offset="100%" stop-color="{rim_bot}"/>
    </linearGradient>
    <linearGradient id="discGrad" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="{inner_top}"/>
      <stop offset="100%" stop-color="{inner_bot}"/>
    </linearGradient>
  </defs>
  <!-- Thick dark-navy outer medal outline (exact hud_coin.png proportions) -->
  <circle cx="256" cy="256" r="218" fill="#1A1E30"/>
  <!-- Outer bright bevel rim -->
  <circle cx="256" cy="256" r="201" fill="url(#rimGrad)"/>
  <!-- Recessed bevel ring -->
  <circle cx="256" cy="256" r="168" fill="{inner_ring}"/>
  <!-- Main inner disc -->
  <circle cx="256" cy="256" r="158" fill="url(#discGrad)"/>
  <!-- Subtle top glossy highlight -->
  <ellipse cx="256" cy="176" rx="116" ry="56" fill="#FFFFFF" opacity="0.18"/>
  {emblem}
</svg>"""


ICONS = {
    # 1. SKILL: Electric Sky-Blue Medal + Bold Cream-Gold Lightning Bolt
    "hud_skill": base_medal_svg(
        rim_top="#8AE6FF",
        rim_bot="#44A8FF",
        inner_ring="#1D64CC",
        inner_top="#4CA8FF",
        inner_bot="#287CF0",
        emblem="""
  <path d="M 284 128 L 176 270 L 246 270 L 222 384 L 340 232 L 268 232 Z"
        fill="#FFF7D6" stroke="#1A1E30" stroke-width="15" stroke-linejoin="round" stroke-linecap="round"/>
""",
    ),
    # 2. POWER: Blazing Sunset-Orange Medal + Smooth Curved Power Flame
    "hud_power": base_medal_svg(
        rim_top="#FFE078",
        rim_bot="#FFA22C",
        inner_ring="#C85812",
        inner_top="#FF9A2E",
        inner_bot="#F26818",
        emblem="""
  <path d="M 262 126
           C 298 176, 336 218, 336 278
           C 336 334, 298 378, 256 378
           C 208 378, 174 338, 174 284
           C 174 244, 194 214, 212 192
           C 210 216, 222 232, 232 234
           C 226 190, 240 156, 262 126 Z"
        fill="#FFF9EC" stroke="#1A1E30" stroke-width="15" stroke-linejoin="round" stroke-linecap="round"/>
  <path d="M 258 238
           C 278 264, 294 286, 294 314
           C 294 340, 276 358, 256 358
           C 234 358, 218 340, 218 316
           C 218 292, 234 268, 258 238 Z"
        fill="#FFC93C" stroke="#1A1E30" stroke-width="10" stroke-linejoin="round"/>
""",
    ),
    # 3. LUCK: Emerald Green Medal + Bold Smooth 4-Leaf Clover
    "hud_luck": base_medal_svg(
        rim_top="#82FAAC",
        rim_bot="#34CF72",
        inner_ring="#148440",
        inner_top="#36D472",
        inner_bot="#1EA854",
        emblem="""
  <!-- Stem -->
  <path d="M 256 266 C 254 316, 262 348, 276 376"
        fill="none" stroke="#1A1E30" stroke-width="34" stroke-linecap="round"/>
  <path d="M 256 266 C 254 316, 262 348, 276 376"
        fill="none" stroke="#FFF9EC" stroke-width="14" stroke-linecap="round"/>
  <!-- 4 Plump Clover Leaves -->
  <g stroke="#1A1E30" stroke-width="14" stroke-linejoin="round" fill="#FFF9EC">
    <path d="M 256 248 C 216 206, 174 152, 218 134 C 248 122, 256 154, 256 172 C 256 154, 264 122, 294 134 C 338 152, 296 206, 256 248 Z"/>
    <path d="M 256 248 C 216 206, 174 152, 218 134 C 248 122, 256 154, 256 172 C 256 154, 264 122, 294 134 C 338 152, 296 206, 256 248 Z" transform="rotate(90 256 248)"/>
    <path d="M 256 248 C 216 206, 174 152, 218 134 C 248 122, 256 154, 256 172 C 256 154, 264 122, 294 134 C 338 152, 296 206, 256 248 Z" transform="rotate(180 256 248)"/>
    <path d="M 256 248 C 216 206, 174 152, 218 134 C 248 122, 256 154, 256 172 C 256 154, 264 122, 294 134 C 338 152, 296 206, 256 248 Z" transform="rotate(270 256 248)"/>
  </g>
  <!-- Center sparkling dot -->
  <circle cx="256" cy="248" r="18" fill="#82FAAC" stroke="#1A1E30" stroke-width="10"/>
""",
    ),
}


def main():
    for name, svg in ICONS.items():
        svg_path = OUT_DIR / f"{name}.svg"
        png_path = OUT_DIR / f"{name}.png"
        svg_path.write_text(svg, encoding="utf-8")
        subprocess.run(
            ["rsvg-convert", "-w", "512", "-h", "512", str(svg_path), "-o", str(png_path)],
            check=True,
        )
        svg_path.unlink(missing_ok=True)
        if STUDIO_TEX_DIR.exists():
            shutil.copy2(png_path, STUDIO_TEX_DIR / png_path.name)
        print(f"[HUD MEDAL] Rendered {png_path.name}")


if __name__ == "__main__":
    main()
