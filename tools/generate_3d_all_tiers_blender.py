#!/usr/bin/env python3
"""
Generates ALL 5 Unique 3D Shoe Tiers & ALL 4 Unique 3D Wing Tiers in Blender!
Every tier has its own unmistakable Stylized Glossy Low-Poly Cartoon 3D silhouette:
  Shoes (< 1,500 tris each):
    1. Shoe_T1_SandalJepit    — Chunky cartoon flip-flop (cream sole + coral Y-strap)
    2. Shoe_T2_SepatuOlahraga — Sporty sky-blue & white runner sneaker
    3. Shoe_T3_SepatuPer      — Bounce Spring sneaker (translucent cyan GlassSole + 3 gold coils!)
    4. Shoe_T4_SepatuRoket    — Coral-red & gold high-top with twin jet rocket thrusters!
    5. Shoe_T5_SepatuKosmik   — Cosmic purple hover-boot with glowing cyan sole + orbiting gold ring!
  Wings (< 2,500 tris each, all split into Wing_Center, Wing_Left, Wing_Right for live flapping!):
    1. Wing_T2_SayapKertas    — Folded chunky Origami Paper Wings + tape harness
    2. Wing_T3_SayapMalaikat  — Glossy Sky Bounce Angel Wings (White/SkyBlue/Gold/Cyan tips)
    3. Wing_T4_SayapNaga      — Cartoon Dragon Wings (crimson/gold spiked bone frame + coral membranes)
    4. Wing_T5_SayapGalaksi   — Cosmic Galaxy Nebula Wings (purple/magenta energy plumes + star gems)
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


def make_mat(name: str, hex_color: str, roughness: float = 0.38, metallic: float = 0.0, emission: float = 0.0, alpha: float = 1.0):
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
        if alpha < 1.0 and "Alpha" in bsdf.inputs:
            bsdf.inputs["Alpha"].default_value = alpha
    return mat


def set_smooth(obj) -> None:
    for poly in obj.data.polygons:
        poly.use_smooth = True


def apply_bevel(obj, width: float = 0.12, segments: int = 2) -> None:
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


def add_box(name: str, size: tuple[float, float, float], loc: tuple[float, float, float], mat, bevel: float = 0.10, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(scale=True)
    if bevel > 0:
        apply_bevel(obj, width=bevel, segments=2)
    obj.data.materials.append(mat)
    return obj


def add_cyl(name: str, radius: float, depth: float, loc: tuple[float, float, float], mat, verts: int = 12, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=depth, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.data.materials.append(mat)
    return obj


def add_cone(name: str, r1: float, r2: float, depth: float, loc: tuple[float, float, float], mat, verts: int = 10, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=depth, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.data.materials.append(mat)
    return obj


def add_sphere(name: str, radius: float, loc: tuple[float, float, float], mat, scale=(1, 1, 1), segs: int = 12, rings: int = 7):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=rings, radius=radius, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(scale=True)
    obj.data.materials.append(mat)
    return obj


def add_torus(name: str, maj_r: float, min_r: float, loc: tuple[float, float, float], mat, maj_seg: int = 18, min_seg: int = 6, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_torus_add(
        major_radius=maj_r, minor_radius=min_r,
        major_segments=maj_seg, minor_segments=min_seg,
        location=loc, rotation=rot,
    )
    obj = bpy.context.active_object
    obj.name = name
    obj.data.materials.append(mat)
    return obj


def add_coil(name: str, center_xy: tuple[float, float], z0: float, height: float, radius: float, turns: float, tube_r: float, mat):
    curve_data = bpy.data.curves.new(name + "_Curve", type="CURVE")
    curve_data.dimensions = "3D"
    curve_data.bevel_depth = tube_r
    curve_data.bevel_resolution = 0
    spline = curve_data.splines.new("POLY")
    steps = int(turns * 6)
    spline.points.add(steps)
    for i in range(steps + 1):
        t = i / steps
        ang = t * turns * math.pi * 2
        spline.points[i].co = (center_xy[0] + math.cos(ang) * radius, center_xy[1] + math.sin(ang) * radius, z0 + t * height, 1.0)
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
# 👟 5 UNIQUE 3D SHOE TIERS
# =============================================================================
def build_shoe_t1_sandal():
    clear_scene()
    m_cream = make_mat("SandalCream", "#FFF5E4", 0.45)
    m_sky = make_mat("SandalBlue", "#4DA6FF", 0.40)
    m_coral = make_mat("SandalCoral", "#FF5757", 0.36)

    parts = [
        add_box("SoleMain", (2.15, 4.4, 0.42), (0, 0, 0.24), m_cream, 0.16),
        add_box("SoleBottom", (2.10, 4.35, 0.14), (0, 0, 0.07), m_sky, 0.0),
        add_box("HeelStripe", (1.85, 0.55, 0.06), (0, -1.4, 0.47), m_sky, 0.0),
        # Cute chunky coral Y-strap
        add_box("StrapL", (0.34, 2.2, 0.24), (-0.52, 0.25, 0.92), m_coral, 0.06, rot=(-0.22, 0, -0.38)),
        add_box("StrapR", (0.34, 2.2, 0.24), ( 0.52, 0.25, 0.92), m_coral, 0.06, rot=(-0.22, 0,  0.38)),
        add_cyl("ToePost", 0.18, 0.65, (0, 1.25, 0.65), m_coral, verts=8),
    ]
    join_objects(parts, "Shoe_T1_SandalJepit_Upper", pivot=(0, 0, 0))
    export_fbx("Shoe_T1_SandalJepit")


def build_shoe_t2_olahraga():
    clear_scene()
    m_sky = make_mat("SportBlue", "#4DA6FF", 0.36)
    m_white = make_mat("SportWhite", "#FFFFFF", 0.40)
    m_gold = make_mat("SportGold", "#FFB830", 0.24, metallic=0.7)
    m_coral = make_mat("SportCoral", "#FF5757", 0.36)

    parts = [
        add_box("Sole", (2.10, 4.45, 0.58), (0, 0.05, 0.30), m_white, 0.16),
        add_box("Outsole", (2.06, 4.40, 0.16), (0, 0.05, 0.08), m_sky, 0.0),
        add_box("Upper", (1.90, 2.95, 1.38), (0, -0.52, 1.25), m_sky, 0.24),
        add_sphere("Toe", 1.00, (0, 1.32, 0.98), m_white, (0.94, 1.15, 0.62), segs=10, rings=6),
        add_box("SideStripeL", (0.14, 1.85, 0.32), (-0.98, -0.25, 1.18), m_white, 0.0),
        add_box("SideStripeR", (0.14, 1.85, 0.32), ( 0.98, -0.25, 1.18), m_white, 0.0),
        add_torus("Collar", 0.86, 0.24, (0, -1.05, 1.98), m_white, maj_seg=14, min_seg=6),
        add_box("Tongue", (1.15, 0.38, 0.95), (0, 0.10, 1.95), m_sky, 0.10, rot=(0.35, 0, 0)),
        add_box("PullTab", (0.46, 0.28, 0.72), (0, -1.98, 2.15), m_coral, 0.06, rot=(-0.25, 0, 0)),
    ]
    for ly, lz in [(0.32, 1.82), (0.72, 1.62), (1.12, 1.42)]:
        parts.append(add_box("Lace", (1.10, 0.22, 0.16), (0, ly, lz), m_white, 0.0))
        parts.append(add_cyl("EyeL", 0.12, 0.14, (-0.62, ly, lz), m_gold, verts=6))
        parts.append(add_cyl("EyeR", 0.12, 0.14, ( 0.62, ly, lz), m_gold, verts=6))
    join_objects(parts, "Shoe_T2_SepatuOlahraga_Upper", pivot=(0, 0, 0))
    export_fbx("Shoe_T2_SepatuOlahraga")


def build_shoe_t3_per():
    clear_scene()
    m_sky = make_mat("PerBlue", "#4DA6FF", 0.34)
    m_white = make_mat("PerWhite", "#FFFFFF", 0.38)
    m_gold = make_mat("PerGold", "#FFB830", 0.22, metallic=0.75)
    m_coral = make_mat("PerCoral", "#FF5757", 0.34)
    m_cyan = make_mat("PerCyanGlass", "#4DEEFF", 0.12, emission=1.6, alpha=0.38)

    upper = [
        add_box("Outsole", (2.15, 4.55, 0.24), (0, 0.05, 0.22), m_white, 0.0),
        add_box("Tread1", (2.10, 0.65, 0.14), (0, -1.55, 0.07), m_sky, 0.0),
        add_box("Tread2", (2.10, 0.65, 0.14), (0, -0.45, 0.07), m_sky, 0.0),
        add_box("Tread3", (2.10, 0.65, 0.14), (0,  0.65, 0.07), m_sky, 0.0),
        add_box("Tread4", (1.95, 0.65, 0.14), (0,  1.65, 0.07), m_sky, 0.0),
        add_box("MidLip", (2.12, 4.46, 0.22), (0, 0.05, 1.15), m_white, 0.0),
        add_box("Upper", (1.90, 2.85, 1.42), (0, -0.55, 1.92), m_sky, 0.26),
        add_sphere("Toe", 1.02, (0, 1.32, 1.62), m_white, (0.94, 1.16, 0.64), segs=10, rings=6),
        add_box("HeelCap", (2.04, 0.96, 1.02), (0, -1.76, 1.72), m_white, 0.16),
        add_box("SideBarL", (0.14, 1.65, 0.24), (-0.98, -0.3, 2.02), m_gold, 0.0),
        add_box("SideBarR", (0.14, 1.65, 0.24), ( 0.98, -0.3, 2.02), m_gold, 0.0),
        add_torus("Collar", 0.86, 0.25, (0, -1.05, 2.68), m_white, maj_seg=14, min_seg=6),
        add_box("Tongue", (1.18, 0.42, 1.05), (0, 0.12, 2.66), m_sky, 0.12, rot=(0.35, 0, 0)),
        add_box("PullTab", (0.48, 0.32, 0.82), (0, -2.02, 2.86), m_coral, 0.08, rot=(-0.28, 0, 0)),
    ]
    for ly, lz in [(0.32, 2.48), (0.72, 2.28), (1.12, 2.08)]:
        upper.append(add_box("Lace", (1.12, 0.24, 0.18), (0, ly, lz), m_white, 0.0))
        upper.append(add_cyl("EyeL", 0.13, 0.16, (-0.64, ly, lz), m_gold, verts=6))
        upper.append(add_cyl("EyeR", 0.13, 0.16, ( 0.64, ly, lz), m_gold, verts=6))
    join_objects(upper, "Shoe_T3_SepatuPer_Upper", pivot=(0, 0, 0))

    join_objects([add_box("GlassSole", (2.14, 4.46, 0.78), (0, 0.05, 0.70), m_cyan, 0.18)], "Shoe_T3_SepatuPer_GlassSole", pivot=(0, 0, 0))
    join_objects([
        add_coil("C1", (0, -1.25), 0.32, 0.76, 0.46, 2.2, 0.11, m_gold),
        add_coil("C2", (0,  0.05), 0.32, 0.76, 0.46, 2.2, 0.11, m_gold),
        add_coil("C3", (0,  1.30), 0.32, 0.76, 0.44, 2.2, 0.11, m_gold),
    ], "Shoe_T3_SepatuPer_Springs", pivot=(0, 0, 0))
    export_fbx("Shoe_T3_SepatuPer")


def build_shoe_t4_roket():
    clear_scene()
    m_coral = make_mat("RoketCoral", "#FF5757", 0.34)
    m_gold = make_mat("RoketGold", "#FFB830", 0.22, metallic=0.75)
    m_white = make_mat("RoketWhite", "#FFF5E4", 0.40)
    m_steel = make_mat("RoketSteel", "#4A5468", 0.30, metallic=0.8)
    m_flame = make_mat("RoketFlame", "#FF9A3C", 0.15, emission=2.6)

    upper = [
        add_box("Sole", (2.20, 4.55, 0.70), (0, 0.05, 0.36), m_steel, 0.16),
        add_box("GoldBand", (2.26, 4.60, 0.20), (0, 0.05, 0.62), m_gold, 0.0),
        add_box("HighTop", (1.96, 3.00, 1.75), (0, -0.50, 1.58), m_coral, 0.26),
        add_sphere("Toe", 1.04, (0, 1.35, 1.15), m_white, (0.94, 1.16, 0.66), segs=10, rings=6),
        add_torus("Collar", 0.90, 0.26, (0, -1.00, 2.48), m_gold, maj_seg=14, min_seg=6),
        # Side rocket fins on high-top boot!
        add_box("FinL", (0.20, 1.55, 0.68), (-1.12, -1.0, 1.65), m_gold, 0.06, rot=(0.28, 0, -0.18)),
        add_box("FinR", (0.20, 1.55, 0.68), ( 1.12, -1.0, 1.65), m_gold, 0.06, rot=(0.28, 0,  0.18)),
        # Twin metallic jet booster nozzles at the heel!
        add_cone("JetL", 0.42, 0.26, 0.85, (-0.52, -2.35, 1.15), m_steel, verts=10, rot=(math.pi / 2, 0, 0)),
        add_cone("JetR", 0.42, 0.26, 0.85, ( 0.52, -2.35, 1.15), m_steel, verts=10, rot=(math.pi / 2, 0, 0)),
        add_cone("FlameL", 0.34, 0.0, 0.85, (-0.52, -3.05, 1.15), m_flame, verts=8, rot=(-math.pi / 2, 0, 0)),
        add_cone("FlameR", 0.34, 0.0, 0.85, ( 0.52, -3.05, 1.15), m_flame, verts=8, rot=(-math.pi / 2, 0, 0)),
    ]
    join_objects(upper, "Shoe_T4_SepatuRoket_Upper", pivot=(0, 0, 0))
    export_fbx("Shoe_T4_SepatuRoket")


def build_shoe_t5_kosmik():
    clear_scene()
    m_indigo = make_mat("KosmikIndigo", "#1E1B3A", 0.32, metallic=0.6)
    m_purple = make_mat("KosmikPurple", "#7C4DFF", 0.22, emission=1.4)
    m_gold = make_mat("KosmikGold", "#FFD75E", 0.20, metallic=0.75, emission=0.8)
    m_cyan = make_mat("KosmikCyan", "#4DEEFF", 0.12, emission=2.4, alpha=0.45)

    upper = [
        add_box("BootBase", (2.05, 3.20, 1.65), (0, -0.45, 1.85), m_indigo, 0.28),
        add_sphere("Toe", 1.04, (0, 1.38, 1.48), m_purple, (0.95, 1.16, 0.65), segs=10, rings=6),
        add_torus("AnkleHalo", 1.35, 0.14, (0, -0.95, 2.72), m_gold, maj_seg=18, min_seg=6, rot=(0.22, 0.12, 0)),
        add_box("TrimL", (0.16, 2.1, 0.24), (-1.06, -0.2, 1.92), m_purple, 0.0),
        add_box("TrimR", (0.16, 2.1, 0.24), ( 1.06, -0.2, 1.92), m_purple, 0.0),
    ]
    join_objects(upper, "Shoe_T5_SepatuKosmik_Upper", pivot=(0, 0, 0))
    join_objects([add_box("HoverSole", (2.22, 4.55, 0.85), (0, 0.05, 0.55), m_cyan, 0.22)], "Shoe_T5_SepatuKosmik_GlassSole", pivot=(0, 0, 0))
    export_fbx("Shoe_T5_SepatuKosmik")


# =============================================================================
# 🪽 4 UNIQUE 3D WING TIERS (All split into Wing_Center, Wing_Left, Wing_Right!)
# =============================================================================
def build_wing_t2_kertas():
    clear_scene()
    m_paper = make_mat("PaperCream", "#FFF5E4", 0.52)
    m_fold = make_mat("PaperSky", "#4DA6FF", 0.45)
    m_tape = make_mat("TapeCoral", "#FF5757", 0.42)

    join_objects([
        add_box("TapeCenter", (1.2, 0.35, 1.1), (0, 0, 0.15), m_tape, 0.08),
        add_box("FoldSpine", (0.45, 0.42, 1.35), (0, -0.05, 0.15), m_paper, 0.05),
    ], "Wing_Center", pivot=(0, 0, 0.15))

    def half(side: int) -> list:
        return [
            add_box("PaperMain", (2.9, 0.18, 1.65), (side * 1.95, 0.0, 0.45), m_paper, 0.04, rot=(0.08, side * -0.22, side * 0.18)),
            add_box("PaperFold", (2.4, 0.24, 0.42), (side * 1.75, -0.06, 0.85), m_fold, 0.03, rot=(0.08, side * -0.22, side * 0.18)),
            add_box("PaperTail", (1.8, 0.16, 0.95), (side * 1.55, 0.05, -0.45), m_paper, 0.04, rot=(-0.10, side * 0.15, side * -0.15)),
        ]

    join_objects(half(-1), "Wing_Left",  pivot=(-0.54, 0, 0.25))
    join_objects(half(1),  "Wing_Right", pivot=( 0.54, 0, 0.25))
    export_fbx("Wing_T2_SayapKertas")


def build_wing_t3_malaikat():
    clear_scene()
    m_white = make_mat("AngelWhite", "#FFFFFF", 0.36)
    m_sky = make_mat("AngelSky", "#8FD3FF", 0.36)
    m_gold = make_mat("AngelGold", "#FFB830", 0.22, metallic=0.78)
    m_cyan = make_mat("AngelCyan", "#66F7FF", 0.14, emission=2.4)

    join_objects([
        add_box("HarnessPlate", (1.15, 0.38, 1.35), (0, 0, 0.15), m_gold, 0.12),
        add_box("HarnessInner", (0.82, 0.44, 0.98), (0, -0.04, 0.15), m_sky, 0.08),
        add_sphere("CenterGem", 0.34, (0, -0.22, 0.15), m_cyan, (0.92, 0.55, 1.15), segs=10, rings=6),
        add_cyl("HingeL", 0.20, 0.42, (-0.54, 0, 0.25), m_gold, verts=8, rot=(0, math.pi / 2, 0)),
        add_cyl("HingeR", 0.20, 0.42, ( 0.54, 0, 0.25), m_gold, verts=8, rot=(0, math.pi / 2, 0)),
    ], "Wing_Center", pivot=(0, 0, 0.15))

    def half(side: int) -> list:
        return [
            add_box("GoldFrame1", (1.55, 0.32, 0.36), (side * 1.18, 0.0, 0.72), m_gold, 0.09, rot=(0, side * -0.42, 0)),
            add_box("GoldFrame2", (1.65, 0.28, 0.30), (side * 2.55, 0.04, 1.15), m_gold, 0.08, rot=(0, side * -0.14, 0)),
            add_sphere("GoldCap", 0.26, (side * 3.35, 0.06, 1.24), m_gold, (1.2, 0.7, 0.9), segs=8, rings=5),
            add_sphere("F1", 0.88, (side * 2.75, 0.06, 0.92), m_white, (1.25, 0.26, 0.42), segs=10, rings=6),
            add_sphere("F1T", 0.52, (side * 3.55, 0.07, 1.02), m_cyan, (1.10, 0.22, 0.36), segs=8, rings=5),
            add_sphere("F2", 0.82, (side * 2.45, 0.08, 0.38), m_white, (1.20, 0.26, 0.40), segs=10, rings=6),
            add_sphere("F2T", 0.46, (side * 3.22, 0.09, 0.44), m_cyan, (1.05, 0.22, 0.34), segs=8, rings=5),
            add_sphere("F3", 0.74, (side * 2.05, 0.10, -0.12), m_sky, (1.15, 0.25, 0.38), segs=10, rings=6),
            add_sphere("F3T", 0.40, (side * 2.75, 0.11, -0.10), m_cyan, (0.95, 0.20, 0.32), segs=8, rings=5),
            add_sphere("F4", 0.68, (side * 1.65, 0.04, -0.52), m_sky, (1.05, 0.26, 0.38), segs=9, rings=5),
            add_sphere("F5", 0.56, (side * 1.20, 0.02, -0.82), m_white, (0.95, 0.24, 0.36), segs=9, rings=5),
        ]

    join_objects(half(-1), "Wing_Left",  pivot=(-0.54, 0, 0.25))
    join_objects(half(1),  "Wing_Right", pivot=( 0.54, 0, 0.25))
    export_fbx("Wing_T3_SayapMalaikat")


def build_wing_t4_naga():
    clear_scene()
    m_dark = make_mat("DragonObsidian", "#2A1B2E", 0.34, metallic=0.6)
    m_coral = make_mat("DragonCoral", "#FF5757", 0.34)
    m_gold = make_mat("DragonGold", "#FFB830", 0.22, metallic=0.75, emission=0.4)
    m_fire = make_mat("DragonFire", "#FF9A3C", 0.18, emission=2.0)

    join_objects([
        add_box("ScaleCore", (1.25, 0.45, 1.45), (0, 0, 0.15), m_dark, 0.12),
        add_sphere("FireGem", 0.38, (0, -0.24, 0.15), m_fire, (0.9, 0.55, 1.2), segs=10, rings=6),
    ], "Wing_Center", pivot=(0, 0, 0.15))

    def half(side: int) -> list:
        return [
            # Heavy curved dragon wing bone + golden claw spikes!
            add_box("Bone1", (1.65, 0.34, 0.36), (side * 1.22, 0.0, 0.82), m_dark, 0.08, rot=(0, side * -0.52, 0)),
            add_box("Bone2", (1.85, 0.30, 0.32), (side * 2.65, 0.05, 1.35), m_dark, 0.08, rot=(0, side * -0.10, 0)),
            add_cone("ClawTop", 0.24, 0.0, 0.95, (side * 2.05, 0.0, 1.78), m_gold, verts=6, rot=(0, side * 0.25, 0)),
            add_cone("ClawTip", 0.22, 0.0, 0.95, (side * 3.72, 0.05, 1.48), m_gold, verts=6, rot=(0, side * 1.15, 0)),
            # Bold coral-red & blazing gold dragon wing membrane panels
            add_box("Web1", (1.85, 0.14, 1.65), (side * 1.55, 0.06, 0.05), m_coral, 0.04, rot=(0, side * -0.18, 0)),
            add_box("Web2", (1.95, 0.14, 1.50), (side * 2.85, 0.08, 0.45), m_coral, 0.04, rot=(0, side * 0.12, 0)),
            add_box("Rib1", (0.20, 0.22, 1.85), (side * 2.15, 0.04, 0.25), m_gold, 0.03, rot=(0, side * 0.18, 0)),
            add_box("Rib2", (0.18, 0.22, 1.55), (side * 3.25, 0.06, 0.52), m_fire, 0.03, rot=(0, side * 0.32, 0)),
        ]

    join_objects(half(-1), "Wing_Left",  pivot=(-0.54, 0, 0.25))
    join_objects(half(1),  "Wing_Right", pivot=( 0.54, 0, 0.25))
    export_fbx("Wing_T4_SayapNaga")


def build_wing_t5_galaksi():
    clear_scene()
    m_indigo = make_mat("GalIndigo", "#1E1B3A", 0.28, metallic=0.8)
    m_purple = make_mat("GalPurple", "#7C4DFF", 0.18, emission=2.0)
    m_pink = make_mat("GalMagenta", "#FF4FD8", 0.16, emission=2.2)
    m_cyan = make_mat("GalCyan", "#66F7FF", 0.14, emission=2.6)
    m_gold = make_mat("GalGold", "#FFD75E", 0.20, metallic=0.75, emission=1.4)

    join_objects([
        add_box("StarCore", (1.25, 0.42, 1.45), (0, 0, 0.15), m_indigo, 0.12),
        add_torus("CoreRing", 0.72, 0.10, (0, -0.22, 0.15), m_gold, maj_seg=16, min_seg=6, rot=(math.pi / 2, 0, 0)),
        add_sphere("CoreGem", 0.36, (0, -0.22, 0.15), m_cyan, segs=10, rings=6),
    ], "Wing_Center", pivot=(0, 0, 0.15))

    def half(side: int) -> list:
        return [
            add_box("CosmicArch1", (1.70, 0.30, 0.34), (side * 1.25, 0.0, 0.85), m_gold, 0.08, rot=(0, side * -0.45, 0)),
            add_box("CosmicArch2", (1.85, 0.26, 0.28), (side * 2.75, 0.05, 1.35), m_gold, 0.08, rot=(0, side * -0.12, 0)),
            # Sweeping glowing Nebula energy feathers (Purple -> Magenta -> Cyan!)
            add_sphere("NF1", 0.92, (side * 2.95, 0.06, 1.05), m_purple, (1.35, 0.24, 0.40), segs=10, rings=6),
            add_sphere("NF1T", 0.55, (side * 3.85, 0.08, 1.18), m_cyan,  (1.15, 0.20, 0.34), segs=8,  rings=5),
            add_sphere("NF2", 0.85, (side * 2.60, 0.08, 0.42), m_pink,   (1.28, 0.24, 0.38), segs=10, rings=6),
            add_sphere("NF2T", 0.48, (side * 3.45, 0.09, 0.50), m_gold,  (1.05, 0.20, 0.32), segs=8,  rings=5),
            add_sphere("NF3", 0.78, (side * 2.15, 0.10, -0.16), m_purple,(1.20, 0.22, 0.36), segs=10, rings=6),
            add_sphere("NF4", 0.66, (side * 1.65, 0.06, -0.65), m_pink,  (1.10, 0.22, 0.34), segs=9,  rings=5),
            # Floating golden star crystal orbiting each wing!
            add_sphere("StarOrb", 0.34, (side * 3.25, -0.25, 1.92), m_gold, segs=8, rings=5),
        ]

    join_objects(half(-1), "Wing_Left",  pivot=(-0.54, 0, 0.25))
    join_objects(half(1),  "Wing_Right", pivot=( 0.54, 0, 0.25))
    export_fbx("Wing_T5_SayapGalaksi")


if __name__ == "__main__":
    build_shoe_t1_sandal()
    build_shoe_t2_olahraga()
    build_shoe_t3_per()
    build_shoe_t4_roket()
    build_shoe_t5_kosmik()
    build_wing_t2_kertas()
    build_wing_t3_malaikat()
    build_wing_t4_naga()
    build_wing_t5_galaksi()
    print("ALL 5 SHOE TIERS & 4 WING TIERS GENERATED IN:", OUT_DIR)
