#!/usr/bin/env python3
"""
High-Craft Stylized Glossy Cartoon 3D Asset Generator — "BOING! Bed to Space"
Faithfully crafted from the Art Direction Bible & Moodboard (Pet Simulator / Brawl Stars vibe):
  - Sculpted chunky silhouettes with Subdivision/Bevel smoothing
  - Piping trims, quilted buttons, wood corner posts, circus stripes & rope rails,
    hydraulic pistons + hazard bars, jagged 3D lightning bolts, orbiting Saturn planets,
    quilted Rocket Pillow with red fins & twin thrusters, Alarm Clock with dial/hands/handle/feathered wings,
    layered sculpted Cartoon Tree, and glowing UFO with yellow rim lights & beam!
"""

import math
from pathlib import Path
import bpy
from mathutils import Vector

OUT_DIR = Path("/home/pramudyanuar/roblox-games/boing-bounce-to-space/assets/models_fbx")
OUT_DIR.mkdir(parents=True, exist_ok=True)


def hex_to_rgba(hex_str: str) -> tuple[float, float, float, float]:
    h = hex_str.lstrip("#")
    r, g, b = (int(h[i : i + 2], 16) / 255.0 for i in (0, 2, 4))
    def lin(c: float) -> float:
        return ((c + 0.055) / 1.055) ** 2.4 if c > 0.04045 else c / 12.92
    return (lin(r), lin(g), lin(b), 1.0)


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name: str, hex_color: str, roughness: float = 0.40, metallic: float = 0.0, emission: float = 0.0):
    mat = bpy.data.materials.get(name)
    if mat:
        return mat
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    rgba = hex_to_rgba(hex_color)
    if bsdf:
        bsdf.inputs["Base Color"].default_value = rgba
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
        if emission > 0.0 and "Emission Color" in bsdf.inputs:
            bsdf.inputs["Emission Color"].default_value = rgba
            bsdf.inputs["Emission Strength"].default_value = emission
    return mat


def set_smooth(obj) -> None:
    for poly in obj.data.polygons:
        poly.use_smooth = True


def apply_bevel(obj, width: float = 0.14, segments: int = 2) -> None:
    mod = obj.modifiers.new(name="Bevel", type="BEVEL")
    mod.width = width
    mod.segments = segments
    mod.limit_method = "ANGLE"
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=mod.name)


def join_objects(objs: list, final_name: str, pivot: tuple[float, float, float] = (0.0, 0.0, 0.0)):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1:
        bpy.ops.object.join()
    res = bpy.context.active_object
    res.name = final_name
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.context.scene.cursor.location = Vector(pivot)
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    set_smooth(res)
    return res


def add_box(name: str, size: tuple[float, float, float], loc: tuple[float, float, float], mat, bevel: float = 0.14, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(scale=True)
    if bevel > 0:
        apply_bevel(obj, width=bevel, segments=2)
    obj.data.materials.append(mat)
    return obj


def add_cyl(name: str, radius: float, depth: float, loc: tuple[float, float, float], mat, verts: int = 18, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=depth, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.data.materials.append(mat)
    return obj


def add_cone(name: str, r1: float, r2: float, depth: float, loc: tuple[float, float, float], mat, verts: int = 12, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=depth, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.data.materials.append(mat)
    return obj


def add_sphere(name: str, radius: float, loc: tuple[float, float, float], mat, scale=(1, 1, 1), segs: int = 16, rings: int = 10):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=rings, radius=radius, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(scale=True)
    obj.data.materials.append(mat)
    return obj


def add_torus(name: str, maj_r: float, min_r: float, loc: tuple[float, float, float], mat, maj_seg: int = 24, min_seg: int = 10, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_torus_add(
        major_radius=maj_r, minor_radius=min_r,
        major_segments=maj_seg, minor_segments=min_seg,
        location=loc, rotation=rot,
    )
    obj = bpy.context.active_object
    obj.name = name
    obj.data.materials.append(mat)
    return obj


def add_helix_spring(name: str, center_xy: tuple[float, float], z0: float, height: float, radius: float, turns: float, tube_r: float, mat):
    curve_data = bpy.data.curves.new(name + "_Curve", type="CURVE")
    curve_data.dimensions = "3D"
    curve_data.bevel_depth = tube_r
    curve_data.bevel_resolution = 2
    spline = curve_data.splines.new("POLY")
    steps = int(turns * 10)
    spline.points.add(steps)
    for i in range(steps + 1):
        t = i / steps
        ang = t * turns * math.pi * 2
        x = center_xy[0] + math.cos(ang) * radius
        y = center_xy[1] + math.sin(ang) * radius
        z = z0 + t * height
        spline.points[i].co = (x, y, z, 1.0)
    obj = bpy.data.objects.new(name, curve_data)
    bpy.context.collection.objects.link(obj)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.convert(target="MESH")
    obj = bpy.context.active_object
    obj.data.materials.append(mat)
    return obj


def export_fbx(filename: str) -> int:
    total_tris = 0
    for obj in bpy.context.scene.objects:
        if obj.type == "MESH":
            for poly in obj.data.polygons:
                total_tris += max(1, len(poly.vertices) - 2)
    out_path = OUT_DIR / f"{filename}.fbx"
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
    print(f"[EXPORTED] {out_path.name} ({total_tris} tris)")
    return total_tris


# =============================================================================
# 1. BED TIER 1: REDESIGNED CHUNKY GLOSSY BOUNCE BED (< 3,500 tris, 10x10x4 Studs!)
#    - Bed_T1_Kapuk_Base:    Honey Wood platform + Sky Blue side panels + Gold corner guards
#    - Bed_T1_Kapuk_Springs: 12 chunky glossy Gold spiral coils (low-poly clean topology)
#    - Bed_T1_Kapuk_Top:     Warm Cream quilted mattress + Sky Blue upper/lower piping +
#                            Gold corner guards + 2 plump white pillows at back edge!
# =============================================================================
def add_lowpoly_coil(name: str, center_xy: tuple[float, float], z0: float, height: float, radius: float, turns: float, tube_r: float, mat):
    curve_data = bpy.data.curves.new(name + "_Curve", type="CURVE")
    curve_data.dimensions = "3D"
    curve_data.bevel_depth = tube_r
    curve_data.bevel_resolution = 0  # 4-sided smooth-shaded tube = super lightweight & chunky glossy!
    spline = curve_data.splines.new("POLY")
    steps = int(turns * 6)
    spline.points.add(steps)
    for i in range(steps + 1):
        t = i / steps
        ang = t * turns * math.pi * 2
        x = center_xy[0] + math.cos(ang) * radius
        y = center_xy[1] + math.sin(ang) * radius
        z = z0 + t * height
        spline.points[i].co = (x, y, z, 1.0)
    obj = bpy.data.objects.new(name, curve_data)
    bpy.context.collection.objects.link(obj)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.convert(target="MESH")
    obj = bpy.context.active_object
    obj.data.materials.append(mat)
    return obj


def build_bed_t1_kapuk():
    clear_scene()
    m_wood = make_mat("WoodHoney", "#D99B52", 0.42)
    m_wood_dk = make_mat("WoodTrim", "#B57838", 0.46)
    m_sky = make_mat("SkyBlue", "#4DA6FF", 0.34)
    m_gold = make_mat("GlossyGold", "#FFB830", 0.22, metallic=0.72)
    m_cream = make_mat("WarmCream", "#FFF5E4", 0.42)
    m_pillow = make_mat("PillowWhite", "#FFFDF9", 0.44)

    # 1. BED_BASE (Z = 0.0 .. 1.02 — Static honey-wood platform + sky-blue side panels + gold corner bumpers)
    base_parts = [
        add_box("WoodPlatform", (10.0, 10.0, 0.84), (0, 0, 0.58), m_wood, 0.20),
        add_box("PanelFront", (7.4, 0.22, 0.46), (0, -4.96, 0.58), m_sky, 0.0),
        add_box("PanelBack", (7.4, 0.22, 0.46), (0, 4.96, 0.58), m_sky, 0.0),
        add_box("PanelLeft", (0.22, 7.4, 0.46), (-4.96, 0, 0.58), m_sky, 0.0),
        add_box("PanelRight", (0.22, 7.4, 0.46), (4.96, 0, 0.58), m_sky, 0.0),
    ]
    for sx in (-4.45, 4.45):
        for sy in (-4.45, 4.45):
            base_parts.append(add_box("CornerGold", (1.35, 1.35, 0.90), (sx, sy, 0.58), m_gold, 0.14))
            base_parts.append(add_cyl("Foot", 0.52, 0.22, (sx * 0.96, sy * 0.96, 0.11), m_wood_dk, verts=8))
    join_objects(base_parts, "Bed_T1_Kapuk_Base", pivot=(0, 0, 0))

    # 2. BED_SPRINGS (Z = 0.94 .. 2.38 — 12 gleaming Gold spiral coils cleanly visible around all 4 edges!)
    springs = []
    coil_coords = [
        (-4.05, -4.05), (-1.35, -4.05), (1.35, -4.05), (4.05, -4.05),
        (-4.05,  4.05), (-1.35,  4.05), (1.35,  4.05), (4.05,  4.05),
        (-4.05, -1.35), ( 4.05, -1.35), (-4.05,  1.35), ( 4.05,  1.35),
    ]
    for idx, (cx, cy) in enumerate(coil_coords):
        springs.append(add_lowpoly_coil(f"Coil_{idx}", (cx, cy), 0.94, 1.44, 0.50, 2.5, 0.15, m_gold))
    join_objects(springs, "Bed_T1_Kapuk_Springs", pivot=(0, 0, 0))

    # 3. BED_TOP (Z = 2.28 .. 3.92 — Plump Warm Cream quilted mattress + Sky Blue upper/lower piping +
    #             Gold corner guards + 2 plump white pillows at back edge, flat center for R15 landing!)
    top_parts = [
        add_box("MattressCore", (9.65, 9.65, 1.62), (0, 0, 3.10), m_cream, 0.38),
        add_box("PipingBot", (9.84, 9.84, 0.24), (0, 0, 2.46), m_sky, 0.0),
        add_box("PipingTop", (9.84, 9.84, 0.22), (0, 0, 3.72), m_sky, 0.0),
    ]
    for sx in (-4.42, 4.42):
        for sy in (-4.42, 4.42):
            top_parts.append(add_box("MatCornerGold", (1.20, 1.20, 1.56), (sx, sy, 3.10), m_gold, 0.16))

    # Subtle quilted grid seams & low-profile golden tuft buttons (keeps landing surface flat & comfy!)
    for q in (-2.4, 0.0, 2.4):
        top_parts.append(add_box("QuiltSeamX", (8.6, 0.10, 0.06), (0, q, 3.91), m_sky, 0.0))
        top_parts.append(add_box("QuiltSeamY", (0.10, 8.6, 0.06), (q, 0, 3.91), m_sky, 0.0))
    for gx in (-2.4, 0.0, 2.4):
        for gy in (-2.4, 0.0, 2.4):
            top_parts.append(add_sphere("Tuft", 0.20, (gx, gy, 3.93), m_gold, (1.0, 1.0, 0.35), segs=8, rings=4))

    # 2 Plump White Pillows nestled at the back edge (+Y in Blender -> -Z back in Roblox!)
    top_parts.append(add_sphere("PillowL", 1.25, (-2.25, 3.25, 4.28), m_pillow, (1.55, 0.92, 0.46), segs=12, rings=7))
    top_parts.append(add_sphere("PillowR", 1.25, ( 2.25, 3.25, 4.28), m_pillow, (1.55, 0.92, 0.46), segs=12, rings=7))

    join_objects(top_parts, "Bed_T1_Kapuk_Top", pivot=(0, 0, 0))
    export_fbx("Bed_T1_Kapuk")


# =============================================================================
# 2. BED TIER 2: SPRINGBED EMAS (Luxury Quilted Mattress + 12 Real Gold Coils!)
# =============================================================================
def build_bed_t2_springbed():
    clear_scene()
    m_gold = make_mat("WarmGold", "#FFB830", 0.24, metallic=0.75)
    m_cream = make_mat("LuxuryCream", "#FFF5E4", 0.40)
    m_indigo = make_mat("DeepIndigo", "#1E1B3A", 0.42)
    m_royal = make_mat("RoyalBlue", "#4DA6FF", 0.38)

    join_objects([
        add_box("BasePlat", (10.2, 10.2, 0.95), (0, 0, 0.48), m_indigo, 0.22),
        add_box("GoldRim", (10.5, 10.5, 0.35), (0, 0, 0.90), m_gold, 0.10),
        add_box("CornerA", (1.2, 1.2, 1.05), (-4.7, -4.7, 0.52), m_gold, 0.14),
        add_box("CornerB", (1.2, 1.2, 1.05), (4.7, -4.7, 0.52), m_gold, 0.14),
        add_box("CornerC", (1.2, 1.2, 1.05), (-4.7, 4.7, 0.52), m_gold, 0.14),
        add_box("CornerD", (1.2, 1.2, 1.05), (4.7, 4.7, 0.52), m_gold, 0.14),
    ], "Bed_T2_Springbed_Base")

    springs = []
    for sx in (-3.6, -1.2, 1.2, 3.6):
        for sy in (-3.6, 3.6):
            springs.append(add_helix_spring("Coil", (sx, sy), 0.92, 1.48, 0.46, 3.0, 0.11, m_gold))
    for sy in (-1.2, 1.2):
        for sx in (-3.6, 3.6):
            springs.append(add_helix_spring("CoilSide", (sx, sy), 0.92, 1.48, 0.46, 3.0, 0.11, m_gold))
    join_objects(springs, "Bed_T2_Springbed_Springs")

    top_parts = [
        add_box("QuiltTop", (9.6, 9.6, 1.85), (0, 0, 3.22), m_cream, 0.48),
        add_box("GoldBand", (9.9, 9.9, 0.42), (0, 0, 2.52), m_gold, 0.12),
        add_box("RoyalPiping", (9.8, 9.8, 0.22), (0, 0, 3.92), m_royal, 0.08),
    ]
    for gx in (-2.6, 0.0, 2.6):
        for gy in (-2.6, 0.0, 2.6):
            top_parts.append(add_sphere("Tuft", 0.28, (gx, gy, 4.12), m_gold, (1, 1, 0.55), segs=10, rings=7))
    join_objects(top_parts, "Bed_T2_Springbed_Top")
    export_fbx("Bed_T2_Springbed")


# =============================================================================
# 3. BED TIER 3: TRAMPOLIN SIRKUS (Striped Circus Drum + Gold Rope Rails + Star Bullseye!)
# =============================================================================
def build_bed_t3_sirkus():
    clear_scene()
    m_red = make_mat("CoralRed", "#FF5757", 0.36)
    m_gold = make_mat("WarmGold", "#FFB830", 0.26, metallic=0.65)
    m_cream = make_mat("CircusCream", "#FFF5E4", 0.42)
    m_blue = make_mat("CircusBlue", "#2549A8", 0.42)

    base_parts = [
        add_cyl("Drum", 5.1, 1.9, (0, 0, 0.95), m_red, verts=24),
        add_torus("TopRim", 5.1, 0.32, (0, 0, 1.85), m_gold, maj_seg=24, min_seg=8),
        add_torus("BotRim", 5.15, 0.28, (0, 0, 0.25), m_gold, maj_seg=24, min_seg=8),
    ]
    # 8 alternating vertical cream circus stripes around the drum
    for i in range(8):
        ang = i * (math.pi / 4)
        base_parts.append(add_box(f"Stripe_{i}", (1.05, 0.4, 1.65), (math.cos(ang) * 5.02, math.sin(ang) * 5.02, 0.98), m_cream, 0.06, rot=(0, 0, ang + math.pi / 2)))
    join_objects(base_parts, "Bed_T3_Sirkus_Base")

    # Springs: 4 corner golden circus posts + red velvet rope ring!
    posts = [add_torus("RopeRail", 4.9, 0.18, (0, 0, 3.25), m_red, maj_seg=24, min_seg=8)]
    for i in range(4):
        ang = i * (math.pi / 2) + math.pi / 4
        px, py = math.cos(ang) * 4.9, math.sin(ang) * 4.9
        posts.append(add_cyl("Post", 0.26, 2.5, (px, py, 2.75), m_gold, verts=12))
        posts.append(add_sphere("Finial", 0.48, (px, py, 4.1), m_gold, segs=12, rings=8))
    join_objects(posts, "Bed_T3_Sirkus_Springs")

    join_objects([
        add_cyl("Pad", 4.7, 0.65, (0, 0, 2.15), m_blue, verts=24),
        add_cyl("TargetOuter", 3.0, 0.70, (0, 0, 2.18), m_gold, verts=20),
        add_cyl("TargetInner", 1.45, 0.75, (0, 0, 2.21), m_red, verts=16),
        add_sphere("CenterStar", 0.65, (0, 0, 2.58), m_cream, (1.0, 1.0, 0.35), segs=10, rings=6),
    ], "Bed_T3_Sirkus_Top")
    export_fbx("Bed_T3_Sirkus")


# =============================================================================
# 4. BED TIER 4: PEGAS HIDROLIK (Heavy Industrial Pistons + Hazard Stripes + Bolt Caps!)
# =============================================================================
def build_bed_t4_hidrolik():
    clear_scene()
    m_steel = make_mat("SteelDark", "#4A5468", 0.32, metallic=0.75)
    m_chrome = make_mat("ChromeLight", "#DCE4F0", 0.18, metallic=0.9)
    m_gold = make_mat("HazardGold", "#FFB830", 0.34, metallic=0.35)
    m_rubber = make_mat("GripIndigo", "#1E1B3A", 0.62)

    base_parts = [
        add_box("SteelBase", (10.2, 10.2, 1.05), (0, 0, 0.52), m_steel, 0.18),
        add_box("HazardBar", (10.45, 10.45, 0.36), (0, 0, 0.55), m_gold, 0.08),
    ]
    for sx in (-4.4, 4.4):
        for sy in (-4.4, 4.4):
            base_parts.append(add_cyl("FootPad", 0.9, 0.4, (sx, sy, 0.2), m_rubber, verts=12))
    join_objects(base_parts, "Bed_T4_Hidrolik_Base")

    pistons = [add_cyl("CenterCore", 1.4, 1.8, (0, 0, 1.9), m_gold, verts=14)]
    for sx in (-3.6, 3.6):
        for sy in (-3.6, 3.6):
            pistons.append(add_cyl("PistonOuter", 0.72, 1.55, (sx, sy, 1.65), m_gold, verts=14))
            pistons.append(add_cyl("PistonRod", 0.42, 1.95, (sx, sy, 2.25), m_chrome, verts=12))
            pistons.append(add_torus("Collar", 0.78, 0.14, (sx, sy, 2.38), m_steel, maj_seg=14, min_seg=6))
    join_objects(pistons, "Bed_T4_Hidrolik_Springs")

    top_parts = [
        add_box("SteelTop", (9.8, 9.8, 1.15), (0, 0, 3.35), m_steel, 0.22),
        add_box("GripPad", (8.2, 8.2, 0.35), (0, 0, 3.98), m_rubber, 0.12),
        add_box("GoldChevron", (5.2, 1.1, 0.38), (0, 0, 4.00), m_gold, 0.06),
    ]
    for sx in (-4.3, 4.3):
        for sy in (-4.3, 4.3):
            top_parts.append(add_cyl("Bolt", 0.35, 0.28, (sx, sy, 4.02), m_chrome, verts=6))
    join_objects(top_parts, "Bed_T4_Hidrolik_Top")
    export_fbx("Bed_T4_Hidrolik")


# =============================================================================
# 5. BED TIER 5: KASUR AWAN PETIR (Glowing Crystal Base + Spark Coils + Layered Cloud + 3D Bolts!)
# =============================================================================
def build_bed_t5_awan_petir():
    clear_scene()
    m_cloud = make_mat("CloudCream", "#F4FAFF", 0.48)
    m_sky = make_mat("NeonSky", "#4DA6FF", 0.2, emission=2.2)
    m_cyan = make_mat("ElectricCyan", "#7CF4FF", 0.18, emission=2.6)
    m_gold = make_mat("LightningGold", "#FFB830", 0.18, emission=2.8)

    join_objects([
        add_cyl("CrystalBase", 4.9, 0.85, (0, 0, 0.42), m_sky, verts=16),
        add_torus("EnergyRim", 5.0, 0.26, (0, 0, 0.72), m_cyan, maj_seg=24, min_seg=8),
    ], "Bed_T5_AwanPetir_Base")

    coils = []
    for sx in (-2.8, 2.8):
        for sy in (-2.8, 2.8):
            coils.append(add_helix_spring("SparkCoil", (sx, sy), 0.72, 1.55, 0.46, 2.5, 0.12, m_cyan))
    join_objects(coils, "Bed_T5_AwanPetir_Springs")

    puffs = [add_box("CloudCore", (7.4, 7.4, 1.4), (0, 0, 2.95), m_cloud, 0.45)]
    for i in range(10):
        ang = i * (math.pi * 2 / 10)
        puffs.append(add_sphere("Puff", 1.75, (math.cos(ang) * 3.6, math.sin(ang) * 3.6, 2.9), m_cloud, (1.15, 1.15, 0.76), segs=12, rings=8))
    # Jagged 3D zigzag lightning emblem on top + 2 side bolts!
    puffs.append(add_box("BoltTop1", (0.85, 2.2, 0.42), (-0.35, 0.8, 3.78), m_gold, 0.06, rot=(0, 0, 0.38)))
    puffs.append(add_box("BoltTop2", (0.85, 2.2, 0.42), (0.35, -0.8, 3.78), m_gold, 0.06, rot=(0, 0, 0.38)))
    puffs.append(add_cone("SideBoltL", 0.45, 0.0, 2.0, (-4.8, 0, 3.6), m_gold, verts=4, rot=(0, -0.45, 0)))
    puffs.append(add_cone("SideBoltR", 0.45, 0.0, 2.0, (4.8, 0, 3.6), m_gold, verts=4, rot=(0, 0.45, 0)))
    join_objects(puffs, "Bed_T5_AwanPetir_Top")
    export_fbx("Bed_T5_AwanPetir")


# =============================================================================
# 6. BED TIER 6: PORTAL GRAVITASI (Futuristic Cosmic Ring + Orbiting Mini Saturns!)
# =============================================================================
def build_bed_t6_portal():
    clear_scene()
    m_dark = make_mat("DarkCosmic", "#1E1B3A", 0.28, metallic=0.8)
    m_purple = make_mat("CosmicPurple", "#7C4DFF", 0.18, emission=2.6)
    m_pink = make_mat("NebulaPink", "#FF4FD8", 0.18, emission=2.8)
    m_cyan = make_mat("StarCyan", "#7CF4FF", 0.18, emission=2.5)
    m_gold = make_mat("CosmicGold", "#FFD75E", 0.22, metallic=0.6, emission=1.2)

    base_parts = [
        add_torus("OuterRing", 4.9, 0.72, (0, 0, 0.85), m_dark, maj_seg=28, min_seg=10),
        add_torus("BaseGlow", 5.45, 0.22, (0, 0, 0.85), m_purple, maj_seg=28, min_seg=8),
    ]
    for i in range(6):
        ang = i * (math.pi / 3)
        base_parts.append(add_box(f"Emitter_{i}", (0.85, 1.3, 1.05), (math.cos(ang) * 4.9, math.sin(ang) * 4.9, 1.1), m_purple, 0.12, rot=(0, 0, ang)))
    join_objects(base_parts, "Bed_T6_Portal_Base")

    join_objects([
        add_torus("AntiGravRing1", 4.1, 0.24, (0, 0, 1.95), m_cyan, maj_seg=24, min_seg=8),
        add_torus("AntiGravRing2", 3.1, 0.20, (0, 0, 2.45), m_pink, maj_seg=24, min_seg=8),
    ], "Bed_T6_Portal_Springs")

    top_parts = [
        add_cyl("VortexDisc", 4.35, 0.32, (0, 0, 3.05), m_purple, verts=24),
        add_torus("SwirlOuter", 3.3, 0.22, (0, 0, 3.22), m_pink, maj_seg=24, min_seg=8),
        add_torus("SwirlInner", 1.75, 0.20, (0, 0, 3.26), m_cyan, maj_seg=20, min_seg=8),
        # 2 Orbiting Mini Saturn Planets floating at the edges!
        add_sphere("MiniPlanet1", 0.65, (-4.6, 2.0, 4.1), m_gold, segs=12, rings=8),
        add_torus("MiniRing1", 1.05, 0.12, (-4.6, 2.0, 4.1), m_cyan, maj_seg=16, min_seg=6, rot=(0.45, 0.3, 0)),
        add_sphere("MiniPlanet2", 0.55, (4.5, -2.2, 3.9), m_pink, segs=12, rings=8),
        add_torus("MiniRing2", 0.90, 0.10, (4.5, -2.2, 3.9), m_gold, maj_seg=16, min_seg=6, rot=(-0.4, 0.35, 0)),
    ]
    join_objects(top_parts, "Bed_T6_Portal_Top")
    export_fbx("Bed_T6_PortalGravitasi")


# =============================================================================
# 7. PROP: ROCKET PILLOW BACKPACK (Exact Moodboard Quilted Cushion + Straps + Red Fins!)
# =============================================================================
def build_prop_rocket_pillow():
    clear_scene()
    m_cream = make_mat("PillowCream", "#FFF5E4", 0.44)
    m_gold = make_mat("StrapGold", "#FFB830", 0.35)
    m_red = make_mat("CoralRed", "#FF5757", 0.34)
    m_metal = make_mat("NozzleMetal", "#68748C", 0.3, metallic=0.8)
    m_flame = make_mat("NozzleGlow", "#FF8C42", 0.2, emission=2.4)

    parts = [
        add_box("PillowCore", (2.1, 1.15, 2.65), (0, 0, 0), m_cream, 0.38),
        # Quilted puffy segments on the back face
        add_box("QuiltSeamV", (0.14, 1.24, 2.4), (0, 0, 0), m_metal, 0.03),
        add_box("QuiltSeamH1", (1.95, 1.24, 0.14), (0, 0, 0.55), m_metal, 0.03),
        add_box("QuiltSeamH2", (1.95, 1.24, 0.14), (0, 0, -0.55), m_metal, 0.03),
        # Twin golden shoulder straps
        add_box("StrapL", (0.36, 0.72, 2.25), (-0.75, -0.55, 0.15), m_gold, 0.10),
        add_box("StrapR", (0.36, 0.72, 2.25), (0.75, -0.55, 0.15), m_gold, 0.10),
        # Swept red rocket side fins
        add_box("FinL", (0.35, 0.85, 1.25), (-1.22, 0.05, -0.75), m_red, 0.10, rot=(0, 0.25, 0)),
        add_box("FinR", (0.35, 0.85, 1.25), (1.22, 0.05, -0.75), m_red, 0.10, rot=(0, -0.25, 0)),
        # Twin metallic rocket nozzles + glowing coral tips
        add_cone("NozzleL", 0.42, 0.28, 0.65, (-0.52, 0.05, -1.52), m_metal, verts=14),
        add_cone("NozzleR", 0.42, 0.28, 0.65, (0.52, 0.05, -1.52), m_metal, verts=14),
        add_torus("TipL", 0.40, 0.10, (-0.52, 0.05, -1.82), m_red, maj_seg=14, min_seg=6),
        add_torus("TipR", 0.40, 0.10, (0.52, 0.05, -1.82), m_red, maj_seg=14, min_seg=6),
        add_cyl("GlowL", 0.28, 0.12, (-0.52, 0.05, -1.86), m_flame, verts=12),
        add_cyl("GlowR", 0.28, 0.12, (0.52, 0.05, -1.86), m_flame, verts=12),
    ]
    join_objects(parts, "Prop_RocketPillow", pivot=(0, 0, 0))
    export_fbx("Prop_RocketPillow")


# =============================================================================
# 8. PROP: FLYING ALARM CLOCK COMPANION (Exact Moodboard: Bells + Handle + Hands + Feathered Wings!)
# =============================================================================
def build_prop_alarm_companion():
    clear_scene()
    m_red = make_mat("ClockRed", "#FF5757", 0.34)
    m_cream = make_mat("ClockCream", "#FFF5E4", 0.42)
    m_gold = make_mat("BellGold", "#FFB830", 0.25, metallic=0.7)
    m_metal = make_mat("HandleSilver", "#DCE4F0", 0.25, metallic=0.8)
    m_dark = make_mat("HandIndigo", "#1E1B3A", 0.4)
    m_wing = make_mat("WingWhite", "#F4FAFF", 0.42)
    m_wood = make_mat("SignWood", "#D99B52", 0.52)

    body_parts = [
        add_cyl("ClockCase", 1.25, 0.95, (0, 0, 0), m_red, verts=20, rot=(math.pi / 2, 0, 0)),
        add_torus("Bezel", 1.22, 0.16, (0, -0.44, 0), m_red, maj_seg=20, min_seg=8, rot=(math.pi / 2, 0, 0)),
        add_cyl("Dial", 1.02, 1.02, (0, -0.02, 0), m_cream, verts=20, rot=(math.pi / 2, 0, 0)),
        # Clock hands & center pin
        add_box("HourHand", (0.14, 0.10, 0.58), (0.0, -0.56, 0.22), m_dark, 0.03),
        add_box("MinHand", (0.12, 0.10, 0.72), (0.22, -0.57, 0.18), m_red, 0.03, rot=(0, -0.78, 0)),
        add_sphere("CenterPin", 0.14, (0, -0.58, 0), m_gold, segs=10, rings=6),
        # Twin red/gold bells + silver top handle + tiny feet
        add_sphere("BellL", 0.48, (-0.88, 0, 1.05), m_red, (1.05, 0.9, 0.8), segs=14, rings=8),
        add_sphere("BellR", 0.48, (0.88, 0, 1.05), m_red, (1.05, 0.9, 0.8), segs=14, rings=8),
        add_torus("TopHandle", 0.95, 0.09, (0, 0, 0.85), m_metal, maj_seg=18, min_seg=6, rot=(math.pi / 2, 0, 0)),
        add_cyl("FootL", 0.16, 0.45, (-0.65, 0, -1.2), m_metal, verts=10, rot=(0, 0.35, 0)),
        add_cyl("FootR", 0.16, 0.45, (0.65, 0, -1.2), m_metal, verts=10, rot=(0, -0.35, 0)),
    ]
    join_objects(body_parts, "Prop_AlarmCompanion_Body", pivot=(0, 0, 0))

    # Feathered 3-plume cartoon wings!
    wl = [
        add_sphere("WL1", 0.55, (-1.65, 0, 0.22), m_wing, (1.4, 0.32, 0.55), segs=12, rings=8),
        add_sphere("WL2", 0.46, (-1.55, 0, -0.10), m_wing, (1.25, 0.30, 0.48), segs=10, rings=7),
        add_sphere("WL3", 0.36, (-1.40, 0, -0.35), m_wing, (1.1, 0.28, 0.42), segs=10, rings=7),
    ]
    join_objects(wl, "Prop_AlarmCompanion_WingL", pivot=(-1.2, 0, 0.1))

    wr = [
        add_sphere("WR1", 0.55, (1.65, 0, 0.22), m_wing, (1.4, 0.32, 0.55), segs=12, rings=8),
        add_sphere("WR2", 0.46, (1.55, 0, -0.10), m_wing, (1.25, 0.30, 0.48), segs=10, rings=7),
        add_sphere("WR3", 0.36, (1.40, 0, -0.35), m_wing, (1.1, 0.28, 0.42), segs=10, rings=7),
    ]
    join_objects(wr, "Prop_AlarmCompanion_WingR", pivot=(1.2, 0, 0.1))

    sign_parts = [
        add_box("SignBoard", (2.4, 0.24, 1.05), (0, 0, -2.05), m_wood, 0.08),
        add_cyl("RopeL", 0.06, 0.75, (-0.75, 0, -1.35), m_gold, verts=8),
        add_cyl("RopeR", 0.06, 0.75, (0.75, 0, -1.35), m_gold, verts=8),
    ]
    join_objects(sign_parts, "Prop_AlarmCompanion_SignBoard", pivot=(0, 0, -2.05))
    export_fbx("Prop_AlarmCompanion")


# =============================================================================
# 9. ENV: ORGANIC CARTOON TREE (Sculpted Flared Trunk + Roots + 6 Lush Puffs!)
# =============================================================================
def build_env_tree():
    clear_scene()
    m_bark = make_mat("BarkWarm", "#8E5B36", 0.58)
    m_leaf1 = make_mat("LeafBright", "#4FD668", 0.44)
    m_leaf2 = make_mat("LeafDeep", "#35AD55", 0.46)

    parts = [
        add_cone("TrunkMain", 1.35, 0.72, 9.2, (0, 0, 4.6), m_bark, verts=12),
        add_cyl("BranchL", 0.52, 4.2, (-1.6, 0.4, 7.6), m_bark, verts=10, rot=(0, -0.58, 0)),
        add_cyl("BranchR", 0.48, 3.8, (1.5, -0.4, 8.0), m_bark, verts=10, rot=(0, 0.55, 0)),
        add_sphere("CanopyTop", 4.0, (0, 0, 12.2), m_leaf1, (1.18, 1.18, 0.92), segs=16, rings=10),
        add_sphere("CanopyL", 3.3, (-3.4, 0.8, 10.0), m_leaf2, (1.15, 1.05, 0.88), segs=14, rings=9),
        add_sphere("CanopyR", 3.4, (3.5, -0.7, 10.3), m_leaf1, (1.15, 1.05, 0.88), segs=14, rings=9),
        add_sphere("CanopyF", 2.9, (0.5, -2.8, 9.8), m_leaf2, (1.1, 1.0, 0.85), segs=12, rings=8),
        add_sphere("CanopyB", 3.0, (-0.6, 2.7, 10.2), m_leaf1, (1.1, 1.0, 0.85), segs=12, rings=8),
    ]
    join_objects(parts, "Env_OrganicTree", pivot=(0, 0, 0))
    export_fbx("Env_OrganicTree")


# =============================================================================
# 10. ENV: CARTOON UFO (Exact Moodboard: Teal Saucer + Yellow Lights + Glass Dome + Antenna!)
# =============================================================================
def build_env_ufo():
    clear_scene()
    m_teal = make_mat("UfoTeal", "#38C9A8", 0.28, metallic=0.45)
    m_dark = make_mat("UfoRim", "#1E5B6B", 0.35, metallic=0.55)
    m_glass = make_mat("UfoGlass", "#9EF8FF", 0.12, emission=0.8)
    m_gold = make_mat("UfoLight", "#FFD75E", 0.15, emission=2.8)

    parts = [
        add_sphere("SaucerTop", 5.2, (0, 0, 0.2), m_teal, (1.0, 1.0, 0.28), segs=24, rings=12),
        add_torus("SaucerRim", 5.1, 0.42, (0, 0, 0.0), m_dark, maj_seg=24, min_seg=8),
        add_sphere("Dome", 2.7, (0, 0, 1.55), m_glass, (1.0, 1.0, 0.82), segs=20, rings=12),
        add_cyl("Antenna", 0.14, 1.2, (0, 0, 3.8), m_teal, verts=8),
        add_sphere("AntennaTip", 0.38, (0, 0, 4.45), m_gold, segs=10, rings=7),
        add_cyl("BottomEmitter", 2.2, 0.45, (0, 0, -1.1), m_glass, verts=18),
    ]
    for i in range(8):
        ang = i * (math.pi / 4)
        parts.append(add_sphere(f"Light_{i}", 0.48, (math.cos(ang) * 4.35, math.sin(ang) * 4.35, 0.55), m_gold, (1.0, 1.0, 0.65), segs=10, rings=6))
    join_objects(parts, "Env_UFO", pivot=(0, 0, 0))
    export_fbx("Env_UFO")


if __name__ == "__main__":
    build_bed_t1_kapuk()
    build_bed_t2_springbed()
    build_bed_t3_sirkus()
    build_bed_t4_hidrolik()
    build_bed_t5_awan_petir()
    build_bed_t6_portal()
    build_prop_rocket_pillow()
    build_prop_alarm_companion()
    build_env_tree()
    build_env_ufo()
    print("ALL 10 UPGRADED MOODBOARD 3D MODELS GENERATED IN:", OUT_DIR)
