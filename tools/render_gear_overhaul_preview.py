import bpy
import math
import os
import shutil
from pathlib import Path

FBX_DIR = Path("/home/pramudyanuar/roblox-games/boing-bounce-to-space/assets/models_fbx")
OUT_PNG = FBX_DIR / "preview_3d_gear_overhaul.png"
UI_TEX_DIR = Path("/home/pramudyanuar/roblox-games/boing-bounce-to-space/assets/ui_textures")
STUDIO_TEX_DIR = Path(
    "/home/pramudyanuar/.var/app/org.vinegarhq.Vinegar/data/vinegar/versions/"
    "version-f5b76192db064e09/content/textures/boing"
)
UI_TEX_DIR.mkdir(parents=True, exist_ok=True)
STUDIO_TEX_DIR.mkdir(parents=True, exist_ok=True)


def setup_scene(res_x, res_y, samples, bg_col):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = 'CYCLES'
    scene.cycles.device = 'CPU'
    scene.cycles.samples = samples
    scene.cycles.use_denoising = False
    scene.render.resolution_x = res_x
    scene.render.resolution_y = res_y
    scene.render.film_transparent = False

    world = bpy.data.worlds.new("StudioWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs[0].default_value = bg_col
        bg.inputs[1].default_value = 0.95

    bpy.ops.object.light_add(type='SUN', location=(25, -35, 50))
    sun = bpy.context.active_object
    sun.data.energy = 3.2
    sun.rotation_euler = (math.radians(48), math.radians(12), math.radians(28))

    bpy.ops.object.light_add(type='AREA', location=(-22, -26, 22))
    fill = bpy.context.active_object
    fill.data.energy = 1400
    fill.data.size = 20
    return scene


# 1. Render crisp 256x256 3D Shop Icons for ALL 15 upgraded Shoes & Wings!
icon_specs = [
    ("Shoe_T1_SandalJepit",    "icon_shoe_sandaljepit.png",    True,  (0.14, 0.24, 0.44, 1.0)),
    ("Shoe_T2_SepatuOlahraga", "icon_shoe_olahraga.png",       True,  (0.12, 0.22, 0.48, 1.0)),
    ("Shoe_T3_SepatuPer",      "icon_shoe_per.png",            True,  (0.30, 0.20, 0.08, 1.0)),
    ("Shoe_T4_SepatuRoket",    "icon_shoe_roket.png",          True,  (0.34, 0.10, 0.14, 1.0)),
    ("Shoe_T5_SepatuPetir",    "icon_shoe_petir.png",          True,  (0.10, 0.16, 0.42, 1.0)),
    ("Shoe_T6_SepatuNaga",     "icon_shoe_naga.png",           True,  (0.32, 0.08, 0.14, 1.0)),
    ("Shoe_T7_SepatuKosmik",   "icon_shoe_kosmik.png",         True,  (0.18, 0.08, 0.36, 1.0)),
    ("Shoe_T8_SepatuDewa",     "icon_shoe_dewa.png",           True,  (0.24, 0.14, 0.38, 1.0)),

    ("Wing_T2_SayapKertas",    "icon_wing_kertas.png",         False, (0.14, 0.24, 0.42, 1.0)),
    ("Wing_T3_SayapKupu",      "icon_wing_kupu.png",           False, (0.28, 0.10, 0.36, 1.0)),
    ("Wing_T4_SayapMalaikat",  "icon_wing_malaikat.png",       False, (0.16, 0.26, 0.48, 1.0)),
    ("Wing_T5_SayapJet",       "icon_wing_jet.png",            False, (0.10, 0.18, 0.36, 1.0)),
    ("Wing_T6_SayapNaga",      "icon_wing_naga.png",           False, (0.30, 0.08, 0.14, 1.0)),
    ("Wing_T7_SayapGalaksi",   "icon_wing_galaksi.png",        False, (0.16, 0.08, 0.36, 1.0)),
    ("Wing_T8_SayapDewa",      "icon_wing_dewa.png",           False, (0.24, 0.14, 0.38, 1.0)),
]

for fbx_stem, png_name, is_shoe, bg_col in icon_specs:
    scene = setup_scene(256, 256, 12, bg_col)
    fpath = FBX_DIR / f"{fbx_stem}.fbx"
    bpy.ops.import_scene.fbx(filepath=str(fpath))
    for obj in bpy.context.scene.objects:
        if obj.type == "MESH":
            if is_shoe:
                obj.rotation_euler.z += math.radians(122)
    if is_shoe:
        bpy.ops.object.camera_add(location=(0, -7.8, 3.3))
        cam = bpy.context.active_object
        cam.rotation_euler = (math.radians(74), 0, 0)
        cam.data.lens = 36
    else:
        bpy.ops.object.camera_add(location=(0, -13.2, 2.6))
        cam = bpy.context.active_object
        cam.rotation_euler = (math.radians(82), 0, 0)
        cam.data.lens = 32
    scene.camera = cam
    out_file = UI_TEX_DIR / png_name
    scene.render.filepath = str(out_file)
    bpy.ops.render.render(write_still=True)
    shutil.copy2(out_file, STUDIO_TEX_DIR / png_name)
    print(f"[3D ICON] {png_name}")

# 2. Render Full Showcase Preview of all 15 Models!
scene = setup_scene(1440, 810, 20, (0.12, 0.14, 0.24, 1.0))
bpy.ops.mesh.primitive_plane_add(size=180, location=(0, 8, 0))
plane = bpy.context.active_object
mat_g = bpy.data.materials.new("GroundMat")
mat_g.use_nodes = True
mat_g.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.16, 0.18, 0.30, 1.0)
plane.data.materials.append(mat_g)

wings = [
    ("Wing_T2_SayapKertas.fbx",   (-27, 12, 5.5), 0.72),
    ("Wing_T3_SayapKupu.fbx",     (-18, 12, 5.5), 0.72),
    ("Wing_T4_SayapMalaikat.fbx", (-9,  12, 5.5), 0.68),
    ("Wing_T5_SayapJet.fbx",      (0,   12, 5.5), 0.68),
    ("Wing_T6_SayapNaga.fbx",     (9,   12, 5.5), 0.68),
    ("Wing_T7_SayapGalaksi.fbx",  (18,  12, 5.5), 0.64),
    ("Wing_T8_SayapDewa.fbx",     (27,  12, 5.8), 0.60),
]
shoes = [
    ("Shoe_T1_SandalJepit.fbx",    (-21, -7, 0), 0.95),
    ("Shoe_T2_SepatuOlahraga.fbx", (-15, -7, 0), 0.95),
    ("Shoe_T3_SepatuPer.fbx",      (-9,  -7, 0), 0.90),
    ("Shoe_T4_SepatuRoket.fbx",    (-3,  -7, 0), 0.90),
    ("Shoe_T5_SepatuPetir.fbx",    (3,   -7, 0), 0.90),
    ("Shoe_T6_SepatuNaga.fbx",     (9,   -7, 0), 0.90),
    ("Shoe_T7_SepatuKosmik.fbx",   (15,  -7, 0), 0.90),
    ("Shoe_T8_SepatuDewa.fbx",     (21,  -7, 0), 0.90),
]

for fname, pos, sc in wings:
    before = set(bpy.context.scene.objects)
    bpy.ops.import_scene.fbx(filepath=str(FBX_DIR / fname))
    for obj in set(bpy.context.scene.objects) - before:
        obj.location.x += pos[0]
        obj.location.y += pos[1]
        obj.location.z += pos[2]
        obj.scale = (obj.scale.x * sc, obj.scale.y * sc, obj.scale.z * sc)

for fname, pos, sc in shoes:
    before = set(bpy.context.scene.objects)
    bpy.ops.import_scene.fbx(filepath=str(FBX_DIR / fname))
    for obj in set(bpy.context.scene.objects) - before:
        obj.location.x += pos[0]
        obj.location.y += pos[1]
        obj.location.z += pos[2]
        obj.rotation_euler.z += math.radians(125)
        obj.scale = (obj.scale.x * sc, obj.scale.y * sc, obj.scale.z * sc)

bpy.ops.object.camera_add(location=(0, -48, 17))
cam = bpy.context.active_object
cam.rotation_euler = (math.radians(74), 0, 0)
cam.data.lens = 30
scene.camera = cam
scene.render.filepath = str(OUT_PNG)
bpy.ops.render.render(write_still=True)
print("[GEAR PREVIEW RENDERED]", OUT_PNG)
