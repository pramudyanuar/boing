import bpy
import math
import os

FBX_DIR = "/home/pramudyanuar/roblox-games/boing-bounce-to-space/assets/models_fbx"
OUT_PNG = "/home/pramudyanuar/roblox-games/boing-bounce-to-space/assets/models_fbx/preview_3d_upgrade_pack.png"

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = 'CYCLES'
scene.cycles.device = 'CPU'
scene.cycles.samples = 24
scene.cycles.use_denoising = False
scene.render.resolution_x = 1440
scene.render.resolution_y = 810
scene.render.filepath = OUT_PNG

world = bpy.data.worlds.new("StudioWorld")
scene.world = world
world.use_nodes = True
bg = world.node_tree.nodes.get("Background")
if bg:
    bg.inputs[0].default_value = (0.14, 0.17, 0.28, 1.0)
    bg.inputs[1].default_value = 0.9

bpy.ops.object.light_add(type='SUN', location=(25, -35, 50))
sun = bpy.context.active_object
sun.data.energy = 3.2
sun.rotation_euler = (math.radians(48), math.radians(12), math.radians(28))

bpy.ops.object.light_add(type='AREA', location=(-28, -32, 26))
fill = bpy.context.active_object
fill.data.energy = 1600
fill.data.size = 24

# Ground plane
bpy.ops.mesh.primitive_plane_add(size=180, location=(0, 10, 0))
plane = bpy.context.active_object
mat_g = bpy.data.materials.new("GroundMat")
mat_g.use_nodes = True
mat_g.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.18, 0.22, 0.34, 1.0)
plane.data.materials.append(mat_g)

# Note: In our Blender scripts, +Y is Roblox -Z (Front facing player).
# Let's rotate objects 180 deg around Z so their +Y front faces the camera at -Y!
layout = [
    # Back row: 3 upgraded Environment models
    ("Env_OrganicTree.fbx",    (-26, 20, 0),    0.85, math.radians(180)),
    ("Env_Townhouse.fbx",      (0,   24, 0),    0.58, math.radians(12)),
    ("Env_CrescentMoon.fbx",   (26,  20, 10),   0.65, math.radians(180)),

    # Middle row: 3 sculpted 3D Eggs
    ("Egg_T1_Awan.fbx",        (-11, 2, 0),     1.25, math.radians(180)),
    ("Egg_T2_Galaksi.fbx",     (0,   2, 0),     1.25, math.radians(180)),
    ("Egg_T3_Mythic.fbx",      (11,  2, 0),     1.25, math.radians(180)),

    # Front row: 10 sculpted Kawaii Chibi 3D Pets (2 staggered rows of 5)
    ("Pet_BantalImut.fbx",     (-14, -9, 0),    1.45, math.radians(180)),
    ("Pet_BebekKaret.fbx",     (-7,  -9, 0),    1.45, math.radians(180)),
    ("Pet_KucingAwan.fbx",     (0,   -9, 0),    1.45, math.radians(180)),
    ("Pet_KucingAstronot.fbx", (7,   -9, 0),    1.45, math.radians(180)),
    ("Pet_AlienHijau.fbx",     (14,  -9, 0),    1.45, math.radians(180)),

    ("Pet_NagaMini.fbx",       (-14, -15, 0),   1.35, math.radians(180)),
    ("Pet_BintangKomet.fbx",   (-7,  -15, 0),   1.35, math.radians(180)),
    ("Pet_RajaGalaksi.fbx",    (0,   -15, 0),   1.35, math.radians(180)),
    ("Pet_NagaKosmik.fbx",     (7,   -15, 0),   1.35, math.radians(180)),
    ("Pet_DewaKasur.fbx",      (14,  -15, 0),   1.35, math.radians(180)),
]

for fname, pos, sc, rot_z in layout:
    fpath = os.path.join(FBX_DIR, fname)
    if not os.path.exists(fpath):
        print("[MISSING]", fpath)
        continue
    before = set(bpy.context.scene.objects)
    bpy.ops.import_scene.fbx(filepath=fpath)
    after = set(bpy.context.scene.objects) - before
    for obj in after:
        obj.location.x += pos[0]
        obj.location.y += pos[1]
        obj.location.z += pos[2]
        obj.rotation_euler.z += rot_z
        obj.scale = (obj.scale.x * sc, obj.scale.y * sc, obj.scale.z * sc)

bpy.ops.object.camera_add(location=(0, -52, 22))
cam = bpy.context.active_object
cam.rotation_euler = (math.radians(67), 0, 0)
cam.data.lens = 34
scene.camera = cam

bpy.ops.render.render(write_still=True)
print("[UPGRADE PREVIEW RENDERED]", OUT_PNG)
