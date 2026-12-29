#!/usr/bin/env python3
"""
Converts all 21 Blender .FBX models into native Roblox Studio binary .mesh (version 2.00)
+ a 256x16 color palette atlas PNG + src/shared/MeshManifest.luau so Roblox Studio loads
all 21 3D models AUTOMATICALLY via rbxasset://models/boing/*.mesh with ZERO manual import!

Run with:
    /home/pramudyanuar/.local/opt/blender/blender --background --python tools/export_roblox_meshes.py
"""

import glob
import os
import struct
import zlib
from pathlib import Path
import bpy

FBX_DIR = Path("/home/pramudyanuar/roblox-games/boing-bounce-to-space/assets/models_fbx")
MESH_OUT_DIR = Path("/home/pramudyanuar/roblox-games/boing-bounce-to-space/assets/models_roblox")
STUDIO_MODELS_DIR = Path("/home/pramudyanuar/.var/app/org.vinegarhq.Vinegar/data/vinegar/versions/version-f5b76192db064e09/content/models/boing")
STUDIO_TEX_DIR = Path("/home/pramudyanuar/.var/app/org.vinegarhq.Vinegar/data/vinegar/versions/version-f5b76192db064e09/content/textures/boing")
ASSETS_DIR = Path("/home/pramudyanuar/roblox-games/boing-bounce-to-space/assets")
MANIFEST_PATH = Path("/home/pramudyanuar/roblox-games/boing-bounce-to-space/src/shared/MeshManifest.luau")

MESH_OUT_DIR.mkdir(parents=True, exist_ok=True)
STUDIO_MODELS_DIR.mkdir(parents=True, exist_ok=True)
STUDIO_TEX_DIR.mkdir(parents=True, exist_ok=True)

palette_colors: list[tuple[int, int, int]] = []
palette_map: dict[tuple[int, int, int], int] = {}


def lin_to_srgb_byte(c: float) -> int:
    c = max(0.0, min(1.0, c))
    s = 12.92 * c if c <= 0.0031308 else 1.055 * (c ** (1.0 / 2.4)) - 0.055
    return max(0, min(255, int(round(s * 255.0))))


def register_color(rgb: tuple[int, int, int]) -> int:
    if rgb in palette_map:
        return palette_map[rgb]
    idx = len(palette_colors)
    palette_colors.append(rgb)
    palette_map[rgb] = idx
    return idx


def get_mat_srgb(mat) -> tuple[int, int, int]:
    if mat and mat.use_nodes:
        bsdf = mat.node_tree.nodes.get("Principled BSDF")
        if bsdf:
            c = bsdf.inputs["Base Color"].default_value
            return (lin_to_srgb_byte(c[0]), lin_to_srgb_byte(c[1]), lin_to_srgb_byte(c[2]))
    if mat:
        c = mat.diffuse_color
        return (lin_to_srgb_byte(c[0]), lin_to_srgb_byte(c[1]), lin_to_srgb_byte(c[2]))
    return (240, 240, 240)


def write_png_gradient_atlas(path: Path, colors: list[tuple[int, int, int]]) -> None:
    """
    Generates a 256x64 Hand-Painted Soft Gradient + Ambient Occlusion Atlas!
    Each 4px-wide column is a smooth vertical gradient for one material:
      - Top (y=0, v=1.0): warm glossy highlight (+18% lifted toward Warm Cream #FFF5E4)
      - Middle (y=32, v=0.5): vibrant saturated base color
      - Bottom (y=63, v=0.0): deep indigo-tinted shadow (#1B1438 per Art Direction Bible, never muddy #000!)
    """
    w, h = 2048, 64
    shadow_tint = (27, 20, 56)    # Deep Indigo #1B1438
    hi_tint = (255, 248, 232)     # Warm Cream highlight
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        # t = 1.0 at top (bright highlight), 0.0 at bottom (deep indigo shadow)
        t = 1.0 - (y / (h - 1))
        for x in range(w):
            idx = x // 4
            if idx < len(colors):
                br, bg, bb = colors[idx]
            else:
                br, bg, bb = (255, 255, 255)
            if t >= 0.5:
                k = ((t - 0.5) * 2.0) * 0.24
                r = int(round(br * (1 - k) + hi_tint[0] * k))
                g = int(round(bg * (1 - k) + hi_tint[1] * k))
                b = int(round(bb * (1 - k) + hi_tint[2] * k))
            else:
                k = ((0.5 - t) * 2.0) * 0.44
                r = int(round(br * (1 - k) + shadow_tint[0] * k))
                g = int(round(bg * (1 - k) + shadow_tint[1] * k))
                b = int(round(bb * (1 - k) + shadow_tint[2] * k))
            raw.extend((max(0, min(255, r)), max(0, min(255, g)), max(0, min(255, b)), 255))

    def chunk(tag: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b"")
    path.write_bytes(png)


def write_roblox_mesh_v2(out_path: Path, verts: list[tuple], faces: list[tuple[int, int, int]]) -> None:
    # version 2.00 binary: 13-byte header + 12-byte MeshHeader + N*40-byte Vertices + M*12-byte Faces
    buf = bytearray(b"version 2.00\n")
    buf.extend(struct.pack("<HBBII", 12, 40, 12, len(verts), len(faces)))
    for px, py, pz, nx, ny, nz, u, v in verts:
        buf.extend(struct.pack("<8f4b4B", px, py, pz, nx, ny, nz, u, v, 127, 0, 0, 127, 255, 255, 255, 255))
    for a, b, c in faces:
        buf.extend(struct.pack("<3I", a, b, c))
    out_path.write_bytes(bytes(buf))


def blender_to_roblox(vec):
    # Blender (+X right, +Y back, +Z up) -> Roblox (+X right, +Y up, -Z forward)
    return (float(vec.x), float(vec.z), float(-vec.y))


manifest_entries: list[tuple[str, list[dict]]] = []

for fbx_path in sorted(glob.glob(str(FBX_DIR / "*.fbx"))):
    model_name = Path(fbx_path).stem
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=fbx_path)

    submeshes = []
    depsgraph = bpy.context.evaluated_depsgraph_get()

    for obj in sorted(bpy.context.scene.objects, key=lambda o: o.name):
        if obj.type != "MESH":
            continue
        eval_obj = obj.evaluated_get(depsgraph)
        mesh = eval_obj.to_mesh()
        mesh.calc_loop_triangles()

        world_mat = obj.matrix_world
        norm_mat = world_mat.to_3x3().inverted().transposed()

        # Pre-compute material color indices
        mat_color_indices = []
        if len(mesh.materials) == 0:
            mat_color_indices.append(register_color((240, 240, 240)))
        else:
            for mat in mesh.materials:
                mat_color_indices.append(register_color(get_mat_srgb(mat)))

        verts = []
        faces = []
        min_x = min_y = min_z = 1e9
        max_x = max_y = max_z = -1e9

        for tri in mesh.loop_triangles:
            mat_idx = tri.material_index
            color_idx = mat_color_indices[mat_idx] if mat_idx < len(mat_color_indices) else mat_color_indices[0]
            u = (color_idx * 4 + 2) / 2048.0
            v = 0.5

            base_vi = len(verts)
            for loop_idx in tri.loops:
                loop = mesh.loops[loop_idx]
                co = world_mat @ mesh.vertices[loop.vertex_index].co
                no = (norm_mat @ mesh.vertices[loop.vertex_index].normal).normalized()
                rx, ry, rz = blender_to_roblox(co)
                nx, ny, nz = blender_to_roblox(no)
                verts.append((rx, ry, rz, nx, ny, nz, u, v))
                if rx < min_x: min_x = rx
                if ry < min_y: min_y = ry
                if rz < min_z: min_z = rz
                if rx > max_x: max_x = rx
                if ry > max_y: max_y = ry
                if rz > max_z: max_z = rz

            # Preserves outward winding under right-handed axis rotation (x, z, -y)
            faces.append((base_vi, base_vi + 1, base_vi + 2))

        eval_obj.to_mesh_clear()

        if len(faces) == 0:
            continue

        # Center each submesh around its own bounding-box center so Roblox Part.CFrame & Size match 1:1!
        cx = (min_x + max_x) * 0.5
        cy = (min_y + max_y) * 0.5
        cz = (min_z + max_z) * 0.5
        sx = max(0.05, max_x - min_x)
        sy = max(0.05, max_y - min_y)
        sz = max(0.05, max_z - min_z)

        # Compute smooth Hand-Painted Gradient + Soft AO V-coordinate per vertex (using normal.Y + height!)
        h_span = max(0.05, max_y - min_y)
        centered_verts = []
        for (px, py, pz, nx, ny, nz, u, _v) in verts:
            norm_shade = (ny + 1.0) * 0.5          # 1.0 on top faces, 0.0 on underside
            height_shade = (py - min_y) / h_span   # 1.0 at top of mesh, 0.0 at base
            shade_v = 0.08 + 0.84 * (0.62 * norm_shade + 0.38 * height_shade)
            centered_verts.append((px - cx, py - cy, pz - cz, nx, ny, nz, u, shade_v))

        mesh_fname = f"{model_name}__{obj.name}.mesh"
        write_roblox_mesh_v2(MESH_OUT_DIR / mesh_fname, centered_verts, faces)
        write_roblox_mesh_v2(STUDIO_MODELS_DIR / mesh_fname, centered_verts, faces)

        submeshes.append({
            "Name": obj.name,
            "MeshFile": mesh_fname,
            "Center": (cx, cy, cz),
            "Size": (sx, sy, sz),
        })

    manifest_entries.append((model_name, submeshes))
    print(f"[ROBLOX .MESH] {model_name}: {len(submeshes)} submeshes exported")

# Write shared 256x64 hand-painted soft gradient palette texture
write_png_gradient_atlas(ASSETS_DIR / "palette_3d.png", palette_colors)
write_png_gradient_atlas(STUDIO_TEX_DIR / "palette_3d.png", palette_colors)
print(f"[PALETTE] Wrote hand-painted gradient palette_3d.png with {len(palette_colors)} unique colors")

# Generate src/shared/MeshManifest.luau
lines = [
    "--!strict",
    "-- Auto-generated by tools/export_roblox_meshes.py",
    "-- Maps all 21 Blender 3D models to local Roblox Studio rbxasset://models/boing/*.mesh",
    "",
    "export type SubMeshDef = {",
    "\tName: string,",
    "\tMeshId: string,",
    "\tTextureId: string,",
    "\tCenter: Vector3,",
    "\tSize: Vector3,",
    "}",
    "",
    "local MeshManifest = {}",
    'MeshManifest.PALETTE_TEXTURE = "rbxasset://textures/boing/palette_3d.png"',
    "MeshManifest.MODELS = {",
]

for model_name, submeshes in manifest_entries:
    lines.append(f'\t["{model_name}"] = {{')
    for sm in submeshes:
        cx, cy, cz = sm["Center"]
        sx, sy, sz = sm["Size"]
        lines.append("\t\t{")
        lines.append(f'\t\t\tName = "{sm["Name"]}",')
        lines.append(f'\t\t\tMeshId = "rbxasset://models/boing/{sm["MeshFile"]}",')
        lines.append('\t\t\tTextureId = "rbxasset://textures/boing/palette_3d.png",')
        lines.append(f"\t\t\tCenter = Vector3.new({cx:.4f}, {cy:.4f}, {cz:.4f}),")
        lines.append(f"\t\t\tSize = Vector3.new({sx:.4f}, {sy:.4f}, {sz:.4f}),")
        lines.append("\t\t},")
    lines.append("\t},")

lines.append("} :: { [string]: { SubMeshDef } }")
lines.append("")
lines.append("return MeshManifest")

MANIFEST_PATH.write_text("\n".join(lines) + "\n", encoding="utf-8")
print(f"[MANIFEST] Wrote {MANIFEST_PATH} ({len(manifest_entries)} models)")
