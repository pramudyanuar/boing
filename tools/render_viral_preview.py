#!/usr/bin/env python3
"""
Renders crisp 256x256 3D Shop Icons for ALL 21 Viral Beds, Shoes & Wings
plus a high-res showcase sheet so we can visually inspect every single model!
"""
import math
import shutil
from pathlib import Path
import bpy

FBX_DIR = Path("/home/pramudyanuar/roblox-games/boing-bounce-to-space/assets/models_fbx")
OUT_PNG = FBX_DIR / "preview_viral_gear_and_beds.png"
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
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = False
    scene.render.resolution_x = res_x
    scene.render.resolution_y = res_y

    world = bpy.data.worlds.new("StudioWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs[0].default_value = bg_col
        bg.inputs[1].default_value = 0.95

    bpy.ops.object.light_add(type="SUN", location=(25, -35, 50))
    sun = bpy.context.active_object
    sun.data.energy = 3.2
    sun.rotation_euler = (math.radians(48), math.radians(12), math.radians(28))

    bpy.ops.object.light_add(type="AREA", location=(-22, -26, 22))
    fill = bpy.context.active_object
    fill.data.energy = 1400
    fill.data.size = 20
    return scene


# 1. Render crisp 256x256 3D Shop Icons for ALL 21 Viral Models!
icon_specs = [
    # 6 Beds
    ("Bed_T1_Kapuk",           "icon_bed_kapuk.png",           "bed",  (0.14, 0.24, 0.42, 1.0)),
    ("Bed_T2_Springbed",       "icon_bed_springbed.png",       "bed",  (0.12, 0.20, 0.46, 1.0)),
    ("Bed_T3_Sirkus",          "icon_bed_sirkus.png",          "bed",  (0.34, 0.12, 0.14, 1.0)),
    ("Bed_T4_Hidrolik",        "icon_bed_hidrolik.png",        "bed",  (0.14, 0.14, 0.20, 1.0)),
    ("Bed_T5_AwanPetir",       "icon_bed_awanpetir.png",       "bed",  (0.14, 0.26, 0.48, 1.0)),
    ("Bed_T6_PortalGravitasi", "icon_bed_portalgravitasi.png", "bed",  (0.14, 0.06, 0.26, 1.0)),
    # 8 Shoes
    ("Shoe_T1_SandalJepit",    "icon_shoe_sandaljepit.png",    "shoe", (0.10, 0.28, 0.22, 1.0)),
    ("Shoe_T2_SepatuOlahraga", "icon_shoe_olahraga.png",       "shoe", (0.10, 0.24, 0.36, 1.0)),
    ("Shoe_T3_SepatuPer",      "icon_shoe_per.png",            "shoe", (0.34, 0.10, 0.14, 1.0)),
    ("Shoe_T4_SepatuRoket",    "icon_shoe_roket.png",          "shoe", (0.36, 0.10, 0.12, 1.0)),
    ("Shoe_T5_SepatuPetir",    "icon_shoe_petir.png",          "shoe", (0.10, 0.18, 0.42, 1.0)),
    ("Shoe_T6_SepatuNaga",     "icon_shoe_naga.png",           "shoe", (0.10, 0.16, 0.30, 1.0)),
    ("Shoe_T7_SepatuKosmik",   "icon_shoe_kosmik.png",         "shoe", (0.18, 0.08, 0.36, 1.0)),
    ("Shoe_T8_SepatuDewa",     "icon_shoe_dewa.png",           "shoe", (0.26, 0.18, 0.36, 1.0)),
    # 7 Wings
    ("Wing_T2_SayapKertas",    "icon_wing_kertas.png",         "wing", (0.28, 0.20, 0.12, 1.0)),
    ("Wing_T3_SayapKupu",      "icon_wing_kupu.png",           "wing", (0.08, 0.24, 0.44, 1.0)),
    ("Wing_T4_SayapMalaikat",  "icon_wing_malaikat.png",       "wing", (0.30, 0.12, 0.36, 1.0)),
    ("Wing_T5_SayapJet",       "icon_wing_jet.png",            "wing", (0.10, 0.18, 0.38, 1.0)),
    ("Wing_T6_SayapNaga",      "icon_wing_naga.png",           "wing", (0.30, 0.08, 0.10, 1.0)),
    ("Wing_T7_SayapGalaksi",   "icon_wing_galaksi.png",        "wing", (0.14, 0.06, 0.30, 1.0)),
    ("Wing_T8_SayapDewa",      "icon_wing_dewa.png",           "wing", (0.26, 0.16, 0.34, 1.0)),
]

for fbx_stem, png_name, kind, bg_col in icon_specs:
    scene = setup_scene(256, 256, 10, bg_col)
    fpath = FBX_DIR / f"{fbx_stem}.fbx"
    bpy.ops.import_scene.fbx(filepath=str(fpath))
    for obj in bpy.context.scene.objects:
        if obj.type == "MESH":
            if kind == "shoe":
                obj.rotation_euler.z += math.radians(122)
            elif kind == "bed":
                obj.rotation_euler.z += math.radians(-35)
    if kind == "shoe":
        bpy.ops.object.camera_add(location=(0, -7.8, 3.6))
        cam = bpy.context.active_object
        cam.rotation_euler = (math.radians(72), 0, 0)
        cam.data.lens = 35
    elif kind == "bed":
        bpy.ops.object.camera_add(location=(0, -17.5, 11.5))
        cam = bpy.context.active_object
        cam.rotation_euler = (math.radians(60), 0, 0)
        cam.data.lens = 34
    else:
        bpy.ops.object.camera_add(location=(0, -16.8, 1.6))
        cam = bpy.context.active_object
        cam.rotation_euler = (math.radians(86), 0, 0)
        cam.data.lens = 32
    scene.camera = cam
    out_file = UI_TEX_DIR / png_name
    scene.render.filepath = str(out_file)
    bpy.ops.render.render(write_still=True)
    shutil.copy2(out_file, STUDIO_TEX_DIR / png_name)
    print(f"[ICON] {png_name}")

# 2. Full 3-Row Showcase Preview (Row 1 = 7 Wings, Row 2 = 6 Beds, Row 3 = 8 Shoes!)
scene = setup_scene(1600, 960, 16, (0.10, 0.12, 0.22, 1.0))
bpy.ops.mesh.primitive_plane_add(size=240, location=(0, 12, 0))
plane = bpy.context.active_object
mat_g = bpy.data.materials.new("GroundMat")
mat_g.use_nodes = True
mat_g.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.14, 0.16, 0.28, 1.0)
plane.data.materials.append(mat_g)

rows = [
    # Wings (Back top row)
    ("Wing_T2_SayapKertas.fbx",   (-36, 22, 8.0), 0.72, 0),
    ("Wing_T3_SayapKupu.fbx",     (-24, 22, 8.0), 0.78, 0),
    ("Wing_T4_SayapMalaikat.fbx", (-12, 22, 8.0), 0.68, 0),
    ("Wing_T5_SayapJet.fbx",      (0,   22, 8.0), 0.66, 0),
    ("Wing_T6_SayapNaga.fbx",     (12,  22, 8.0), 0.66, 0),
    ("Wing_T7_SayapGalaksi.fbx",  (24,  22, 8.0), 0.64, 0),
    ("Wing_T8_SayapDewa.fbx",     (36,  22, 8.2), 0.60, 0),
    # Beds (Middle row)
    ("Bed_T1_Kapuk.fbx",           (-32, 4, 0), 0.82, -25),
    ("Bed_T2_Springbed.fbx",       (-19, 4, 0), 0.82, -25),
    ("Bed_T3_Sirkus.fbx",          (-6,  4, 0), 0.82, -25),
    ("Bed_T4_Hidrolik.fbx",        (6,   4, 0), 0.82, -25),
    ("Bed_T5_AwanPetir.fbx",       (19,  4, 0), 0.82, -25),
    ("Bed_T6_PortalGravitasi.fbx", (32,  4, 0), 0.82, -25),
    # Shoes (Front row)
    ("Shoe_T1_SandalJepit.fbx",    (-24.5, -13, 0), 1.05, 118),
    ("Shoe_T2_SepatuOlahraga.fbx", (-17.5, -13, 0), 1.05, 118),
    ("Shoe_T3_SepatuPer.fbx",      (-10.5, -13, 0), 1.00, 118),
    ("Shoe_T4_SepatuRoket.fbx",    (-3.5,  -13, 0), 1.00, 118),
    ("Shoe_T5_SepatuPetir.fbx",    (3.5,   -13, 0), 1.00, 118),
    ("Shoe_T6_SepatuNaga.fbx",     (10.5,  -13, 0), 1.00, 118),
    ("Shoe_T7_SepatuKosmik.fbx",   (17.5,  -13, 0), 1.00, 118),
    ("Shoe_T8_SepatuDewa.fbx",     (24.5,  -13, 0), 1.00, 118),
]

for fname, loc, sc, rotz in rows:
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=str(FBX_DIR / fname))
    for o in set(bpy.data.objects) - before:
        o.scale = (o.scale.x * sc, o.scale.y * sc, o.scale.z * sc)
        o.location.x += loc[0]
        o.location.y += loc[1]
        o.location.z += loc[2]
        if rotz != 0:
            o.rotation_euler.z += math.radians(rotz)

bpy.ops.object.camera_add(location=(0, -54, 24))
cam = bpy.context.active_object
cam.rotation_euler = (math.radians(67), 0, 0)
cam.data.lens = 28
scene.camera = cam
scene.render.filepath = str(OUT_PNG)
bpy.ops.render.render(write_still=True)
print(f"[PREVIEW] Rendered {OUT_PNG}")
