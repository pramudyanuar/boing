#!/usr/bin/env python3
"""
Master Viral 3D Asset Overhaul for BOING! Bounce to Space
Sculpts 21 completely distinct, iconic, non-blobby 3D models in Blender 4.3:
  - 6 Viral Beds:   Bed_T1_Kapuk .. Bed_T6_PortalGravitasi (with Base / Springs / Top submeshes!)
  - 8 Viral Shoes:  Shoe_T1_SandalJepit .. Shoe_T8_SepatuDewa (distinct recognizable silhouettes!)
  - 7 Viral Wings:  Wing_T2_SayapKertas .. Wing_T8_SayapDewa (Wing_Center / Wing_Left / Wing_Right!)

Run with:
    /home/pramudyanuar/.local/opt/blender/blender --background --python tools/generate_viral_gear_and_beds_blender.py
"""

import math
from pathlib import Path
import bpy

OUT_DIR = Path("/home/pramudyanuar/roblox-games/boing-bounce-to-space/assets/models_fbx")
OUT_DIR.mkdir(parents=True, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def hex_to_lin(h: str):
    h = h.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))
    def lin(c): return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return (lin(r), lin(g), lin(b), 1.0)


def make_mat(name: str, hex_col: str, rough: float = 0.34, metal: float = 0.0, emission: float = 0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    col = hex_to_lin(hex_col)
    bsdf.inputs["Base Color"].default_value = col
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if emission > 0.0:
        bsdf.inputs["Emission Color"].default_value = col
        bsdf.inputs["Emission Strength"].default_value = emission
    return m


def shade_smooth(obj):
    for p in obj.data.polygons:
        p.use_smooth = True


def add_box(name, size, loc, mat, bevel=0.08, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    o.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel > 0:
        b = o.modifiers.new("Bevel", "BEVEL")
        b.width = min(bevel, min(size) * 0.42)
        b.segments = 2
        bpy.ops.object.modifier_apply(modifier="Bevel")
    shade_smooth(o)
    o.data.materials.append(mat)
    return o


def add_cyl(name, r, h, loc, mat, verts=20, rot=(0, 0, 0), scale=(1, 1, 1), bevel=0.0):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=h, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    o.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel > 0:
        b = o.modifiers.new("Bevel", "BEVEL")
        b.width = min(bevel, r * 0.35, h * 0.35)
        b.segments = 2
        bpy.ops.object.modifier_apply(modifier="Bevel")
    shade_smooth(o)
    o.data.materials.append(mat)
    return o


def add_cone(name, r1, r2, h, loc, mat, verts=16, rot=(0, 0, 0), scale=(1, 1, 1)):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=h, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    o.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    shade_smooth(o)
    o.data.materials.append(mat)
    return o


def add_sphere(name, r, loc, mat, scale=(1, 1, 1), segs=16, rings=10, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=rings, radius=r, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    o.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    shade_smooth(o)
    o.data.materials.append(mat)
    return o


def add_torus(name, maj_r, min_r, loc, mat, maj_seg=24, min_seg=10, rot=(0, 0, 0), scale=(1, 1, 1)):
    bpy.ops.mesh.primitive_torus_add(
        major_segments=maj_seg, minor_segments=min_seg,
        major_radius=maj_r, minor_radius=min_r, location=loc, rotation=rot
    )
    o = bpy.context.active_object
    o.name = name
    o.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    shade_smooth(o)
    o.data.materials.append(mat)
    return o


def add_helix_spring(name, xy, z0, z1, radius, turns, wire_r, mat):
    segs = int(turns * 14)
    curve_data = bpy.data.curves.new(name + "_c", type="CURVE")
    curve_data.dimensions = "3D"
    curve_data.bevel_depth = wire_r
    curve_data.bevel_resolution = 2
    spline = curve_data.splines.new("POLY")
    spline.points.add(segs)
    for i in range(segs + 1):
        t = i / segs
        ang = t * turns * math.pi * 2.0
        px = xy[0] + math.cos(ang) * radius
        py = xy[1] + math.sin(ang) * radius
        pz = z0 + (z1 - z0) * t
        spline.points[i].co = (px, py, pz, 1.0)
    co = bpy.data.objects.new(name, curve_data)
    bpy.context.collection.objects.link(co)
    bpy.ops.object.select_all(action="DESELECT")
    co.select_set(True)
    bpy.context.view_layer.objects.active = co
    bpy.ops.object.convert(target="MESH")
    o = bpy.context.active_object
    shade_smooth(o)
    o.data.materials.append(mat)
    return o


def join_parts(parts, name, pivot=(0, 0, 0)):
    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = name
    bpy.context.scene.cursor.location = pivot
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    return obj


def export_fbx(stem):
    out_path = OUT_DIR / f"{stem}.fbx"
    bpy.ops.export_scene.fbx(
        filepath=str(out_path),
        use_selection=False,
        apply_scale_options="FBX_SCALE_ALL",
        axis_forward="-Z",
        axis_up="Y",
        bake_space_transform=True,
        mesh_smooth_type="FACE",
        add_leaf_bones=False,
    )
    print(f"[EXPORTED] {stem}.fbx")


# =============================================================================
# SHARED CURATED PALETTE HELPERS (keeps palette clean & cohesive!)
# =============================================================================
PAL = {
    "white": "#F8FAFF",
    "cream": "#FFF4E0",
    "ivory": "#ECE8DE",
    "swallow_green": "#18B858",
    "swallow_dark": "#0E7A3A",
    "crocs_lime": "#3AE87C",
    "crocs_navy": "#1E2648",
    "red": "#E82C3C",
    "crimson": "#B81428",
    "orange": "#FF6B1A",
    "gold": "#FFB830",
    "yellow": "#FFE048",
    "sky": "#4DA6FF",
    "royal": "#2658D8",
    "cyan": "#3CEBFF",
    "pink": "#FF56B8",
    "coral": "#FF6B6B",
    "lavender": "#B68CFF",
    "purple": "#7C3AED",
    "indigo": "#1A1635",
    "obsidian": "#181A24",
    "carbon": "#252936",
    "steel": "#8C98AE",
    "chrome": "#DCE6F5",
    "wood_main": "#C27E49",
    "wood_dark": "#7A4522",
    "kraft": "#C99660",
    "kraft_dark": "#9E6D3B",
    "duct_tape": "#B8C2CE",
    "gallon_blue": "#38BDF8",
    "gallon_deep": "#0284C7",
    "black": "#0A0A10",
}


def mat(key, rough=0.35, metal=0.0, emission=0.0):
    return make_mat(f"M_{key}", PAL[key], rough=rough, metal=metal, emission=emission)


# =============================================================================
# PART A: 6 VIRAL BEDS (Each <= 11.4 studs, fits Bedroom cleanly!)
# =============================================================================

# 1. Bed_T1_Kapuk — "Kasur Kostan Tipis" (Wood frame + blue sheet + 2 pillows + Indonesian Guling!)
def build_bed_t1():
    clear_scene()
    m_wood = mat("wood_main", 0.48)
    m_dark = mat("wood_dark", 0.52)
    m_cream = mat("cream", 0.62)
    m_blue = mat("sky", 0.58)
    m_coral = mat("coral", 0.56)
    m_white = mat("white", 0.65)

    base = [
        add_box("SideL", (0.72, 12.2, 1.35), (-4.5, 0.0, 1.4), m_wood, 0.08),
        add_box("SideR", (0.72, 12.2, 1.35), ( 4.5, 0.0, 1.4), m_wood, 0.08),
        add_box("BaseDeck", (8.6, 11.8, 0.55), (0.0, 0.0, 1.25), m_dark, 0.05),
        add_box("FootRail", (9.2, 0.78, 2.0), (0.0, -6.15, 1.7), m_wood, 0.10),
        add_box("FootCap", (9.6, 0.92, 0.36), (0.0, -6.15, 2.8), m_dark, 0.08),
        add_box("HeadPanel", (9.2, 0.78, 3.3), (0.0, 6.15, 3.0), m_wood, 0.10),
        add_box("HeadCap", (9.7, 0.96, 0.44), (0.0, 6.15, 4.78), m_dark, 0.10),
    ]
    for sx in (-3.0, -1.5, 0.0, 1.5, 3.0):
        base.append(add_box(f"Slat_{sx}", (0.34, 0.84, 2.5), (sx, 6.15, 3.0), m_dark, 0.04))
    for px, py, h in [(-4.6, 6.15, 5.2), (4.6, 6.15, 5.2), (-4.6, -6.15, 3.1), (4.6, -6.15, 3.1)]:
        base.append(add_box("Post", (0.94, 0.94, h), (px, py, h * 0.5), m_dark, 0.12))
        base.append(add_sphere("Knob", 0.56, (px, py, h + 0.25), m_wood, (1, 1, 0.85), segs=12, rings=8))
    join_parts(base, "Bed_T1_Kapuk_Base")

    top = [
        add_box("Mattress", (8.6, 11.8, 1.45), (0.0, 0.0, 2.25), m_cream, 0.26),
        add_box("Blanket", (8.88, 7.6, 1.52), (0.0, -2.18, 2.29), m_blue, 0.26),
        add_box("BlanketFold", (8.94, 1.05, 0.38), (0.0, 1.55, 3.06), m_coral, 0.14),
        add_box("PillowL", (3.55, 2.35, 0.76), (-2.1, 4.05, 3.32), m_white, 0.28),
        add_box("PillowR", (3.55, 2.35, 0.76), ( 2.1, 4.05, 3.32), m_white, 0.28),
        # Iconic Indonesian GULING (bolster pillow) neatly resting along the right side!
        add_cyl("Guling", 0.68, 4.4, (2.65, -0.35, 3.45), m_white, verts=16, rot=(math.pi * 0.5, 0, 0.08), bevel=0.22),
        add_cyl("GulingEndA", 0.42, 0.28, (2.48, 1.92, 3.45), m_coral, verts=12, rot=(math.pi * 0.5, 0, 0.08)),
        add_cyl("GulingEndB", 0.42, 0.28, (2.82, -2.62, 3.45), m_coral, verts=12, rot=(math.pi * 0.5, 0, 0.08)),
    ]
    join_parts(top, "Bed_T1_Kapuk_Top")
    export_fbx("Bed_T1_Kapuk")


# 2. Bed_T2_Springbed — "Kasur Sultan Inoac" (Royal Plush Blue-Gold Hotel Springbed + 12 Gold Coils!)
def build_bed_t2():
    clear_scene()
    m_royal = mat("royal", 0.36)
    m_navy = mat("indigo", 0.42)
    m_gold = mat("gold", 0.22, metal=0.8)
    m_white = mat("white", 0.46)
    m_cream = mat("cream", 0.48)

    base = [
        add_box("SultanBase", (10.2, 10.6, 1.0), (0, 0, 0.50), m_navy, 0.20),
        add_box("GoldSkirt", (10.55, 10.95, 0.32), (0, 0, 0.92), m_gold, 0.08),
        add_box("RoyalHead", (10.4, 0.85, 3.8), (0, 5.1, 2.4), m_royal, 0.22),
        add_box("RoyalHeadGold", (10.7, 0.96, 0.42), (0, 5.1, 4.35), m_gold, 0.12),
    ]
    for sx in (-4.6, 4.6):
        for sy in (-4.8, 4.8):
            base.append(add_box("Corner", (1.25, 1.25, 1.1), (sx, sy, 0.55), m_gold, 0.14))
    join_parts(base, "Bed_T2_Springbed_Base")

    springs = []
    for sx in (-3.6, -1.2, 1.2, 3.6):
        for sy in (-3.8, 3.8):
            springs.append(add_helix_spring("Coil", (sx, sy), 0.95, 1.62, 0.45, 3.0, 0.11, m_gold))
    for sy in (-1.3, 1.3):
        for sx in (-3.6, 3.6):
            springs.append(add_helix_spring("CoilS", (sx, sy), 0.95, 1.62, 0.45, 3.0, 0.11, m_gold))
    join_parts(springs, "Bed_T2_Springbed_Springs")

    top = [
        add_box("PlushCore", (9.6, 10.0, 1.95), (0, -0.1, 2.72), m_cream, 0.42),
        add_box("RoyalPipingBot", (9.85, 10.25, 0.34), (0, -0.1, 1.98), m_royal, 0.10),
        add_box("GoldPipingTop", (9.8, 10.2, 0.22), (0, -0.1, 3.58), m_gold, 0.08),
        add_box("PillowSultanL", (3.6, 2.2, 0.82), (-2.2, 3.1, 4.02), m_white, 0.30),
        add_box("PillowSultanR", (3.6, 2.2, 0.82), ( 2.2, 3.1, 4.02), m_white, 0.30),
        add_box("RoyalRunner", (9.75, 2.6, 0.26), (0, -3.5, 3.70), m_royal, 0.12),
    ]
    for gx in (-2.5, 0.0, 2.5):
        for gy in (-1.2, 1.0):
            top.append(add_sphere("Tuft", 0.24, (gx, gy, 3.74), m_gold, (1, 1, 0.45), segs=10, rings=6))
    join_parts(top, "Bed_T2_Springbed_Top")
    export_fbx("Bed_T2_Springbed")


# 3. Bed_T3_Sirkus — "Trampolin Pasar Malam" (Colorful Carnival Stripes + Lighted Corner Poles + Star Mat!)
def build_bed_t3():
    clear_scene()
    m_red = mat("red", 0.34)
    m_yellow = mat("yellow", 0.26, emission=1.2)
    m_gold = mat("gold", 0.25, metal=0.65)
    m_white = mat("white", 0.42)
    m_blue = mat("royal", 0.38)
    m_cyan = mat("cyan", 0.24, emission=0.8)

    base = [
        add_cyl("Drum", 5.2, 1.95, (0, 0, 0.98), m_red, verts=16),
        add_torus("TopRim", 5.2, 0.36, (0, 0, 1.92), m_gold, maj_seg=24, min_seg=8),
        add_torus("BotRim", 5.25, 0.28, (0, 0, 0.26), m_white, maj_seg=24, min_seg=8),
    ]
    for i in range(8):
        ang = i * (math.pi / 4)
        col = m_white if i % 2 == 0 else m_yellow
        base.append(add_box(f"St_{i}", (1.15, 0.42, 1.65), (math.cos(ang) * 5.05, math.sin(ang) * 5.05, 1.0), col, 0.06, rot=(0, 0, ang + math.pi / 2)))
    join_parts(base, "Bed_T3_Sirkus_Base")

    poles = [add_torus("FairyRing", 4.95, 0.16, (0, 0, 3.4), m_red, maj_seg=24, min_seg=8)]
    for i in range(4):
        ang = i * (math.pi / 2) + math.pi / 4
        px, py = math.cos(ang) * 4.95, math.sin(ang) * 4.95
        poles.append(add_cyl("Pole", 0.24, 2.7, (px, py, 2.85), m_white, verts=12))
        poles.append(add_sphere("Bulb", 0.50, (px, py, 4.35), m_yellow, segs=12, rings=8))
    for i in range(8):
        ang = i * (math.pi / 4)
        poles.append(add_sphere("MiniBulb", 0.24, (math.cos(ang) * 4.95, math.sin(ang) * 4.95, 3.55), m_cyan if i % 2 == 0 else m_yellow, segs=8, rings=6))
    join_parts(poles, "Bed_T3_Sirkus_Springs")

    top = [
        add_cyl("NetPad", 4.8, 0.65, (0, 0, 2.2), m_blue, verts=24),
        add_cyl("RingOuter", 3.2, 0.70, (0, 0, 2.23), m_cyan, verts=20),
        add_cyl("RingInner", 1.75, 0.75, (0, 0, 2.26), m_red, verts=16),
        add_cyl("StarCore", 0.95, 0.80, (0, 0, 2.29), m_yellow, verts=5),
    ]
    join_parts(top, "Bed_T3_Sirkus_Top")
    export_fbx("Bed_T3_Sirkus")


# 4. Bed_T4_Hidrolik — "Kasur Hidrolik F1" (Carbon-Fiber Racing Platform + Coilover Shocks + Rear Spoiler!)
def build_bed_t4():
    clear_scene()
    m_carb = mat("carbon", 0.34, metal=0.4)
    m_obs = mat("obsidian", 0.42)
    m_red = mat("red", 0.24, metal=0.25)
    m_chrome = mat("chrome", 0.16, metal=0.92)
    m_yel = mat("yellow", 0.26, emission=0.8)
    m_white = mat("white", 0.36)

    base = [
        add_box("Chassis", (10.2, 10.6, 0.95), (0, 0, 0.48), m_carb, 0.16),
        add_box("RedSplitter", (10.6, 1.2, 0.36), (0, -5.0, 0.32), m_red, 0.08),
        add_box("SideSkirtL", (0.55, 10.6, 0.48), (-5.2, 0, 0.42), m_red, 0.08),
        add_box("SideSkirtR", (0.55, 10.6, 0.48), ( 5.2, 0, 0.42), m_red, 0.08),
    ]
    for sx in (-4.4, 4.4):
        for sy in (-4.4, 4.4):
            base.append(add_cyl("TirePad", 0.92, 0.42, (sx, sy, 0.22), m_obs, verts=14))
    join_parts(base, "Bed_T4_Hidrolik_Base")

    shocks = [add_cyl("MainJack", 1.3, 1.85, (0, 0, 1.85), m_chrome, verts=16)]
    for sx in (-3.6, 3.6):
        for sy in (-3.6, 3.6):
            shocks.append(add_cyl("Damper", 0.42, 1.8, (sx, sy, 1.85), m_chrome, verts=12))
            shocks.append(add_helix_spring("F1Coil", (sx, sy), 1.0, 2.5, 0.68, 3.0, 0.13, m_yel))
    join_parts(shocks, "Bed_T4_Hidrolik_Springs")

    top = [
        add_box("CarbonDeck", (9.8, 10.2, 1.1), (0, 0, 3.15), m_carb, 0.20),
        add_box("RaceStripeL", (1.2, 10.25, 1.16), (-1.4, 0, 3.16), m_red, 0.06),
        add_box("RaceStripeR", (1.2, 10.25, 1.16), ( 1.4, 0, 3.16), m_red, 0.06),
        add_box("RaceCenter", (0.45, 10.28, 1.18), (0.0, 0, 3.17), m_white, 0.04),
        # Iconic Rear F1 Wing Spoiler at headboard (+Y)!
        add_box("WingEndL", (0.35, 1.8, 2.2), (-4.4, 4.4, 4.6), m_red, 0.06),
        add_box("WingEndR", (0.35, 1.8, 2.2), ( 4.4, 4.4, 4.6), m_red, 0.06),
        add_box("WingBladeMain", (9.1, 1.55, 0.28), (0, 4.5, 5.2), m_carb, 0.06, rot=(0.24, 0, 0)),
        add_box("WingBladeDRS", (9.1, 0.82, 0.22), (0, 4.85, 5.75), m_yel, 0.05, rot=(0.32, 0, 0)),
    ]
    join_parts(top, "Bed_T4_Hidrolik_Top")
    export_fbx("Bed_T4_Hidrolik")


# 5. Bed_T5_AwanPetir — "Awan Kinton Nimbus" (Golden-Cream Flying Nimbus Cloud + Electric Speed Rings!)
def build_bed_t5():
    clear_scene()
    m_gold = mat("gold", 0.34, emission=0.35)
    m_yel = mat("yellow", 0.32, emission=0.75)
    m_cream = mat("cream", 0.45)
    m_cyan = mat("cyan", 0.18, emission=1.8)
    m_orange = mat("orange", 0.28, emission=0.6)

    base = [
        add_torus("NimbusHaloOuter", 4.8, 0.42, (0, 0, 0.55), m_gold, maj_seg=28, min_seg=10),
        add_cyl("NimbusDisc", 4.4, 0.32, (0, 0, 0.48), m_orange, verts=24),
    ]
    join_parts(base, "Bed_T5_AwanPetir_Base")

    springs = [
        add_torus("SpeedRing1", 3.9, 0.20, (0, 0, 1.35), m_cyan, maj_seg=24, min_seg=8),
        add_torus("SpeedRing2", 2.8, 0.18, (0, 0, 1.85), m_yel, maj_seg=22, min_seg=8),
    ]
    for sx in (-2.7, 2.7):
        for sy in (-2.7, 2.7):
            springs.append(add_helix_spring("NimCoil", (sx, sy), 0.72, 2.0, 0.44, 2.5, 0.11, m_cyan))
    join_parts(springs, "Bed_T5_AwanPetir_Springs")

    top = [
        add_box("CloudCenter", (6.8, 6.8, 1.55), (0, 0, 2.95), m_yel, 0.52),
    ]
    # Rich layered sculpted Golden Nimbus puffs
    for i in range(12):
        ang = i * (math.pi * 2 / 12)
        r = 3.55 if i % 2 == 0 else 3.25
        rad = 1.65 if i % 2 == 0 else 1.45
        m_c = m_gold if i % 3 == 0 else (m_yel if i % 3 == 1 else m_cream)
        top.append(add_sphere(f"Puff_{i}", rad, (math.cos(ang) * r, math.sin(ang) * r, 2.95 + (i % 2) * 0.22), m_c, (1.12, 1.12, 0.74), segs=12, rings=8))
    # Trailing Nimbus tail curl at back (+Y)
    top.append(add_sphere("Tail1", 1.15, (0, 4.9, 3.25), m_gold, (1.1, 1.3, 0.8), segs=12, rings=8))
    top.append(add_sphere("Tail2", 0.78, (0.85, 5.7, 3.65), m_yel, (1.0, 1.2, 0.75), segs=10, rings=7))
    # Stylized lightning aura crest
    top.append(add_box("Crest1", (0.75, 2.1, 0.35), (-0.3, 0.7, 3.85), m_cyan, 0.06, rot=(0, 0, 0.36)))
    top.append(add_box("Crest2", (0.75, 2.1, 0.35), ( 0.3, -0.7, 3.85), m_cyan, 0.06, rot=(0, 0, 0.36)))
    join_parts(top, "Bed_T5_AwanPetir_Top")
    export_fbx("Bed_T5_AwanPetir")


# 6. Bed_T6_PortalGravitasi — "Black Hole Sigma" (Interstellar Gargantua Event Horizon + Accretion Disk!)
def build_bed_t6():
    clear_scene()
    m_black = mat("black", 0.08, metal=0.1)
    m_obs = mat("obsidian", 0.24, metal=0.85)
    m_orange = mat("orange", 0.16, emission=2.6)
    m_gold = mat("gold", 0.18, emission=2.2)
    m_purple = mat("purple", 0.18, emission=2.4)
    m_cyan = mat("cyan", 0.16, emission=2.2)

    base = [
        add_torus("GravBase", 5.0, 0.68, (0, 0, 0.75), m_obs, maj_seg=28, min_seg=10),
        add_torus("BasePlasma", 5.55, 0.22, (0, 0, 0.75), m_purple, maj_seg=28, min_seg=8),
    ]
    for i in range(6):
        ang = i * (math.pi / 3)
        base.append(add_box(f"Pylon_{i}", (0.85, 1.35, 1.15), (math.cos(ang) * 5.0, math.sin(ang) * 5.0, 1.05), m_obs, 0.12, rot=(0, 0, ang)))
        base.append(add_box(f"PylonGlow_{i}", (0.35, 0.9, 0.95), (math.cos(ang) * 4.85, math.sin(ang) * 4.85, 1.25), m_orange, 0.06, rot=(0, 0, ang)))
    join_parts(base, "Bed_T6_Portal_Base")

    springs = [
        add_torus("LensRing1", 4.15, 0.20, (0, 0, 1.85), m_orange, maj_seg=26, min_seg=8),
        add_torus("LensRing2", 3.10, 0.18, (0, 0, 2.35), m_cyan, maj_seg=24, min_seg=8),
    ]
    join_parts(springs, "Bed_T6_Portal_Springs")

    top = [
        # Pitch-black Event Horizon Core!
        add_cyl("EventHorizon", 3.15, 0.42, (0, 0, 3.05), m_black, verts=28),
        # Blazing Interstellar Accretion Disk!
        add_torus("AccretionInner", 3.35, 0.26, (0, 0, 3.12), m_gold, maj_seg=28, min_seg=8),
        add_torus("AccretionMid", 4.30, 0.30, (0, 0, 3.08), m_orange, maj_seg=28, min_seg=8),
        add_torus("AccretionOuter", 5.05, 0.18, (0, 0, 3.05), m_purple, maj_seg=28, min_seg=8),
        # Tilted Gravitational Lensing Arch over the back edge!
        add_torus("LensingHalo", 3.8, 0.16, (0, 0.4, 4.1), m_gold, maj_seg=24, min_seg=8, rot=(0.45, 0.15, 0)),
        # Orbiting micro-debris asteroids
        add_sphere("Orb1", 0.52, (-4.7, 2.0, 3.9), m_cyan, segs=10, rings=7),
        add_sphere("Orb2", 0.44, ( 4.6, -2.1, 3.7), m_orange, segs=10, rings=7),
    ]
    join_parts(top, "Bed_T6_Portal_Top")
    export_fbx("Bed_T6_PortalGravitasi")


# =============================================================================
# PART B: 8 VIRAL SHOES (Distinct sculpted silhouettes! Toe points +Y in Blender -> -Z forward!)
# =============================================================================

# 1. Shoe_T1_SandalJepit — "Swallow Legend" (Iconic White + Green Indonesian Sandal Swallow!)
def build_shoe_t1():
    clear_scene()
    m_white = mat("white", 0.52)
    m_green = mat("swallow_green", 0.42)
    m_gdark = mat("swallow_dark", 0.45)

    parts = [
        # Ergonomic tapered rubber sole (wider forefoot, rounded toe & heel!)
        add_box("SoleBot", (2.15, 3.35, 0.26), (0, 0.0, 0.13), m_green, 0.10),
        add_cyl("ToeBot", 1.10, 0.26, (0, 1.48, 0.13), m_green, verts=18, scale=(1.02, 0.92, 1.0)),
        add_cyl("HeelBot", 0.92, 0.26, (0, -1.52, 0.13), m_green, verts=16, scale=(1.0, 0.92, 1.0)),
        # Crisp white Swallow foam footbed on top
        add_box("SoleTop", (2.18, 3.38, 0.28), (0, 0.0, 0.38), m_white, 0.10),
        add_cyl("ToeTop", 1.12, 0.28, (0, 1.48, 0.38), m_white, verts=18, scale=(1.02, 0.92, 1.0)),
        add_cyl("HeelTop", 0.94, 0.28, (0, -1.52, 0.38), m_white, verts=16, scale=(1.0, 0.92, 1.0)),
        # Signature green heel stripe emblem
        add_box("HeelLogo", (0.95, 0.48, 0.08), (0, -1.25, 0.53), m_green, 0.03),
        # Classic green Y-strap + rounded toe plug!
        add_cyl("ToePlug", 0.18, 0.72, (0, 1.25, 0.82), m_gdark, verts=12, rot=(0.15, 0, 0)),
        add_box("StrapL", (0.34, 2.35, 0.20), (-0.54, 0.28, 0.98), m_green, 0.07, rot=(-0.22, 0.28, 0.42)),
        add_box("StrapR", (0.34, 2.35, 0.20), ( 0.54, 0.28, 0.98), m_green, 0.07, rot=(-0.22, -0.28, -0.42)),
        add_sphere("StrapBridge", 0.26, (0, 1.18, 1.16), m_gdark, (1.2, 1.0, 0.7), segs=12, rings=8),
    ]
    join_parts(parts, "Shoe_T1_SandalJepit")
    export_fbx("Shoe_T1_SandalJepit")


# 2. Shoe_T2_SepatuOlahraga — "Crocs Mode Sport" (Perforated Clog + Sport Heel Strap + Jibbitz Pins!)
def build_shoe_t2():
    clear_scene()
    m_lime = mat("crocs_lime", 0.38)
    m_navy = mat("crocs_navy", 0.42)
    m_white = mat("white", 0.36)
    m_gold = mat("gold", 0.24, emission=0.4)
    m_pink = mat("pink", 0.30)

    parts = [
        # Chunky cushioned Crocs sole with white racing band
        add_box("ClogSole", (2.35, 3.6, 0.52), (0, 0.0, 0.26), m_white, 0.16),
        add_cyl("SoleToe", 1.24, 0.52, (0, 1.45, 0.26), m_white, verts=18, scale=(1.02, 0.96, 1.0)),
        add_cyl("SoleHeel", 1.06, 0.52, (0, -1.52, 0.26), m_white, verts=16),
        add_box("SoleStripe", (2.42, 3.68, 0.14), (0, 0.0, 0.30), m_navy, 0.05),
        # Bulbous Iconic Crocs Upper Clog Shell!
        add_sphere("ToeShell", 1.32, (0, 0.95, 1.02), m_lime, (1.0, 1.48, 0.82), segs=18, rings=10),
        add_box("MidShell", (2.36, 1.95, 1.08), (0, -0.55, 0.96), m_lime, 0.34),
        add_cyl("FootOpening", 0.88, 0.78, (0, -0.82, 1.32), m_navy, verts=16, scale=(1.0, 1.15, 1.0)),
        # Iconic SPORT MODE Heel Strap locked behind the heel + side rivets!
        add_torus("SportStrap", 1.24, 0.18, (0, -1.25, 1.18), m_navy, maj_seg=20, min_seg=8, rot=(0.45, 0, 0), scale=(1.04, 1.0, 1.0)),
        add_cyl("RivetL", 0.22, 0.16, (-1.22, -0.45, 1.25), m_navy, verts=12, rot=(0, math.pi * 0.5, 0)),
        add_cyl("RivetR", 0.22, 0.16, ( 1.22, -0.45, 1.25), m_navy, verts=12, rot=(0, math.pi * 0.5, 0)),
        # Cute Jibbitz Charms pinned on top (Gold Star & Pink Crown!)
        add_cyl("JibbitzStar", 0.34, 0.16, (-0.42, 1.25, 1.95), m_gold, verts=5, rot=(0.22, -0.18, 0)),
        add_sphere("JibbitzHeart", 0.28, (0.45, 0.95, 1.96), m_pink, (1.1, 1.0, 0.55), segs=10, rings=7),
    ]
    # Iconic ventilation dots across the rounded Crocs toe vamp!
    for hx, hy, hz in [(-0.55, 1.75, 1.62), (0.0, 1.95, 1.56), (0.55, 1.75, 1.62), (-0.35, 1.38, 1.84), (0.35, 1.38, 1.84)]:
        parts.append(add_sphere("Hole", 0.16, (hx, hy, hz), m_navy, (1.0, 1.0, 0.5), segs=8, rings=6))
    join_parts(parts, "Shoe_T2_SepatuOlahraga")
    export_fbx("Shoe_T2_SepatuOlahraga")


# 3. Shoe_T3_SepatuPer — "Sneaker Hypebeast" (Classic Chicago Red-White-Black Jordan 1 High-Top!)
def build_shoe_t3():
    clear_scene()
    m_red = mat("red", 0.30)
    m_white = mat("white", 0.34)
    m_black = mat("obsidian", 0.32)
    m_gold = mat("gold", 0.22, metal=0.7)

    parts = [
        # Chunky Air-Jordan Outsole + Crisp White Midsole
        add_box("Outsole", (2.36, 4.15, 0.26), (0, 0.15, 0.13), m_red, 0.08),
        add_box("Midsole", (2.32, 4.10, 0.50), (0, 0.15, 0.48), m_white, 0.12),
        # Sleek Toe Box + Red Mudguard
        add_box("ToeWhite", (2.06, 1.65, 0.82), (0, 1.28, 1.02), m_white, 0.34),
        add_box("RedMudguard", (2.26, 1.15, 0.55), (0, 1.65, 0.88), m_red, 0.22),
        # Midfoot White Panels + Red Heel Counter
        add_box("MidUpper", (2.16, 1.85, 1.35), (0, -0.35, 1.28), m_white, 0.22),
        add_box("HeelRed", (2.24, 1.15, 1.38), (0, -1.35, 1.32), m_red, 0.22),
        # Iconic High-Top Ankle Collar (Red + Black Padding) + Tall Tongue!
        add_box("HighCollarRed", (2.12, 1.62, 1.05), (0, -0.95, 2.22), m_red, 0.20),
        add_box("AnkleBlack", (1.96, 1.48, 0.62), (0, -0.95, 2.72), m_black, 0.22),
        add_box("Tongue", (1.35, 0.42, 1.45), (0, 0.22, 2.35), m_white, 0.14, rot=(-0.38, 0, 0)),
        add_box("TongueTag", (0.72, 0.18, 0.34), (0, 0.42, 2.86), m_red, 0.04, rot=(-0.38, 0, 0)),
    ]
    # Crisp Black Swooshing Side Stripes on BOTH sides!
    for sx in (-1.12, 1.12):
        parts.append(add_box("SwooshA", (0.14, 1.65, 0.32), (sx, -0.35, 1.22), m_black, 0.04, rot=(0.24, 0, 0)))
        parts.append(add_box("SwooshB", (0.14, 0.85, 0.28), (sx, 0.48, 1.04), m_black, 0.04, rot=(-0.22, 0, 0)))
    # Crisp Black Laces + Gold Lace Lock!
    for ly, lz in [(0.95, 1.48), (0.62, 1.72), (0.30, 1.98), (0.02, 2.24)]:
        parts.append(add_box("Lace", (1.42, 0.20, 0.14), (0, ly, lz), m_black, 0.05))
    parts.append(add_box("LaceDubrae", (0.58, 0.24, 0.18), (0, 1.14, 1.42), m_gold, 0.04))
    join_parts(parts, "Shoe_T3_SepatuPer")
    export_fbx("Shoe_T3_SepatuPer")


# 4. Shoe_T4_SepatuRoket — "Sepatu Astro Boy" (Iconic MSCHF Big Red Boots + Rocket Jet Sole!)
def build_shoe_t4():
    clear_scene()
    m_red = mat("red", 0.18)
    m_crimson = mat("crimson", 0.22)
    m_cyan = mat("cyan", 0.18, emission=2.0)
    m_orange = mat("orange", 0.20, emission=1.8)
    m_chrome = mat("chrome", 0.18, metal=0.88)

    parts = [
        # Thick Chunky Red Astro Platform Sole + Jet Thruster Ring underneath!
        add_box("AstroSole", (2.48, 4.15, 0.65), (0, 0.22, 0.42), m_crimson, 0.26),
        add_cyl("JetNozzle", 0.72, 0.26, (0, -0.25, 0.12), m_chrome, verts=16),
        add_cyl("JetFlame", 0.56, 0.18, (0, -0.25, 0.05), m_cyan, verts=16),
        add_cyl("JetRing", 0.92, 0.16, (0, 1.15, 0.08), m_orange, verts=16),
        # Oversized Glossy Cartoon Rounded Dome Toe + Tall Cylindrical Boot Shaft!
        add_sphere("BigRedToe", 1.38, (0, 1.18, 1.25), m_red, (0.98, 1.25, 0.85), segs=18, rings=12),
        add_cyl("BootShaft", 1.24, 2.35, (0, -0.62, 1.98), m_red, verts=20, scale=(1.0, 1.08, 1.0), bevel=0.22),
        add_torus("BootCuff", 1.24, 0.22, (0, -0.62, 3.08), m_crimson, maj_seg=20, min_seg=8),
        # Twin Mini Retro Thruster Exhaust Pods on the Heel!
        add_cyl("HeelPodL", 0.36, 0.95, (-0.52, -1.92, 1.25), m_chrome, verts=12, rot=(1.15, 0, 0)),
        add_cyl("HeelPodR", 0.36, 0.95, ( 0.52, -1.92, 1.25), m_chrome, verts=12, rot=(1.15, 0, 0)),
        add_sphere("PodGlowL", 0.30, (-0.52, -2.35, 1.02), m_orange, segs=10, rings=7),
        add_sphere("PodGlowR", 0.30, ( 0.52, -2.35, 1.02), m_orange, segs=10, rings=7),
    ]
    join_parts(parts, "Shoe_T4_SepatuRoket")
    export_fbx("Shoe_T4_SepatuRoket")


# 5. Shoe_T5_SepatuPetir — "Sepatu Sonic Turbo" (Sleek Aerodynamic Red Runner + White Strap + Gold Buckle!)
def build_shoe_t5():
    clear_scene()
    m_red = mat("red", 0.22)
    m_white = mat("white", 0.30)
    m_gold = mat("gold", 0.18, metal=0.85)
    m_cyan = mat("cyan", 0.16, emission=2.2)
    m_carbon = mat("carbon", 0.35)

    parts = [
        # Thick White Vulcanized Sonic Racing Sole + Dark Grip
        add_box("GripBot", (2.28, 4.35, 0.20), (0, 0.25, 0.10), m_carbon, 0.08),
        add_box("WhiteSole", (2.34, 4.42, 0.48), (0, 0.25, 0.44), m_white, 0.16),
        # Streamlined Pointed Aerodynamic Crimson Body!
        add_sphere("SonicToe", 1.18, (0, 1.38, 1.05), m_red, (0.98, 1.55, 0.72), segs=18, rings=10),
        add_box("SonicMid", (2.16, 2.25, 1.25), (0, -0.35, 1.24), m_red, 0.36),
        # Iconic Bold White Center Strap + Gleaming Gold Buckle on BOTH sides!
        add_box("WhiteStrap", (2.36, 0.82, 1.28), (0, 0.38, 1.26), m_white, 0.14),
        add_box("GoldBuckleL", (0.24, 0.74, 0.62), (-1.22, 0.38, 1.22), m_gold, 0.06),
        add_box("GoldBuckleR", (0.24, 0.74, 0.62), ( 1.22, 0.38, 1.22), m_gold, 0.06),
        # Iconic White Folded Ankle Sock Cuff!
        add_torus("WhiteCuff", 1.06, 0.36, (0, -0.82, 2.05), m_white, maj_seg=18, min_seg=8, scale=(1.0, 1.12, 1.0)),
        # Swept Electric-Cyan Speed-Spark Winglets on the heel!
        add_box("SpeedFinL", (0.16, 1.45, 0.52), (-1.24, -1.45, 1.48), m_cyan, 0.04, rot=(0.35, 0, -0.25)),
        add_box("SpeedFinR", (0.16, 1.45, 0.52), ( 1.24, -1.45, 1.48), m_cyan, 0.04, rot=(0.35, 0,  0.25)),
    ]
    join_parts(parts, "Shoe_T5_SepatuPetir")
    export_fbx("Shoe_T5_SepatuPetir")


# 6. Shoe_T6_SepatuNaga — "Sepatu Cyber Mecha" (Gundam/Cyberpunk Armored Hover-Greaves!)
def build_shoe_t6():
    clear_scene()
    m_white = mat("white", 0.24)
    m_obs = mat("obsidian", 0.28, metal=0.5)
    m_royal = mat("royal", 0.26, metal=0.3)
    m_cyan = mat("cyan", 0.14, emission=2.4)
    m_gold = mat("gold", 0.20, metal=0.85)

    parts = [
        # Angular Obsidian Hover Sole + Glowing Cyan Plasma Repulsor
        add_box("MechaSole", (2.42, 4.45, 0.48), (0, 0.22, 0.24), m_obs, 0.08),
        add_box("PlasmaEdge", (2.52, 4.55, 0.16), (0, 0.22, 0.34), m_cyan, 0.04),
        # Sharp Beveled Gundam Toe Armor + Royal Blue Mid-Shield!
        add_box("ToeArmor", (2.15, 1.85, 0.88), (0, 1.38, 0.92), m_white, 0.10, rot=(0.18, 0, 0)),
        add_box("ToeCrest", (0.65, 1.65, 0.36), (0, 1.32, 1.38), m_royal, 0.05, rot=(0.22, 0, 0)),
        add_box("MidFrame", (2.25, 2.05, 1.45), (0, -0.35, 1.28), m_obs, 0.10),
        # High Angular Mecha Shin-Guard + Gold Hydraulic Ankle Hinges!
        add_box("ShinPlate", (1.85, 0.55, 1.65), (0, 0.32, 2.28), m_white, 0.08, rot=(-0.22, 0, 0)),
        add_box("ShinVFin", (1.25, 0.26, 0.42), (0, 0.58, 2.75), m_gold, 0.04, rot=(-0.22, 0, 0)),
        add_box("CollarArmor", (2.18, 1.55, 1.05), (0, -0.92, 2.35), m_white, 0.10),
    ]
    for sx in (-1.22, 1.22):
        parts.append(add_cyl("AnkleJoint", 0.42, 0.24, (sx, -0.62, 1.68), m_gold, verts=12, rot=(0, math.pi * 0.5, 0)))
        parts.append(add_box("SideVent", (0.20, 1.25, 0.28), (sx, 0.25, 1.15), m_cyan, 0.04))
        parts.append(add_box("HeelThruster", (0.52, 1.25, 0.65), (sx * 0.65, -2.05, 1.18), m_royal, 0.08, rot=(-0.28, 0, 0)))
        parts.append(add_box("ThrusterCore", (0.34, 0.25, 0.42), (sx * 0.65, -2.65, 1.02), m_cyan, 0.04))
    join_parts(parts, "Shoe_T6_SepatuNaga")
    export_fbx("Shoe_T6_SepatuNaga")


# 7. Shoe_T7_SepatuKosmik — "Sepatu Hollow Purple" (Red + Blue Orbiting Orbs -> Hollow Purple Sole!)
def build_shoe_t7():
    clear_scene()
    m_indigo = mat("indigo", 0.24, metal=0.4)
    m_purple = mat("purple", 0.16, emission=2.4)
    m_red = mat("red", 0.14, emission=2.6)
    m_cyan = mat("cyan", 0.14, emission=2.6)
    m_white = mat("white", 0.28)
    m_gold = mat("gold", 0.20, metal=0.8)

    parts = [
        # Blazing Hollow Purple Infinity Sole!
        add_box("HollowSole", (2.42, 4.35, 0.56), (0, 0.18, 0.28), m_purple, 0.18),
        add_box("SoleFrame", (2.48, 4.42, 0.22), (0, 0.18, 0.55), m_indigo, 0.06),
        # Sleek Midnight-Indigo Domain High-Top Boot!
        add_sphere("DomainToe", 1.22, (0, 1.22, 1.12), m_indigo, (0.98, 1.38, 0.78), segs=16, rings=10),
        add_box("DomainMid", (2.18, 2.25, 1.48), (0, -0.42, 1.38), m_indigo, 0.26),
        add_box("DomainCollar", (2.08, 1.55, 0.92), (0, -0.88, 2.42), m_indigo, 0.22),
        add_torus("VioletCollarGlow", 1.18, 0.16, (0, -0.88, 2.75), m_purple, maj_seg=20, min_seg=8),
        # Crisp White Energy Stripes on Vamp
        add_box("EnergyBand1", (1.65, 0.24, 0.18), (0, 0.85, 1.62), m_white, 0.05),
        add_box("EnergyBand2", (1.65, 0.24, 0.18), (0, 0.35, 1.88), m_purple, 0.05),
        # Iconic Hollow Purple Lore: Glowing RED Orb on Left + Glowing CYAN Orb on Right + Purple Ring!
        add_sphere("RedOrb", 0.42, (-1.58, -0.15, 1.55), m_red, segs=12, rings=8),
        add_sphere("BlueOrb", 0.42, ( 1.58, -0.15, 1.55), m_cyan, segs=12, rings=8),
        add_torus("InfinityOrbit", 1.58, 0.09, (0, -0.15, 1.55), m_gold, maj_seg=24, min_seg=6, rot=(0.35, 0.22, 0)),
    ]
    join_parts(parts, "Shoe_T7_SepatuKosmik")
    export_fbx("Shoe_T7_SepatuKosmik")


# 8. Shoe_T8_SepatuDewa — "Sepatu Aura +9999" (White-Gold-Diamond Celestial Kicks + Mini Angel Wings + Halo!)
def build_shoe_t8():
    clear_scene()
    m_white = mat("white", 0.18)
    m_gold = mat("gold", 0.18, metal=0.88, emission=0.35)
    m_cyan = mat("cyan", 0.14, emission=2.4)
    m_yel = mat("yellow", 0.18, emission=1.6)

    parts = [
        # Faceted Glowing Diamond Sole + Gold Trim!
        add_box("DiamondSole", (2.46, 4.42, 0.56), (0, 0.18, 0.28), m_cyan, 0.18),
        add_box("GoldSoleTrim", (2.54, 4.50, 0.22), (0, 0.18, 0.56), m_gold, 0.08),
        # Pearl-White Luxury Sculpted High-Top Body!
        add_sphere("AuraToe", 1.24, (0, 1.25, 1.14), m_white, (0.98, 1.38, 0.78), segs=18, rings=10),
        add_box("AuraMid", (2.22, 2.25, 1.50), (0, -0.42, 1.40), m_white, 0.28),
        add_box("AuraCollar", (2.14, 1.60, 0.96), (0, -0.88, 2.46), m_white, 0.24),
        # Gold Crown Lace Plate + Floating Golden Aura Halo around Ankle!
        add_box("GoldVamp", (1.28, 1.25, 0.26), (0, 0.65, 1.78), m_gold, 0.08, rot=(-0.38, 0, 0)),
        add_torus("AuraHalo", 1.42, 0.14, (0, -0.88, 2.95), m_yel, maj_seg=24, min_seg=8, rot=(0.15, 0, 0)),
    ]
    # Twin Sculpted Golden-White Mini Wings swept back on BOTH sides of the ankle!
    for s in (-1, 1):
        for fi, (fy, fz, flen) in enumerate([(-1.25, 2.25, 1.55), (-1.55, 1.75, 1.28), (-1.75, 1.28, 0.98)]):
            parts.append(add_box(
                f"MiniWing_{s}_{fi}", (0.18, flen, 0.36), (s * (1.24 + fi * 0.12), fy, fz),
                m_gold if fi == 0 else m_white, 0.06, rot=(0.42, 0, s * -0.28)
            ))
            parts.append(add_sphere(
                f"WingTip_{s}_{fi}", 0.16, (s * (1.38 + fi * 0.14), fy - flen * 0.48, fz + 0.22),
                m_cyan, segs=8, rings=6
            ))
    join_parts(parts, "Shoe_T8_SepatuDewa")
    export_fbx("Shoe_T8_SepatuDewa")


# =============================================================================
# PART C: 7 VIRAL WINGS (Wing_Center + Wing_Left + Wing_Right -> live flapping!)
# Wide dramatic silhouettes (~10-13 studs span!)
# =============================================================================

# 2. Wing_T2_SayapKertas — "Sayap Kardus DIY" (Cardboard Box Wings + Silver Duct Tape + Noodle Stripes!)
def build_wing_t2():
    clear_scene()
    m_kraft = mat("kraft", 0.68)
    m_kdark = mat("kraft_dark", 0.70)
    m_tape = mat("duct_tape", 0.34, metal=0.45)
    m_red = mat("red", 0.55)
    m_green = mat("swallow_green", 0.55)
    m_yel = mat("yellow", 0.50)

    join_parts([
        add_box("CardCenter", (1.65, 0.55, 1.75), (0, 0, 0), m_kraft, 0.08),
        add_box("TapeX1", (1.85, 0.62, 0.36), (0, 0, 0), m_tape, 0.04, rot=(0, 0.68, 0)),
        add_box("TapeX2", (1.85, 0.62, 0.36), (0, 0, 0), m_tape, 0.04, rot=(0, -0.68, 0)),
    ], "Wing_Center")

    for side, wname in [(-1, "Wing_Left"), (1, "Wing_Right")]:
        parts = [
            # Hand-cut chunky cardboard wing panels!
            add_box("PanelMain", (3.85, 0.28, 2.25), (side * 2.55, 0.12, 0.35), m_kraft, 0.06, rot=(0, side * -0.18, side * 0.12)),
            add_box("PanelTip", (2.15, 0.26, 1.55), (side * 4.95, 0.32, 0.82), m_kdark, 0.06, rot=(0, side * -0.28, side * 0.18)),
            add_box("PanelBot", (2.45, 0.26, 1.15), (side * 2.35, 0.16, -0.95), m_kdark, 0.06, rot=(0, side * 0.10, side * 0.12)),
            # Iconic Indomie-vibe Red / Yellow / Green cardboard box stripes!
            add_box("StripeR", (3.25, 0.32, 0.26), (side * 2.65, 0.12, 0.85), m_red, 0.03, rot=(0, side * -0.18, side * 0.12)),
            add_box("StripeY", (3.25, 0.32, 0.26), (side * 2.65, 0.12, 0.52), m_yel, 0.03, rot=(0, side * -0.18, side * 0.12)),
            add_box("StripeG", (3.25, 0.32, 0.26), (side * 2.65, 0.12, 0.19), m_green, 0.03, rot=(0, side * -0.18, side * 0.12)),
            # Silver duct tape patches!
            add_box("TapePatch", (0.72, 0.34, 1.45), (side * 1.15, 0.06, 0.15), m_tape, 0.04, rot=(0, side * -0.08, 0)),
        ]
        join_parts(parts, wname)
    export_fbx("Wing_T2_SayapKertas")


# 3. Wing_T3_SayapKupu — "Jetpack Galon Biru" (LEGENDARY Twin 19L Water Gallon Backpack + Water Boosters!)
def build_wing_t3():
    clear_scene()
    m_gal = mat("gallon_blue", 0.16)
    m_gdeep = mat("gallon_deep", 0.22)
    m_chrome = mat("chrome", 0.20, metal=0.88)
    m_red = mat("red", 0.32)
    m_white = mat("white", 0.30)
    m_cyan = mat("cyan", 0.14, emission=2.2)

    join_parts([
        add_box("HarnessBar", (2.65, 0.55, 0.65), (0, -0.15, 0.55), m_chrome, 0.08),
        add_box("HarnessBar2", (2.65, 0.55, 0.65), (0, -0.15, -0.65), m_chrome, 0.08),
        add_cyl("PressureGauge", 0.52, 0.42, (0, 0.22, 0.0), m_red, verts=16, rot=(math.pi * 0.5, 0, 0)),
        add_cyl("GaugeDial", 0.36, 0.46, (0, 0.22, 0.0), m_white, verts=14, rot=(math.pi * 0.5, 0, 0)),
    ], "Wing_Center")

    for side, wname in [(-1, "Wing_Left"), (1, "Wing_Right")]:
        gx = side * 1.55
        parts = [
            # Iconic 19-Liter Ribbed Blue Water Gallon Tank (upside-down as rocket thruster!)
            add_cyl("GallonBody", 1.12, 2.75, (gx, 0.45, 0.25), m_gal, verts=20, bevel=0.16),
            add_torus("Rib1", 1.12, 0.12, (gx, 0.45, 0.95), m_gdeep, maj_seg=20, min_seg=8),
            add_torus("Rib2", 1.12, 0.12, (gx, 0.45, 0.25), m_gdeep, maj_seg=20, min_seg=8),
            add_torus("Rib3", 1.12, 0.12, (gx, 0.45, -0.45), m_gdeep, maj_seg=20, min_seg=8),
            # Red-white label band around the gallon!
            add_cyl("LabelBand", 1.15, 0.62, (gx, 0.45, 0.58), m_white, verts=20),
            add_cyl("LabelRed", 1.16, 0.22, (gx, 0.45, 0.72), m_red, verts=20),
            # Tapered Gallon Neck pointing DOWN as pressurized water nozzle!
            add_cone("GallonNeck", 1.06, 0.44, 0.72, (gx, 0.45, -1.42), m_gal, verts=18),
            add_cyl("BottleCap", 0.48, 0.36, (gx, 0.45, -1.88), m_gdeep, verts=16),
            # Glowing Pressurized Water-Foam Jet Plume blasting out the bottom!
            add_cone("WaterJet", 0.65, 0.18, 1.65, (gx, 0.45, -2.75), m_cyan, verts=14, rot=(math.pi, 0, 0)),
            add_sphere("SplashFoam", 0.58, (gx, 0.45, -2.18), m_white, (1.1, 1.1, 0.7), segs=12, rings=8),
            # Side stabilizer fin strapped to the gallon
            add_box("GalFin", (1.25, 0.22, 1.35), (side * 2.95, 0.45, -0.15), m_red, 0.06, rot=(0, side * -0.25, 0)),
        ]
        join_parts(parts, wname)
    export_fbx("Wing_T3_SayapKupu")


# 4. Wing_T4_SayapMalaikat — "Sayap Kupu Y2K" (Iridescent Holographic Pink-Cyan Y2K Butterfly Wings!)
def build_wing_t4():
    clear_scene()
    m_pink = mat("pink", 0.18, emission=0.9)
    m_cyan = mat("cyan", 0.18, emission=1.1)
    m_lav = mat("lavender", 0.20, emission=0.8)
    m_chrome = mat("chrome", 0.14, metal=0.92)
    m_white = mat("white", 0.20, emission=0.8)

    join_parts([
        add_cyl("BroochRing", 0.85, 0.42, (0, 0, 0), m_chrome, verts=18, rot=(math.pi * 0.5, 0, 0)),
        add_sphere("BroochGem", 0.52, (0, 0.14, 0), m_cyan, (1.0, 0.55, 1.25), segs=12, rings=8),
    ], "Wing_Center")

    for side, wname in [(-1, "Wing_Left"), (1, "Wing_Right")]:
        parts = [
            # Large sweeping upper butterfly wing lobe (layered holographic blades + chrome frame!)
            add_sphere("UpperLobeOut", 2.15, (side * 3.15, 0.35, 1.55), m_chrome, (1.42, 0.14, 0.92), segs=18, rings=10, rot=(0, side * -0.32, side * 0.18)),
            add_sphere("UpperLobeIn", 1.92, (side * 3.10, 0.35, 1.55), m_pink, (1.38, 0.18, 0.86), segs=18, rings=10, rot=(0, side * -0.32, side * 0.18)),
            add_sphere("UpperGlow", 1.15, (side * 3.65, 0.42, 1.85), m_cyan, (1.28, 0.22, 0.72), segs=14, rings=8, rot=(0, side * -0.32, side * 0.18)),
            # Graceful lower teardrop butterfly lobe!
            add_sphere("LowerLobeOut", 1.55, (side * 2.35, 0.28, -1.25), m_chrome, (1.18, 0.14, 1.05), segs=16, rings=10, rot=(0, side * 0.35, side * 0.15)),
            add_sphere("LowerLobeIn", 1.36, (side * 2.32, 0.28, -1.25), m_lav, (1.14, 0.18, 0.98), segs=16, rings=10, rot=(0, side * 0.35, side * 0.15)),
            add_sphere("LowerDot", 0.58, (side * 2.55, 0.34, -1.45), m_white, (1.0, 0.25, 1.0), segs=12, rings=8),
            # Sleek Chrome Y2K Tribal Filigree Spikes!
            add_cone("SpikeTop", 0.26, 0.0, 2.2, (side * 5.8, 0.65, 2.75), m_chrome, verts=8, rot=(0, side * 1.15, side * 0.2)),
            add_cone("SpikeBot", 0.22, 0.0, 1.6, (side * 3.2, 0.42, -2.55), m_chrome, verts=8, rot=(0, side * 2.45, side * 0.15)),
        ]
        join_parts(parts, wname)
    export_fbx("Wing_T4_SayapMalaikat")


# 5. Wing_T5_SayapJet — "Sayap Gundam Zero" (Heroic White-Blue-Gold Mecha Wing Zero Vernier Blades!)
def build_wing_t5():
    clear_scene()
    m_white = mat("white", 0.22)
    m_royal = mat("royal", 0.24, metal=0.35)
    m_obs = mat("obsidian", 0.28, metal=0.6)
    m_gold = mat("gold", 0.20, metal=0.85)
    m_cyan = mat("cyan", 0.14, emission=2.4)

    join_parts([
        add_box("ThrusterPack", (1.95, 1.05, 2.15), (0, 0.15, 0), m_obs, 0.12),
        add_box("PackArmor", (1.65, 0.65, 1.75), (0, 0.55, 0.05), m_white, 0.10),
        add_cyl("ZeroCore", 0.45, 0.35, (0, 0.85, 0.05), m_cyan, verts=16, rot=(math.pi * 0.5, 0, 0)),
        add_cyl("CoreRim", 0.56, 0.24, (0, 0.78, 0.05), m_gold, verts=16, rot=(math.pi * 0.5, 0, 0)),
    ], "Wing_Center")

    for side, wname in [(-1, "Wing_Left"), (1, "Wing_Right")]:
        parts = [
            # Main Swept Mechanical Wing Binder Arm!
            add_box("MainArm", (4.8, 0.55, 1.05), (side * 2.85, 0.45, 1.35), m_royal, 0.10, rot=(0, side * -0.42, side * 0.22)),
            add_box("ArmTrim", (4.4, 0.62, 0.32), (side * 2.85, 0.48, 1.65), m_gold, 0.06, rot=(0, side * -0.42, side * 0.22)),
            add_cyl("Hinge", 0.52, 0.68, (side * 1.15, 0.35, 0.55), m_gold, verts=14, rot=(math.pi * 0.5, 0, 0)),
        ]
        # 5 Articulated Sharp Gundam Feather-Vernier Blades fanning outward!
        blade_cfg = [
            (5.45, 0.92, 2.35, 3.85, 0.68, -0.32),
            (4.85, 0.82, 1.35, 3.45, 0.64, -0.18),
            (4.25, 0.72, 0.38, 3.05, 0.60, -0.04),
            (3.65, 0.62, -0.58, 2.65, 0.56, 0.12),
            (3.05, 0.52, -1.52, 2.25, 0.52, 0.28),
        ]
        for bi, (bx, by, bz, blen, bh, ang) in enumerate(blade_cfg):
            parts.append(add_box(f"Blade_{bi}", (blen, 0.24, bh), (side * bx, by, bz), m_white, 0.05, rot=(0, side * ang, side * 0.22)))
            parts.append(add_box(f"BladeGlow_{bi}", (blen * 0.65, 0.28, 0.14), (side * bx, by, bz), m_cyan, 0.02, rot=(0, side * ang, side * 0.22)))
        join_parts(parts, wname)
    export_fbx("Wing_T5_SayapJet")


# 6. Wing_T6_SayapNaga — "Sayap Kaiju Api" (Fierce Obsidian-Crimson Kaiju Inferno Wings!)
def build_wing_t6():
    clear_scene()
    m_obs = mat("obsidian", 0.28, metal=0.4)
    m_crim = mat("crimson", 0.24, emission=0.7)
    m_orange = mat("orange", 0.16, emission=2.2)
    m_gold = mat("gold", 0.22, metal=0.8)

    join_parts([
        add_box("SpineCore", (1.65, 0.75, 2.15), (0, 0.15, 0), m_obs, 0.14),
        add_sphere("MagmaHeart", 0.55, (0, 0.45, 0.1), m_orange, (0.95, 0.65, 1.3), segs=12, rings=8),
    ], "Wing_Center")

    for side, wname in [(-1, "Wing_Left"), (1, "Wing_Right")]:
        parts = [
            # Sweeping Obsidian Kaiju Bone Spars + Horn Claw at the Elbow!
            add_box("BoneInner", (3.25, 0.42, 0.52), (side * 2.05, 0.35, 1.15), m_obs, 0.08, rot=(0, side * -0.48, side * 0.18)),
            add_box("BoneOuter", (3.65, 0.38, 0.44), (side * 4.75, 0.72, 1.65), m_obs, 0.08, rot=(0, side * 0.18, side * 0.26)),
            add_cone("ElbowHorn", 0.34, 0.0, 1.65, (side * 3.45, 0.52, 2.68), m_gold, verts=10, rot=(0, side * -0.35, side * 0.15)),
            # Jagged Sweeping Crimson & Molten-Orange Flame Membranes!
            add_box("Membrane1", (2.65, 0.18, 2.45), (side * 2.25, 0.42, -0.15), m_crim, 0.06, rot=(0, side * -0.14, side * 0.18)),
            add_box("Membrane2", (2.75, 0.18, 2.85), (side * 4.25, 0.72, 0.15), m_crim, 0.06, rot=(0, side * 0.08, side * 0.24)),
            add_box("Membrane3", (2.25, 0.18, 2.15), (side * 5.85, 1.05, 0.55), m_orange, 0.06, rot=(0, side * 0.28, side * 0.28)),
        ]
        # Glowing Molten Lava Ribs slashing down the wing!
        for rx, ry, rz, rlen, rang in [(2.4, 0.44, -0.35, 2.6, 0.25), (4.1, 0.74, -0.05, 3.0, 0.42), (5.5, 1.02, 0.45, 2.4, 0.62)]:
            parts.append(add_box("LavaRib", (0.24, 0.26, rlen), (side * rx, ry, rz), m_orange, 0.04, rot=(0, side * rang, side * 0.22)))
        join_parts(parts, wname)
    export_fbx("Wing_T6_SayapNaga")


# 7. Wing_T7_SayapGalaksi — "Sayap Domain Infinity" (Floating Cosmic Black-Violet-Cyan Crystal Wing Shards!)
def build_wing_t7():
    clear_scene()
    m_black = mat("black", 0.12)
    m_purple = mat("purple", 0.16, emission=2.2)
    m_cyan = mat("cyan", 0.14, emission=2.4)
    m_pink = mat("pink", 0.16, emission=2.0)
    m_gold = mat("gold", 0.18, metal=0.85, emission=0.8)

    join_parts([
        add_torus("DomainRing", 1.25, 0.16, (0, 0.25, 0.15), m_gold, maj_seg=26, min_seg=8, rot=(math.pi * 0.5, 0, 0)),
        add_cyl("VoidCenter", 0.98, 0.22, (0, 0.25, 0.15), m_black, verts=22, rot=(math.pi * 0.5, 0, 0)),
        add_torus("InnerGlow", 0.92, 0.10, (0, 0.34, 0.15), m_cyan, maj_seg=22, min_seg=8, rot=(math.pi * 0.5, 0, 0)),
    ], "Wing_Center")

    for side, wname in [(-1, "Wing_Left"), (1, "Wing_Right")]:
        parts = [
            # Curved Floating Golden Energy Arc!
            add_torus("EnergyArc", 2.85, 0.11, (side * 2.55, 0.45, 0.55), m_gold, maj_seg=24, min_seg=8, rot=(math.pi * 0.5, 0, side * 0.22), scale=(1.25, 0.72, 1.0)),
        ]
        # 6 Floating Diamond Crystal Shards fanned in a majestic geometric halo!
        shards = [
            (2.45, 0.55, 2.35, 2.35, 0.58, -0.52, m_cyan),
            (4.35, 0.85, 2.15, 2.85, 0.64, -0.34, m_purple),
            (5.65, 1.12, 1.25, 3.15, 0.66, -0.14, m_pink),
            (5.15, 1.00, 0.05, 2.75, 0.58,  0.08, m_cyan),
            (4.15, 0.80, -1.05, 2.35, 0.52, 0.28, m_purple),
            (2.85, 0.55, -1.95, 1.95, 0.46, 0.48, m_pink),
        ]
        for si, (sx, sy, sz, slen, sh, sang, smat) in enumerate(shards):
            parts.append(add_cone(f"ShardOut_{si}", sh * 0.52, 0.0, slen * 0.65, (side * (sx + slen * 0.22), sy, sz), smat, verts=4, rot=(0, side * (math.pi * 0.5 + sang), side * 0.22)))
            parts.append(add_cone(f"ShardIn_{si}", sh * 0.52, 0.0, slen * 0.45, (side * (sx - slen * 0.15), sy, sz), m_black, verts=4, rot=(0, side * (-math.pi * 0.5 + sang), side * 0.22)))
        join_parts(parts, wname)
    export_fbx("Wing_T7_SayapGalaksi")


# 8. Wing_T8_SayapDewa — "Sayap Aura +9999" (Grand 6-Winged Seraphim Golden-White-Diamond Wings + Double Halo!)
def build_wing_t8():
    clear_scene()
    m_white = mat("white", 0.16, emission=0.45)
    m_gold = mat("gold", 0.16, metal=0.88, emission=0.65)
    m_yel = mat("yellow", 0.14, emission=1.8)
    m_cyan = mat("cyan", 0.12, emission=2.6)

    join_parts([
        # Massive Double Sacred Seraphim Halo Ring behind shoulders!
        add_torus("HaloOuter", 2.05, 0.16, (0, 0.45, 1.25), m_gold, maj_seg=30, min_seg=10, rot=(math.pi * 0.5, 0, 0)),
        add_torus("HaloInner", 1.48, 0.10, (0, 0.48, 1.25), m_cyan, maj_seg=26, min_seg=8, rot=(math.pi * 0.5, 0, 0)),
        add_sphere("AuraJewel", 0.52, (0, 0.35, 0.15), m_cyan, (1.0, 0.6, 1.35), segs=14, rings=8),
        add_torus("JewelBezel", 0.58, 0.12, (0, 0.35, 0.15), m_gold, maj_seg=18, min_seg=8, rot=(math.pi * 0.5, 0, 0)),
    ], "Wing_Center")

    for side, wname in [(-1, "Wing_Left"), (1, "Wing_Right")]:
        parts = []
        # 3 Grand Seraphim Tiers (Upper Majestic, Mid Swept, Lower Graceful = 6 Wings Total!)
        tiers = [
            # (base_z, spar_ang, scale_len)
            ( 1.55, -0.52, 1.18),
            ( 0.15, -0.08, 1.00),
            (-1.25,  0.38, 0.84),
        ]
        for ti, (tz, tang, tscale) in enumerate(tiers):
            parts.append(add_box(
                f"GoldSpar_{ti}", (3.6 * tscale, 0.32, 0.38),
                (side * (2.25 * tscale), 0.45 + ti * 0.1, tz + 0.45 * (1 - ti)),
                m_gold, 0.08, rot=(0, side * tang, side * 0.22)
            ))
            for fi in range(4):
                fx = (2.15 + fi * 1.15) * tscale
                fz = tz + (0.65 - fi * 0.32) * tscale
                flen = (2.55 - fi * 0.24) * tscale
                fmat = m_white if fi % 2 == 0 else m_yel
                parts.append(add_sphere(
                    f"Feather_{ti}_{fi}", 0.52, (side * fx, 0.48 + fi * 0.14, fz),
                    fmat, (flen, 0.22, 0.55), segs=12, rings=7, rot=(0, side * (tang + fi * 0.08), side * 0.24)
                ))
                if fi == 3 or fi == 0:
                    parts.append(add_sphere(
                        f"Tip_{ti}_{fi}", 0.24, (side * (fx + flen * 0.46), 0.52 + fi * 0.14, fz + 0.18),
                        m_cyan, (1.4, 0.5, 0.8), segs=8, rings=6
                    ))
        join_parts(parts, wname)
    export_fbx("Wing_T8_SayapDewa")


if __name__ == "__main__":
    build_bed_t1()
    build_bed_t2()
    build_bed_t3()
    build_bed_t4()
    build_bed_t5()
    build_bed_t6()

    build_shoe_t1()
    build_shoe_t2()
    build_shoe_t3()
    build_shoe_t4()
    build_shoe_t5()
    build_shoe_t6()
    build_shoe_t7()
    build_shoe_t8()

    build_wing_t2()
    build_wing_t3()
    build_wing_t4()
    build_wing_t5()
    build_wing_t6()
    build_wing_t7()
    build_wing_t8()
    print("[DONE] All 21 Viral 3D Beds, Shoes & Wings sculpted and exported!")
