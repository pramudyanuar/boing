#!/usr/bin/env python3
"""
Generates 6 Glossy Stylized Cartoon 1024x1024 Transparent 2.5D Vertical Scale
Backdrop Layers for "BOING! Bounce to Space" and installs them into assets/
and Vinegar Roblox Studio's content/textures/boing/.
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
    subprocess.run(["rsvg-convert", "-w", "1024", "-h", "1024", str(svg_p), "-o", str(png_p)], check=True)
    shutil.copy2(png_p, STUDIO_TEX_DIR / f"{name}.png")


# 1. 0m - 18m: Cozy 2-Story Cartoon House, Trees, Fence & Chimney!
render("bg_house_15m", f"""
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">
  <g stroke="{OUTLINE}" stroke-width="18" stroke-linejoin="round">
    <!-- Left & Right Cartoon Trees -->
    <rect x="112" y="720" width="54" height="270" rx="18" fill="#B8763C"/>
    <circle cx="140" cy="640" r="118" fill="#52C45A"/>
    <circle cx="88" cy="700" r="82" fill="#62D468"/>
    <rect x="858" y="700" width="54" height="290" rx="18" fill="#B8763C"/>
    <circle cx="885" cy="615" r="125" fill="#52C45A"/>
    <circle cx="935" cy="685" r="80" fill="#62D468"/>

    <!-- Chimney with cute smoke puffs -->
    <rect x="660" y="210" width="84" height="190" rx="14" fill="#D95B5B"/>
    <circle cx="715" cy="145" r="36" fill="#FFFFFF" opacity="0.88" stroke="none"/>
    <circle cx="765" cy="95" r="46" fill="#FFFFFF" opacity="0.75" stroke="none"/>

    <!-- 2-Story Warm Cream House Body -->
    <rect x="236" y="420" width="552" height="570" rx="28" fill="#FFF5E4"/>
    <!-- Floor Divider Trim -->
    <rect x="220" y="675" width="584" height="32" rx="12" fill="#D99B52"/>

    <!-- Chunky Coral-Red Cartoon Roof -->
    <polygon points="172,445 512,175 852,445" fill="#FF5757"/>
    <polygon points="218,445 512,215 806,445" fill="#FF7366" stroke="none"/>
    <polygon points="172,445 512,175 852,445" fill="none" stroke="{OUTLINE}" stroke-width="18"/>

    <!-- Glowing Warm Windows (2nd floor) -->
    <rect x="304" y="485" width="128" height="132" rx="22" fill="#FFB830"/>
    <line x1="368" y1="485" x2="368" y2="617" stroke="{OUTLINE}" stroke-width="12"/>
    <line x1="304" y1="551" x2="432" y2="551" stroke="{OUTLINE}" stroke-width="12"/>

    <rect x="592" y="485" width="128" height="132" rx="22" fill="#FFB830"/>
    <line x1="656" y1="485" x2="656" y2="617" stroke="{OUTLINE}" stroke-width="12"/>
    <line x1="592" y1="551" x2="720" y2="551" stroke="{OUTLINE}" stroke-width="12"/>

    <!-- Attic Round Window -->
    <circle cx="512" cy="345" r="48" fill="#4DA6FF"/>

    <!-- Front Door & 1st Floor Windows -->
    <rect x="448" y="768" width="128" height="222" rx="24" fill="#D99B52"/>
    <circle cx="546" cy="884" r="14" fill="#FFB830"/>
    <rect x="284" y="760" width="114" height="118" rx="18" fill="#78C7FF"/>
    <rect x="626" y="760" width="114" height="118" rx="18" fill="#78C7FF"/>
  </g>
</svg>
""")

# 2. 18m - 90m: Glossy Cartoon City Skyline & Clock Tower!
render("bg_city_60m", f"""
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">
  <g stroke="{OUTLINE}" stroke-width="16" stroke-linejoin="round">
    <!-- Left Skyscraper -->
    <rect x="82" y="290" width="230" height="710" rx="24" fill="#4DA6FF"/>
    <rect x="135" y="210" width="124" height="86" rx="16" fill="#78C7FF"/>
    <!-- Center Tall Clock Tower -->
    <rect x="372" y="140" width="280" height="860" rx="26" fill="#FFB830"/>
    <polygon points="352,158 512,34 672,158" fill="#FF5757"/>
    <circle cx="512" cy="275" r="82" fill="#FFF5E4"/>
    <line x1="512" y1="275" x2="512" y2="220" stroke="{OUTLINE}" stroke-width="14" stroke-linecap="round"/>
    <line x1="512" y1="275" x2="558" y2="295" stroke="#FF5757" stroke-width="12" stroke-linecap="round"/>
    <!-- Right Purple Tech Tower -->
    <rect x="712" y="240" width="230" height="760" rx="24" fill="#7C4DFF"/>
    <rect x="812" y="110" width="30" height="135" rx="10" fill="#FFB830"/>
    <circle cx="827" cy="96" r="24" fill="#53F6C8"/>
    <!-- Glowing Cartoon Windows -->
    <g fill="#FFF5E4" stroke="{OUTLINE}" stroke-width="10">
      <rect x="122" y="345" width="60" height="68" rx="10"/><rect x="212" y="345" width="60" height="68" rx="10"/>
      <rect x="122" y="465" width="60" height="68" rx="10"/><rect x="212" y="465" width="60" height="68" rx="10"/>
      <rect x="122" y="585" width="60" height="68" rx="10"/><rect x="212" y="585" width="60" height="68" rx="10"/>
      <rect x="424" y="420" width="72" height="82" rx="12"/><rect x="528" y="420" width="72" height="82" rx="12"/>
      <rect x="424" y="555" width="72" height="82" rx="12"/><rect x="528" y="555" width="72" height="82" rx="12"/>
      <rect x="752" y="315" width="60" height="68" rx="10"/><rect x="842" y="315" width="60" height="68" rx="10"/>
      <rect x="752" y="435" width="60" height="68" rx="10"/><rect x="842" y="435" width="60" height="68" rx="10"/>
      <rect x="752" y="555" width="60" height="68" rx="10"/><rect x="842" y="555" width="60" height="68" rx="10"/>
    </g>
  </g>
</svg>
""")

# 3. 90m - 500m: Snow-Capped Cartoon Mountain Peak + Hot-Air Balloons + Clouds!
render("bg_mountain_300m", f"""
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">
  <g stroke="{OUTLINE}" stroke-width="18" stroke-linejoin="round">
    <!-- Left & Right Peaks -->
    <polygon points="40,980 280,430 520,980" fill="#6387B8"/>
    <polygon points="504,980 760,460 984,980" fill="#6387B8"/>
    <!-- Main Towering Peak -->
    <polygon points="150,980 512,175 874,980" fill="#4F73A8"/>
    <!-- Snow Cap -->
    <polygon points="376,478 512,175 648,478 575,432 512,495 448,432" fill="#FFFDF7"/>
    <!-- Cute Hot-Air Balloon Left -->
    <circle cx="205" cy="245" r="88" fill="#FF5757"/>
    <path d="M175,162 Q205,245 175,328" fill="none" stroke="#FFB830" stroke-width="26"/>
    <path d="M235,162 Q205,245 235,328" fill="none" stroke="#FFB830" stroke-width="26"/>
    <rect x="178" y="352" width="54" height="44" rx="10" fill="#D99B52"/>
    <!-- Cute Hot-Air Balloon Right -->
    <circle cx="828" cy="295" r="76" fill="#FFB830"/>
    <rect x="804" y="388" width="48" height="38" rx="10" fill="#D99B52"/>
    <!-- Fluffy Clouds -->
    <g fill="#FFFDF7">
      <circle cx="190" cy="790" r="72"/><circle cx="275" cy="765" r="86"/><circle cx="355" cy="795" r="68"/>
      <circle cx="685" cy="775" r="74"/><circle cx="775" cy="755" r="88"/><circle cx="855" cy="785" r="66"/>
    </g>
  </g>
</svg>
""")

# 4. 500m - 2,500m: Giant Glossy Cartoon Airplane + Fluffy Clouds!
render("bg_plane_1500m", f"""
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">
  <g stroke="{OUTLINE}" stroke-width="18" stroke-linejoin="round">
    <!-- Soft Cloud Bank -->
    <g fill="#FFFDF7" opacity="0.92">
      <circle cx="170" cy="760" r="95"/><circle cx="295" cy="730" r="115"/><circle cx="420" cy="765" r="88"/>
      <circle cx="670" cy="780" r="92"/><circle cx="790" cy="745" r="112"/><circle cx="895" cy="775" r="82"/>
    </g>
    <!-- Cartoon Passenger Airplane -->
    <g transform="rotate(-10 512 430)">
      <!-- Tail Fin -->
      <polygon points="185,390 120,210 245,210 295,390" fill="#FF5757"/>
      <!-- Fuselage -->
      <rect x="175" y="345" width="675" height="175" rx="88" fill="#FFF5E4"/>
      <rect x="195" y="445" width="635" height="38" rx="16" fill="#FF5757" stroke="none"/>
      <rect x="175" y="345" width="675" height="175" rx="88" fill="none" stroke="{OUTLINE}" stroke-width="18"/>
      <!-- Cockpit & Passenger Windows -->
      <path d="M715,368 L805,368 C830,368 842,402 828,425 L715,425 Z" fill="#4DA6FF"/>
      <g fill="#4DA6FF" stroke="{OUTLINE}" stroke-width="12">
        <circle cx="345" cy="405" r="24"/><circle cx="430" cy="405" r="24"/>
        <circle cx="515" cy="405" r="24"/><circle cx="600" cy="405" r="24"/>
      </g>
      <!-- Chunky Red Wing -->
      <polygon points="435,455 595,455 505,635 375,635" fill="#FF5757"/>
      <ellipse cx="485" cy="575" rx="54" ry="30" fill="#FFB830"/>
    </g>
  </g>
</svg>
""")

# 5. 2,500m - 10,000m: Golden-Blue Cartoon Space Station & Satellites!
render("bg_station_8000m", f"""
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">
  <g stroke="{OUTLINE}" stroke-width="16" stroke-linejoin="round">
    <!-- Solar Panel Wings -->
    <rect x="64" y="350" width="295" height="270" rx="22" fill="#4DA6FF"/>
    <rect x="665" y="350" width="295" height="270" rx="22" fill="#4DA6FF"/>
    <!-- Solar Grid Lines -->
    <g stroke="#1E1B3A" stroke-width="10">
      <line x1="162" y1="350" x2="162" y2="620"/><line x1="260" y1="350" x2="260" y2="620"/>
      <line x1="64" y1="485" x2="359" y2="485"/>
      <line x1="763" y1="350" x2="763" y2="620"/><line x1="861" y1="350" x2="861" y2="620"/>
      <line x1="665" y1="485" x2="960" y2="485"/>
    </g>
    <!-- Connecting Truss -->
    <rect x="345" y="452" width="334" height="66" rx="16" fill="#FFB830"/>
    <!-- Central Space Station Module -->
    <rect x="424" y="230" width="176" height="510" rx="64" fill="#FFF5E4"/>
    <rect x="424" y="395" width="176" height="175" rx="22" fill="#FFB830"/>
    <circle cx="512" cy="482" r="56" fill="#7CF4FF"/>
    <!-- Dish Antenna -->
    <path d="M442,230 Q512,135 582,230" fill="#FF5757"/>
    <circle cx="512" cy="145" r="22" fill="#53F6C8"/>
  </g>
</svg>
""")

# 6. 10,000m - 50,000m+: Giant Crescent Moon, Glowing UFO & Ringed Galaxy Planet!
render("bg_space_moon_50k", f"""
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">
  <g stroke="{OUTLINE}" stroke-width="18" stroke-linejoin="round">
    <!-- Giant Glowing Crescent Moon (Left) -->
    <path d="M355,175 C215,175 110,290 110,435 C110,580 215,695 355,695 C418,695 475,672 518,632 C465,642 408,630 365,595 C295,538 282,425 335,345 C372,288 432,258 492,262 C452,208 408,175 355,175 Z"
          fill="#FFEFA8"/>
    <!-- Glowing UFO Beam -->
    <polygon points="690,460 580,820 890,820 780,460" fill="#53F6C8" opacity="0.32" stroke="none"/>
    <!-- Cute Teal UFO (Right) -->
    <ellipse cx="735" cy="425" rx="165" ry="62" fill="#46D6A8"/>
    <path d="M645,405 C645,305 825,305 825,405 Z" fill="#7CF4FF"/>
    <g fill="#FFB830" stroke="{OUTLINE}" stroke-width="10">
      <circle cx="625" cy="432" r="20"/><circle cx="735" cy="448" r="22"/><circle cx="845" cy="432" r="20"/>
    </g>
    <!-- Ringed Cosmic Planet (Bottom Left) -->
    <circle cx="290" cy="815" r="95" fill="#7C4DFF"/>
    <ellipse cx="290" cy="825" rx="165" ry="38" fill="none" stroke="#FF4FD8" stroke-width="24"/>
    <!-- Twinkling Stars -->
    <g fill="#FFD75E" stroke="none">
      <circle cx="540" cy="180" r="14"/><circle cx="880" cy="210" r="18"/>
      <circle cx="150" cy="140" r="12"/><circle cx="520" cy="790" r="16"/>
    </g>
  </g>
</svg>
""")

print("Generated & installed all 6 glossy 2.5D scale backdrop PNGs!")
