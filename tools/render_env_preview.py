import bpy
import math
import os

FBX_DIR = "/home/pramudyanuar/roblox-games/boing-bounce-to-space/assets/models_fbx"
OUT_PNG = "/home/pramudyanuar/roblox-games/boing-bounce-to-space/assets/models_fbx/preview_3d_env_showcase.png"

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = 'CYCLES'
scene.cycles.device = 'CPU'
scene.cycles.samples = 20
scene.cycles.use_denoising = False
scene.render.resolution_x = 1280
scene.render.resolution_y = 720
scene.render.filepath = OUT_PNG

world = bpy.data.worlds.new("SkyWorld")
scene.world = world
world.use_nodes = True
bg = world.node_tree.nodes.get("Background")
if bg:
    bg.inputs[0].default_value = (0.18, 0.36, 0.72, 1.0)
    bg.inputs[1].default_value = 0.85

bpy.ops.object.light_add(type='SUN', location=(40, -50, 70))
sun = bpy.context.active_object
sun.data.energy = 3.5
sun.rotation_euler = (math.radians(45), math.radians(15), math.radians(30))

bpy.ops.object.light_add(type='AREA', location=(-40, -40, 40))
fill = bpy.context.active_object
fill.data.energy = 1800
fill.data.size = 30

# Arrange all 11 Environment/BG models cleanly in 2 rows
layout = [
    ("Env_BedroomStarter.fbx",   (-52, -10, 0),   0.95),
    ("Env_Townhouse.fbx",        (-22, -10, 0),   0.85),
    ("Env_FloatingIsland.fbx",   (8,   -10, 12),  1.15),
    ("Env_CloudFluffy.fbx",      (32,  -10, 10),  1.35),
    ("Env_HotAirBalloon.fbx",    (52,  -10, 6),   1.25),

    ("Env_MiniPlane.fbx",        (-48, 22, 24),   1.45),
    ("Env_Satellite.fbx",        (-24, 22, 25),   1.55),
    ("Env_Asteroid.fbx",         (-4,  22, 25),   1.65),
    ("Env_CrescentMoon.fbx",     (18,  22, 26),   0.85),
    ("Env_RingedPlanet.fbx",     (42,  22, 27),   0.72),
    ("Env_TrueEndingPortal.fbx", (64,  22, 26),   0.48),
]

for fname, pos, sc in layout:
    fpath = os.path.join(FBX_DIR, fname)
    if not os.path.exists(fpath):
        continue
    before = set(bpy.context.scene.objects)
    bpy.ops.import_scene.fbx(filepath=fpath)
    after = set(bpy.context.scene.objects) - before
    for obj in after:
        obj.location.x += pos[0]
        obj.location.y += pos[1]
        obj.location.z += pos[2]
        obj.scale = (obj.scale.x * sc, obj.scale.y * sc, obj.scale.z * sc)

bpy.ops.object.camera_add(location=(6, -125, 38))
cam = bpy.context.active_object
cam.rotation_euler = (math.radians(78), 0, 0)
cam.data.lens = 30
scene.camera = cam

bpy.ops.render.render(write_still=True)
print("[ENV PREVIEW RENDERED]", OUT_PNG)
