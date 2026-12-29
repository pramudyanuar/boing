#!/usr/bin/env python3
"""
Renders crisp 256x256 3D Studio Screenshot Icons for ALL 10 Sculpted Pets
directly from assets/models_fbx/Pet_*.fbx so TAS & SLOT PET and BUKU INDEX
match the exact 3D models 1:1!
"""
import math
import shutil
from pathlib import Path
import bpy
from mathutils import Vector

FBX_DIR = Path("/home/pramudyanuar/roblox-games/boing-bounce-to-space/assets/models_fbx")
UI_TEX_DIR = Path("/home/pramudyanuar/roblox-games/boing-bounce-to-space/assets/ui_textures")
STUDIO_TEX_DIR = Path(
    "/home/pramudyanuar/.var/app/org.vinegarhq.Vinegar/data/vinegar/versions/"
    "version-f5b76192db064e09/content/textures/boing"
)
UI_TEX_DIR.mkdir(parents=True, exist_ok=True)
STUDIO_TEX_DIR.mkdir(parents=True, exist_ok=True)

PET_SPECS = [
    ("Pet_BantalImut",     "icon_pet_bantalimut.png",     (0.18, 0.24, 0.36, 1.0)),
    ("Pet_BebekKaret",     "icon_pet_bebekkaret.png",     (0.16, 0.26, 0.42, 1.0)),
    ("Pet_KucingAwan",     "icon_pet_kucingawan.png",     (0.18, 0.24, 0.44, 1.0)),
    ("Pet_KucingAstronot", "icon_pet_kucingastronot.png", (0.10, 0.16, 0.34, 1.0)),
    ("Pet_AlienHijau",     "icon_pet_alienhijau.png",     (0.08, 0.22, 0.24, 1.0)),
    ("Pet_NagaMini",       "icon_pet_nagamini.png",       (0.30, 0.10, 0.14, 1.0)),
    ("Pet_BintangKomet",   "icon_pet_bintangkomet.png",   (0.12, 0.16, 0.36, 1.0)),
    ("Pet_RajaGalaksi",    "icon_pet_rajagalaksi.png",    (0.18, 0.08, 0.36, 1.0)),
    ("Pet_NagaKosmik",     "icon_pet_nagakosmik.png",     (0.08, 0.18, 0.36, 1.0)),
    ("Pet_DewaKasur",      "icon_pet_dewakasur.png",      (0.28, 0.14, 0.34, 1.0)),
]


def setup_scene(bg_col):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 14
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 256
    scene.render.resolution_y = 256
    scene.render.film_transparent = True

    world = bpy.data.worlds.new("PetIconWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs[0].default_value = bg_col
        bg.inputs[1].default_value = 1.15

    # Key sun light
    bpy.ops.object.light_add(type="SUN", location=(12, -18, 22))
    sun = bpy.context.active_object
    sun.data.energy = 3.4
    sun.rotation_euler = (math.radians(46), math.radians(14), math.radians(26))

    # Soft front fill light
    bpy.ops.object.light_add(type="AREA", location=(-10, -14, 10))
    fill = bpy.context.active_object
    fill.data.energy = 900
    fill.data.size = 12

    # Crisp rim light from behind-top
    bpy.ops.object.light_add(type="AREA", location=(8, 12, 12))
    rim = bpy.context.active_object
    rim.data.energy = 750
    rim.data.size = 10
    return scene


for fbx_stem, png_name, bg_col in PET_SPECS:
    fpath = FBX_DIR / f"{fbx_stem}.fbx"
    if not fpath.exists():
        print(f"[SKIP] Missing {fpath}")
        continue

    scene = setup_scene(bg_col)
    bpy.ops.import_scene.fbx(filepath=str(fpath))

    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    if not meshes:
        print(f"[SKIP] No meshes in {fpath}")
        continue

    # Rotate hero 3/4 view toward camera (-Y)
    for o in meshes:
        o.rotation_euler.z += math.radians(-26)

    bpy.context.view_layer.update()

    # Compute combined world bounding box
    min_v = Vector((1e9, 1e9, 1e9))
    max_v = Vector((-1e9, -1e9, -1e9))
    for o in meshes:
        for corner in o.bound_box:
            wc = o.matrix_world @ Vector(corner)
            min_v.x = min(min_v.x, wc.x)
            min_v.y = min(min_v.y, wc.y)
            min_v.z = min(min_v.z, wc.z)
            max_v.x = max(max_v.x, wc.x)
            max_v.y = max(max_v.y, wc.y)
            max_v.z = max(max_v.z, wc.z)

    center = (min_v + max_v) * 0.5
    size = max_v - min_v
    max_dim = max(size.x, size.y, size.z, 0.5)

    # Position telephoto camera cleanly framing the entire pet!
    dist = max_dim * 2.15
    cam_pos = center + Vector((0.0, -dist, max_dim * 0.32))
    bpy.ops.object.camera_add(location=cam_pos)
    cam = bpy.context.active_object
    direction = (center - cam_pos).normalized()
    cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    cam.data.lens = 48
    scene.camera = cam

    out_file = UI_TEX_DIR / png_name
    scene.render.filepath = str(out_file)
    bpy.ops.render.render(write_still=True)
    shutil.copy2(out_file, STUDIO_TEX_DIR / png_name)
    print(f"[PET ICON OK] {png_name} (max_dim={max_dim:.2f})")

print("ALL 10 3D PET ICONS RENDERED & SYNCED TO STUDIO!")
