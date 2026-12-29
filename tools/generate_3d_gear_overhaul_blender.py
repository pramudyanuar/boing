import bpy
import bmesh
import math
from pathlib import Path

OUT_DIR = Path("/home/pramudyanuar/roblox-games/boing-bounce-to-space/assets/models_fbx")
OUT_DIR.mkdir(parents=True, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def hex_to_linear(hex_str: str):
    h = hex_str.lstrip("#")
    r, g, b = int(h[0:2], 16) / 255.0, int(h[2:4], 16) / 255.0, int(h[4:6], 16) / 255.0
    def lin(c):
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return (lin(r), lin(g), lin(b), 1.0)


def make_mat(name: str, hex_col: str, rough: float = 0.38, metallic: float = 0.0, emission: float = 0.0):
    m = bpy.data.materials.new(name=name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    col = hex_to_linear(hex_col)
    bsdf.inputs["Base Color"].default_value = col
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metallic
    if emission > 0:
        bsdf.inputs["Emission Color"].default_value = col
        bsdf.inputs["Emission Strength"].default_value = emission
    return m


def set_smooth(obj, smooth: bool = True):
    if obj.type == "MESH":
        for p in obj.data.polygons:
            p.use_smooth = smooth


def add_box(name, size, loc, mat, bevel=0.06, rot=(0, 0, 0), segs=2):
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
    set_smooth(obj, True)
    return obj


def add_cyl(name, r, depth, loc, mat, verts=16, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=depth, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.data.materials.append(mat)
    set_smooth(obj, True)
    return obj


def add_cone(name, r1, r2, depth, loc, mat, verts=12, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=depth, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.data.materials.append(mat)
    set_smooth(obj, True)
    return obj


def add_sphere(name, r, loc, mat, scale=(1, 1, 1), segs=16, rings=10, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=rings, radius=r, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(scale=True)
    obj.data.materials.append(mat)
    set_smooth(obj, True)
    return obj


def add_torus(name, maj, minor, loc, mat, maj_seg=24, min_seg=10, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_torus_add(
        major_radius=maj, minor_radius=minor, major_segments=maj_seg, minor_segments=min_seg, location=loc, rotation=rot
    )
    obj = bpy.context.active_object
    obj.name = name
    obj.data.materials.append(mat)
    set_smooth(obj, True)
    return obj


def add_ico(name, r, loc, mat, subdiv=1, scale=(1, 1, 1), rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=subdiv, radius=r, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(scale=True)
    obj.data.materials.append(mat)
    set_smooth(obj, False)
    return obj


def add_coil_spring(name, radius, height, turns, tube_r, z0, mat, steps=48):
    curve = bpy.data.curves.new(name + "_Curve", type="CURVE")
    curve.dimensions = "3D"
    curve.bevel_depth = tube_r
    curve.bevel_resolution = 3
    curve.use_fill_caps = True
    sp = curve.splines.new("POLY")
    sp.points.add(steps)
    for i in range(steps + 1):
        t = i / steps
        ang = t * turns * math.pi * 2
        sp.points[i].co = (math.cos(ang) * radius, math.sin(ang) * radius, z0 + t * height, 1.0)
    obj = bpy.data.objects.new(name, curve)
    bpy.context.collection.objects.link(obj)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.convert(target="MESH")
    obj = bpy.context.active_object
    obj.name = name
    obj.data.materials.append(mat)
    set_smooth(obj, True)
    return obj


def join_parts(objs, name: str, pivot=(0, 0, 0)):
    bpy.ops.object.select_all(action="DESELECT")
    valid = [o for o in objs if o is not None]
    for o in valid:
        o.select_set(True)
    bpy.context.view_layer.objects.active = valid[0]
    bpy.ops.object.join()
    joined = bpy.context.active_object
    joined.name = name
    bpy.context.scene.cursor.location = pivot
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    return joined


def export_fbx(filename: str):
    tris = 0
    for obj in bpy.context.scene.objects:
        if obj.type == "MESH":
            for poly in obj.data.polygons:
                tris += max(1, len(poly.vertices) - 2)
    out = OUT_DIR / f"{filename}.fbx"
    bpy.ops.export_scene.fbx(
        filepath=str(out),
        use_selection=False,
        apply_scale_options="FBX_SCALE_ALL",
        axis_forward="-Z",
        axis_up="Y",
        mesh_smooth_type="FACE",
        path_mode="COPY",
        embed_textures=True,
    )
    print(f"[EXPORTED] {out.name} ({tris} tris)")


# =============================================================================
# SHARED CHUNKY STYLIZED BOOT / SNEAKER BASE (Toe at +Y -> Roblox -Z Forward!)
# Dimensions: Width ~2.3, Length ~4.2, Sole Bottom at Z = 0
# =============================================================================
def build_sneaker_core(m_sole, m_mid, m_upper, m_accent, m_collar, z_lift=0.0, high_top=False):
    parts = [
        # Chunky gripped outsole
        add_box("SoleRear", (2.25, 2.55, 0.42), (0, -0.55, z_lift + 0.21), m_sole, 0.12),
        add_sphere("SoleToe", 1.12, (0, 1.08, z_lift + 0.24), m_sole, (1.02, 1.18, 0.22), 16, 8),
        # Cushioned contrasting midsole
        add_box("MidRear", (2.18, 2.42, 0.34), (0, -0.52, z_lift + 0.56), m_mid, 0.10),
        add_sphere("MidToe", 1.08, (0, 1.05, z_lift + 0.55), m_mid, (1.00, 1.15, 0.22), 16, 8),
        # Sculpted main upper vamp & rounded toe box
        add_box("UpperBody", (2.06, 2.15, 1.15), (0, -0.52, z_lift + 1.22), m_upper, 0.28),
        add_sphere("ToeDome", 1.02, (0, 0.96, z_lift + 1.02), m_upper, (1.00, 1.22, 0.62), 16, 10),
        # Sculpted raised tongue + collar cuff
        add_box("Tongue", (1.42, 0.55, 1.35), (0, 0.34, z_lift + 1.72), m_accent, 0.16, rot=(-0.28, 0, 0)),
        add_torus("AnkleCuff", 0.92, 0.32, (0, -0.68, z_lift + (2.22 if high_top else 1.82)), m_collar, 18, 8),
        # Heel counter guard + pull loop
        add_box("HeelGuard", (2.14, 0.72, 1.02), (0, -1.48, z_lift + 1.18), m_accent, 0.18),
        # 3 Crisp sculpted shoelace bars across vamp
        add_box("Lace1", (1.36, 0.22, 0.16), (0, 0.72, z_lift + 1.56), m_mid, 0.06, rot=(-0.18, 0, 0)),
        add_box("Lace2", (1.32, 0.22, 0.16), (0, 0.44, z_lift + 1.76), m_mid, 0.06, rot=(-0.22, 0, 0)),
        add_box("Lace3", (1.28, 0.22, 0.16), (0, 0.16, z_lift + 1.96), m_mid, 0.06, rot=(-0.24, 0, 0)),
        # Bold side racing stripes (left & right!)
        add_box("StripeL", (0.18, 1.55, 0.34), (-1.06, -0.05, z_lift + 1.16), m_accent, 0.06, rot=(0.14, 0, 0)),
        add_box("StripeR", (0.18, 1.55, 0.34), (1.06, -0.05, z_lift + 1.16), m_accent, 0.06, rot=(0.14, 0, 0)),
    ]
    if high_top:
        parts.append(add_cyl("HighShaft", 0.96, 0.95, (0, -0.68, z_lift + 1.82), m_upper, verts=16))
    return parts


# =============================================================================
# 8 SCULPTED 3D SHOES (T1..T8!)
# =============================================================================
def build_all_shoes():
    # --- T1: Sandal Jepit (Chunky Tropical Flip-Flop!) ---
    clear_scene()
    m_foam = make_mat("SandalFoam", "#FFF4DF", 0.45)
    m_trim = make_mat("SandalCyan", "#4DA6FF", 0.35)
    m_strap = make_mat("SandalCoral", "#FF5757", 0.32)
    m_gold = make_mat("SandalGold", "#FFD042", 0.22, metallic=0.7)
    parts = [
        add_box("SandalSoleMid", (2.22, 2.35, 0.42), (0, -0.35, 0.21), m_trim, 0.14),
        add_sphere("SandalSoleToe", 1.12, (0, 1.05, 0.21), m_trim, (1.0, 1.12, 0.20), 16, 8),
        add_box("SandalFootbed", (2.06, 2.22, 0.22), (0, -0.35, 0.46), m_foam, 0.08),
        add_sphere("SandalFootToe", 1.04, (0, 1.02, 0.46), m_foam, (1.0, 1.08, 0.12), 16, 8),
        # Thick arched Y-straps
        add_cyl("ToePost", 0.18, 0.62, (0, 1.25, 0.78), m_strap, 12),
        add_box("StrapL", (0.34, 1.95, 0.22), (-0.64, 0.38, 1.05), m_strap, 0.08, rot=(-0.22, 0.24, 0.46)),
        add_box("StrapR", (0.34, 1.95, 0.22), (0.64, 0.38, 1.05), m_strap, 0.08, rot=(-0.22, -0.24, -0.46)),
        add_sphere("StrapCharm", 0.32, (0, 1.18, 1.20), m_gold, (1.0, 1.0, 0.55), 12, 8),
    ]
    join_parts(parts, "Shoe_T1_SandalJepit", (0, 0, 0))
    export_fbx("Shoe_T1_SandalJepit")

    # --- T2: Sepatu Olahraga (Chunky Sky-Blue & Coral Retro Runner!) ---
    clear_scene()
    m_sole = make_mat("SportSole", "#242A4A", 0.45)
    m_mid = make_mat("SportWhite", "#FFF8EE", 0.32)
    m_up = make_mat("SportBlue", "#3898FF", 0.30)
    m_acc = make_mat("SportCoral", "#FF5757", 0.28)
    m_col = make_mat("SportCollar", "#FFD042", 0.35)
    parts = build_sneaker_core(m_sole, m_mid, m_up, m_acc, m_col, z_lift=0.0, high_top=False)
    # Visible air-cushion bubble in heel!
    parts.append(add_box("AirBubble", (2.28, 0.85, 0.24), (0, -0.95, 0.56), m_col, 0.08))
    join_parts(parts, "Shoe_T2_SepatuOlahraga", (0, 0, 0))
    export_fbx("Shoe_T2_SepatuOlahraga")

    # --- T3: Sepatu Per (Chunky Gold Coil-Spring Bounce Boots!) ---
    clear_scene()
    m_sole = make_mat("SprPlate", "#323A58", 0.32, metallic=0.65)
    m_mid = make_mat("SprWhite", "#FFF6E5", 0.30)
    m_up = make_mat("SprGold", "#FFB830", 0.26)
    m_acc = make_mat("SprCyan", "#42D4FF", 0.22, emission=0.8)
    m_coil = make_mat("SprCoilGold", "#FFD84A", 0.20, metallic=0.85)
    parts = build_sneaker_core(m_sole, m_mid, m_up, m_acc, m_sole, z_lift=1.05, high_top=True)
    # Bottom bounce pad + Twin thick real coiled metallic springs underneath!
    parts.append(add_box("BounceBase", (2.35, 3.75, 0.28), (0, 0.08, 0.14), m_sole, 0.10))
    parts.append(add_coil_spring("SpringRear", 0.62, 0.88, 3.2, 0.14, 0.24, m_coil, 44))
    sp_front = add_coil_spring("SpringFront", 0.54, 0.88, 3.2, 0.13, 0.24, m_coil, 44)
    sp_front.location = (0, 1.02, 0)
    parts.append(sp_front)
    # Side hydraulic struts
    parts.append(add_cyl("StrutL", 0.16, 1.05, (-1.12, -0.35, 0.68), m_acc, 10))
    parts.append(add_cyl("StrutR", 0.16, 1.05, (1.12, -0.35, 0.68), m_acc, 10))
    join_parts(parts, "Shoe_T3_SepatuPer", (0, 0, 0))
    export_fbx("Shoe_T3_SepatuPer")

    # --- T4: Sepatu Roket (Twin-Thruster Turbo Jet-Boots!) ---
    clear_scene()
    m_sole = make_mat("RokMetal", "#3B4466", 0.30, metallic=0.75)
    m_mid = make_mat("RokGold", "#FFC436", 0.24, metallic=0.65)
    m_up = make_mat("RokRed", "#FF424E", 0.26)
    m_acc = make_mat("RokCream", "#FFF6E5", 0.30)
    m_fire = make_mat("RokFire", "#FF9A24", 0.16, emission=2.0)
    parts = build_sneaker_core(m_sole, m_mid, m_up, m_acc, m_sole, z_lift=0.0, high_top=True)
    # Twin Rear Rocket Nozzles + Glowing Flame Cones + Side Aero Fins!
    for sx in (-0.65, 0.65):
        parts.append(add_cyl(f"JetTube_{sx}", 0.44, 1.35, (sx, -1.92, 1.15), m_sole, 14, rot=(1.32, 0, 0)))
        parts.append(add_cone(f"JetBell_{sx}", 0.52, 0.34, 0.62, (sx, -2.52, 0.98), m_mid, 14, rot=(-1.82, 0, 0)))
        parts.append(add_cone(f"JetFlame_{sx}", 0.38, 0.04, 0.95, (sx, -3.02, 0.84), m_fire, 12, rot=(-1.82, 0, 0)))
    for sx in (-1.22, 1.22):
        parts.append(add_box(f"AeroFin_{sx}", (0.18, 1.65, 0.85), (sx, -0.82, 1.48), m_mid, 0.05, rot=(0.24, 0, sx * -0.18)))
    join_parts(parts, "Shoe_T4_SepatuRoket", (0, 0, 0))
    export_fbx("Shoe_T4_SepatuRoket")

    # --- T5 (NEW!): Sepatu Petir (Electric Volt-Striker Boots!) ---
    clear_scene()
    m_sole = make_mat("VoltCyan", "#28F0FF", 0.18, emission=1.6)
    m_mid = make_mat("VoltNavy", "#1D2248", 0.32)
    m_up = make_mat("VoltIndigo", "#334294", 0.28)
    m_bolt = make_mat("VoltYellow", "#FFEE38", 0.16, emission=2.0)
    m_col = make_mat("VoltTrim", "#60C4FF", 0.25)
    parts = build_sneaker_core(m_sole, m_mid, m_up, m_bolt, m_col, z_lift=0.0, high_top=True)
    # Sculpted 3D Lightning-Bolt Wing Fins on both sides!
    for sx in (-1.18, 1.18):
        parts.append(add_box(f"Bolt1_{sx}", (0.16, 1.35, 0.42), (sx, -0.45, 1.65), m_bolt, 0.04, rot=(0.42, 0, sx * -0.14)))
        parts.append(add_box(f"Bolt2_{sx}", (0.16, 1.25, 0.36), (sx * 1.08, -1.25, 2.25), m_bolt, 0.04, rot=(0.55, 0, sx * -0.22)))
        parts.append(add_cyl(f"Coil_{sx}", 0.24, 0.38, (sx * 0.94, 0.25, 1.05), m_sole, 12, rot=(0, math.pi / 2, 0)))
    join_parts(parts, "Shoe_T5_SepatuPetir", (0, 0, 0))
    export_fbx("Shoe_T5_SepatuPetir")

    # --- T6 (NEW!): Sepatu Naga (Crimson Dragon-Claw Armored Boots!) ---
    clear_scene()
    m_sole = make_mat("DragMagma", "#FF6820", 0.18, emission=1.6)
    m_mid = make_mat("DragObsid", "#2A1B2E", 0.35)
    m_up = make_mat("DragCrimson", "#D6223A", 0.28)
    m_gold = make_mat("DragGold", "#FFC838", 0.22, metallic=0.80)
    m_horn = make_mat("DragBone", "#FFF2D2", 0.30)
    parts = build_sneaker_core(m_sole, m_mid, m_up, m_gold, m_mid, z_lift=0.0, high_top=True)
    # 3 Curved Golden Dragon Claws on the front toe cap!
    for cx in (-0.65, 0.0, 0.65):
        parts.append(add_cone(f"Claw_{cx}", 0.24, 0.03, 0.95, (cx, 2.15, 0.56), m_horn, 8, rot=(1.78, 0, cx * -0.25)))
    # Dorsal dragon spines along rear heel/shin!
    for iz, zy in enumerate([(0.95, -1.68), (1.58, -1.78), (2.22, -1.72)]):
        parts.append(add_cone(f"Spine_{iz}", 0.28, 0.04, 0.85, (0, zy[1], zy[0]), m_gold, 6, rot=(-1.25, 0, 0)))
    join_parts(parts, "Shoe_T6_SepatuNaga", (0, 0, 0))
    export_fbx("Shoe_T6_SepatuNaga")

    # --- T7: Sepatu Kosmik (Cosmic Nebula Hover-Boots + Orbiting Saturn Ring!) ---
    clear_scene()
    m_sole = make_mat("KosCyan", "#48F0FF", 0.16, emission=1.8)
    m_mid = make_mat("KosDeep", "#261654", 0.30)
    m_up = make_mat("KosPurple", "#8C42FF", 0.26)
    m_gold = make_mat("KosGold", "#FFD44A", 0.20, metallic=0.80)
    m_pink = make_mat("KosPink", "#FF52C8", 0.18, emission=1.5)
    parts = build_sneaker_core(m_sole, m_mid, m_up, m_pink, m_gold, z_lift=0.0, high_top=True)
    # Tilted Golden Saturn Ring orbiting the ankle + floating star gems!
    parts.append(add_torus("AnkleSaturn", 1.55, 0.14, (0, -0.58, 2.08), m_gold, 28, 8, rot=(0.32, 0.22, 0)))
    parts.append(add_ico("GemFront", 0.34, (0, 1.05, 1.48), m_sole, subdiv=1))
    for sx in (-1.25, 1.25):
        parts.append(add_ico(f"GemSide_{sx}", 0.30, (sx, -0.25, 1.28), m_pink, subdiv=1))
    join_parts(parts, "Shoe_T7_SepatuKosmik", (0, 0, 0))
    export_fbx("Shoe_T7_SepatuKosmik")

    # --- T8 (NEW! ENDGAME!): Sepatu Dewa (Divine Celestial Seraphim Greaves!) ---
    clear_scene()
    m_gold = make_mat("DewaGold", "#FFD242", 0.18, metallic=0.85)
    m_pearl = make_mat("DewaPearl", "#FFFBF0", 0.24)
    m_cyan = make_mat("DewaDiamond", "#58F8FF", 0.14, emission=2.2)
    m_rose = make_mat("DewaHalo", "#FFE87A", 0.16, emission=1.8)
    parts = build_sneaker_core(m_gold, m_cyan, m_pearl, m_gold, m_gold, z_lift=0.0, high_top=True)
    # Twin Sculpted Mini Angel Wings sweeping from BOTH ankles!
    for sx in (-1, 1):
        for fi, (fz, fy, flen, ang) in enumerate([(2.15, -1.25, 1.75, 0.35), (1.72, -1.15, 1.45, 0.18), (1.32, -0.95, 1.15, 0.05)]):
            parts.append(add_box(f"MiniWing_{sx}_{fi}", (0.14, flen, 0.34), (sx * (1.22 + fi * 0.04), fy, fz), m_pearl if fi != 1 else m_gold, 0.06, rot=(ang, 0, sx * -0.28)))
    # Radiant Diamond Crest + Floating Mini Halo!
    parts.append(add_ico("DivineGem", 0.42, (0, 0.72, 1.62), m_cyan, subdiv=1, scale=(0.8, 0.6, 1.25)))
    parts.append(add_torus("DivineHalo", 1.38, 0.11, (0, -0.68, 2.55), m_rose, 26, 8, rot=(0.15, 0, 0)))
    join_parts(parts, "Shoe_T8_SepatuDewa", (0, 0, 0))
    export_fbx("Shoe_T8_SepatuDewa")


# =============================================================================
# 7 SCULPTED 3D WINGS (Each exports Wing_Center, Wing_Left, Wing_Right for FLAPPING!)
# =============================================================================
def build_wing_emblem(m_base, m_gem, style="Round"):
    parts = [
        add_cyl("BackMount", 0.68, 0.38, (0, 0, 0.15), m_base, 16, rot=(math.pi / 2, 0, 0)),
        add_ico("BackGem", 0.42, (0, -0.24, 0.15), m_gem, subdiv=1, scale=(1.0, 0.55, 1.25)),
    ]
    if style == "Halo":
        parts.append(add_torus("BackHalo", 1.45, 0.14, (0, -0.35, 1.55), m_gem, 28, 8, rot=(math.pi / 2, 0, 0)))
    elif style == "Jet":
        parts.append(add_box("JetPackCore", (1.35, 0.75, 1.55), (0, -0.25, 0.15), m_base, 0.14))
        parts.append(add_cyl("JetCoreGlow", 0.36, 0.25, (0, -0.65, 0.25), m_gem, 16, rot=(math.pi / 2, 0, 0)))
    return join_parts(parts, "Wing_Center", (0, 0, 0))


def build_all_wings():
    # --- T2: Sayap Kertas (Sleek Origami Glider Delta Wings!) ---
    clear_scene()
    m_paper = make_mat("OrigPaper", "#FFF9EC", 0.42)
    m_stripe = make_mat("OrigBlue", "#4DA6FF", 0.32)
    m_tape = make_mat("OrigGold", "#FFC436", 0.35)
    build_wing_emblem(m_tape, m_stripe)
    for side, sname in [(-1, "Wing_Left"), (1, "Wing_Right")]:
        wparts = [
            # Main crisp swept origami delta plane blade
            add_box("MainFold", (3.6, 0.18, 1.55), (side * 2.15, -0.32, 0.58), m_paper, 0.04, rot=(0.12, side * -0.24, side * -0.22)),
            # Secondary lower crease flap
            add_box("SubFold", (2.65, 0.16, 1.05), (side * 1.75, -0.42, -0.35), m_paper, 0.04, rot=(-0.10, side * -0.18, side * -0.26)),
            # Bright blue racing stripe along leading edge
            add_box("BlueStripe", (3.55, 0.22, 0.32), (side * 2.18, -0.30, 1.02), m_stripe, 0.04, rot=(0.12, side * -0.24, side * -0.22)),
            # Folded upturned wingtip
            add_box("Wingtip", (0.75, 0.16, 0.85), (side * 3.88, -0.58, 1.28), m_stripe, 0.04, rot=(0.2, side * -0.62, side * -0.25)),
        ]
        join_parts(wparts, sname, (0, 0, 0))
    export_fbx("Wing_T2_SayapKertas")

    # --- T3 (NEW!): Sayap Kupu (Vibrant Crystal Butterfly Wings!) ---
    clear_scene()
    m_pink = make_mat("KupuPink", "#FF5CA8", 0.24, emission=0.55)
    m_gold = make_mat("KupuGold", "#FFD242", 0.22, emission=0.75)
    m_cyan = make_mat("KupuCyan", "#48F0FF", 0.20, emission=1.1)
    m_rim = make_mat("KupuIndigo", "#2A1E5C", 0.35)
    build_wing_emblem(m_rim, m_gold)
    for side, sname in [(-1, "Wing_Left"), (1, "Wing_Right")]:
        wparts = [
            # Big sweeping upper butterfly forewing (dark rim + vibrant pink pane + gold/cyan eye-spots!)
            add_sphere("ForeRim", 1.85, (side * 2.45, -0.38, 1.15), m_rim, (1.18, 0.12, 0.85), 18, 10, rot=(0, side * -0.32, side * -0.22)),
            add_sphere("ForePane", 1.68, (side * 2.42, -0.38, 1.15), m_pink, (1.12, 0.16, 0.78), 18, 10, rot=(0, side * -0.32, side * -0.22)),
            add_sphere("SpotTop", 0.52, (side * 2.95, -0.45, 1.48), m_cyan, (1.0, 0.28, 0.85), 12, 8),
            add_sphere("SpotMid", 0.38, (side * 1.95, -0.32, 0.92), m_gold, (1.0, 0.28, 0.85), 12, 8),
            # Graceful lower swallowtail hindwing
            add_sphere("HindRim", 1.38, (side * 1.88, -0.34, -0.68), m_rim, (0.98, 0.12, 0.82), 16, 10, rot=(0, side * 0.28, side * -0.20)),
            add_sphere("HindPane", 1.22, (side * 1.86, -0.34, -0.68), m_gold, (0.92, 0.16, 0.75), 16, 10, rot=(0, side * 0.28, side * -0.20)),
            add_cone("SwallowTail", 0.28, 0.04, 1.25, (side * 2.15, -0.42, -1.78), m_rim, 8, rot=(0.15, side * -2.75, 0)),
        ]
        join_parts(wparts, sname, (0, 0, 0))
    export_fbx("Wing_T3_SayapKupu")

    # --- T4: Sayap Malaikat (Lush Multi-Layered Feathered Seraph Wings!) ---
    clear_scene()
    m_feath = make_mat("AngPearl", "#FFFDF7", 0.26, emission=0.25)
    m_cream = make_mat("AngCream", "#FFEFC4", 0.30)
    m_gold = make_mat("AngGold", "#FFD042", 0.20, metallic=0.82)
    build_wing_emblem(m_gold, m_feath)
    for side, sname in [(-1, "Wing_Left"), (1, "Wing_Right")]:
        wparts = [
            # Golden sculpted shoulder arch
            add_box("ShoulderArc", (2.35, 0.36, 0.48), (side * 1.55, -0.28, 1.28), m_gold, 0.12, rot=(0.1, side * -0.32, side * -0.20)),
        ]
        # 6 Long sweeping primary flight feathers (outer layer)
        for i in range(6):
            t = i / 5.0
            fx = side * (1.75 + (1.0 - t * 0.48) * 2.45)
            fz = 1.65 - t * 2.65
            flen = 2.65 - t * 0.85
            rot_y = side * (-0.36 + t * 0.65)
            wparts.append(add_sphere(f"PrimF_{i}", 0.44, (fx, -0.38 - (1.0 - t) * 0.22, fz), m_feath, (flen, 0.24, 0.62), 12, 8, rot=(0, rot_y, side * -0.22)))
        # 4 Overlapping mid-covert golden-cream feathers
        for i in range(4):
            t = i / 3.0
            fx = side * (1.45 + (1.0 - t * 0.35) * 1.45)
            fz = 1.15 - t * 1.55
            wparts.append(add_sphere(f"MidF_{i}", 0.38, (fx, -0.26, fz), m_cream, (1.65, 0.26, 0.58), 10, 7, rot=(0, side * (-0.28 + t * 0.42), side * -0.18)))
        join_parts(wparts, sname, (0, 0, 0))
    export_fbx("Wing_T4_SayapMalaikat")

    # --- T5 (NEW!): Sayap Jet (Cyber Mecha Aero Thruster Wings!) ---
    clear_scene()
    m_metal = make_mat("JetSteel", "#DCE6F5", 0.26, metallic=0.78)
    m_navy = make_mat("JetNavy", "#232B52", 0.34, metallic=0.45)
    m_cyan = make_mat("JetIon", "#32F4FF", 0.14, emission=2.2)
    m_gold = make_mat("JetGold", "#FFC436", 0.24, metallic=0.70)
    build_wing_emblem(m_navy, m_cyan, style="Jet")
    for side, sname in [(-1, "Wing_Left"), (1, "Wing_Right")]:
        wparts = [
            # Main metallic swept aerospace wing blade
            add_box("AeroMain", (4.15, 0.28, 1.38), (side * 2.55, -0.45, 0.78), m_metal, 0.08, rot=(0.14, side * -0.24, side * -0.26)),
            # Dark armored leading edge + cyan energy strip
            add_box("AeroEdge", (4.25, 0.34, 0.32), (side * 2.55, -0.42, 1.35), m_navy, 0.06, rot=(0.14, side * -0.24, side * -0.26)),
            add_box("AeroIon", (3.75, 0.32, 0.20), (side * 2.55, -0.44, 0.86), m_cyan, 0.04, rot=(0.14, side * -0.24, side * -0.26)),
            # Lower stabilizer winglet
            add_box("AeroSub", (2.55, 0.24, 0.75), (side * 1.95, -0.48, -0.45), m_navy, 0.06, rot=(-0.12, side * 0.20, side * -0.24)),
            # Mounted glowing Ion Turbine Pod + exhaust plasma cone!
            add_cyl("TurbinePod", 0.48, 1.85, (side * 1.85, -0.78, 0.15), m_navy, 16, rot=(math.pi / 2 + 0.15, 0, side * -0.18)),
            add_torus("TurbineRing", 0.48, 0.10, (side * 1.98, -1.62, 0.02), m_gold, 16, 8, rot=(math.pi / 2 + 0.15, 0, 0)),
            add_cone("IonFlame", 0.38, 0.04, 1.35, (side * 2.08, -2.28, -0.08), m_cyan, 12, rot=(-math.pi / 2 + 0.15, 0, 0)),
        ]
        join_parts(wparts, sname, (0, 0, 0))
    export_fbx("Wing_T5_SayapJet")

    # --- T6: Sayap Naga (Fierce Crimson Flame Dragon Wings!) ---
    clear_scene()
    m_bone = make_mat("NagaObsid", "#2B192E", 0.36)
    m_mem = make_mat("NagaFlame", "#FF3842", 0.24, emission=0.95)
    m_ember = make_mat("NagaEmber", "#FF9A24", 0.18, emission=1.6)
    m_claw = make_mat("NagaGold", "#FFD042", 0.22, metallic=0.80)
    build_wing_emblem(m_bone, m_ember)
    for side, sname in [(-1, "Wing_Left"), (1, "Wing_Right")]:
        wparts = [
            # Thick articulated upper wing bone arm + elbow apex claw!
            add_cyl("BoneUpper", 0.26, 2.55, (side * 1.55, -0.35, 1.15), m_bone, 10, rot=(0.15, side * -1.12, side * -0.20)),
            add_cyl("BoneOuter", 0.22, 2.85, (side * 3.65, -0.72, 1.35), m_bone, 10, rot=(0.18, side * 1.88, side * -0.25)),
            add_cone("ApexClaw", 0.28, 0.04, 1.15, (side * 2.58, -0.48, 2.42), m_claw, 8, rot=(0.20, side * -0.32, 0)),
            # 3 Ribbed finger struts fanning downward
            add_cyl("Finger1", 0.14, 2.65, (side * 3.45, -0.68, 0.05), m_bone, 8, rot=(0.1, side * -0.35, 0)),
            add_cyl("Finger2", 0.14, 2.45, (side * 2.55, -0.52, -0.35), m_bone, 8, rot=(0.1, side * 0.05, 0)),
            add_cyl("Finger3", 0.14, 2.15, (side * 1.65, -0.40, -0.55), m_bone, 8, rot=(0.1, side * 0.35, 0)),
            # Glowing crimson-orange dragon wing membrane panels!
            add_box("MemOuter", (2.25, 0.14, 2.25), (side * 3.35, -0.66, 0.28), m_mem, 0.05, rot=(0.12, side * -0.28, side * -0.24)),
            add_box("MemInner", (2.05, 0.14, 2.15), (side * 1.78, -0.44, 0.05), m_mem, 0.05, rot=(0.10, side * -0.10, side * -0.20)),
            add_box("MemGlow", (1.65, 0.18, 0.42), (side * 2.65, -0.56, 0.32), m_ember, 0.05, rot=(0.12, side * -0.20, side * -0.22)),
        ]
        join_parts(wparts, sname, (0, 0, 0))
    export_fbx("Wing_T6_SayapNaga")

    # --- T7: Sayap Galaksi (Cosmic Nebula Crystal-Feather Wings!) ---
    clear_scene()
    m_purp = make_mat("GalPurple", "#8C3BFF", 0.20, emission=1.1)
    m_cyan = make_mat("GalCyan", "#42F4FF", 0.16, emission=1.8)
    m_pink = make_mat("GalPink", "#FF4EC8", 0.18, emission=1.4)
    m_gold = make_mat("GalGold", "#FFD44A", 0.18, metallic=0.82)
    build_wing_emblem(m_purp, m_cyan)
    for side, sname in [(-1, "Wing_Left"), (1, "Wing_Right")]:
        wparts = [
            # Curved golden starlight spine
            add_torus("StarArc", 2.25, 0.16, (side * 2.15, -0.42, 0.85), m_gold, 22, 8, rot=(0.25, side * -0.35, side * -0.22)),
        ]
        # 6 Floating radiant crystal energy blades fanning out!
        blade_mats = [m_cyan, m_purp, m_pink, m_purp, m_cyan, m_pink]
        for i in range(6):
            t = i / 5.0
            bx = side * (2.05 + (1.0 - t * 0.42) * 2.75)
            bz = 2.05 - t * 3.25
            blen = 2.95 - t * 0.95
            wparts.append(add_ico(f"CrystalBlade_{i}", 0.46, (bx, -0.46 - (1.0 - t) * 0.25, bz), blade_mats[i], subdiv=1, scale=(blen, 0.24, 0.52), rot=(0, side * (-0.38 + t * 0.72), side * -0.24)))
        # Floating mini starlight orbs
        wparts.append(add_ico("OrbitStar1", 0.36, (side * 4.75, -0.78, 2.35), m_gold, subdiv=1))
        wparts.append(add_ico("OrbitStar2", 0.28, (side * 3.95, -0.68, -1.25), m_cyan, subdiv=1))
        join_parts(wparts, sname, (0, 0, 0))
    export_fbx("Wing_T7_SayapGalaksi")

    # --- T8 (NEW! ENDGAME!): Sayap Dewa (6-Winged Golden Celestial Archangel + Halo!) ---
    clear_scene()
    m_gold = make_mat("ArchGold", "#FFD242", 0.16, metallic=0.86, emission=0.45)
    m_pearl = make_mat("ArchPearl", "#FFFDF5", 0.20, emission=0.55)
    m_cyan = make_mat("ArchDiamond", "#68FFFF", 0.14, emission=2.2)
    build_wing_emblem(m_gold, m_cyan, style="Halo")
    for side, sname in [(-1, "Wing_Left"), (1, "Wing_Right")]:
        wparts = []
        # TRIPLE-TIER 6-WING SERAPHIM ARCHITECTURE (Upper Majestic, Mid Radiant, Lower Seraph!)
        tiers = [
            (2.25, 2.95, 3.25, -0.48, m_pearl, m_gold),  # Top sweeping grand pair
            (0.45, 2.45, 2.75, -0.10, m_gold, m_cyan),   # Middle golden energy pair
            (-1.25, 1.85, 2.15, 0.36, m_pearl, m_gold),  # Lower graceful pair
        ]
        for ti, (z_base, x_reach, span_len, tilt, m_main, m_trim) in enumerate(tiers):
            wparts.append(add_box(f"Spine_{ti}", (x_reach, 0.28, 0.36), (side * (0.95 + x_reach * 0.48), -0.36, z_base + 0.32), m_trim, 0.08, rot=(0.12, side * tilt, side * -0.24)))
            for fi in range(4):
                ft = fi / 3.0
                fx = side * (1.45 + (1.0 - ft * 0.36) * x_reach)
                fz = z_base + 0.35 - ft * 1.15
                wparts.append(add_sphere(f"SeraphF_{ti}_{fi}", 0.42, (fx, -0.42 - (1.0 - ft) * 0.18, fz), m_main if fi % 2 == 0 else m_trim, (span_len * (1.0 - ft * 0.22), 0.22, 0.52), 10, 7, rot=(0, side * (tilt + ft * 0.28), side * -0.24)))
        # Diamond energy star at upper wingtip
        wparts.append(add_ico("DivineTip", 0.44, (side * 5.25, -0.82, 3.25), m_cyan, subdiv=1))
        join_parts(wparts, sname, (0, 0, 0))
    export_fbx("Wing_T8_SayapDewa")


if __name__ == "__main__":
    print("=== 1/2 Sculpting 8 Stylized 3D Shoes (T1..T8) ===")
    build_all_shoes()
    print("=== 2/2 Sculpting 7 Stylized Flapping 3D Wings (T2..T8) ===")
    build_all_wings()
    print("=== GEAR OVERHAUL COMPLETE (15 MODELS!) ===")
