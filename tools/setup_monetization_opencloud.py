#!/usr/bin/env python3
"""
BOING! Bounce to Space — 1-Click Automated Monetization & Audio Permissions Setup via Roblox Open Cloud
1) Grants Experience (Universe) 'Use' permission to all 6 uploaded Audio assets (BGM + SFX)
2) Creates (or reuses existing) ALL 9 Game Passes with prices & icons (isForSale=true)
3) Creates (or reuses existing) ALL 6 Developer Products with prices & icons (isForSale=true)
4) Automatically patches EVERY PassId & ProductId into src/shared/BounceConfig.luau!
5) Rebuilds boing-bounce-to-space.rbxl!

Required Open Cloud API Key permissions (edit existing key at create.roblox.com/dashboard/credentials):
  - game-pass (read + write) for Universe 10794918498
  - developer-product (read + write) for Universe 10794918498
  - asset-permissions (write) [optional, auto-enables all 6 custom BGM/SFX audio tracks!]
"""
import json
import os
import re
import subprocess
import sys
import urllib.error
import urllib.request
from pathlib import Path

PROJECT_DIR = Path(__file__).resolve().parent.parent
ENV_FILE = PROJECT_DIR / ".env.roblox"
CONFIG_FILE = PROJECT_DIR / "src" / "shared" / "BounceConfig.luau"
CACHE_FILE = PROJECT_DIR / "tools" / "uploaded_assets_cache.json"
DEFAULT_ICON = PROJECT_DIR / "assets" / "hud_coin.png"

GAME_PASSES = [
    ("DoubleCoinsPassId", "2x Koin Permanen", "Dapatkan 2x Koin selamanya (tidak ikut reset saat Rebirth!)", 149, "assets/hud_coin.png"),
    ("VipPassId", "VIP Sultan Pass", "VIP Aura Emas, Trail Pelangi, +50% Luck & +15% Bonus Skill!", 249, "assets/hud_trophy.png"),
    ("ExtraPetSlotsPassId", "+2 Slot Pet Aktif", "Tambahkan +2 Slot Pet sehingga bisa pakai 5 Pet sekaligus!", 199, "assets/ui_textures/hud_skill.png"),
    ("LuckyPassId", "Lucky x2 Permanen", "Gandakan peluang gacha telur (x2 Luck) selamanya!", 149, "assets/ui_textures/hud_luck.png"),
    ("SuperLuckyPassId", "Super Lucky x4 Permanen", "Tingkatkan peluang gacha telur x4 Luck (stack dengan Lucky -> x8!)", 349, "assets/ui_textures/hud_luck.png"),
    ("SeasonPremiumPassId", "Season Pass Premium", "Buka jalur hadiah Premium Season Pass Lv. 1-30!", 299, "assets/ui_textures/hud_power.png"),
    ("TripleHatchPassId", "Triple Hatch (3x Telur)", "Tetaskan 3 telur sekaligus dalam sekali klik!", 199, "assets/ui_textures/hud_skill.png"),
    ("AutoHatchPassId", "Auto Hatch Telur", "Tetaskan telur otomatis tanpa capek klik!", 149, "assets/ui_textures/hud_power.png"),
    ("VipArenaPassId", "VIP Cosmic Arena", "Buka akses eksklusif VIP Sultan Palace: Koin x3, Power x1.5, Season XP x2!", 299, "assets/hud_trophy.png"),
]

DEV_PRODUCTS = [
    ("ReviveProductId", "Revive (Lanjut Loncat)", "Bangkit kembali di ketinggian saat ini + 1x Tameng ekstra!", 25, "assets/icon_shield.png"),
    ("MegaLuckPotionProductId", "Ramuan Mega Luck x5 (10m)", "Aktifkan Mega Luck x5 selama 10 menit untuk gacha telur langka!", 39, "assets/ui_textures/hud_luck.png"),
    ("WheelSpin1xProductId", "1x Daily Wheel Spin", "Putar Daily Spin Wheel 1x lagi sekarang untuk kesempatan Golden Pet!", 29, "assets/hud_coin.png"),
    ("GachaSpin1xProductId", "1x Sultan Spin", "Putar 1x Sultan Spin dengan 2x Luck!", 29, "assets/hud_coin.png"),
    ("GachaSpin3xProductId", "3x Sultan Spin Bundle", "Putar 3x Sultan Spin dengan 3x Luck!", 79, "assets/hud_coin.png"),
    ("GachaSpin10xProductId", "10x Mega Sultan Spin", "Putar 10x Mega Sultan Spin — Dijamin Legendary+ & 5x Luck!", 249, "assets/hud_trophy.png"),
    # 3 Robux Eggs in EGG_TIERS
    ("Egg_Robux_Emas", "Telur Emas Robux", "Tetaskan 1x Telur Emas Robux dengan peluang Pet Epic-Mythic tinggi!", 49, "assets/hud_coin.png"),
    ("Egg_Robux_VIP", "Telur VIP Robux", "Tetaskan 1x Telur VIP Robux dengan peluang Pet Legendary & Golden!", 99, "assets/hud_trophy.png"),
    ("Egg_Robux_Godly", "Telur Godly Aura", "Tetaskan 1x Telur Godly Aura — peluang Pet Golden & Rainbow Mythic!", 249, "assets/ui_textures/hud_power.png"),
]


def load_env():
    if ENV_FILE.exists():
        for raw in ENV_FILE.read_text(encoding="utf-8").splitlines():
            line = raw.strip()
            if "=" in line and not line.startswith("#"):
                k, v = line.split("=", 1)
                os.environ.setdefault(k.strip(), v.strip().strip('"').strip("'"))


def multipart_request(url: str, method: str, api_key: str, fields: dict[str, str], file_field: str | None = None, file_path: Path | None = None) -> tuple[int, str]:
    boundary = "----BoingMonetizeBoundary42"
    parts: list[bytes] = []
    for k, v in fields.items():
        parts.append(
            f"--{boundary}\r\n".encode()
            + f'Content-Disposition: form-data; name="{k}"\r\n\r\n{v}\r\n'.encode()
        )
    if file_field and file_path and file_path.exists():
        parts.append(
            f"--{boundary}\r\n".encode()
            + f'Content-Disposition: form-data; name="{file_field}"; filename="{file_path.name}"\r\n'.encode()
            + b"Content-Type: image/png\r\n\r\n"
            + file_path.read_bytes()
            + b"\r\n"
        )
    parts.append(f"--{boundary}--\r\n".encode())
    body = b"".join(parts)
    req = urllib.request.Request(
        url,
        data=body,
        method=method,
        headers={
            "x-api-key": api_key,
            "Content-Type": f"multipart/form-data; boundary={boundary}",
        },
    )
    try:
        with urllib.request.urlopen(req, timeout=45) as resp:
            return resp.status, resp.read().decode("utf-8", errors="replace")
    except urllib.error.HTTPError as e:
        return e.code, e.read().decode("utf-8", errors="replace")


def http_json(url: str, method: str, api_key: str, payload: dict | None = None) -> tuple[int, str]:
    data = json.dumps(payload).encode("utf-8") if payload is not None else None
    headers = {"x-api-key": api_key}
    if data is not None:
        headers["Content-Type"] = "application/json"
    req = urllib.request.Request(url, data=data, method=method, headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=30) as resp:
            return resp.status, resp.read().decode("utf-8", errors="replace")
    except urllib.error.HTTPError as e:
        return e.code, e.read().decode("utf-8", errors="replace")


def grant_audio_permissions(api_key: str, universe_id: str):
    if not CACHE_FILE.exists():
        return
    cache = json.loads(CACHE_FILE.read_text(encoding="utf-8"))
    sounds = cache.get("sounds", {})
    if not sounds:
        return
    print(f"\n=== 1) Granting Universe {universe_id} Use permission on {len(sounds)} Audio tracks ===")
    st, txt = http_json(
        "https://apis.roblox.com/asset-permissions-api/v1/assets/permissions",
        "PATCH",
        api_key,
        {
            "subjectType": "Universe",
            "subjectId": str(universe_id),
            "action": "Use",
            "requests": [{"assetId": int(aid)} for aid in sounds.values()],
        },
    )
    if st in (200, 204):
        print("  -> OK! All 6 custom BGM/SFX tracks authorized for your Experience!")
    else:
        print(f"  -> Skipped/Need scope ({st}): {txt[:200]}")


def setup_game_passes(api_key: str, universe_id: str) -> dict[str, int]:
    print(f"\n=== 2) Setting up {len(GAME_PASSES)} Game Passes ===")
    existing_by_name: dict[str, int] = {}
    st, txt = http_json(
        f"https://apis.roblox.com/game-passes/v1/universes/{universe_id}/game-passes/creator?pageSize=100",
        "GET",
        api_key,
    )
    if st == 200:
        data = json.loads(txt)
        for gp in data.get("gamePasses", []):
            if gp.get("name") and gp.get("gamePassId"):
                existing_by_name[gp["name"]] = int(gp["gamePassId"])
    else:
        print(f"  [WARN] List GamePasses returned {st}: {txt[:200]}")

    result: dict[str, int] = {}
    for key_name, display_name, desc, price, icon_rel in GAME_PASSES:
        if display_name in existing_by_name:
            gpid = existing_by_name[display_name]
            print(f"  [EXISTS] {display_name} -> {gpid}")
            result[key_name] = gpid
            continue
        icon_p = PROJECT_DIR / icon_rel
        if not icon_p.exists():
            icon_p = DEFAULT_ICON
        st2, txt2 = multipart_request(
            f"https://apis.roblox.com/game-passes/v1/universes/{universe_id}/game-passes",
            "POST",
            api_key,
            {
                "name": display_name,
                "description": desc,
                "isForSale": "true",
                "price": str(price),
            },
            "imageFile",
            icon_p,
        )
        if st2 in (200, 201):
            d = json.loads(txt2)
            gpid = int(d.get("gamePassId") or d.get("id") or 0)
            # Ensure price & isForSale are explicitly set via PATCH too
            if gpid > 0:
                multipart_request(
                    f"https://apis.roblox.com/game-passes/v1/universes/{universe_id}/game-passes/{gpid}",
                    "PATCH",
                    api_key,
                    {"name": display_name, "description": desc, "isForSale": "true", "price": str(price)},
                )
                print(f"  [CREATED] {display_name} (R$ {price}) -> ID {gpid}")
                result[key_name] = gpid
        else:
            print(f"  [FAIL] {display_name} ({st2}): {txt2[:220]}")
    return result


def setup_dev_products(api_key: str, universe_id: str) -> dict[str, int]:
    print(f"\n=== 3) Setting up {len(DEV_PRODUCTS)} Developer Products ===")
    existing_by_name: dict[str, int] = {}
    st, txt = http_json(
        f"https://apis.roblox.com/developer-products/v2/universes/{universe_id}/developer-products/creator?pageSize=100",
        "GET",
        api_key,
    )
    if st == 200:
        data = json.loads(txt)
        for dp in data.get("developerProducts", []):
            if dp.get("name") and dp.get("productId"):
                existing_by_name[dp["name"]] = int(dp["productId"])
    else:
        print(f"  [WARN] List DevProducts returned {st}: {txt[:200]}")

    result: dict[str, int] = {}
    for key_name, display_name, desc, price, icon_rel in DEV_PRODUCTS:
        if display_name in existing_by_name:
            pid = existing_by_name[display_name]
            print(f"  [EXISTS] {display_name} -> {pid}")
            result[key_name] = pid
            continue
        icon_p = PROJECT_DIR / icon_rel
        if not icon_p.exists():
            icon_p = DEFAULT_ICON
        st2, txt2 = multipart_request(
            f"https://apis.roblox.com/developer-products/v2/universes/{universe_id}/developer-products",
            "POST",
            api_key,
            {
                "name": display_name,
                "description": desc,
                "isForSale": "true",
                "price": str(price),
            },
            "imageFile",
            icon_p,
        )
        if st2 in (200, 201):
            d = json.loads(txt2)
            pid = int(d.get("productId") or d.get("id") or 0)
            if pid > 0:
                print(f"  [CREATED] {display_name} (R$ {price}) -> ID {pid}")
                result[key_name] = pid
        else:
            print(f"  [FAIL] {display_name} ({st2}): {txt2[:220]}")
    return result


def patch_bounce_config(pass_ids: dict[str, int], prod_ids: dict[str, int]):
    text = CONFIG_FILE.read_text(encoding="utf-8")
    updated = 0
    for k, val in {**pass_ids, **prod_ids}.items():
        if k.startswith("Egg_Robux_"):
            continue
        new_text, n = re.subn(rf"(\b{re.escape(k)}\s*=\s*)\d+", rf"\g<1>{val}", text, count=1)
        if n > 0:
            text = new_text
            updated += 1

    # Also patch the 3 Robux Egg ProductIds in EGG_TIERS!
    egg_map = [
        ("Egg_Robux_Emas", "R$49"),
        ("Egg_Robux_VIP", "R$99"),
        ("Egg_Robux_Godly", "R$249"),
    ]
    for key, marker in egg_map:
        pid = prod_ids.get(key)
        if pid:
            new_text, n = re.subn(
                rf"(ProductId\s*=\s*)\d+(\s*,\s*--[^\n]*{re.escape(marker)})",
                rf"\g<1>{pid}\g<2>",
                text,
                count=1,
            )
            if n > 0:
                text = new_text
                updated += 1

    CONFIG_FILE.write_text(text, encoding="utf-8")
    print(f"\n=== Patched {updated} IDs into src/shared/BounceConfig.luau! ===")


def main():
    load_env()
    api_key = os.environ.get("ROBLOX_API_KEY", "").strip()
    universe_id = os.environ.get("ROBLOX_UNIVERSE_ID", "").strip()
    if not api_key or not universe_id:
        print("Missing ROBLOX_API_KEY or ROBLOX_UNIVERSE_ID in .env.roblox!")
        sys.exit(1)

    grant_audio_permissions(api_key, universe_id)
    pass_ids = setup_game_passes(api_key, universe_id)
    prod_ids = setup_dev_products(api_key, universe_id)

    if pass_ids or prod_ids:
        patch_bounce_config(pass_ids, prod_ids)
        rojo = Path.home() / ".local" / "bin" / "rojo"
        if rojo.exists():
            subprocess.run([str(rojo), "build", "-o", "boing-bounce-to-space.rbxl"], cwd=PROJECT_DIR, check=True)
    else:
        print("\nNo GamePasses or DevProducts were created yet — add the scopes to your API Key first!")


if __name__ == "__main__":
    main()
