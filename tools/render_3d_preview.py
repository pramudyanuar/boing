import bpy
import math
import os

FBX_DIR = "/home/pramudyanuar/roblox-games/boing-bounce-to-space/assets/models_fbx"
OUT_PNG = "/home/pramudyanuar/roblox-games/boing-bounce-to-space/assets/models_fbx/preview_3d_showcase.png"

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = 'CYCLES'
scene.cycles.device = 'CPU'
scene.cycles.samples = 24
scene.cycles.use_denoising = False
scene.render.resolution_x = 1280
scene.render.resolution_y = 720
scene.render.filepath = OUT_PNG

# Bright studio sky background
world = bpy.data.worlds.new("StudioWorld")
scene.world = world
world.use_nodes = True
bg = world.node_tree.nodes.get("Background")
if bg:
    bg.inputs[0].default_value = (0.30, 0.65, 1.0, 1.0)
    bg.inputs[1].default_value = 0.85

# Studio lighting
bpy.ops.object.light_add(type='SUN', location=(20, -25, 35))
sun = bpy.context.active_object
sun.data.energy = 3.5
sun.rotation_euler = (math.radians(45), math.radians(15), math.radians(30))

bpy.ops.object.light_add(type='AREA', location=(-25, -20, 20))
fill = bpy.context.active_object
fill.data.energy = 800
fill.data.size = 20

# Ground plane
bpy.ops.mesh.primitive_plane_add(size=160, location=(0, 0, -0.05))
ground = bpy.context.active_object
mat_g = bpy.data.materials.new("GroundMat")
mat_g.use_nodes = True
mat_g.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.28, 0.68, 0.25, 1.0)
mat_g.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.85
ground.data.materials.append(mat_g)

# Arrange all 6 beds in front row & 4 props in back row
layout = [
    ("Bed_T1_Kapuk.fbx",          (-32, -8, 0), 1.0),
    ("Bed_T2_Springbed.fbx",      (-19, -8, 0), 1.0),
    ("Bed_T3_Sirkus.fbx",         (-6,  -8, 0), 1.0),
    ("Bed_T4_Hidrolik.fbx",       (7,   -8, 0), 1.0),
    ("Bed_T5_AwanPetir.fbx",      (20,  -8, 0), 1.0),
    ("Bed_T6_PortalGravitasi.fbx",(33,  -8, 0), 1.0),
    ("Prop_RocketPillow.fbx",     (-22, 12, 3.0), 2.5),
    ("Prop_AlarmCompanion.fbx",   (-6,  12, 3.5), 2.5),
    ("Env_OrganicTree.fbx",       (12,  14, 0.0), 0.7),
    ("Env_UFO.fbx",               (28,  12, 4.5), 1.0),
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

# Camera framing all 10 models
bpy.ops.object.camera_add(location=(0, -56, 26))
cam = bpy.context.active_object
cam.rotation_euler = (math.radians(66), 0, 0)
cam.data.lens = 38
scene.camera = cam

bpy.ops.render.render(write_still=True)
print("[PREVIEW RENDERED]", OUT_PNG)
