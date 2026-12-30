#!/usr/bin/env python3
"""
BOING! Bounce to Space — 1-Click Automated Roblox Open Cloud Uploader & Publisher
1) Uploads all 2D PNGs (assets/*.png + assets/ui_textures/*.png) -> Image
2) Uploads all custom BGM/SFX OGGs (assets/sounds/*.ogg) -> Audio
3) Uploads all 3D FBX models (assets/models_fbx/*.fbx) -> Model
4) Caches every Asset ID in tools/uploaded_assets_cache.json (resumable & fast!)
5) Auto-patches BounceConfig.luau, MeshManifest.luau, and UploadedModels.luau
6) Rebuilds boing-bounce-to-space.rbxl via Rojo
7) If ROBLOX_UNIVERSE_ID & ROBLOX_PLACE_ID are provided, publishes the .rbxl
   directly to Roblox Live via Open Cloud Places API (ZERO manual Studio clicks!)

Usage (either env vars OR create .env.roblox in project root):
    ROBLOX_API_KEY="xxx" ROBLOX_UNIVERSE_ID="123" ROBLOX_PLACE_ID="456" \
        python3 tools/upload_assets_opencloud.py
"""

import json
import os
import subprocess
import sys
import time
from pathlib import Path
import urllib.error
import urllib.request

PROJECT_DIR = Path(__file__).resolve().parent.parent
ASSETS_DIR = PROJECT_DIR / "assets"
UI_TEX_DIR = ASSETS_DIR / "ui_textures"
SOUNDS_DIR = ASSETS_DIR / "sounds"
FBX_DIR = ASSETS_DIR / "models_fbx"
CACHE_FILE = PROJECT_DIR / "tools" / "uploaded_assets_cache.json"
ENV_FILE = PROJECT_DIR / ".env.roblox"

DEFAULT_USER_ID = "8790981449"
UPLOAD_URL = "https://apis.roblox.com/assets/v1/assets"
OP_BASE_URL = "https://apis.roblox.com/assets/v1/"

MIME_MAP = {
    ".png": "image/png",
    ".ogg": "audio/ogg",
    ".mp3": "audio/mpeg",
    ".fbx": "model/fbx",
}


def load_dotenv() -> None:
    if not ENV_FILE.exists():
        return
    for raw in ENV_FILE.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        k, v = line.split("=", 1)
        k = k.strip()
        v = v.strip().strip('"').strip("'")
        if k and k not in os.environ:
            os.environ[k] = v


def load_cache() -> dict:
    base = {"images": {}, "sounds": {}, "models": {}}
    if CACHE_FILE.exists():
        try:
            loaded = json.loads(CACHE_FILE.read_text(encoding="utf-8"))
            for k in base:
                if isinstance(loaded.get(k), dict):
                    base[k] = loaded[k]
        except Exception:
            pass
    return base


def save_cache(cache: dict) -> None:
    CACHE_FILE.write_text(json.dumps(cache, indent=2), encoding="utf-8")


def _multipart_upload(url: str, api_key: str, payload: dict, file_path: Path, mime: str) -> tuple[int, str]:
    boundary = "----BoingOpenCloudBoundary7MA4YWxkTrZu0gW"
    crlf = b"\r\n"
    json_bytes = json.dumps(payload).encode("utf-8")
    file_bytes = file_path.read_bytes()

    body = (
        f"--{boundary}\r\n".encode()
        + b'Content-Disposition: form-data; name="request"\r\n'
        + b"Content-Type: application/json\r\n\r\n"
        + json_bytes
        + crlf
        + f"--{boundary}\r\n".encode()
        + f'Content-Disposition: form-data; name="fileContent"; filename="{file_path.name}"\r\n'.encode()
        + f"Content-Type: {mime}\r\n\r\n".encode()
        + file_bytes
        + crlf
        + f"--{boundary}--\r\n".encode()
    )

    req = urllib.request.Request(
        url,
        data=body,
        method="POST",
        headers={
            "x-api-key": api_key,
            "Content-Type": f"multipart/form-data; boundary={boundary}",
        },
    )
    try:
        with urllib.request.urlopen(req, timeout=90) as resp:
            return resp.status, resp.read().decode("utf-8", errors="replace")
    except urllib.error.HTTPError as e:
        return e.code, e.read().decode("utf-8", errors="replace")


def _http_get(url: str, api_key: str) -> tuple[int, str]:
    req = urllib.request.Request(url, method="GET", headers={"x-api-key": api_key})
    try:
        with urllib.request.urlopen(req, timeout=30) as resp:
            return resp.status, resp.read().decode("utf-8", errors="replace")
    except urllib.error.HTTPError as e:
        return e.code, e.read().decode("utf-8", errors="replace")


def upload_one_asset(api_key: str, user_id: str, file_path: Path, asset_type: str, display_name: str) -> str:
    payload = {
        "assetType": asset_type,
        "displayName": display_name[:50],
        "description": "BOING! Bounce to Space game asset",
        "creationContext": {
            "creator": {"userId": str(user_id)}
        },
    }
    mime = MIME_MAP.get(file_path.suffix.lower(), "application/octet-stream")

    for attempt in range(1, 6):
        status, text = _multipart_upload(UPLOAD_URL, api_key, payload, file_path, mime)
        if status == 429:
            wait_s = 10 * attempt
            print(f"  [Rate limit 429] Waiting {wait_s}s before retry...")
            time.sleep(wait_s)
            continue
        if status != 200:
            raise RuntimeError(f"Upload failed ({status}): {text}")

        data = json.loads(text)
        op_path = data.get("path")
        if not op_path:
            aid = data.get("response", {}).get("assetId")
            if aid:
                return str(aid)
            raise RuntimeError(f"Unexpected response: {data}")

        op_url = OP_BASE_URL + op_path.lstrip("/")
        for _ in range(45):
            time.sleep(2.5)
            op_status, op_text = _http_get(op_url, api_key)
            if op_status == 429:
                time.sleep(8)
                continue
            if op_status != 200:
                continue
            op_data = json.loads(op_text)
            if op_data.get("done"):
                if "error" in op_data:
                    raise RuntimeError(f"Roblox processing error: {op_data['error']}")
                asset_id = op_data.get("response", {}).get("assetId")
                if asset_id:
                    return str(asset_id)
                raise RuntimeError(f"Done but missing assetId: {op_data}")
        raise RuntimeError(f"Timed out polling operation {op_path}")

    raise RuntimeError(f"Failed to upload {file_path.name} after retries.")


def find_referenced_local_assets() -> tuple[list[Path], list[Path]]:
    import re
    tex_names: set[str] = set()
    snd_names: set[str] = set()
    for luau in (PROJECT_DIR / "src").rglob("*.luau"):
        txt = luau.read_text(encoding="utf-8", errors="ignore")
        for m in re.findall(r"rbxasset://textures/boing/([A-Za-z0-9_.\-]+)", txt):
            tex_names.add(m)
        for m in re.findall(r"rbxasset://sounds/boing/([A-Za-z0-9_.\-]+)", txt):
            snd_names.add(m)

    studio_tex = Path(
        "/home/pramudyanuar/.var/app/org.vinegarhq.Vinegar/data/vinegar/versions/"
        "version-f5b76192db064e09/content/textures/boing"
    )
    png_files: list[Path] = []
    for name in sorted(tex_names):
        for cand in (UI_TEX_DIR / name, ASSETS_DIR / name, studio_tex / name):
            if cand.exists():
                png_files.append(cand)
                break
        else:
            print(f"  [WARN] Referenced texture not found on disk: {name}")

    ogg_files: list[Path] = []
    for name in sorted(snd_names):
        cand = SOUNDS_DIR / name
        if cand.exists():
            ogg_files.append(cand)
        else:
            print(f"  [WARN] Referenced sound not found on disk: {name}")
    return png_files, ogg_files


def patch_luau_files(cache: dict) -> None:
    images: dict = cache.get("images", {})
    sounds: dict = cache.get("sounds", {})
    models: dict = cache.get("models", {})

    # 1) Patch ALL Luau files under src/ for image + sound paths
    for p in sorted((PROJECT_DIR / "src").rglob("*.luau")):
        text = p.read_text(encoding="utf-8")
        replaced = 0
        for filename, asset_id in images.items():
            old = f"rbxasset://textures/boing/{filename}"
            new = f"rbxassetid://{asset_id}"
            if old in text:
                text = text.replace(old, new)
                replaced += 1
        for filename, asset_id in sounds.items():
            old = f"rbxasset://sounds/boing/{filename}"
            new = f"rbxassetid://{asset_id}"
            if old in text:
                text = text.replace(old, new)
                replaced += 1
        if replaced > 0:
            p.write_text(text, encoding="utf-8")
            print(f"Patched {p.relative_to(PROJECT_DIR)}: {replaced} asset references updated to rbxassetid://")

    # 2) Write src/shared/UploadedModels.luau
    lines = [
        "--!strict",
        "-- Auto-generated by tools/upload_assets_opencloud.py",
        "-- Maps Blender 3D model names to published Roblox Model Asset IDs",
        "",
        "local UploadedModels: { [string]: number } = {",
    ]
    for model_name in sorted(models.keys()):
        lines.append(f'\t["{model_name}"] = {models[model_name]},')
    lines.append("}")
    lines.append("")
    lines.append("return UploadedModels")
    lines.append("")
    (PROJECT_DIR / "src/shared/UploadedModels.luau").write_text("\n".join(lines), encoding="utf-8")
    print(f"Updated src/shared/UploadedModels.luau with {len(models)} cloud 3D models!")


def publish_place_rbxl(api_key: str, universe_id: str, place_id: str, rbxl_path: Path) -> None:
    url = f"https://apis.roblox.com/universes/v1/{universe_id}/places/{place_id}/versions?versionType=Published"
    data = rbxl_path.read_bytes()
    req = urllib.request.Request(
        url,
        data=data,
        method="POST",
        headers={
            "x-api-key": api_key,
            "Content-Type": "application/octet-stream",
        },
    )
    try:
        with urllib.request.urlopen(req, timeout=120) as resp:
            out = json.loads(resp.read().decode("utf-8", errors="replace"))
            print(f"\n🚀 PUBLISHED LIVE TO ROBLOX! Place {place_id} -> Version #{out.get('versionNumber')}")
    except urllib.error.HTTPError as e:
        err_body = e.read().decode("utf-8", errors="replace")
        raise RuntimeError(f"Place publish failed ({e.code}): {err_body}")


def main() -> None:
    load_dotenv()
    api_key = os.environ.get("ROBLOX_API_KEY", "").strip()
    user_id = os.environ.get("ROBLOX_USER_ID", DEFAULT_USER_ID).strip()
    universe_id = os.environ.get("ROBLOX_UNIVERSE_ID", "").strip()
    place_id = os.environ.get("ROBLOX_PLACE_ID", "").strip()
    skip_assets = "--place-only" in sys.argv

    if not api_key:
        print("ERROR: Set ROBLOX_API_KEY (or create .env.roblox) first!")
        sys.exit(1)

    cache = load_cache()

    if not skip_assets:
        png_files, ogg_files = find_referenced_local_assets()
        fbx_files = sorted(FBX_DIR.glob("*.fbx")) if FBX_DIR.exists() else []

        print(f"=== BOING! Open Cloud Auto-Publisher (UserId: {user_id}) ===")
        print(f"Assets: {len(png_files)} PNGs, {len(ogg_files)} OGGs, {len(fbx_files)} FBX 3D models.\n")

        for i, png in enumerate(png_files, 1):
            if png.name in cache["images"]:
                print(f"[PNG {i}/{len(png_files)}] Cached: {png.name} -> rbxassetid://{cache['images'][png.name]}")
                continue
            print(f"[PNG {i}/{len(png_files)}] Uploading {png.name}...")
            try:
                aid = upload_one_asset(api_key, user_id, png, "Image", f"BOING_{png.stem}")
                cache["images"][png.name] = aid
                save_cache(cache)
                print(f"  -> OK! rbxassetid://{aid}")
                time.sleep(0.6)
            except Exception as e:
                print(f"  -> FAILED {png.name}: {e}")

        for i, ogg in enumerate(ogg_files, 1):
            if ogg.name in cache["sounds"]:
                print(f"[OGG {i}/{len(ogg_files)}] Cached: {ogg.name} -> rbxassetid://{cache['sounds'][ogg.name]}")
                continue
            print(f"[OGG {i}/{len(ogg_files)}] Uploading {ogg.name}...")
            try:
                aid = upload_one_asset(api_key, user_id, ogg, "Audio", f"BOING_{ogg.stem}")
                cache["sounds"][ogg.name] = aid
                save_cache(cache)
                print(f"  -> OK! rbxassetid://{aid}")
                time.sleep(0.8)
            except Exception as e:
                print(f"  -> FAILED {ogg.name}: {e}")

        for i, fbx in enumerate(fbx_files, 1):
            model_name = fbx.stem
            if model_name in cache["models"]:
                print(f"[FBX {i}/{len(fbx_files)}] Cached: {model_name} -> {cache['models'][model_name]}")
                continue
            print(f"[FBX {i}/{len(fbx_files)}] Uploading {fbx.name}...")
            try:
                aid = upload_one_asset(api_key, user_id, fbx, "Model", f"BOING_{model_name}")
                cache["models"][model_name] = aid
                save_cache(cache)
                print(f"  -> OK! Model ID: {aid}")
                time.sleep(0.9)
            except Exception as e:
                print(f"  -> FAILED {fbx.name}: {e}")

        print("\n=== Patching Luau Scripts ===")
        patch_luau_files(cache)

    rbxl_path = PROJECT_DIR / "boing-bounce-to-space.rbxl"
    rojo_bin = Path.home() / ".local" / "bin" / "rojo"
    if rojo_bin.exists():
        print("\n=== Rebuilding boing-bounce-to-space.rbxl ===")
        subprocess.run([str(rojo_bin), "build", "-o", str(rbxl_path)], cwd=PROJECT_DIR, check=True)

    if universe_id and place_id:
        print(f"\n=== Publishing {rbxl_path.name} to Universe {universe_id} / Place {place_id} ===")
        publish_place_rbxl(api_key, universe_id, place_id, rbxl_path)
    else:
        print("\nAsset upload & .rbxl build done!")
        print("Tip: Set ROBLOX_UNIVERSE_ID & ROBLOX_PLACE_ID to auto-publish directly to Roblox Live!")


if __name__ == "__main__":
    main()
