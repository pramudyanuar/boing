import bpy
import math
from pathlib import Path

OUT_DIR = Path("/home/pramudyanuar/roblox-games/boing-bounce-to-space/assets/models_fbx")
PREVIEW_PNG = OUT_DIR / "preview_bed_t1_normal.png"


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def hex_to_linear(hex_str: str):
    h = hex_str.lstrip("#")
    r, g, b = int(h[0:2], 16) / 255.0, int(h[2:4], 16) / 255.0, int(h[4:6], 16) / 255.0
    def lin(c):
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return (lin(r), lin(g), lin(b), 1.0)


def make_mat(name: str, hex_col: str, rough: float = 0.48, metallic: float = 0.0):
    m = bpy.data.materials.new(name=name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = hex_to_linear(hex_col)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metallic
    return m


def add_box(name, size, loc, mat, bevel=0.08, rot=(0, 0, 0), segs=2):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(scale=True)
    if bevel > 0:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = min(bevel, min(size) * 0.42)
        mod.segments = segs
        bpy.ops.object.modifier_apply(modifier="Bevel")
    obj.data.materials.append(mat)
    for p in obj.data.polygons:
        p.use_smooth = True
    return obj


def add_sphere(name, r, loc, mat, scale=(1, 1, 1), segs=16, rings=10):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=rings, radius=r, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(scale=True)
    obj.data.materials.append(mat)
    for p in obj.data.polygons:
        p.use_smooth = True
    return obj


def join_parts(objs, name: str, pivot=(0, 0, 0)):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    joined = bpy.context.active_object
    joined.name = name
    bpy.context.scene.cursor.location = pivot
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    return joined


def build_normal_bed_t1():
    clear_scene()
    m_wood = make_mat("KasurWoodMain", "#B57442", 0.52)
    m_wood_dk = make_mat("KasurWoodDark", "#8A522A", 0.56)
    m_sheet = make_mat("KasurSheetCream", "#FFF8EC", 0.55)
    m_blanket = make_mat("KasurBlanketBlue", "#4DA6FF", 0.52)
    m_fold = make_mat("KasurFoldCoral", "#FF6B6B", 0.48)
    m_pillow = make_mat("KasurPillowWhite", "#FFFFFF", 0.50)

    # =========================================================================
    # 1. Bed_T1_Kapuk_Base: Classic Cozy Wooden Bedroom Bed Frame (9.8 x 13.4)
    #    Headboard at Blender +Y -> Roblox -Z (against back bedroom wall!)
    # =========================================================================
    base_parts = [
        # 4 Sturdy Wooden Bed Legs + Corner Posts
        add_box("PostBL", (0.85, 0.85, 5.2), (-4.55, 6.25, 2.6), m_wood_dk, 0.10),
        add_box("PostBR", (0.85, 0.85, 5.2), ( 4.55, 6.25, 2.6), m_wood_dk, 0.10),
        add_box("PostFL", (0.85, 0.85, 2.8), (-4.55, -6.25, 1.4), m_wood_dk, 0.10),
        add_box("PostFR", (0.85, 0.85, 2.8), ( 4.55, -6.25, 1.4), m_wood_dk, 0.10),
        # Cute rounded wooden caps on all 4 posts
        add_sphere("CapBL", 0.52, (-4.55, 6.25, 5.35), m_wood, (1, 1, 0.72), 12, 8),
        add_sphere("CapBR", 0.52, ( 4.55, 6.25, 5.35), m_wood, (1, 1, 0.72), 12, 8),
        add_sphere("CapFL", 0.48, (-4.55, -6.25, 2.95), m_wood, (1, 1, 0.72), 12, 8),
        add_sphere("CapFR", 0.48, ( 4.55, -6.25, 2.95), m_wood, (1, 1, 0.72), 12, 8),
        # Wooden Side Rails & Support Platform (clean normal bed height!)
        add_box("SideRailL", (0.55, 12.4, 1.15), (-4.55, 0.0, 1.35), m_wood, 0.08),
        add_box("SideRailR", (0.55, 12.4, 1.15), ( 4.55, 0.0, 1.35), m_wood, 0.08),
        add_box("BedDeck",   (8.8,  12.2, 0.45), ( 0.0,  0.0, 1.25), m_wood_dk, 0.04),
        # Classic Slatted Wooden Headboard (+Y back)
        add_box("HeadTopRail", (8.8, 0.55, 0.72), (0, 6.25, 4.65), m_wood, 0.08),
        add_box("HeadMidPanel", (8.4, 0.36, 2.45), (0, 6.25, 3.05), m_wood, 0.06),
        # Low Wooden Footboard (-Y front)
        add_box("FootRail", (8.8, 0.55, 1.55), (0, -6.25, 1.75), m_wood, 0.08),
    ]
    # Vertical decorative grooves/slats on headboard
    for sx in (-3.0, -1.5, 0.0, 1.5, 3.0):
        base_parts.append(add_box(f"HeadSlat_{sx}", (0.32, 0.48, 2.5), (sx, 6.25, 3.05), m_wood_dk, 0.04))

    join_parts(base_parts, "Bed_T1_Kapuk_Base", pivot=(0, 0, 0))

    # =========================================================================
    # 2. Bed_T1_Kapuk_Top: Crisp Flat Rectangular Mattress + Folded Blanket + 2 Pillows!
    # =========================================================================
    top_parts = [
        # Clean, crisp, flat rectangular bedroom mattress (NOT a puffy balloon!)
        add_box("NormalMattress", (8.55, 11.95, 1.35), (0, 0.0, 2.15), m_sheet, 0.18),
        # Neat sky-blue blanket draped smoothly over the lower 60% of the bed
        add_box("BlanketTop",   (8.75, 7.65, 0.28), (0, -2.15, 2.86), m_blanket, 0.10),
        add_box("BlanketSideL", (0.24, 7.65, 1.25), (-4.32, -2.15, 2.32), m_blanket, 0.08),
        add_box("BlanketSideR", (0.24, 7.65, 1.25), ( 4.32, -2.15, 2.32), m_blanket, 0.08),
        add_box("BlanketFoot",  (8.75, 0.26, 1.25), ( 0.0, -5.92, 2.32), m_blanket, 0.08),
        # Cozy folded coral-red cuff across the top edge of the blanket!
        add_box("BlanketCuff",  (8.84, 1.35, 0.36), (0, 1.42, 2.94), m_fold, 0.12),
        # 2 Crisp Rectangular Bedroom Pillows neatly resting against the headboard!
        add_box("PillowL", (3.55, 2.15, 0.72), (-2.05, 4.45, 3.16), m_pillow, 0.24, rot=(0.14, 0, 0)),
        add_box("PillowR", (3.55, 2.15, 0.72), ( 2.05, 4.45, 3.16), m_pillow, 0.24, rot=(0.14, 0, 0)),
    ]
    join_parts(top_parts, "Bed_T1_Kapuk_Top", pivot=(0, 0, 0))

    # Export clean FBX
    out_path = OUT_DIR / "Bed_T1_Kapuk.fbx"
    bpy.ops.export_scene.fbx(
        filepath=str(out_path),
        use_selection=False,
        apply_scale_options="FBX_SCALE_ALL",
        axis_forward="-Z",
        axis_up="Y",
        mesh_smooth_type="FACE",
        path_mode="COPY",
        embed_textures=True,
    )
    print("[EXPORTED] Normal Bedroom Bed_T1_Kapuk.fbx")

    # Quick studio preview render to visually verify!
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 18
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 960
    scene.render.resolution_y = 640
    scene.render.filepath = str(PREVIEW_PNG)

    world = bpy.data.worlds.new("W")
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.14, 0.18, 0.28, 1.0)

    bpy.ops.mesh.primitive_plane_add(size=80, location=(0, 0, 0))
    bpy.ops.object.light_add(type="SUN", location=(15, -18, 25))
    bpy.context.active_object.data.energy = 3.2
    bpy.context.active_object.rotation_euler = (math.radians(48), math.radians(12), math.radians(28))

    bpy.ops.object.camera_add(location=(11, -15, 9.5))
    cam = bpy.context.active_object
    direction = (0 - 11, 0 - (-15), 2.2 - 9.5)
    # Point camera cleanly at center of bed
    from mathutils import Vector
    cam.rotation_euler = Vector(direction).to_track_quat("-Z", "Y").to_euler()
    cam.data.lens = 35
    scene.camera = cam
    bpy.ops.render.render(write_still=True)
    print("[PREVIEW]", PREVIEW_PNG)


if __name__ == "__main__":
    build_normal_bed_t1()
