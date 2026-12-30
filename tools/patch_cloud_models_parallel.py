#!/usr/bin/env python3
"""
Parallel in-place PATCH updater for all 60 Cloud 3D Model assets in tools/uploaded_assets_cache.json
using upright + hand-painted palette UV FBX files from assets/models_fbx_cloud/.
"""
import concurrent.futures
import json
import os
import time
import urllib.error
import urllib.request
from pathlib import Path

PROJECT_DIR = Path(__file__).resolve().parent.parent
CLOUD_FBX_DIR = PROJECT_DIR / "assets" / "models_fbx_cloud"
CACHE_FILE = PROJECT_DIR / "tools" / "uploaded_assets_cache.json"
ENV_FILE = PROJECT_DIR / ".env.roblox"


def load_env():
    for raw in ENV_FILE.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if "=" in line and not line.startswith("#"):
            k, v = line.split("=", 1)
            os.environ.setdefault(k.strip(), v.strip().strip('"').strip("'"))


def patch_one(api_key: str, model_name: str, asset_id: str, fbx_path: Path) -> tuple[str, bool, str]:
    boundary = "----BoingPatchBoundary99"
    payload = {"assetId": str(asset_id)}
    body = (
        f"--{boundary}\r\n".encode()
        + b'Content-Disposition: form-data; name="request"\r\nContent-Type: application/json\r\n\r\n'
        + json.dumps(payload).encode()
        + b"\r\n"
        + f"--{boundary}\r\n".encode()
        + f'Content-Disposition: form-data; name="fileContent"; filename="{fbx_path.name}"\r\nContent-Type: model/fbx\r\n\r\n'.encode()
        + fbx_path.read_bytes()
        + b"\r\n"
        + f"--{boundary}--\r\n".encode()
    )
    url = f"https://apis.roblox.com/assets/v1/assets/{asset_id}"
    for attempt in range(1, 5):
        req = urllib.request.Request(
            url,
            data=body,
            method="PATCH",
            headers={
                "x-api-key": api_key,
                "Content-Type": f"multipart/form-data; boundary={boundary}",
            },
        )
        try:
            with urllib.request.urlopen(req, timeout=90) as resp:
                data = json.loads(resp.read().decode("utf-8", errors="replace"))
        except urllib.error.HTTPError as e:
            if e.code == 429:
                time.sleep(6 * attempt)
                continue
            return model_name, False, f"HTTP {e.code}: {e.read().decode()[:160]}"
        except Exception as e:
            time.sleep(2 * attempt)
            continue

        op_path = data.get("path")
        if not op_path:
            return model_name, True, "immediate"
        op_url = "https://apis.roblox.com/assets/v1/" + op_path.lstrip("/")
        for _ in range(40):
            time.sleep(2.0)
            try:
                op_req = urllib.request.Request(op_url, headers={"x-api-key": api_key})
                with urllib.request.urlopen(op_req, timeout=30) as r2:
                    op_data = json.loads(r2.read().decode("utf-8", errors="replace"))
            except urllib.error.HTTPError as e:
                if e.code == 429:
                    time.sleep(6)
                continue
            except Exception:
                continue
            if op_data.get("done"):
                if "error" in op_data:
                    return model_name, False, str(op_data["error"])
                rev = op_data.get("response", {}).get("revisionId", "?")
                return model_name, True, f"rev {rev}"
        return model_name, False, "timeout polling"
    return model_name, False, "exhausted retries"


def main():
    load_env()
    api_key = os.environ["ROBLOX_API_KEY"]
    cache = json.loads(CACHE_FILE.read_text(encoding="utf-8"))
    models: dict[str, str] = cache.get("models", {})
    items = sorted(models.items())
    print(f"=== Patching {len(items)} Cloud 3D Models in parallel (upright + hand-painted UVs) ===")
    ok_count = 0
    failed = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=5) as ex:
        futs = {}
        for name, aid in items:
            fbx = CLOUD_FBX_DIR / f"{name}.fbx"
            if fbx.exists():
                futs[ex.submit(patch_one, api_key, name, aid, fbx)] = name
        for i, fut in enumerate(concurrent.futures.as_completed(futs), 1):
            name, ok, msg = fut.result()
            if ok:
                ok_count += 1
                print(f"[{i}/{len(futs)}] OK {name} ({msg})")
            else:
                failed.append((name, msg))
                print(f"[{i}/{len(futs)}] FAIL {name}: {msg}")
    print(f"\nDONE: {ok_count}/{len(futs)} models updated in-place!")
    if failed:
        print("Failed:", failed)


if __name__ == "__main__":
    main()
