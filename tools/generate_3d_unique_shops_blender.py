#!/usr/bin/env python3
"""
Blender Python (bpy) — 4 Unique, Chunky Beveled, Maximalist 3D Shop Pavilions for BOING! Bounce to Space:
  1. Shop_T1_Kasur.fbx   — Istana Kasur Sultan (helical spring pillars, scalloped circus canopy, crowned bed dome)
  2. Shop_T2_Sepatu.fbx  — Sneaker Hypebeast Box (giant open beveled sneaker box, cyan/magenta rails, lightning crest)
  3. Shop_T3_Sayap.fbx   — Kuil Sayap Kayangan (cloud-rimmed marble temple, golden halo rings, arched dome)
  4. Shop_T4_Rebirth.fbx — Kuil Mimpi Galaksi (octagonal cosmic shrine, angled crystal spires, crescent & saturn rings)

Orientation: Blender +Y = Front (-Z in Roblox), Blender -Y = Back (+Z in Roblox), Blender +Z = Up (+Y in Roblox).

Run with:
  /home/pramudyanuar/.local/opt/blender/blender --background --python tools/generate_3d_unique_shops_blender.py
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


def apply_bevel(obj, width: float = 0.16, segments: int = 2) -> None:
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


def add_box(name: str, size: tuple[float, float, float], loc: tuple[float, float, float], mat, bevel: float = 0.16, rot=(0, 0, 0)):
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


def add_cone(name: str, r1: float, r2: float, depth: float, loc: tuple[float, float, float], mat, verts: int = 12, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=depth, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.data.materials.append(mat)
    return obj


def add_sphere(name: str, radius: float, loc: tuple[float, float, float], mat, scale=(1, 1, 1), segs: int = 14, rings: int = 9):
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


def add_helical_spring(name: str, center_xy: tuple[float, float], z0: float, height: float, radius: float, turns: float, tube_r: float, mat):
    curve_data = bpy.data.curves.new(name + "_Curve", type="CURVE")
    curve_data.dimensions = "3D"
    curve_data.bevel_depth = tube_r
    curve_data.bevel_resolution = 1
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
# 1. Shop_T1_Kasur — ISTANA KASUR SULTAN
#    Helical golden spring pillars, scalloped red-cream circus awning,
#    royal carpeted deck, quilted counter, and giant crowned mattress dome!
# =============================================================================
def build_shop_kasur():
    clear_scene()
    m_cream = make_mat("KasurCream", "#FFF5E4", 0.42)
    m_red = make_mat("KasurRoyalRed", "#E83E4C", 0.36)
    m_gold = make_mat("KasurGold", "#FFB830", 0.24, metallic=0.65)
    m_wood = make_mat("KasurWood", "#A86E3E", 0.48)
    m_indigo = make_mat("KasurIndigo", "#241E46", 0.42)
    m_bulb = make_mat("KasurBulb", "#FFE88A", 0.15, emission=2.0)

    parts = [
        # Stepped royal platform + carpet runner
        add_box("DeckBase", (17.6, 15.4, 1.1), (0, 0, 0.55), m_wood, 0.22),
        add_box("DeckTop", (16.8, 14.6, 0.45), (0, 0, 1.25), m_cream, 0.14),
        add_box("Carpet", (7.6, 15.0, 0.2), (0, 0.4, 1.52), m_red, 0.06),
        # Back wall with wooden wainscoting & pillow display shelves
        add_box("BackWall", (15.6, 1.1, 9.6), (0, -6.5, 6.1), m_cream, 0.18),
        add_box("BackTrim", (16.0, 1.35, 1.5), (0, -6.5, 2.2), m_red, 0.10),
        add_box("Shelf1", (11.2, 1.3, 0.42), (0, -5.5, 5.2), m_wood, 0.08),
        add_box("Shelf2", (11.2, 1.3, 0.42), (0, -5.5, 7.6), m_wood, 0.08),
        # Mini display pillows on back shelves
        add_sphere("MiniPil1", 0.9, (-3.4, -5.4, 5.9), m_cream, (1.4, 0.8, 0.65), 10, 7),
        add_sphere("MiniPil2", 0.9, (0.0, -5.4, 5.9), m_red, (1.4, 0.8, 0.65), 10, 7),
        add_sphere("MiniPil3", 0.9, (3.4, -5.4, 5.9), m_gold, (1.4, 0.8, 0.65), 10, 7),
        # Curved-feel beveled royal counter
        add_box("CounterBody", (13.6, 2.7, 3.4), (0, -0.5, 3.05), m_red, 0.24),
        add_box("CounterTop", (14.6, 3.4, 0.6), (0, -0.5, 4.9), m_cream, 0.18),
        add_box("CounterGoldBand", (14.0, 2.9, 0.45), (0, -0.5, 3.1), m_gold, 0.08),
        # Pedestal in front
        add_cyl("Pedestal", 2.6, 0.65, (0, 4.9, 1.75), m_indigo, verts=20),
        add_torus("PedestalRim", 2.55, 0.18, (0, 4.9, 2.08), m_gold, 22, 8),
        # Royal Circus Tent Dome Roof
        add_box("RoofBase", (18.4, 12.6, 1.3), (0, -1.6, 11.4), m_indigo, 0.24),
        add_box("RoofGoldTrim", (18.8, 13.0, 0.48), (0, -1.6, 10.75), m_gold, 0.10),
        add_cone("TentDome", 8.6, 1.6, 3.6, (0, -1.6, 13.8), m_red, verts=12),
        # Giant Sculpted Crowned Mattress perched atop the dome!
        add_box("RoofBed", (6.8, 5.2, 1.5), (0, -1.6, 16.0), m_cream, 0.42, rot=(0.14, -0.1, 0.25)),
        add_box("RoofBedPiping", (7.0, 5.4, 0.35), (0, -1.6, 16.0), m_gold, 0.10, rot=(0.14, -0.1, 0.25)),
        add_torus("CrownBase", 2.2, 0.38, (0, -1.6, 17.5), m_gold, 18, 8),
    ]

    # 5 Crown spikes
    for i in range(5):
        ang = i * (math.pi * 2 / 5)
        parts.append(add_cone(f"CrownSpike_{i}", 0.55, 0.08, 1.8, (math.cos(ang) * 1.9, -1.6 + math.sin(ang) * 1.9, 18.4), m_gold, verts=6))
        parts.append(add_sphere(f"CrownGem_{i}", 0.32, (math.cos(ang) * 1.9, -1.6 + math.sin(ang) * 1.9, 19.35), m_red, segs=8, rings=6))

    # 4 Real 3D Helical Golden Spring Pillars!
    for idx, (px, py) in enumerate([(-7.4, 2.2), (7.4, 2.2), (-7.4, -6.2), (7.4, -6.2)]):
        parts.append(add_cyl(f"SpringCore_{idx}", 0.32, 9.6, (px, py, 6.2), m_indigo, verts=10))
        parts.append(add_helical_spring(f"SpringCoil_{idx}", (px, py), 1.6, 9.2, 0.85, 5.5, 0.22, m_gold))
        parts.append(add_cyl(f"SpringCapBot_{idx}", 1.15, 0.5, (px, py, 1.65), m_red, verts=14))
        parts.append(add_cyl(f"SpringCapTop_{idx}", 1.15, 0.5, (px, py, 10.8), m_red, verts=14))

    # Scalloped Red-Cream Awning + Marquee Bulbs across front (+Y)
    for i in range(7):
        ax = -6.0 + i * 2.0
        ms = m_red if i % 2 == 0 else m_cream
        parts.append(add_box(f"Awning_{i}", (1.92, 4.2, 0.55), (ax, 4.1, 10.2), ms, 0.14, rot=(-0.28, 0, 0)))
        parts.append(add_sphere(f"Scallop_{i}", 0.96, (ax, 6.05, 9.55), ms, (1.0, 0.45, 0.72), 10, 6))
        parts.append(add_sphere(f"Bulb_{i}", 0.38, (ax, 6.25, 10.25), m_bulb, segs=8, rings=6))

    join_objects(parts, "Shop_T1_Kasur", pivot=(0, 0, 0))
    export_fbx("Shop_T1_Kasur")


# =============================================================================
# 2. Shop_T2_Sepatu — SNEAKER HYPEBEAST BOX
#    Giant open beveled sneaker box, angled cyan/magenta rails, tilted box lid,
#    display shelves, and sculpted rooftop lightning crest!
# =============================================================================
def build_shop_sepatu():
    clear_scene()
    m_navy = make_mat("ShoeShopNavy", "#1E2246", 0.38)
    m_blue = make_mat("ShoeShopBlue", "#2E7CF6", 0.34)
    m_cyan = make_mat("ShoeShopCyan", "#3CE8FF", 0.18, emission=1.6)
    m_pink = make_mat("ShoeShopPink", "#FF42B5", 0.22, emission=1.4)
    m_white = make_mat("ShoeShopWhite", "#F4F8FF", 0.36)
    m_gold = make_mat("ShoeShopGold", "#FFD042", 0.22, metallic=0.6)

    parts = [
        # Chunky Sneaker-Box Base Deck
        add_box("BoxDeck", (17.8, 15.4, 1.15), (0, 0, 0.58), m_navy, 0.22),
        add_box("BoxDeckTrim", (18.2, 15.8, 0.32), (0, 0, 1.15), m_cyan, 0.08),
        add_box("BoxFloorIn", (16.4, 14.0, 0.3), (0, 0, 1.25), m_white, 0.10),
        # Solid Back Wall & Side Shoebox Walls
        add_box("BackWall", (16.6, 1.2, 10.0), (0, -6.4, 6.2), m_navy, 0.20),
        add_box("BackStripeC", (15.4, 1.4, 0.7), (0, -6.4, 8.6), m_cyan, 0.10),
        add_box("BackStripeP", (15.4, 1.4, 0.55), (0, -6.4, 7.6), m_pink, 0.10),
        add_box("SideWallL", (1.2, 9.6, 9.8), (-7.8, -2.0, 6.1), m_blue, 0.22),
        add_box("SideWallR", (1.2, 9.6, 9.8), (7.8, -2.0, 6.1), m_blue, 0.22),
        # Angled Hype Accent Fins on Side Walls
        add_box("FinL", (1.5, 4.2, 0.6), (-7.8, 1.6, 6.5), m_pink, 0.10, rot=(0.45, 0, 0)),
        add_box("FinR", (1.5, 4.2, 0.6), (7.8, 1.6, 6.5), m_pink, 0.10, rot=(0.45, 0, 0)),
        add_box("FinL2", (1.5, 4.2, 0.6), (-7.8, 1.6, 4.6), m_cyan, 0.10, rot=(0.45, 0, 0)),
        add_box("FinR2", (1.5, 4.2, 0.6), (7.8, 1.6, 4.6), m_cyan, 0.10, rot=(0.45, 0, 0)),
        # Futuristic Beveled Sneaker Counter
        add_box("CounterBody", (13.4, 2.7, 3.4), (0, -0.5, 3.05), m_navy, 0.24),
        add_box("CounterTop", (14.4, 3.3, 0.55), (0, -0.5, 4.88), m_white, 0.16),
        add_box("CounterStripe", (13.8, 2.9, 0.42), (0, -0.5, 3.2), m_cyan, 0.08),
        # Front Showcase Pedestal
        add_cyl("Pedestal", 2.6, 0.65, (0, 4.9, 1.75), m_navy, verts=20),
        add_torus("PedestalRim", 2.55, 0.18, (0, 4.9, 2.08), m_pink, 22, 8),
        # Giant Tilted Open Sneaker-Box Lid Roof!
        add_box("LidMain", (19.2, 14.8, 1.7), (0, -1.0, 11.9), m_blue, 0.30, rot=(0.14, 0, 0)),
        add_box("LidRim", (19.6, 15.2, 0.55), (0, -1.0, 11.05), m_cyan, 0.12, rot=(0.14, 0, 0)),
        add_box("LidStripe", (5.2, 15.0, 1.82), (0, -1.0, 11.95), m_white, 0.14, rot=(0.14, 0, 0)),
        # Hologram Ring & Twin Sculpted Lightning Bolts on top of Lid!
        add_torus("RoofRing", 4.2, 0.34, (0, -1.0, 13.6), m_cyan, 24, 8, rot=(0.14, 0, 0)),
        add_box("BoltL_1", (1.2, 0.8, 3.2), (-6.2, 2.2, 14.4), m_gold, 0.12, rot=(0, -0.35, 0)),
        add_box("BoltL_2", (1.2, 0.8, 2.8), (-5.6, 2.2, 16.4), m_gold, 0.12, rot=(0, 0.35, 0)),
        add_box("BoltR_1", (1.2, 0.8, 3.2), (6.2, 2.2, 14.4), m_gold, 0.12, rot=(0, 0.35, 0)),
        add_box("BoltR_2", (1.2, 0.8, 2.8), (5.6, 2.2, 16.4), m_gold, 0.12, rot=(0, -0.35, 0)),
    ]

    join_objects(parts, "Shop_T2_Sepatu", pivot=(0, 0, 0))
    export_fbx("Shop_T2_Sepatu")


# =============================================================================
# 3. Shop_T3_Sayap — KUIL SAYAP KAYANGAN
#    Stepped marble cloud temple, ringed classical columns, fluffy 3D cloud eaves,
#    lavender-gold pediment dome, and giant golden angelic halo!
# =============================================================================
def build_shop_sayap():
    clear_scene()
    m_marble = make_mat("WingMarble", "#F7F5FF", 0.36)
    m_lav = make_mat("WingLavender", "#9B6CFF", 0.34)
    m_gold = make_mat("WingGold", "#FFD250", 0.22, metallic=0.7)
    m_cloud = make_mat("WingCloud", "#FFFFFF", 0.50)
    m_sky = make_mat("WingSky", "#75C8FF", 0.30)

    parts = [
        # Stepped Marble Temple Base
        add_box("Step1", (18.4, 15.8, 0.7), (0, 0, 0.35), m_marble, 0.18),
        add_box("Step2", (17.0, 14.4, 0.7), (0, 0, 1.05), m_marble, 0.18),
        add_box("StepGoldTrim", (17.4, 14.8, 0.25), (0, 0, 1.38), m_gold, 0.06),
        # Classical Back Wall with Arched Frame
        add_box("BackWall", (15.4, 1.1, 9.6), (0, -6.4, 6.2), m_marble, 0.18),
        add_torus("BackArch", 4.6, 0.45, (0, -5.8, 6.4), m_gold, 22, 8, rot=(math.pi * 0.5, 0, 0)),
        # Cloud-White & Gold Counter
        add_box("CounterBody", (13.4, 2.6, 3.4), (0, -0.5, 3.1), m_marble, 0.26),
        add_box("CounterTop", (14.4, 3.3, 0.55), (0, -0.5, 4.9), m_gold, 0.16),
        add_box("CounterLav", (13.8, 2.8, 0.5), (0, -0.5, 3.1), m_lav, 0.10),
        # Showcase Pedestal
        add_cyl("Pedestal", 2.6, 0.65, (0, 4.9, 1.75), m_lav, verts=20),
        add_torus("PedestalRim", 2.55, 0.18, (0, 4.9, 2.08), m_gold, 22, 8),
        # Temple Roof + Lavender Dome + Giant Golden Halo!
        add_box("RoofSlab", (18.4, 13.4, 1.2), (0, -1.4, 11.4), m_marble, 0.24),
        add_box("RoofTrim", (18.8, 13.8, 0.45), (0, -1.4, 10.8), m_gold, 0.10),
        add_sphere("TempleDome", 6.2, (0, -1.4, 12.2), m_lav, (1.15, 0.88, 0.52), 18, 10),
        add_torus("GiantHalo", 4.6, 0.42, (0, -1.4, 17.6), m_gold, 26, 10, rot=(0.2, 0, 0)),
    ]

    # 4 Classical Marble Columns with Golden Torus Rings
    for idx, (px, py) in enumerate([(-7.2, 2.2), (7.2, 2.2), (-7.2, -6.0), (7.2, -6.0)]):
        parts.append(add_cyl(f"Col_{idx}", 0.78, 9.6, (px, py, 6.2), m_marble, verts=16))
        parts.append(add_cyl(f"ColBase_{idx}", 1.15, 0.6, (px, py, 1.65), m_gold, verts=16))
        parts.append(add_cyl(f"ColCap_{idx}", 1.15, 0.6, (px, py, 10.65), m_gold, verts=16))
        parts.append(add_torus(f"ColRing_{idx}", 0.92, 0.18, (px, py, 8.4), m_gold, 16, 6))

    # Fluffy Sculpted 3D Cloud Clusters rimming the front roof & base corners!
    for i in range(-3, 4):
        cx = i * 2.55
        cz = 11.4 + (0.45 if i % 2 == 0 else -0.1)
        parts.append(add_sphere(f"RoofCloud_{i}", 1.75, (cx, 5.2, cz), m_cloud, (1.15, 0.85, 0.75), 12, 8))
    for sx in (-8.2, 8.2):
        parts.append(add_sphere(f"BaseCloud_{sx}", 1.9, (sx, 4.6, 1.4), m_cloud, (1.1, 1.1, 0.72), 12, 8))
        parts.append(add_sphere(f"BaseCloud2_{sx}", 1.35, (sx * 0.82, 5.6, 1.1), m_sky, (1.0, 1.0, 0.65), 10, 7))

    join_objects(parts, "Shop_T3_Sayap", pivot=(0, 0, 0))
    export_fbx("Shop_T3_Sayap")


# =============================================================================
# 4. Shop_T4_Rebirth — KUIL MIMPI GALAKSI
#    Octagonal cosmic obsidian shrine, 4 dramatic angled crystal spires,
#    double-crossed Saturn rings, floating galaxy core & crescent moon!
# =============================================================================
def build_shop_rebirth():
    clear_scene()
    m_obs = make_mat("CosmicObsidian", "#221444", 0.36)
    m_purp = make_mat("CosmicPurple", "#6E32D8", 0.32)
    m_mag = make_mat("CosmicMagenta", "#E84CE8", 0.20, emission=1.5)
    m_gold = make_mat("CosmicGold", "#FFC442", 0.22, metallic=0.7)
    m_crys = make_mat("CosmicCrystal", "#9A5BFF", 0.18, emission=1.2)

    parts = [
        # Octagonal Stepped Cosmic Shrine Floor
        add_cyl("OctBase", 9.6, 1.1, (0, 0, 0.55), m_obs, verts=8),
        add_cyl("OctTop", 8.8, 0.45, (0, 0, 1.25), m_purp, verts=8),
        add_torus("OctGlow", 9.2, 0.22, (0, 0, 1.12), m_mag, 24, 8),
        # Cosmic Shrine Back Wall + Mystic Arch
        add_box("BackWall", (14.6, 1.2, 9.8), (0, -6.2, 6.2), m_obs, 0.22),
        add_torus("MysticRing", 4.2, 0.36, (0, -5.5, 6.6), m_mag, 22, 8, rot=(math.pi * 0.5, 0, 0)),
        # Curved Cosmic Counter
        add_box("CounterBody", (13.0, 2.7, 3.4), (0, -0.5, 3.1), m_obs, 0.26),
        add_box("CounterTop", (14.0, 3.3, 0.55), (0, -0.5, 4.9), m_gold, 0.16),
        add_box("CounterGlow", (13.4, 2.9, 0.45), (0, -0.5, 3.1), m_mag, 0.10),
        # Front Pedestal
        add_cyl("Pedestal", 2.6, 0.65, (0, 4.9, 1.75), m_obs, verts=8),
        add_torus("PedestalRim", 2.55, 0.18, (0, 4.9, 2.08), m_gold, 22, 8),
        # Multi-Tiered Cosmic Observatory Roof
        add_cyl("RoofLower", 9.6, 1.3, (0, -1.2, 11.4), m_obs, verts=8),
        add_cyl("RoofUpper", 7.4, 1.4, (0, -1.2, 12.6), m_purp, verts=8),
        add_torus("RoofTrim", 9.7, 0.28, (0, -1.2, 10.9), m_gold, 24, 8),
        # Giant Rooftop Galaxy Core + Double-Crossed Saturn Rings!
        add_sphere("GalaxyCore", 2.9, (0, -1.2, 16.4), m_crys, segs=16, rings=10),
        add_torus("SaturnRing1", 5.6, 0.34, (0, -1.2, 16.4), m_gold, 28, 8, rot=(0.45, 0.25, 0)),
        add_torus("SaturnRing2", 4.8, 0.28, (0, -1.2, 16.4), m_mag, 26, 8, rot=(-0.55, -0.35, 0.4)),
    ]

    # 4 Dramatic Angled Faceted Crystal Spires at corners!
    for idx, (px, py, tilt) in enumerate([(-7.4, 2.4, -0.12), (7.4, 2.4, 0.12), (-7.4, -5.8, -0.10), (7.4, -5.8, 0.10)]):
        parts.append(add_cone(f"Spire_{idx}", 1.35, 0.18, 10.8, (px, py, 6.4), m_crys, verts=6, rot=(0, tilt, 0)))
        parts.append(add_cone(f"SpireSub_{idx}", 0.85, 0.12, 4.6, (px * 1.08, py, 3.2), m_mag, verts=6, rot=(0, tilt * 2.2, 0)))

    join_objects(parts, "Shop_T4_Rebirth", pivot=(0, 0, 0))
    export_fbx("Shop_T4_Rebirth")


if __name__ == "__main__":
    print("=== Sculpting 4 Unique 3D Shop Pavilions ===")
    build_shop_kasur()
    build_shop_sepatu()
    build_shop_sayap()
    build_shop_rebirth()
    print("=== ALL 4 UNIQUE 3D SHOPS EXPORTED! ===")
