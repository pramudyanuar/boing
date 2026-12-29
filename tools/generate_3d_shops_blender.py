#!/usr/bin/env python3
"""
Blender Python (bpy) 3D Shop Building + Stylized 3D Shoe & 3D Feathered Wing Generator
Matches the BOING! Bounce to Space Art Direction Bible (Pet Simulator / Brawl Stars chunky glossy cartoon).
Generates:
  1. Shop_Booth.fbx       — Cozy boutique shop pavilion (scalloped striped awning, timber frame,
                            curved counter, side lanterns, tiled roof, wooden floor deck)
  2. Prop_ShopShoe.fbx    — Sculpted chunky cartoon Rocket Sneaker (curved sole, laces, side wings, heel booster)
  3. Prop_ShopWing.fbx    — Sculpted 5-feather layered cartoon Wings (2 sub-meshes: WingL, WingR for flapping!)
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


def add_cyl(name: str, radius: float, depth: float, loc: tuple[float, float, float], mat, verts: int = 16, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=depth, location=loc, rotation=rot)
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


def add_torus(name: str, maj_r: float, min_r: float, loc: tuple[float, float, float], mat, maj_seg: int = 24, min_seg: int = 8, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_torus_add(
        major_radius=maj_r, minor_radius=min_r,
        major_segments=maj_seg, minor_segments=min_seg,
        location=loc, rotation=rot,
    )
    obj = bpy.context.active_object
    obj.name = name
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
# 1. SHOP_BOOTH (Stylized Boutique Shop Pavilion — Front faces -Y in Blender -> +Z in Roblox!)
# Wait: in BounceServer, CFrame.lookAt puts Front at -Z! So let's face Front towards +Y in Blender -> -Z in Roblox!
# =============================================================================
def build_shop_booth():
    clear_scene()
    m_wood = make_mat("ShopWood", "#D99B52", 0.45)
    m_wood_dk = make_mat("ShopWoodDk", "#8B5A2B", 0.48)
    m_cream = make_mat("ShopCream", "#FFF5E4", 0.44)
    m_sky = make_mat("ShopBlue", "#4DA6FF", 0.36)
    m_coral = make_mat("ShopCoral", "#FF5757", 0.36)
    m_gold = make_mat("ShopGold", "#FFB830", 0.25, metallic=0.65)
    m_indigo = make_mat("ShopIndigo", "#1E1B3A", 0.42)
    m_lantern = make_mat("LanternGlow", "#FFE89E", 0.15, emission=2.4)

    parts = [
        # Chunky beveled deck platform (17x15 studs)
        add_box("DeckBase", (17.0, 15.0, 1.1), (0, 0, 0.55), m_wood_dk, 0.20),
        add_box("DeckTop", (16.2, 14.2, 0.45), (0, 0, 1.25), m_cream, 0.14),
        # Cozy back wall (+Y is FRONT / -Z in Roblox, so -Y is BACK / +Z in Roblox!)
        add_box("BackWall", (15.2, 1.0, 9.5), (0, -6.4, 6.0), m_cream, 0.16),
        add_box("BackTrimBot", (15.6, 1.25, 1.4), (0, -6.4, 2.0), m_wood, 0.10),
        add_box("BackShelf1", (11.5, 1.2, 0.45), (0, -5.5, 4.6), m_wood, 0.08),
        add_box("BackShelf2", (11.5, 1.2, 0.45), (0, -5.5, 7.2), m_wood, 0.08),
        # Side half-walls for cozy boutique framing
        add_box("SideWallL", (0.9, 6.2, 4.0), (-7.2, -3.2, 3.2), m_wood, 0.14),
        add_box("SideWallR", (0.9, 6.2, 4.0), (7.2, -3.2, 3.2), m_wood, 0.14),
        # Shop Counter in middle (Shopkeeper stands behind at -Y, Customer in front at +Y!)
        add_box("CounterBody", (13.4, 2.4, 3.3), (0, -0.5, 3.0), m_wood, 0.18),
        add_box("CounterTop", (14.2, 3.1, 0.55), (0, -0.5, 4.8), m_cream, 0.14),
        add_box("CounterTrim", (13.6, 2.6, 0.45), (0, -0.5, 3.0), m_gold, 0.08),
        # 4 Thick Timber Pillars with Gold Collar Rings
        add_cyl("PillarFL", 0.55, 10.2, (-7.2, 2.0, 6.2), m_wood_dk, verts=12),
        add_cyl("PillarFR", 0.55, 10.2, (7.2, 2.0, 6.2), m_wood_dk, verts=12),
        add_cyl("PillarBL", 0.55, 10.2, (-7.2, -6.2, 6.2), m_wood_dk, verts=12),
        add_cyl("PillarBR", 0.55, 10.2, (7.2, -6.2, 6.2), m_wood_dk, verts=12),
        # Cozy Pitched Boutique Roof Cap + Crown Sign Board!
        add_box("RoofMain", (18.2, 11.8, 1.3), (0, -2.0, 11.4), m_indigo, 0.22),
        add_box("RoofUpper", (15.4, 9.2, 1.8), (0, -2.0, 12.8), m_sky, 0.35),
        add_box("RoofTrim", (18.6, 12.2, 0.42), (0, -2.0, 10.9), m_gold, 0.08),
        # Hanging Golden Lanterns on the 2 front pillars
        add_sphere("LanternL", 0.72, (-7.2, 2.9, 8.8), m_lantern, segs=12, rings=8),
        add_sphere("LanternR", 0.72, (7.2, 2.9, 8.8), m_lantern, segs=12, rings=8),
        # Circular Showcase Pedestal in front of the counter (+Y -> -Z in Roblox!)
        add_cyl("PedestalBase", 2.5, 0.65, (0, 4.8, 1.65), m_indigo, verts=20),
        add_torus("PedestalGlow", 2.45, 0.18, (0, 4.8, 1.98), m_gold, maj_seg=22, min_seg=8),
    ]

    # Scalloped Striped Boutique Awning overhanging the front (+Y)!
    for i in range(7):
        ax = -6.0 + i * 2.0
        mat_s = m_coral if i % 2 == 0 else m_cream
        parts.append(add_box(f"Awning_{i}", (1.92, 4.4, 0.55), (ax, 3.6, 10.2), mat_s, 0.12, rot=(-0.28, 0, 0)))
        parts.append(add_sphere(f"Scallop_{i}", 0.96, (ax, 5.65, 9.55), mat_s, (1.0, 0.45, 0.75), segs=10, rings=7))

    join_objects(parts, "Shop_Booth", pivot=(0, 0, 0))
    export_fbx("Shop_Booth")


# =============================================================================
# 2. REDESIGNED SPORTY BOUNCE SHOES: Shoe_Left, Shoe_Right & Prop_ShopShoe
#    - NO wings! Chunky sporty Roblox R15 sneaker silhouette (< 1,500 tris per shoe)
#    - 3 separate sub-meshes for Roblox materials:
#        *_Upper     (SmoothPlastic — Sky Blue #4DA6FF, White #FFFFFF, Gold #FFB830 eyelets, Coral Red #FF5757 pull-tab)
#        *_GlassSole (Glass/Neon translucent Cyan #4DEEFF midsole housing the coils)
#        *_Springs   (Metal glossy Gold #FFB830 visible spiral springs inside the cyan sole!)
# =============================================================================
def add_shoe_coil(name: str, center_xy: tuple[float, float], z0: float, height: float, radius: float, turns: float, tube_r: float, mat):
    curve_data = bpy.data.curves.new(name + "_Curve", type="CURVE")
    curve_data.dimensions = "3D"
    curve_data.bevel_depth = tube_r
    curve_data.bevel_resolution = 0  # 4-sided smooth tube = ultra low-poly & chunky glossy!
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


def build_sporty_bounce_shoe(export_name: str, side_sign: int = 1):
    """
    side_sign = -1 for Shoe_Left, +1 for Shoe_Right (symmetrical outer sporty swoosh/heel detail).
    Forward toe points +Y in Blender -> -Z Forward in Roblox!
    """
    clear_scene()
    m_sky = make_mat("ShoeSkyBlue", "#4DA6FF", 0.34)
    m_white = make_mat("ShoeWhite", "#FFFFFF", 0.38)
    m_gold = make_mat("ShoeGold", "#FFB830", 0.22, metallic=0.75)
    m_coral = make_mat("ShoePullCoral", "#FF5757", 0.34)
    m_cyan = make_mat("ShoeCyanGlass", "#4DEEFF", 0.12, emission=1.6)
    # Set alpha transmission in Blender Cycles preview so the gold springs shine through!
    bsdf_c = m_cyan.node_tree.nodes.get("Principled BSDF")
    if bsdf_c and "Alpha" in bsdf_c.inputs:
        bsdf_c.inputs["Alpha"].default_value = 0.42

    # 1. *_Upper (Chunky sporty sneaker upper + white-blue treaded outsole + laces + gold eyelets + coral pull-tab)
    upper_parts = [
        # Chunky toothed white-blue bottom outsole (Z = 0.0 .. 0.34)
        add_box("OutsoleWhite", (2.15, 4.55, 0.24), (0, 0.05, 0.22), m_white, 0.0),
        add_box("TreadBlue1", (2.10, 0.65, 0.14), (0, -1.55, 0.07), m_sky, 0.0),
        add_box("TreadBlue2", (2.10, 0.65, 0.14), (0, -0.45, 0.07), m_sky, 0.0),
        add_box("TreadBlue3", (2.10, 0.65, 0.14), (0,  0.65, 0.07), m_sky, 0.0),
        add_box("TreadBlue4", (1.95, 0.65, 0.14), (0,  1.65, 0.07), m_sky, 0.0),
        # Upper midsole lip (Z = 1.05 .. 1.25)
        add_box("MidsoleLip", (2.12, 4.46, 0.22), (0, 0.05, 1.15), m_white, 0.0),
        # Sporty Sky Blue main upper body + Clean White toe box & heel counter (zero seam overlap!)
        add_box("UpperSky", (1.90, 2.85, 1.42), (0, -0.55, 1.92), m_sky, 0.26),
        add_sphere("ToeBoxWhite", 1.02, (0, 1.32, 1.62), m_white, (0.94, 1.16, 0.64), segs=10, rings=6),
        add_box("HeelCapWhite", (2.04, 0.96, 1.02), (0, -1.76, 1.72), m_white, 0.16),
        # Symmetrical outer-side sporty white & gold chevron accent panel
        add_box("SideAccent", (0.14, 1.95, 0.42), (side_sign * 0.98, -0.25, 1.88), m_white, 0.0),
        add_box("SideGoldBar", (0.16, 1.35, 0.18), (side_sign * 0.99, -0.35, 2.15), m_gold, 0.0),
        # Cushioned ankle collar + sporty tongue
        add_torus("AnkleCollar", 0.86, 0.25, (0, -1.05, 2.68), m_white, maj_seg=14, min_seg=6),
        add_box("TongueSky", (1.18, 0.42, 1.05), (0, 0.12, 2.66), m_sky, 0.12, rot=(0.35, 0, 0)),
        # Coral Red heel pull-tab loop (#FF5757)!
        add_box("PullTabCoral", (0.48, 0.32, 0.82), (0, -2.02, 2.86), m_coral, 0.08, rot=(-0.28, 0, 0)),
    ]
    # 3 Thick White Laces + 6 Gold Eyelets
    for lz_idx, (ly, lz) in enumerate([(0.32, 2.48), (0.72, 2.28), (1.12, 2.08)]):
        upper_parts.append(add_box(f"Lace_{lz_idx}", (1.12, 0.24, 0.18), (0, ly, lz), m_white, 0.0))
        upper_parts.append(add_cyl(f"EyeL_{lz_idx}", 0.13, 0.16, (-0.64, ly, lz), m_gold, verts=6))
        upper_parts.append(add_cyl(f"EyeR_{lz_idx}", 0.13, 0.16, ( 0.64, ly, lz), m_gold, verts=6))

    join_objects(upper_parts, f"{export_name}_Upper", pivot=(0, 0, 0))

    # 2. *_GlassSole (Thick translucent Cyan #4DEEFF glowing air-cushion midsole!)
    glass_sole = add_box("CyanGlassSole", (2.14, 4.46, 0.78), (0, 0.05, 0.70), m_cyan, 0.18)
    join_objects([glass_sole], f"{export_name}_GlassSole", pivot=(0, 0, 0))

    # 3. *_Springs (3 gleaming Gold spiral coil springs visibly housed INSIDE the cyan sole!)
    coils = [
        add_shoe_coil("CoilBack",  (0.0, -1.25), 0.32, 0.76, 0.46, 2.2, 0.11, m_gold),
        add_shoe_coil("CoilMid",   (0.0,  0.05), 0.32, 0.76, 0.46, 2.2, 0.11, m_gold),
        add_shoe_coil("CoilFront", (0.0,  1.30), 0.32, 0.76, 0.44, 2.2, 0.11, m_gold),
    ]
    join_objects(coils, f"{export_name}_Springs", pivot=(0, 0, 0))

    export_fbx(export_name)


def build_prop_shop_shoe():
    build_sporty_bounce_shoe("Shoe_Left", -1)
    build_sporty_bounce_shoe("Shoe_Right", 1)
    build_sporty_bounce_shoe("Prop_ShopShoe", 1)


# =============================================================================
# 3. REDESIGNED SKY BOUNCE WINGS (Prop_ShopWing & Sky_Bounce_Wings)
#    - 3 exact sub-meshes: Wing_Center, Wing_Left (hinge pivot), Wing_Right (hinge pivot)
#    - Wingspan: ~7.5 Studs (balanced for R15 avatar!), strictly < 2,500 tris total!
#    - Palette: White (#FFFFFF), Soft Sky Blue (#8FD3FF), Glossy Gold (#FFB830), Cyan Glow (#66F7FF)
# =============================================================================
def build_prop_shop_wing():
    clear_scene()
    m_white = make_mat("FeatherWhite", "#FFFFFF", 0.36)
    m_sky = make_mat("FeatherSkyBlue", "#8FD3FF", 0.36)
    m_gold = make_mat("WingGoldFrame", "#FFB830", 0.22, metallic=0.78)
    m_cyan = make_mat("WingGlowCyan", "#66F7FF", 0.14, emission=2.4)

    # 1. Wing_Center (BackAttachment harness emblem — Gold & Sky Blue + glowing cyan core!)
    center_parts = [
        add_box("HarnessPlate", (1.15, 0.38, 1.35), (0, 0, 0.15), m_gold, 0.12),
        add_box("HarnessInner", (0.82, 0.44, 0.98), (0, -0.04, 0.15), m_sky, 0.08),
        add_sphere("CenterGem", 0.34, (0, -0.22, 0.15), m_cyan, (0.92, 0.55, 1.15), segs=10, rings=6),
        add_cyl("HingeL", 0.20, 0.42, (-0.54, 0, 0.25), m_gold, verts=8, rot=(0, math.pi / 2, 0)),
        add_cyl("HingeR", 0.20, 0.42, ( 0.54, 0, 0.25), m_gold, verts=8, rot=(0, math.pi / 2, 0)),
    ]
    join_objects(center_parts, "Wing_Center", pivot=(0, 0, 0.15))

    def build_half(side: int) -> list:
        # side = -1 (Wing_Left), +1 (Wing_Right); total wingspan ~7.5 studs!
        parts = [
            # Curved Glossy Gold upper wing frame (2 angled segments for sleek arch)
            add_box("GoldFrameInner", (1.55, 0.32, 0.36), (side * 1.18, 0.0, 0.72), m_gold, 0.09, rot=(0, side * -0.42, 0)),
            add_box("GoldFrameOuter", (1.65, 0.28, 0.30), (side * 2.55, 0.04, 1.15), m_gold, 0.08, rot=(0, side * -0.14, 0)),
            add_sphere("GoldTipCap", 0.26, (side * 3.35, 0.06, 1.24), m_gold, (1.2, 0.7, 0.9), segs=8, rings=5),
            # Outer primary puffy white feathers with glowing cyan tips!
            add_sphere("F1_Main", 0.88, (side * 2.75, 0.06, 0.92), m_white, (1.25, 0.26, 0.42), segs=10, rings=6),
            add_sphere("F1_Tip",  0.52, (side * 3.55, 0.07, 1.02), m_cyan,  (1.10, 0.22, 0.36), segs=8,  rings=5),
            add_sphere("F2_Main", 0.82, (side * 2.45, 0.08, 0.38), m_white, (1.20, 0.26, 0.40), segs=10, rings=6),
            add_sphere("F2_Tip",  0.46, (side * 3.22, 0.09, 0.44), m_cyan,  (1.05, 0.22, 0.34), segs=8,  rings=5),
            add_sphere("F3_Main", 0.74, (side * 2.05, 0.10, -0.12), m_sky,  (1.15, 0.25, 0.38), segs=10, rings=6),
            add_sphere("F3_Tip",  0.40, (side * 2.75, 0.11, -0.10), m_cyan, (0.95, 0.20, 0.32), segs=8,  rings=5),
            # Inner secondary soft sky-blue & white layered feathers for lush puffy depth
            add_sphere("F4_Inner", 0.68, (side * 1.65, 0.04, -0.52), m_sky,   (1.05, 0.26, 0.38), segs=9, rings=5),
            add_sphere("F5_Inner", 0.56, (side * 1.20, 0.02, -0.82), m_white, (0.95, 0.24, 0.36), segs=9, rings=5),
            add_sphere("Covert1",  0.62, (side * 1.45, -0.08, 0.30), m_sky,   (1.15, 0.24, 0.42), segs=9, rings=5),
        ]
        return parts

    # Exact hinge pivots where Wing_Left & Wing_Right meet Wing_Center!
    join_objects(build_half(-1), "Wing_Left",  pivot=(-0.54, 0, 0.25))
    join_objects(build_half(1),  "Wing_Right", pivot=( 0.54, 0, 0.25))
    export_fbx("Prop_ShopWing")
    export_fbx("Sky_Bounce_Wings")


# =============================================================================
# 4. ENV_PORTALGATE (Stylized Cartoon Archway Gate with Crystals, Steps & Neon Ring!)
# =============================================================================
def build_env_portal_gate():
    clear_scene()
    m_stone = make_mat("GateStone", "#384166", 0.42, metallic=0.35)
    m_cream = make_mat("GateTrim", "#FFF5E4", 0.42)
    m_gold = make_mat("GateGold", "#FFB830", 0.24, metallic=0.72)
    m_cyan = make_mat("GateCyan", "#4DA6FF", 0.16, emission=2.6)
    m_mint = make_mat("GateMint", "#38D96C", 0.16, emission=2.6)

    parts = [
        # Chunky beveled stone platform & wide entry steps
        add_box("StepBase", (13.6, 6.2, 0.9), (0, 0, 0.45), m_stone, 0.18),
        add_box("StepTop", (12.0, 5.0, 0.6), (0, 0, 1.1), m_cream, 0.14),
        # Twin sculpted stone pillars with golden base/capital collars
        add_box("PillarBaseL", (2.6, 2.6, 1.6), (-5.0, 0, 1.8), m_stone, 0.22),
        add_box("PillarBaseR", (2.6, 2.6, 1.6), (5.0, 0, 1.8), m_stone, 0.22),
        add_cyl("PillarL", 1.05, 8.8, (-5.0, 0, 6.6), m_stone, verts=12),
        add_cyl("PillarR", 1.05, 8.8, (5.0, 0, 6.6), m_stone, verts=12),
        add_torus("CollarBotL", 1.18, 0.22, (-5.0, 0, 2.8), m_gold, maj_seg=16, min_seg=8),
        add_torus("CollarBotR", 1.18, 0.22, (5.0, 0, 2.8), m_gold, maj_seg=16, min_seg=8),
        add_torus("CollarTopL", 1.22, 0.24, (-5.0, 0, 10.6), m_gold, maj_seg=16, min_seg=8),
        add_torus("CollarTopR", 1.22, 0.24, (5.0, 0, 10.6), m_gold, maj_seg=16, min_seg=8),
        # Glowing energy crystals inlaid along both pillars
        add_sphere("CrystalL", 0.72, (-5.0, 0.95, 6.6), m_cyan, (0.65, 0.45, 2.4), segs=10, rings=7),
        add_sphere("CrystalR", 0.72, (5.0, 0.95, 6.6), m_cyan, (0.65, 0.45, 2.4), segs=10, rings=7),
        # Grand arched header beam + golden star crown!
        add_box("ArchBeam", (13.4, 2.6, 2.0), (0, 0, 11.8), m_stone, 0.28),
        add_box("ArchTrim", (13.8, 2.9, 0.55), (0, 0, 11.0), m_gold, 0.12),
        add_box("ArchCrown", (7.4, 2.0, 1.6), (0, 0, 13.4), m_gold, 0.26),
        add_sphere("CrownGem", 1.05, (0, 0, 14.3), m_mint, (1.1, 0.7, 1.1), segs=14, rings=9),
        # Swirling glowing portal ring framed cleanly inside the arch!
        add_torus("PortalRingOuter", 4.1, 0.32, (0, 0, 6.4), m_cyan, maj_seg=28, min_seg=8, rot=(math.pi / 2, 0, 0)),
        add_torus("PortalRingInner", 3.4, 0.22, (0, 0, 6.4), m_mint, maj_seg=24, min_seg=8, rot=(math.pi / 2, 0, 0)),
    ]
    join_objects(parts, "Env_PortalGate", pivot=(0, 0, 0))
    export_fbx("Env_PortalGate")


if __name__ == "__main__":
    build_shop_booth()
    build_prop_shop_shoe()
    build_prop_shop_wing()
    build_env_portal_gate()
    print("ALL 3D SHOP BOOTH + SHOE + WING + PORTAL GATE MODELS GENERATED IN:", OUT_DIR)
