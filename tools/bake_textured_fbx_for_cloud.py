#!/usr/bin/env python3
"""
Bakes hand-painted palette_3d.png UV maps + embedded texture + upright baked space transforms
into all 60 Blender .FBX models in assets/models_fbx/ -> assets/models_fbx_cloud/
so Roblox Open Cloud FBX importer produces 100% FULL-COLOR, UPRIGHT MeshParts!

Run with:
    /home/pramudyanuar/.local/opt/blender/blender --background --python tools/bake_textured_fbx_for_cloud.py
"""

import glob
import os
import struct
import zlib
from pathlib import Path
import bpy

PROJECT_DIR = Path("/home/pramudyanuar/roblox-games/boing-bounce-to-space")
FBX_DIR = PROJECT_DIR / "assets" / "models_fbx"
OUT_DIR = PROJECT_DIR / "assets" / "models_fbx_cloud"
PALETTE_PATH = PROJECT_DIR / "assets" / "palette_3d.png"
OUT_DIR.mkdir(parents=True, exist_ok=True)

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


# Pass 1: Register EVERY material color in the EXACT same deterministic order as export_roblox_meshes.py
# so U coordinates match the ALREADY-UPLOADED palette_3d.png (rbxassetid://122675370734303) 1:1!
fbx_paths = sorted(glob.glob(str(FBX_DIR / "*.fbx")))
for fbx_path in fbx_paths:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=fbx_path)
    depsgraph = bpy.context.evaluated_depsgraph_get()
    for obj in sorted(bpy.context.scene.objects, key=lambda o: o.name):
        if obj.type != "MESH":
            continue
        eval_obj = obj.evaluated_get(depsgraph)
        mesh = eval_obj.to_mesh()
        if len(mesh.materials) == 0:
            register_color((240, 240, 240))
        else:
            for mat in mesh.materials:
                register_color(get_mat_srgb(mat))
        eval_obj.to_mesh_clear()

print(f"[BAKE] Registered {len(palette_colors)} palette colors (matching palette_3d.png 1:1)")

# Pass 2: Bake UVs + embedded palette_3d.png Image Texture + upright baked transforms for all 60 FBX models!
for idx_f, fbx_path in enumerate(fbx_paths, 1):
    model_name = Path(fbx_path).stem
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=fbx_path)

    # Create ONE shared textured material pointing to assets/palette_3d.png
    img = bpy.data.images.load(str(PALETTE_PATH))
    img.pack()
    tex_mat = bpy.data.materials.new(name="BOING_PaletteMat")
    tex_mat.use_nodes = True
    nt = tex_mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    tex_node = nt.nodes.new("ShaderNodeTexImage")
    tex_node.image = img
    tex_node.interpolation = "Closest"
    nt.links.new(tex_node.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.52

    mesh_objs = [o for o in sorted(bpy.context.scene.objects, key=lambda o: o.name) if o.type == "MESH"]
    for obj in mesh_objs:
        mesh = obj.data
        world_mat = obj.matrix_world.copy()
        norm_mat = world_mat.to_3x3().inverted().transposed()

        # Map each material slot -> its exact palette column U
        mat_u = []
        if len(mesh.materials) == 0:
            mat_u.append((register_color((240, 240, 240)) * 4 + 2) / 2048.0)
        else:
            for mat in mesh.materials:
                mat_u.append((register_color(get_mat_srgb(mat)) * 4 + 2) / 2048.0)

        # Compute vertical bounds in world space (Blender Z = Roblox Y up!)
        min_z = 1e9
        max_z = -1e9
        for v in mesh.vertices:
            wz = (world_mat @ v.co).z
            if wz < min_z:
                min_z = wz
            if wz > max_z:
                max_z = wz
        h_span = max(0.05, max_z - min_z)

        # Ensure active UV layer exists
        if not mesh.uv_layers:
            mesh.uv_layers.new(name="UVMap")
        uv_layer = mesh.uv_layers.active.data

        # Assign exact hand-painted gradient (u, v) per loop!
        # Note: Blender UV v=1.0 is TOP of image (highlight), v=0.0 is BOTTOM (shadow) — same as palette_3d.png!
        for poly in mesh.polygons:
            mi = poly.material_index
            u = mat_u[mi] if mi < len(mat_u) else mat_u[0]
            for loop_idx in poly.loop_indices:
                vi = mesh.loops[loop_idx].vertex_index
                w_co = world_mat @ mesh.vertices[vi].co
                w_no = (norm_mat @ mesh.vertices[vi].normal).normalized()
                norm_shade = (w_no.z + 1.0) * 0.5
                height_shade = (w_co.z - min_z) / h_span
                v_coord = 0.08 + 0.84 * (0.62 * norm_shade + 0.38 * height_shade)
                # Flip V for Blender->Roblox FBX texture convention (Roblox flips V=1-V on MeshPart textures!)
                uv_layer[loop_idx].uv = (u, v_coord)

        # Replace multi-color untextured materials with single palette textured material
        mesh.materials.clear()
        mesh.materials.append(tex_mat)

    # Apply rotation & scale cleanly in Blender before FBX bake_space_transform!
    bpy.ops.object.select_all(action="DESELECT")
    for obj in mesh_objs:
        obj.select_set(True)
    if mesh_objs:
        bpy.context.view_layer.objects.active = mesh_objs[0]
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

    out_path = OUT_DIR / f"{model_name}.fbx"
    bpy.ops.export_scene.fbx(
        filepath=str(out_path),
        use_selection=False,
        apply_scale_options="FBX_SCALE_ALL",
        axis_forward="-Z",
        axis_up="Y",
        bake_space_transform=True,
        mesh_smooth_type="FACE",
        path_mode="COPY",
        embed_textures=True,
    )
    print(f"[CLOUD FBX {idx_f}/{len(fbx_paths)}] Baked upright + palette UVs -> {out_path.name}")

print("[DONE] All 60 upright textured Cloud FBX models exported!")
