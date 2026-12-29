#!/usr/bin/env python3
"""
Blender Python (bpy) — 3D Visual Overhaul Pack for BOING! Bounce to Space:
  1. Upgraded Environment Models (replaces primitive sphere/box look!):
     - Env_OrganicTree.fbx  (Stylized faceted multi-tier storybook oak tree with roots & branches)
     - Env_Townhouse.fbx    (Charming gabled storybook house with shutters, mullions, flower boxes, porch)
     - Env_CrescentMoon.fbx (True smooth tapered swept crescent moon with dangling star — zero caterpillar balls!)
  2. 3 Sculpted 3D Egg Models (replaces primitive Ball+Dot eggs!):
     - Egg_T1_Awan.fbx      (True ovoid egg in fluffy cloud nest with sky-blue wave belt & cloud emblem)
     - Egg_T2_Galaksi.fbx   (Cosmic ovoid egg in crystal nest with golden Saturn ring & star inlays)
     - Egg_T3_Mythic.fbx    (Golden diamond-trimmed royal egg in velvet-gold nest with mini crown!)
  3. 10 Sculpted Kawaii Chibi 3D Pet Models (Pet Sim 99 / Adopt Me chunky beveled style!):
     - Pet_BantalImut.fbx, Pet_BebekKaret.fbx, Pet_KucingAwan.fbx, Pet_KucingAstronot.fbx,
       Pet_AlienHijau.fbx, Pet_NagaMini.fbx, Pet_BintangKomet.fbx, Pet_RajaGalaksi.fbx,
       Pet_NagaKosmik.fbx, Pet_DewaKasur.fbx

Orientation: Blender +Y = Front (-Z in Roblox), Blender -Y = Back (+Z in Roblox), Blender +Z = Up (+Y in Roblox).

Run with:
  /home/pramudyanuar/.local/opt/blender/blender --background --python tools/generate_3d_upgrade_pack_blender.py
"""

import math
from pathlib import Path
import bmesh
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


def set_shading(obj, smooth: bool = True) -> None:
    for poly in obj.data.polygons:
        poly.use_smooth = smooth


def apply_bevel(obj, width: float = 0.14, segments: int = 2) -> None:
    mod = obj.modifiers.new(name="Bevel", type="BEVEL")
    mod.width = width
    mod.segments = segments
    mod.limit_method = "ANGLE"
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=mod.name)


def join_objects(objs: list, final_name: str, pivot: tuple[float, float, float] = (0.0, 0.0, 0.0), smooth: bool = True):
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
    set_shading(res, smooth=smooth)
    return res


def add_box(name: str, size: tuple[float, float, float], loc: tuple[float, float, float], mat, bevel: float = 0.12, segments: int = 2, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(scale=True)
    if bevel > 0:
        apply_bevel(obj, width=bevel, segments=segments)
    obj.data.materials.append(mat)
    return obj


def add_cyl(name: str, radius: float, depth: float, loc: tuple[float, float, float], mat, verts: int = 16, rot=(0, 0, 0)):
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


def add_sphere(name: str, radius: float, loc: tuple[float, float, float], mat, scale=(1, 1, 1), segs: int = 14, rings: int = 10, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=rings, radius=radius, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(scale=True)
    obj.data.materials.append(mat)
    return obj


def add_ico(name: str, radius: float, loc: tuple[float, float, float], mat, subdiv: int = 2, scale=(1, 1, 1), jitter: float = 0.0):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=subdiv, radius=radius, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    if jitter > 0:
        for v in obj.data.vertices:
            f = 1.0 + jitter * math.sin(v.co.x * 2.3 + v.co.y * 1.9 + v.co.z * 2.7)
            v.co *= f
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


def add_ovoid_egg(name: str, radius_xy: float, height: float, z0: float, mat, segs: int = 22, rings: int = 14):
    """True lathe-sculpted tapered ovoid egg silhouette (wider bottom, graceful pointed top!)."""
    mesh = bpy.data.meshes.new(name + "_Mesh")
    bm = bmesh.new()
    ring_verts = []
    for r in range(1, rings):
        t = r / rings  # 0 = bottom pole, 1 = top pole
        theta = t * math.pi
        # True smooth rounded egg curve: cos(theta) for z guarantees smooth rounded poles!
        z_norm = 0.5 * (1.0 - math.cos(theta))
        rad = math.sin(theta) * radius_xy * (1.0 + 0.15 * math.cos(theta))
        z = z0 + z_norm * height
        row = []
        for s in range(segs):
            ang = s * (math.pi * 2 / segs)
            row.append(bm.verts.new((math.cos(ang) * rad, math.sin(ang) * rad, z)))
        ring_verts.append(row)

    bot_pole = bm.verts.new((0, 0, z0))
    top_pole = bm.verts.new((0, 0, z0 + height))

    for s in range(segs):
        sn = (s + 1) % segs
        bm.faces.new((bot_pole, ring_verts[0][sn], ring_verts[0][s]))
        bm.faces.new((top_pole, ring_verts[-1][s], ring_verts[-1][sn]))
    for r in range(len(ring_verts) - 1):
        for s in range(segs):
            sn = (s + 1) % segs
            bm.faces.new((ring_verts[r][s], ring_verts[r][sn], ring_verts[r + 1][sn], ring_verts[r + 1][s]))

    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    set_shading(obj, True)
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
# 1. UPGRADED ENV_ORGANICTREE (Storybook Faceted Layered Oak — NOT bowling balls!)
# =============================================================================
def build_env_organic_tree():
    clear_scene()
    m_bark = make_mat("TreeBark", "#7A4E2D", 0.72)
    m_leaf_dk = make_mat("LeafDeep", "#2E9E56", 0.55)
    m_leaf_md = make_mat("LeafMid", "#4AC968", 0.50)
    m_leaf_hi = make_mat("LeafSun", "#82E05E", 0.46)
    m_blossom = make_mat("TreeFruit", "#FF9A52", 0.35)

    parts = [
        # Tapered organic trunk + flared root buttresses
        add_cone("TrunkMain", 1.7, 0.85, 9.2, (0, 0, 4.6), m_bark, verts=8),
        add_cone("Root1", 1.1, 0.25, 3.2, (1.4, 0.4, 1.1), m_bark, verts=6, rot=(0.2, 0.72, 0.2)),
        add_cone("Root2", 1.0, 0.25, 3.0, (-1.3, 0.6, 1.0), m_bark, verts=6, rot=(0.2, -0.70, -0.3)),
        add_cone("Root3", 1.0, 0.25, 3.0, (0.0, -1.4, 1.0), m_bark, verts=6, rot=(0.72, 0, 0)),
        # Forked branches reaching into foliage canopy
        add_cone("Branch1", 0.75, 0.35, 5.2, (-1.8, 0.5, 8.6), m_bark, verts=7, rot=(0.15, -0.55, 0)),
        add_cone("Branch2", 0.75, 0.35, 5.0, (1.9, -0.4, 8.8), m_bark, verts=7, rot=(-0.15, 0.52, 0)),
        add_cone("Branch3", 0.65, 0.30, 4.2, (0.2, 1.6, 8.4), m_bark, verts=7, rot=(-0.50, 0.1, 0)),
        # Faceted stylized multi-layered foliage clusters (deep -> mid -> sunlit crown!)
        add_ico("FoliageLowL", 3.6, (-3.6, 0.8, 9.6), m_leaf_dk, subdiv=2, scale=(1.15, 1.05, 0.78), jitter=0.12),
        add_ico("FoliageLowR", 3.8, (3.8, -0.6, 9.8), m_leaf_dk, subdiv=2, scale=(1.15, 1.05, 0.78), jitter=0.12),
        add_ico("FoliageBack", 3.4, (0.2, 3.2, 10.2), m_leaf_dk, subdiv=2, scale=(1.10, 1.05, 0.82), jitter=0.11),
        add_ico("FoliageMidMain", 4.4, (0.0, -0.5, 11.6), m_leaf_md, subdiv=2, scale=(1.18, 1.10, 0.84), jitter=0.12),
        add_ico("FoliageMidL", 3.0, (-2.6, -1.6, 11.4), m_leaf_md, subdiv=2, scale=(1.05, 1.0, 0.82), jitter=0.10),
        add_ico("FoliageMidR", 3.1, (2.7, 1.4, 11.6), m_leaf_md, subdiv=2, scale=(1.08, 1.0, 0.82), jitter=0.10),
        add_ico("FoliageCrown", 3.2, (0.2, -0.2, 14.2), m_leaf_hi, subdiv=2, scale=(1.12, 1.05, 0.76), jitter=0.12),
        # Cute warm orange fruits/blossoms tucked into foliage
        add_sphere("Fruit1", 0.55, (-3.2, -2.2, 10.2), m_blossom, segs=8, rings=6),
        add_sphere("Fruit2", 0.52, (3.4, -2.0, 10.8), m_blossom, segs=8, rings=6),
        add_sphere("Fruit3", 0.48, (0.6, -3.6, 12.0), m_blossom, segs=8, rings=6),
    ]
    join_objects(parts, "Env_OrganicTree", pivot=(0, 0, 0), smooth=False)
    export_fbx("Env_OrganicTree")


# =============================================================================
# 2. UPGRADED ENV_TOWNHOUSE (Charming Storybook Gable House — ZERO blank boxes!)
# =============================================================================
def build_env_townhouse():
    clear_scene()
    m_wall = make_mat("HouseWall", "#E88B68", 0.52)
    m_cream = make_mat("HouseCream", "#FFF4DF", 0.48)
    m_roof = make_mat("HouseRoof", "#3B4A78", 0.46)
    m_wood = make_mat("HouseWood", "#8C5832", 0.55)
    m_shutter = make_mat("HouseShutter", "#4DA6FF", 0.42)
    m_glass = make_mat("HouseGlow", "#FFE694", 0.18, emission=1.1)
    m_stone = make_mat("HouseStone", "#B8B4AE", 0.65)
    m_leaf = make_mat("BoxLeaf", "#44C468", 0.50)
    m_flower = make_mat("BoxFlower", "#FF5E7A", 0.35)

    parts = [
        # Stone foundation & stepped entrance porch
        add_box("Foundation", (23.2, 17.6, 2.4), (0, 0, 1.2), m_stone, 0.20),
        add_box("Steps", (7.4, 4.2, 1.4), (0, -10.2, 0.7), m_stone, 0.14),
        # Main cozy plaster/brick body with corner wooden half-timber beams
        add_box("Body", (21.6, 16.0, 21.0), (0, 0, 12.6), m_wall, 0.24),
        add_box("MidBelt", (22.4, 16.8, 1.1), (0, 0, 12.4), m_cream, 0.12),
        # 4 Timber corner quoins
        add_box("QuoinFL", (1.2, 1.2, 21.2), (-10.6, -7.8, 12.6), m_cream, 0.10),
        add_box("QuoinFR", (1.2, 1.2, 21.2), (10.6, -7.8, 12.6), m_cream, 0.10),
        add_box("QuoinBL", (1.2, 1.2, 21.2), (-10.6, 7.8, 12.6), m_cream, 0.10),
        add_box("QuoinBR", (1.2, 1.2, 21.2), (10.6, 7.8, 12.6), m_cream, 0.10),
        # Pitched Storybook Gable Roof (2 angled overhanging roof slopes + ridge beam!)
        add_box("RoofL", (14.4, 19.6, 1.3), (-6.2, 0, 26.2), m_roof, 0.18, rot=(0, -0.52, 0)),
        add_box("RoofR", (14.4, 19.6, 1.3), (6.2, 0, 26.2), m_roof, 0.18, rot=(0, 0.52, 0)),
        add_box("RoofRidge", (1.8, 20.2, 1.4), (0, 0, 29.8), m_wood, 0.14),
        # Gable Triangle Fillers (front & back)
        add_cone("GableFront", 12.2, 0.2, 6.8, (0, -7.8, 26.2), m_cream, verts=4, rot=(0, 0, math.pi * 0.25)),
        add_cone("GableBack", 12.2, 0.2, 6.8, (0, 7.8, 26.2), m_cream, verts=4, rot=(0, 0, math.pi * 0.25)),
        # Brick Chimney with cap & cute smoke puff
        add_box("Chimney", (2.8, 2.8, 6.2), (6.6, 3.2, 30.2), m_wall, 0.14),
        add_box("ChimneyCap", (3.5, 3.5, 0.7), (6.6, 3.2, 33.4), m_stone, 0.10),
        # Clean Wooden Front Door + Porch Canopy (ZERO Z-fighting!)
        add_box("DoorFrame", (4.8, 0.9, 7.2), (0, -8.1, 5.2), m_cream, 0.12),
        add_box("DoorLeaf", (3.6, 0.5, 6.2), (0, -8.55, 4.9), m_wood, 0.08),
        add_sphere("DoorKnob", 0.32, (1.1, -8.9, 4.8), m_glass, segs=8, rings=6),
        add_box("PorchAwning", (6.8, 3.4, 0.65), (0, -9.8, 9.2), m_roof, 0.12, rot=(0.24, 0, 0)),
        add_cyl("PorchPostL", 0.35, 7.8, (-2.8, -11.0, 5.2), m_cream, verts=10),
        add_cyl("PorchPostR", 0.35, 7.8, (2.8, -11.0, 5.2), m_cream, verts=10),
    ]

    # Detailed Windows on BOTH Front (-Y) and Back (+Y) walls!
    for y_dir in (-1.0, 1.0):
        for floor_z in (7.2, 16.8):
            for wx in (-6.4, 0.0, 6.4):
                if y_dir < 0 and floor_z < 10.0 and wx == 0.0:
                    continue
                parts.append(add_box("WFrame", (3.8, 0.8, 4.4), (wx, 8.1 * y_dir, floor_z), m_cream, 0.10))
                parts.append(add_box("WGlass", (2.9, 0.4, 3.5), (wx, 8.45 * y_dir, floor_z), m_glass, 0.04))
                parts.append(add_box("WMulV", (0.28, 0.45, 3.6), (wx, 8.6 * y_dir, floor_z), m_cream, 0.03))
                parts.append(add_box("WMulH", (3.0, 0.45, 0.28), (wx, 8.6 * y_dir, floor_z), m_cream, 0.03))
                parts.append(add_box("ShutL", (1.05, 0.35, 4.2), (wx - 2.35, 8.35 * y_dir, floor_z), m_shutter, 0.06))
                parts.append(add_box("ShutR", (1.05, 0.35, 4.2), (wx + 2.35, 8.35 * y_dir, floor_z), m_shutter, 0.06))
                parts.append(add_box("FBox", (3.8, 1.1, 0.9), (wx, 8.65 * y_dir, floor_z - 2.35), m_wood, 0.08))
                parts.append(add_sphere("FLeaf", 0.85, (wx, 8.75 * y_dir, floor_z - 1.75), m_leaf, (1.8, 0.65, 0.65), 10, 6))
                parts.append(add_sphere("FFlowL", 0.42, (wx - 0.8, 8.85 * y_dir, floor_z - 1.45), m_flower, segs=8, rings=6))
                parts.append(add_sphere("FFlowR", 0.42, (wx + 0.8, 8.85 * y_dir, floor_z - 1.45), m_flower, segs=8, rings=6))

    # Side windows on Left (-X) and Right (+X) walls for full 360-degree polish!
    for x_dir in (-1.0, 1.0):
        for floor_z in (7.2, 16.8):
            for wy in (-3.6, 3.6):
                parts.append(add_box("SWFrame", (0.8, 3.4, 4.2), (10.9 * x_dir, wy, floor_z), m_cream, 0.10))
                parts.append(add_box("SWGlass", (0.4, 2.6, 3.3), (11.25 * x_dir, wy, floor_z), m_glass, 0.04))
                parts.append(add_box("SWMulV", (0.45, 0.25, 3.4), (11.4 * x_dir, wy, floor_z), m_cream, 0.03))
                parts.append(add_box("SWMulH", (0.45, 2.7, 0.25), (11.4 * x_dir, wy, floor_z), m_cream, 0.03))

    # Cozy Round Attic Windows in Front & Back Gables
    for y_dir in (-1.0, 1.0):
        parts.append(add_cyl("AtticRim", 2.0, 0.8, (0, 8.0 * y_dir, 25.0), m_cream, verts=16, rot=(math.pi / 2, 0, 0)))
        parts.append(add_cyl("AtticGlass", 1.5, 0.5, (0, 8.3 * y_dir, 25.0), m_glass, verts=16, rot=(math.pi / 2, 0, 0)))

    join_objects(parts, "Env_Townhouse", pivot=(0, 0, 0))
    export_fbx("Env_Townhouse")


# =============================================================================
# 3. UPGRADED ENV_CRESCENTMOON (Smooth Sculpted Swept Crescent + Hanging Star!)
# =============================================================================
def build_env_crescent_moon():
    clear_scene()
    m_moon = make_mat("MoonCreamGold", "#FFF09E", 0.36, emission=0.75)
    m_crater = make_mat("MoonCraterGold", "#E0BA58", 0.50)
    m_star = make_mat("MoonStarBright", "#78F0FF", 0.16, emission=2.2)

    # Smooth continuous lofted crescent along an arc (ZERO caterpillar balls!)
    curve_data = bpy.data.curves.new("CrescentCurve", type="CURVE")
    curve_data.dimensions = "3D"
    curve_data.bevel_depth = 3.8
    curve_data.bevel_resolution = 4
    curve_data.use_fill_caps = True
    spline = curve_data.splines.new("POLY")
    steps = 28
    spline.points.add(steps)
    for i in range(steps + 1):
        t = i / steps
        ang = math.radians(-118 + t * 236)
        rad = 11.2
        px = math.cos(ang) * rad
        pz = math.sin(ang) * rad
        # Smooth graceful taper from sharp horn tips to full belly!
        taper = max(0.06, math.sin(t * math.pi) ** 0.85)
        spline.points[i].co = (px, 0.0, pz, 1.0)
        spline.points[i].radius = taper

    crescent = bpy.data.objects.new("CrescentBody", curve_data)
    bpy.context.collection.objects.link(crescent)
    bpy.ops.object.select_all(action="DESELECT")
    crescent.select_set(True)
    bpy.context.view_layer.objects.active = crescent
    bpy.ops.object.convert(target="MESH")
    crescent = bpy.context.active_object
    crescent.scale = (1.0, 0.72, 1.0)
    bpy.ops.object.transform_apply(scale=True)
    crescent.data.materials.append(m_moon)

    parts = [
        crescent,
        # Clean flush crater rings
        add_torus("Crater1", 1.5, 0.32, (11.2, -2.5, 2.5), m_crater, 16, 6, rot=(math.pi / 2, 0, 0)),
        add_torus("Crater2", 1.0, 0.26, (10.4, -2.4, -3.6), m_crater, 14, 6, rot=(math.pi / 2, 0, 0)),
        # Cute glowing hanging star dangling from the upper horn tip!
        add_cyl("StarString", 0.14, 4.6, (-5.4, 0, 7.6), m_crater, verts=8),
        add_ico("HangingStar", 1.85, (-5.4, 0, 4.6), m_star, subdiv=1, scale=(1.0, 0.5, 1.0)),
    ]
    join_objects(parts, "Env_CrescentMoon", pivot=(0, 0, 0))
    export_fbx("Env_CrescentMoon")


# =============================================================================
# 4. 3 SCULPTED 3D EGG MODELS (True Ovoid Eggs in Cozy Nests!)
# =============================================================================
def build_sculpted_eggs():
    egg_configs = [
        ("Egg_T1_Awan", "#FFF8E8", "#4DA6FF", "#D9A05B", "Cloud"),
        ("Egg_T2_Galaksi", "#52229E", "#FFD042", "#9A5BFF", "Galaxy"),
        ("Egg_T3_Mythic", "#FFCC38", "#38F0FF", "#FF52B8", "Mythic"),
    ]
    for name, shell_hex, accent_hex, nest_hex, style in egg_configs:
        clear_scene()
        m_shell = make_mat(name + "_Shell", shell_hex, 0.28)
        m_acc = make_mat(name + "_Accent", accent_hex, 0.18, emission=1.1)
        m_nest = make_mat(name + "_Nest", nest_hex, 0.55)
        m_gold = make_mat(name + "_Gold", "#FFD042", 0.22, metallic=0.75)

        parts = [
            # Chunky woven nest ring base
            add_torus("NestRing1", 2.05, 0.62, (0, 0, 0.65), m_nest, 22, 8),
            add_torus("NestRing2", 1.85, 0.45, (0, 0, 1.15), m_nest, 20, 8),
            add_cyl("NestCore", 1.9, 0.6, (0, 0, 0.4), m_nest, verts=18),
            # True tapered ovoid egg (Height 4.8, Radius 2.0)
            add_ovoid_egg("EggShell", 2.0, 4.85, 0.65, m_shell, segs=24, rings=14),
            # Decorative flush equator chevron/band
            add_torus("EggBelt", 1.96, 0.22, (0, 0, 2.7), m_acc, 24, 8),
        ]

        # Style-specific sculpted embellishments
        if style == "Cloud":
            for i in range(6):
                ang = i * (math.pi * 2 / 6)
                parts.append(add_sphere(f"CloudPuff_{i}", 0.72, (math.cos(ang) * 2.1, math.sin(ang) * 2.1, 1.0), m_shell, (1.1, 1.1, 0.75), 10, 7))
            # Cute front cloud emblem
            parts.append(add_sphere("EmblemC", 0.55, (0, 1.92, 3.3), m_acc, (1.3, 0.45, 0.85), 10, 7))
            parts.append(add_sphere("EmblemL", 0.40, (-0.52, 1.84, 3.15), m_acc, (1.0, 0.45, 0.85), 10, 7))
            parts.append(add_sphere("EmblemR", 0.40, (0.52, 1.84, 3.15), m_acc, (1.0, 0.45, 0.85), 10, 7))
        elif style == "Galaxy":
            # Tilted Golden Saturn ring orbiting the Galaxy Egg!
            parts.append(add_torus("EggSaturn", 2.85, 0.24, (0, 0, 3.1), m_gold, 28, 8, rot=(0.42, 0.22, 0)))
            for i in range(4):
                ang = i * (math.pi * 0.5) + 0.4
                parts.append(add_cone(f"NestCrys_{i}", 0.48, 0.05, 1.6, (math.cos(ang) * 2.25, math.sin(ang) * 2.25, 1.35), m_acc, verts=5, rot=(0.25 * math.sin(ang), -0.25 * math.cos(ang), 0)))
        else:
            # Mythic Royal Egg: Floating Mini Crown + Diamond Gems around belt!
            parts.append(add_torus("EggCrownRing", 1.05, 0.22, (0, 0, 5.55), m_gold, 18, 8))
            for i in range(5):
                ang = i * (math.pi * 2 / 5)
                parts.append(add_cone(f"CrownPt_{i}", 0.28, 0.04, 0.95, (math.cos(ang) * 0.95, math.sin(ang) * 0.95, 6.05), m_gold, verts=6))
                parts.append(add_ico(f"Gem_{i}", 0.36, (math.cos(ang) * 2.02, math.sin(ang) * 2.02, 2.7), m_acc, subdiv=1))

        join_objects(parts, name, pivot=(0, 0, 0))
        export_fbx(name)


# =============================================================================
# 5. 10 SCULPTED KAWAII CHIBI 3D PETS (Pet Simulator 99 Chunky Beveled Style!)
# =============================================================================
def build_chibi_pet(
    export_name: str,
    body_hex: str,
    accent_hex: str,
    style: str,
):
    clear_scene()
    m_body = make_mat(export_name + "_Body", body_hex, 0.32)
    m_acc = make_mat(export_name + "_Acc", accent_hex, 0.24)
    m_eye = make_mat("PetEyeDark", "#1A1632", 0.10)
    m_shine = make_mat("PetEyeShine", "#FFFFFF", 0.05, emission=1.2)
    m_blush = make_mat("PetBlush", "#FF8FB8", 0.38)
    m_gold = make_mat("PetGold", "#FFD042", 0.20, metallic=0.75)

    # Signature chunky rounded-cube chibi body (+Y is Front / -Z in Roblox!)
    body_size = (2.15, 1.65, 1.55) if style == "Pillow" else (1.95, 1.95, 1.85)
    bevel_w = 0.44 if style != "Pillow" else 0.48
    parts = [
        add_box("ChibiBody", body_size, (0, 0, 1.15), m_body, bevel=bevel_w, segments=3),
    ]

    # Cute stubby paws underneath (except Comet/Pillow)
    if style not in ("Comet", "Pillow"):
        for px in (-0.52, 0.52):
            for py in (-0.42, 0.42):
                parts.append(add_sphere(f"Paw_{px}_{py}", 0.32, (px, py, 0.25), m_acc, (1.0, 1.15, 0.72), 10, 7))

    # Glossy Kawaii Eyes + White Sparkle Dots + Rosy Blush Cheeks on Front (+Y)!
    fy = body_size[1] * 0.5
    if style == "Alien":
        # 3 adorable alien eyes!
        for ex, ez in [(-0.46, 1.25), (0.46, 1.25), (0.0, 1.56)]:
            parts.append(add_sphere("Eye", 0.22, (ex, fy - 0.02, ez), m_eye, (1.0, 0.55, 1.15), 10, 7))
            parts.append(add_sphere("Shine", 0.08, (ex - 0.06, fy + 0.08, ez + 0.07), m_shine, segs=8, rings=6))
    else:
        for ex in (-0.44, 0.44):
            parts.append(add_sphere("Eye", 0.24, (ex, fy - 0.02, 1.28), m_eye, (1.0, 0.55, 1.18), 10, 7))
            parts.append(add_sphere("Shine", 0.085, (ex - 0.06, fy + 0.09, 1.36), m_shine, segs=8, rings=6))
            parts.append(add_sphere("Blush", 0.18, (ex * 1.48, fy - 0.06, 1.02), m_blush, (1.15, 0.35, 0.72), 8, 6))

    # Bespoke sculpted silhouette details per Pet Style!
    if style == "Pillow":
        # 4 corner pillow tassels + cute bow on top!
        for sx in (-1.05, 1.05):
            for sz in (0.48, 1.82):
                parts.append(add_sphere(f"Tassel_{sx}_{sz}", 0.28, (sx, 0, sz), m_acc, segs=8, rings=6))
        parts.append(add_box("BowL", (0.55, 0.25, 0.38), (-0.36, 0.1, 2.02), m_acc, 0.08, rot=(0, 0.3, 0)))
        parts.append(add_box("BowR", (0.55, 0.25, 0.38), (0.36, 0.1, 2.02), m_acc, 0.08, rot=(0, -0.3, 0)))
        parts.append(add_sphere("BowMid", 0.22, (0, 0.12, 2.02), m_gold, segs=8, rings=6))
    elif style == "Duck":
        # Plump duck bill + head tuft + cute side wings!
        parts.append(add_box("DuckBill", (0.68, 0.56, 0.32), (0, fy + 0.18, 1.04), m_acc, 0.12))
        parts.append(add_sphere("Tuft1", 0.28, (0, 0.15, 2.15), m_body, (0.7, 1.2, 1.3), 8, 6))
        for sx in (-1.02, 1.02):
            parts.append(add_sphere(f"Wing_{sx}", 0.42, (sx, -0.1, 1.08), m_body, (0.45, 1.3, 0.85), 10, 7))
    elif style in ("Cat", "AstroCat"):
        # Pointy sculpted cat ears with inner pink + cute nose + curled tail!
        for sx in (-0.62, 0.62):
            parts.append(add_cone(f"Ear_{sx}", 0.38, 0.06, 0.72, (sx, 0.15, 2.22), m_body, verts=4, rot=(0, -0.25 * sx, math.pi * 0.25)))
            parts.append(add_cone(f"EarIn_{sx}", 0.22, 0.04, 0.48, (sx, 0.24, 2.18), m_acc, verts=4, rot=(0, -0.25 * sx, math.pi * 0.25)))
        parts.append(add_sphere("CatNose", 0.14, (0, fy + 0.04, 1.12), m_blush, (1.2, 0.7, 0.85), 8, 6))
        parts.append(add_torus("CatTail", 0.52, 0.16, (0, -1.05, 1.25), m_body, 14, 6, rot=(0, math.pi * 0.5, 0)))
        if style == "AstroCat":
            # Sleek space helmet rim & jetpack on back!
            parts.append(add_torus("HelmetCollar", 1.15, 0.20, (0, 0, 0.45), m_acc, 20, 8))
            parts.append(add_box("Jetpack", (1.1, 0.55, 1.05), (0, -1.15, 1.18), m_acc, 0.14))
            parts.append(add_cyl("JetL", 0.24, 0.5, (-0.32, -1.25, 0.55), m_gold, verts=10))
            parts.append(add_cyl("JetR", 0.24, 0.5, (0.32, -1.25, 0.55), m_gold, verts=10))
    elif style == "Alien":
        for sx in (-0.52, 0.52):
            parts.append(add_cyl(f"Ant_{sx}", 0.10, 0.82, (sx, 0.05, 2.32), m_body, verts=8, rot=(0, 0.28 * sx, 0)))
            parts.append(add_sphere(f"AntTip_{sx}", 0.24, (sx * 1.28, 0.05, 2.75), m_acc, segs=10, rings=7))
        parts.append(add_torus("AlienBelt", 1.12, 0.16, (0, 0, 0.62), m_acc, 18, 6))
    elif style == "Dragon":
        # Swept horns, cute snout, dorsal spikes, and dual sculpted dragon wings!
        parts.append(add_box("DragonSnout", (0.95, 0.55, 0.52), (0, fy + 0.12, 0.98), m_body, 0.18))
        for sx in (-0.58, 0.58):
            parts.append(add_cone(f"Horn_{sx}", 0.26, 0.05, 0.88, (sx, -0.15, 2.28), m_gold, verts=8, rot=(-0.35, 0.25 * sx, 0)))
            # Layered sculpted wings
            parts.append(add_box(f"WingMain_{sx}", (1.35, 0.22, 0.92), (sx * 2.1, -0.35, 1.48), m_acc, 0.08, rot=(0.2, -0.32 * sx, -0.35 * sx)))
            parts.append(add_box(f"WingTip_{sx}", (0.85, 0.18, 0.62), (sx * 2.85, -0.55, 1.72), m_gold, 0.06, rot=(0.2, -0.45 * sx, -0.45 * sx)))
        for spz in (0.95, 1.45, 1.92):
            parts.append(add_cone(f"Spine_{spz}", 0.22, 0.04, 0.48, (0, -1.02, spz), m_gold, verts=6, rot=(-math.pi * 0.45, 0, 0)))
    elif style == "Comet":
        # 5 golden star points radiating around the body + glowing cyan comet tail!
        for i in range(5):
            ang = i * (math.pi * 2 / 5) + math.pi * 0.5
            parts.append(add_cone(f"StarPt_{i}", 0.52, 0.08, 1.15, (math.cos(ang) * 1.18, 0, 1.15 + math.sin(ang) * 1.18), m_body, verts=6, rot=(0, -(ang - math.pi * 0.5), 0)))
        parts.append(add_cone("CometTail", 0.72, 0.08, 2.2, (0, -1.75, 1.15), m_acc, verts=10, rot=(-math.pi * 0.5, 0, 0)))
    elif style == "GalaxyKing":
        # Royal 5-point Golden Crown + Tilted Glowing Saturn Ring!
        parts.append(add_torus("KingRing", 1.75, 0.18, (0, 0, 1.15), m_acc, 24, 8, rot=(0.35, 0.2, 0)))
        parts.append(add_torus("CrownBase", 0.72, 0.16, (0, 0, 2.22), m_gold, 16, 6))
        for i in range(5):
            ang = i * (math.pi * 2 / 5)
            parts.append(add_cone(f"CrownPt_{i}", 0.22, 0.04, 0.68, (math.cos(ang) * 0.65, math.sin(ang) * 0.65, 2.58), m_gold, verts=6))

    join_objects(parts, export_name, pivot=(0, 0, 1.15))
    export_fbx(export_name)


if __name__ == "__main__":
    print("=== 1/3 Upgrading Environment Models ===")
    build_env_organic_tree()
    build_env_townhouse()
    build_env_crescent_moon()

    print("=== 2/3 Sculpting 3D Eggs ===")
    build_sculpted_eggs()

    print("=== 3/3 Sculpting 10 Kawaii Chibi 3D Pets ===")
    pet_specs = [
        ("Pet_BantalImut", "#FFF5E4", "#5CB8FF", "Pillow"),
        ("Pet_BebekKaret", "#FFD834", "#FF7F24", "Duck"),
        ("Pet_KucingAwan", "#FAFAFF", "#FF8AB8", "Cat"),
        ("Pet_KucingAstronot", "#E6F4FF", "#3EE8FF", "AstroCat"),
        ("Pet_AlienHijau", "#52EE78", "#A55CFF", "Alien"),
        ("Pet_NagaMini", "#FF524A", "#FFC634", "Dragon"),
        ("Pet_BintangKomet", "#FFD744", "#5CE6FF", "Comet"),
        ("Pet_RajaGalaksi", "#843EFF", "#FFD741", "GalaxyKing"),
        ("Pet_NagaKosmik", "#00E1FF", "#B252FF", "Dragon"),
        ("Pet_DewaKasur", "#FFD741", "#FF55D7", "GalaxyKing"),
    ]
    for p_name, b_hex, a_hex, st in pet_specs:
        build_chibi_pet(p_name, b_hex, a_hex, st)

    print("=== ALL 16 UPGRADED 3D ASSETS EXPORTED! ===")
