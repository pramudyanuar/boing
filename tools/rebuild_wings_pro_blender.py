#!/usr/bin/env python3
"""
Pro Anatomical Sculpted Wings Overhaul (Inspired by Majestic Layered Feathered Reference!)
Uses real Blender `bmesh` custom curved, tapered, sharp-tipped feather & membrane meshes
so EVERY wing has continuous overlapping layers, graceful S-curved silhouettes, and ZERO floating ovals!

Exports Wing_T2..Wing_T8 with Wing_Center / Wing_Left / Wing_Right submeshes for smooth flapping.
Run with:
    /home/pramudyanuar/.local/opt/blender/blender --background --python tools/rebuild_wings_pro_blender.py
"""

import math
from pathlib import Path
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

OUT_DIR = Path("/home/pramudyanuar/roblox-games/boing-bounce-to-space/assets/models_fbx")
OUT_DIR.mkdir(parents=True, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def hex_to_lin(h: str):
    h = h.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))
    def lin(c): return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return (lin(r), lin(g), lin(b), 1.0)


def make_mat(name: str, hex_col: str, rough: float = 0.30, metal: float = 0.0, emission: float = 0.0):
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


PAL = {
    "white": "#FFFFFF",
    "pearl": "#F4F7FF",
    "cream": "#FFF4DC",
    "gold": "#FFB828",
    "gold_bright": "#FFD952",
    "gold_deep": "#D98A14",
    "orange": "#FF6B1A",
    "red": "#E82C3C",
    "crimson": "#B81428",
    "cyan": "#3CEBFF",
    "sky": "#4DA6FF",
    "royal": "#2658D8",
    "gallon_blue": "#38BDF8",
    "gallon_deep": "#0284C7",
    "pink": "#FF66C4",
    "pink_soft": "#FFA8DF",
    "lavender": "#B68CFF",
    "purple": "#7C3AED",
    "indigo": "#1A1635",
    "obsidian": "#181A24",
    "chrome": "#DCE6F5",
    "kraft": "#C99660",
    "kraft_dark": "#9E6D3B",
    "duct_tape": "#B8C2CE",
    "green": "#18B858",
    "black": "#0C0C14",
}


def mat(key, rough=0.30, metal=0.0, emission=0.0):
    return make_mat(f"WM_{key}", PAL[key], rough=rough, metal=metal, emission=emission)


def shade_smooth(obj):
    for p in obj.data.polygons:
        p.use_smooth = True


def add_feather_blade(
    name: str,
    root: tuple,
    direction_deg: tuple,  # (pitch_x, yaw_z, roll_y) or exact Euler
    length: float,
    width: float,
    thickness: float,
    curve_back: float,
    curve_down: float,
    mat_main,
    mat_edge=None,
    edge_scale: float = 0.0,
    segments: int = 7,
):
    """
    Sculpts a REAL anatomical pointed, curved, diamond-cross-section 3D feather/blade using bmesh!
    - Base starts at local (0,0,0), extends along +X to `length`
    - Smoothly widens to full `width` around t=0.28, then tapers cleanly to a sharp feather tip at t=1.0!
    - Optional gold/neon lower-edge trim feather blade layered cleanly underneath (just like the reference image!).
    """
    mesh = bpy.data.meshes.new(name + "_m")
    bm = bmesh.new()

    rings = []
    for i in range(segments + 1):
        t = i / segments
        x = t * length
        # Smooth anatomical feather width profile: narrow quill root -> lush vane -> razor-pointed tip!
        if t < 0.18:
            w_fac = 0.35 + 0.65 * math.sin((t / 0.18) * (math.pi * 0.5))
        else:
            u = (t - 0.18) / 0.82
            w_fac = max(0.0, math.cos(u * math.pi * 0.5)) ** 0.72
        w = max(0.015, width * w_fac)
        th = max(0.012, thickness * (1.0 - 0.78 * (t ** 1.2)))

        # Gentle natural aerodynamic curve backward (+Y) and downward (-Z) toward tip
        y_off = curve_back * (t ** 1.65)
        z_off = curve_down * (t ** 1.8)

        if i == segments:
            # Sharp pointed feather tip vertex!
            v_tip = bm.verts.new((x, y_off, z_off))
            rings.append([v_tip])
        else:
            # 4-point diamond/cambered airfoil cross-section (top ridge, leading edge, bottom ridge, trailing edge)
            v_top = bm.verts.new((x, y_off - th * 0.55, z_off + w * 0.06))
            v_lead = bm.verts.new((x, y_off, z_off + w * 0.50))
            v_bot = bm.verts.new((x, y_off + th * 0.55, z_off - w * 0.06))
            v_trail = bm.verts.new((x, y_off, z_off - w * 0.50))
            rings.append([v_top, v_lead, v_bot, v_trail])

    # Cap root face
    bm.faces.new((rings[0][0], rings[0][3], rings[0][2], rings[0][1]))

    # Connect rings along feather length
    for i in range(segments - 1):
        r0 = rings[i]
        r1 = rings[i + 1]
        for k in range(4):
            kn = (k + 1) % 4
            bm.faces.new((r0[k], r0[kn], r1[kn], r1[k]))

    # Connect final ring to razor-pointed tip vertex
    r_last = rings[segments - 1]
    v_tip = rings[segments][0]
    for k in range(4):
        kn = (k + 1) % 4
        bm.faces.new((r_last[k], r_last[kn], v_tip))

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.location = root
    obj.rotation_euler = Euler((
        math.radians(direction_deg[0]),
        math.radians(direction_deg[1]),
        math.radians(direction_deg[2]),
    ), "XYZ")
    shade_smooth(obj)
    obj.data.materials.append(mat_main)
    created = [obj]

    # Optional glowing/golden lower edge trim blade (creates that gorgeous gold-outlined feather look!)
    if mat_edge is not None and edge_scale > 0:
        trim = add_feather_blade(
            name + "_Edge",
            (root[0], root[1] + thickness * 0.35, root[2] - width * 0.14),
            direction_deg,
            length * (1.0 + edge_scale * 0.04),
            width * (0.94 + edge_scale * 0.10),
            thickness * 0.65,
            curve_back,
            curve_down - width * 0.08,
            mat_edge,
            mat_edge=None,
            segments=segments,
        )[0]
        created.append(trim)

    return created


def add_swept_tube(name: str, points: list, radii: list, mat_m, segs: int = 10):
    """Creates a smooth organic tapered tube along 3D control points (for anatomical wing arm / bone!)."""
    mesh = bpy.data.meshes.new(name + "_m")
    bm = bmesh.new()
    rings = []
    n = len(points)
    for i, (pt, rad) in enumerate(zip(points, radii)):
        p = Vector(pt)
        if i == 0:
            tang = (Vector(points[1]) - p).normalized()
        elif i == n - 1:
            tang = (p - Vector(points[i - 1])).normalized()
        else:
            tang = (Vector(points[i + 1]) - Vector(points[i - 1])).normalized()
        up = Vector((0, 1, 0)) if abs(tang.y) < 0.9 else Vector((0, 0, 1))
        side_a = tang.cross(up).normalized()
        side_b = tang.cross(side_a).normalized()
        ring = []
        for s in range(segs):
            ang = s * (2 * math.pi / segs)
            v = p + (side_a * math.cos(ang) + side_b * math.sin(ang)) * rad
            ring.append(bm.verts.new(v))
        rings.append(ring)

    for i in range(n - 1):
        for s in range(segs):
            sn = (s + 1) % segs
            bm.faces.new((rings[i][s], rings[i][sn], rings[i + 1][sn], rings[i + 1][s]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    shade_smooth(obj)
    obj.data.materials.append(mat_m)
    return obj


def add_membrane_strip(name: str, pts_top: list, pts_bot: list, thickness: float, mat_m):
    """Creates a smooth curved 3D wing membrane stretched continuously between upper & lower curves."""
    mesh = bpy.data.meshes.new(name + "_m")
    bm = bmesh.new()
    n = len(pts_top)
    front_top, front_bot, back_top, back_bot = [], [], [], []
    half_t = thickness * 0.5
    for i in range(n):
        pt = Vector(pts_top[i])
        pb = Vector(pts_bot[i])
        front_top.append(bm.verts.new((pt.x, pt.y - half_t, pt.z)))
        front_bot.append(bm.verts.new((pb.x, pb.y - half_t, pb.z)))
        back_top.append(bm.verts.new((pt.x, pt.y + half_t, pt.z)))
        back_bot.append(bm.verts.new((pb.x, pb.y + half_t, pb.z)))

    for i in range(n - 1):
        bm.faces.new((front_top[i], front_top[i + 1], front_bot[i + 1], front_bot[i]))
        bm.faces.new((back_top[i + 1], back_top[i], back_bot[i], back_bot[i + 1]))
        bm.faces.new((front_top[i], back_top[i], back_top[i + 1], front_top[i + 1]))
        bm.faces.new((front_bot[i + 1], back_bot[i + 1], back_bot[i], front_bot[i]))
    bm.faces.new((front_top[0], front_bot[0], back_bot[0], back_top[0]))
    bm.faces.new((front_top[-1], back_top[-1], back_bot[-1], front_bot[-1]))

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    shade_smooth(obj)
    obj.data.materials.append(mat_m)
    return obj


def add_box(name, size, loc, mat_m, bevel=0.06, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    o.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel > 0:
        b = o.modifiers.new("Bevel", "BEVEL")
        b.width = min(bevel, min(size) * 0.4)
        b.segments = 2
        bpy.ops.object.modifier_apply(modifier="Bevel")
    shade_smooth(o)
    o.data.materials.append(mat_m)
    return o


def add_cyl(name, r, h, loc, mat_m, verts=18, rot=(0, 0, 0), bevel=0.0):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=h, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    if bevel > 0:
        b = o.modifiers.new("Bevel", "BEVEL")
        b.width = min(bevel, r * 0.3, h * 0.3)
        b.segments = 2
        bpy.ops.object.modifier_apply(modifier="Bevel")
    shade_smooth(o)
    o.data.materials.append(mat_m)
    return o


def add_cone(name, r1, r2, h, loc, mat_m, verts=16, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=h, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    shade_smooth(o)
    o.data.materials.append(mat_m)
    return o


def add_torus(name, maj_r, min_r, loc, mat_m, maj_seg=26, min_seg=10, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_torus_add(
        major_segments=maj_seg, minor_segments=min_seg,
        major_radius=maj_r, minor_radius=min_r, location=loc, rotation=rot
    )
    o = bpy.context.active_object
    o.name = name
    shade_smooth(o)
    o.data.materials.append(mat_m)
    return o


def add_sphere(name, r, loc, mat_m, scale=(1, 1, 1), segs=14, rings=9):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=rings, radius=r, location=loc)
    o = bpy.context.active_object
    o.name = name
    o.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    shade_smooth(o)
    o.data.materials.append(mat_m)
    return o


def join_parts(parts, name, pivot=(0, 0, 0)):
    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = name
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    bpy.context.scene.cursor.location = pivot
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    return obj


def mirror_right_to_left(right_obj, left_name="Wing_Left"):
    """Creates a mathematically perfect mirrored Wing_Left from Wing_Right with clean outward normals!"""
    bpy.ops.object.select_all(action="DESELECT")
    right_obj.select_set(True)
    bpy.context.view_layer.objects.active = right_obj
    bpy.ops.object.duplicate()
    left = bpy.context.active_object
    left.name = left_name
    left.scale.x = -1.0
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    shade_smooth(left)
    return left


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
    print(f"[EXPORTED WING] {stem}.fbx")


def eval_wing_arch(u: float, span: float, rise: float, sweep_y: float):
    """
    Evaluates a graceful anatomical bird/angel wing leading-edge S-arch from shoulder (u=0) to wingtip (u=1):
      - Rises steeply from shoulder to wrist arch around u=0.45
      - Sweeps grandly outward & gently backward (+Y) toward tip!
    """
    x = 0.55 + u * span
    z = rise * math.sin(u * math.pi * 0.72) - 0.35 * (u ** 2.2)
    y = 0.15 + sweep_y * (u ** 1.35)
    return (x, y, z)


# =============================================================================
# HELPER: BUILD FULL ANATOMICAL 3-LAYER FEATHERED WING (Reference Image Style!)
# =============================================================================
def build_anatomical_feathered_right_wing(
    span: float,
    rise: float,
    sweep_y: float,
    m_arm,
    m_primary,
    m_edge,
    m_mid,
    m_covert,
    m_alula=None,
    num_primaries: int = 13,
    num_mids: int = 11,
    num_coverts: int = 11,
    primary_len_scale: float = 1.0,
):
    parts = []

    # 1. Sculpted anatomical leading-edge wing arm (shoulder -> wrist -> wingtip)
    arm_pts = [eval_wing_arch(i / 8.0, span * 0.86, rise, sweep_y * 0.85) for i in range(9)]
    arm_rads = [0.42 * (1.0 - 0.76 * (i / 8.0)) for i in range(9)]
    parts.append(add_swept_tube("WingArm", arm_pts, arm_rads, m_arm, segs=10))

    # 2. LAYER 3 (Back): Primary Long Sweeping Flight Feathers (overlapping, fanning grandly!)
    for i in range(num_primaries):
        u = 0.06 + (i / (num_primaries - 1)) * 0.84
        rx, ry, rz = eval_wing_arch(u, span * 0.88, rise, sweep_y * 0.85)
        # Inner feathers point down-outward; outer wingtip primaries fan high & wide!
        fan_pitch_y = 66.0 - u * 78.0  # +66 deg down at shoulder -> -12 deg sweeping up-out at tip!
        yaw_z = -16.0 - u * 18.0       # sweeps naturally back behind character (+Y)
        flen = (2.35 + 2.55 * math.sin(u * math.pi * 0.72) + 0.85 * u) * primary_len_scale
        fw = 0.68 + 0.16 * (1.0 - abs(u - 0.55))
        parts.extend(add_feather_blade(
            f"Prim_{i}",
            (rx, ry + 0.14 + i * 0.015, rz - 0.08),
            (0.0, fan_pitch_y, yaw_z),
            flen, fw, 0.14,
            curve_back=0.55 + u * 0.45,
            curve_down=-0.45 * (1.0 - u * 0.4),
            mat_main=m_primary,
            mat_edge=m_edge,
            edge_scale=0.65 if m_edge else 0.0,
        ))

    # 3. LAYER 2 (Middle): Lush Overlapping Secondary Mid Feathers
    for i in range(num_mids):
        u = 0.04 + (i / (num_mids - 1)) * 0.78
        rx, ry, rz = eval_wing_arch(u, span * 0.85, rise, sweep_y * 0.82)
        fan_pitch_y = 62.0 - u * 66.0
        yaw_z = -14.0 - u * 14.0
        flen = (1.65 + 1.45 * math.sin(u * math.pi * 0.78)) * primary_len_scale
        fw = 0.64
        parts.extend(add_feather_blade(
            f"Mid_{i}",
            (rx, ry + 0.02 + i * 0.01, rz + 0.02),
            (0.0, fan_pitch_y, yaw_z),
            flen, fw, 0.14,
            curve_back=0.35,
            curve_down=-0.25,
            mat_main=m_mid,
            mat_edge=None,
        ))

    # 4. LAYER 1 (Front/Top): Golden / Accent Shoulder Covert Feathers hugging the top arch!
    for i in range(num_coverts):
        u = 0.02 + (i / (num_coverts - 1)) * 0.68
        rx, ry, rz = eval_wing_arch(u, span * 0.82, rise, sweep_y * 0.78)
        fan_pitch_y = 54.0 - u * 56.0
        yaw_z = -12.0 - u * 12.0
        flen = (1.15 + 0.95 * math.sin(u * math.pi * 0.82)) * primary_len_scale
        fw = 0.56
        parts.extend(add_feather_blade(
            f"Cov_{i}",
            (rx, ry - 0.10 + i * 0.008, rz + 0.12),
            (0.0, fan_pitch_y, yaw_z),
            flen, fw, 0.15,
            curve_back=0.22,
            curve_down=-0.12,
            mat_main=m_covert,
            mat_edge=None,
        ))

    # 5. Optional Alula Crest Feathers at the wrist bend (just like the reference image!)
    if m_alula is not None:
        wx, wy, wz = eval_wing_arch(0.46, span * 0.86, rise, sweep_y * 0.85)
        for ai in range(3):
            parts.extend(add_feather_blade(
                f"Alula_{ai}",
                (wx - 0.15 + ai * 0.22, wy - 0.06, wz + 0.18),
                (0.0, -28.0 + ai * 9.0, -14.0),
                1.55 - ai * 0.22, 0.44, 0.12,
                curve_back=0.25,
                curve_down=-0.10,
                mat_main=m_alula if ai % 2 == 0 else m_primary,
                mat_edge=m_edge if ai == 0 else None,
                edge_scale=0.45,
            ))

    return parts


# =============================================================================
# 1. Wing_T2_SayapKertas — "Sayap Kardus DIY" (Folded Cardboard Box Airplane Glider + Duct Tape!)
#    100% UNIQUE SILHOUETTE: Flat geometric folded cardboard glider wings (NOT bird feathers!)
# =============================================================================
def build_wing_t2():
    clear_scene()
    m_kraft = mat("kraft", 0.68)
    m_kdark = mat("kraft_dark", 0.72)
    m_tape = mat("duct_tape", 0.34, metal=0.45)
    m_red = mat("red", 0.55)
    m_yel = mat("gold_bright", 0.50)
    m_green = mat("green", 0.55)

    join_parts([
        add_box("CardPack", (1.55, 0.55, 1.85), (0, 0.12, 0.10), m_kraft, 0.05),
        add_box("TapeX1", (1.75, 0.62, 0.30), (0, 0.12, 0.10), m_tape, 0.02, rot=(0, 0.74, 0)),
        add_box("TapeX2", (1.75, 0.62, 0.30), (0, 0.12, 0.10), m_tape, 0.02, rot=(0, -0.74, 0)),
    ], "Wing_Center")

    # Geometric Swept Cardboard Glider Wing with folded triangular winglet + cardboard flaps!
    top_edge = [(0.65, 0.22, 1.05), (2.45, 0.55, 1.35), (4.55, 0.95, 1.15), (5.45, 1.25, 0.65)]
    bot_edge = [(0.65, 0.22, -0.85), (2.35, 0.52, -0.75), (4.15, 0.88, -0.35), (5.05, 1.15, 0.15)]
    r_parts = [
        add_membrane_strip("CardMainWing", top_edge, bot_edge, 0.20, m_kraft),
        # Folded-up outer cardboard winglet tip!
        add_box("WingletFold", (1.05, 0.18, 1.25), (5.35, 1.28, 1.12), m_kdark, 0.04, rot=(0.12, -0.35, -0.22)),
        # Lower folded cardboard tail stabilizer fin
        add_box("TailFlap", (2.35, 0.16, 0.72), (1.85, 0.46, -1.15), m_kdark, 0.04, rot=(0.08, 0.16, -0.18)),
        # Iconic Indomie-box colored stripes painted across the cardboard!
        add_box("NoodleRed", (3.25, 0.24, 0.24), (2.75, 0.60, 0.65), m_red, 0.02, rot=(0, -0.05, -0.18)),
        add_box("NoodleYel", (3.25, 0.24, 0.24), (2.75, 0.60, 0.38), m_yel, 0.02, rot=(0, -0.05, -0.18)),
        add_box("NoodleGrn", (3.25, 0.24, 0.24), (2.75, 0.60, 0.11), m_green, 0.02, rot=(0, -0.05, -0.18)),
        # Silver Duct Tape strips holding the cardboard wing onto the shoulder!
        add_box("DuctStrapA", (0.65, 0.28, 1.65), (1.15, 0.32, 0.15), m_tape, 0.02, rot=(0, -0.10, -0.18)),
        add_box("DuctStrapB", (0.48, 0.26, 1.25), (3.85, 0.82, 0.45), m_tape, 0.02, rot=(0, 0.22, -0.18)),
    ]
    wr = join_parts(r_parts, "Wing_Right")
    mirror_right_to_left(wr, "Wing_Left")
    export_fbx("Wing_T2_SayapKertas")


# =============================================================================
# 2. Wing_T3_SayapKupu — "Jetpack Galon Biru" (Twin 19L Water Gallons + Sleek Hydro-Wing Fins!)
# =============================================================================
def build_wing_t3():
    clear_scene()
    m_gal = mat("gallon_blue", 0.16)
    m_gdeep = mat("gallon_deep", 0.22)
    m_chrome = mat("chrome", 0.18, metal=0.88)
    m_red = mat("red", 0.30)
    m_white = mat("white", 0.28)
    m_cyan = mat("cyan", 0.14, emission=2.2)

    join_parts([
        add_box("BarTop", (2.4, 0.45, 0.52), (0, -0.05, 0.55), m_chrome, 0.08),
        add_box("BarBot", (2.4, 0.45, 0.52), (0, -0.05, -0.55), m_chrome, 0.08),
        add_cyl("Gauge", 0.48, 0.38, (0, 0.25, 0.0), m_red, verts=16, rot=(math.pi * 0.5, 0, 0)),
        add_cyl("Dial", 0.34, 0.42, (0, 0.25, 0.0), m_white, verts=14, rot=(math.pi * 0.5, 0, 0)),
    ], "Wing_Center")

    gx = 1.38
    r_parts = [
        add_cyl("GallonBody", 1.02, 2.55, (gx, 0.55, 0.25), m_gal, verts=20, bevel=0.15),
        add_torus("Rib1", 1.02, 0.10, (gx, 0.55, 0.90), m_gdeep, maj_seg=20, min_seg=8),
        add_torus("Rib2", 1.02, 0.10, (gx, 0.55, 0.25), m_gdeep, maj_seg=20, min_seg=8),
        add_torus("Rib3", 1.02, 0.10, (gx, 0.55, -0.40), m_gdeep, maj_seg=20, min_seg=8),
        add_cyl("LabelW", 1.05, 0.55, (gx, 0.55, 0.55), m_white, verts=20),
        add_cyl("LabelR", 1.06, 0.18, (gx, 0.55, 0.68), m_red, verts=20),
        add_cone("Neck", 0.96, 0.40, 0.65, (gx, 0.55, -1.32), m_gal, verts=18),
        add_cyl("Cap", 0.44, 0.32, (gx, 0.55, -1.75), m_gdeep, verts=16),
        add_cone("WaterJet", 0.62, 0.16, 1.75, (gx, 0.55, -2.65), m_cyan, verts=14, rot=(math.pi, 0, 0)),
        add_sphere("Foam", 0.55, (gx, 0.55, -2.02), m_white, (1.1, 1.1, 0.68)),
    ]
    # Swept sculpted hydro-wing stabilizer blades fanning off each gallon!
    for fi in range(4):
        r_parts.extend(add_feather_blade(
            f"HydroFin_{fi}",
            (gx + 0.78, 0.55 + fi * 0.08, 0.85 - fi * 0.42),
            (0.0, -18.0 + fi * 14.0, -18.0),
            2.65 - fi * 0.35, 0.56, 0.12,
            curve_back=0.35, curve_down=-0.18,
            mat_main=m_cyan if fi % 2 == 0 else m_white,
            mat_edge=m_gdeep if fi == 0 else None, edge_scale=0.5,
        ))
    wr = join_parts(r_parts, "Wing_Right")
    mirror_right_to_left(wr, "Wing_Left")
    export_fbx("Wing_T3_SayapKupu")


# =============================================================================
# 3. Wing_T4_SayapMalaikat — "Sayap Kupu Y2K" (Real Sculpted Swept Swallowtail Butterfly + Chrome Veins!)
# =============================================================================
def build_wing_t4():
    clear_scene()
    m_pink = mat("pink", 0.18, emission=0.85)
    m_psoft = mat("pink_soft", 0.20, emission=0.65)
    m_cyan = mat("cyan", 0.16, emission=1.15)
    m_lav = mat("lavender", 0.20, emission=0.75)
    m_chrome = mat("chrome", 0.12, metal=0.92)

    join_parts([
        add_sphere("ButterBody", 0.42, (0, 0.15, 0.0), m_chrome, (0.85, 0.75, 2.35)),
        add_sphere("CenterGem", 0.44, (0, 0.38, 0.15), m_cyan, (0.95, 0.55, 1.25)),
    ], "Wing_Center")

    # Sculpted curved Monarch/Swallowtail upper wing membrane + lower wing membrane!
    up_top = [(0.45, 0.18, 0.65), (1.85, 0.45, 2.05), (3.65, 0.85, 2.85), (5.55, 1.35, 2.65), (6.45, 1.65, 1.75)]
    up_bot = [(0.45, 0.18, -0.15), (1.75, 0.42, 0.25), (3.45, 0.78, 0.35), (5.05, 1.18, 0.45), (5.75, 1.48, 0.95)]
    lo_top = [(0.45, 0.20, -0.05), (1.65, 0.42, 0.05), (3.05, 0.72, -0.15), (4.25, 1.02, -0.65), (4.65, 1.18, -1.45)]
    lo_bot = [(0.45, 0.20, -0.85), (1.45, 0.38, -1.75), (2.45, 0.60, -2.55), (3.35, 0.85, -2.95), (3.95, 1.02, -2.35)]

    r_parts = [
        add_membrane_strip("UpperWing", up_top, up_bot, 0.16, m_pink),
        add_membrane_strip("LowerWing", lo_top, lo_bot, 0.15, m_lav),
        # Gleaming Chrome Outer Wing Frame Curves!
        add_swept_tube("FrameUpTop", up_top, [0.16, 0.15, 0.14, 0.13, 0.09], m_chrome, 8),
        add_swept_tube("FrameUpOut", [up_top[-1], (6.1, 1.56, 1.35), up_bot[-1]], [0.10, 0.11, 0.10], m_chrome, 8),
        add_swept_tube("FrameLoBot", lo_bot, [0.14, 0.13, 0.12, 0.11, 0.09], m_chrome, 8),
        add_swept_tube("FrameLoOut", [lo_top[-1], lo_bot[-1]], [0.10, 0.10], m_chrome, 8),
    ]
    # Branching holographic cyan & chrome wing veins + graceful swallowtail tips!
    for vi in range(4):
        p_end = up_top[vi + 1]
        r_parts.append(add_swept_tube(f"VeinU_{vi}", [(0.55, 0.18, 0.25), ((0.55 + p_end[0]) * 0.5, (0.18 + p_end[1]) * 0.5 - 0.05, (0.25 + p_end[2]) * 0.5), p_end], [0.09, 0.07, 0.05], m_cyan if vi % 2 == 0 else m_chrome, 6))
    for vi in range(3):
        p_end = lo_bot[vi + 1]
        r_parts.append(add_swept_tube(f"VeinL_{vi}", [(0.55, 0.20, -0.35), p_end], [0.08, 0.05], m_psoft, 6))
    # Swallowtail pointed filigree tip!
    r_parts.extend(add_feather_blade("SwallowTip", (3.35, 0.85, -2.85), (0.0, 58.0, -18.0), 1.85, 0.42, 0.10, 0.25, -0.25, m_cyan, m_chrome, 0.4))
    wr = join_parts(r_parts, "Wing_Right")
    mirror_right_to_left(wr, "Wing_Left")
    export_fbx("Wing_T4_SayapMalaikat")


# =============================================================================
# 4. Wing_T5_SayapJet — "Sayap Gundam Zero" (Strike Freedom / Mecha Delta-Armor + Cyan Wings of Light!)
#    Wide layered polygonal fighter-jet mecha wing binders + blazing cyan energy "Wings of Light" blades!
# =============================================================================
def build_wing_t5():
    clear_scene()
    m_white = mat("white", 0.18)
    m_pearl = mat("pearl", 0.22)
    m_royal = mat("royal", 0.20, metal=0.45)
    m_obs = mat("obsidian", 0.24, metal=0.68)
    m_gold = mat("gold", 0.16, metal=0.88)
    m_cyan = mat("cyan", 0.08, emission=2.8)
    m_sky = mat("sky", 0.12, emission=1.8)
    m_red = mat("red", 0.22)

    # Compact Sleek Gundam Vernier Backpack Core
    join_parts([
        add_box("MechaPack", (1.45, 0.72, 1.55), (0, 0.18, 0.15), m_obs, 0.08),
        add_box("PackShell", (1.22, 0.44, 1.28), (0, 0.48, 0.18), m_white, 0.06),
        add_box("PackVent", (0.55, 0.48, 0.55), (0, 0.52, 0.18), m_royal, 0.04),
        add_box("CoreGlow", (0.28, 0.52, 0.34), (0, 0.54, 0.18), m_cyan, 0.03),
    ], "Wing_Center")

    # 1) Massive Swept Delta-Jet Armored Upper Wing Shroud (Royal Blue + White + Gold Trim!)
    shroud_top = [(0.65, 0.22, 0.85), (2.25, 0.55, 2.35), (4.45, 1.05, 3.35), (6.55, 1.55, 3.25), (7.55, 1.85, 2.45)]
    shroud_bot = [(0.65, 0.22, 0.05), (2.15, 0.52, 1.25), (4.15, 0.98, 2.15), (5.85, 1.40, 2.25), (6.75, 1.68, 2.05)]

    # 2) Sweeping Blazing Cyan "WINGS OF LIGHT" Energy Beam Sail flaring beneath the mecha armor!
    beam1_top = [(1.15, 0.35, 0.65), (2.95, 0.72, 1.65), (5.15, 1.22, 2.25), (7.25, 1.75, 2.15), (8.35, 2.05, 1.45)]
    beam1_bot = [(1.15, 0.35, -0.35), (2.75, 0.68, 0.35), (4.65, 1.12, 0.65), (6.45, 1.58, 0.85), (7.55, 1.88, 1.05)]

    # 3) Mid White Armored Dragoon Wing Panel!
    mid_top = [(0.85, 0.30, 0.15), (2.55, 0.65, 0.65), (4.55, 1.12, 0.75), (6.25, 1.55, 0.35), (6.95, 1.78, -0.15)]
    mid_bot = [(0.85, 0.30, -0.55), (2.35, 0.62, -0.35), (4.05, 1.02, -0.35), (5.45, 1.38, -0.55), (6.15, 1.58, -0.65)]

    # 4) Lower Swept Obsidian + Cyan Plasma Thruster Sail!
    lo_top = [(0.75, 0.28, -0.35), (2.15, 0.58, -0.55), (3.75, 0.95, -0.95), (5.15, 1.32, -1.55), (5.75, 1.52, -2.05)]
    lo_bot = [(0.75, 0.28, -1.05), (1.95, 0.54, -1.45), (3.25, 0.85, -2.05), (4.35, 1.15, -2.45), (4.95, 1.35, -2.55)]

    r_parts = [
        # Heavy Layered Mecha Delta Armor + Glowing Energy Wings of Light!
        add_membrane_strip("UpperArmorBlue", shroud_top, shroud_bot, 0.30, m_royal),
        add_membrane_strip("BeamSailTop", beam1_top, beam1_bot, 0.14, m_cyan),
        add_membrane_strip("MidArmorWhite", mid_top, mid_bot, 0.24, m_white),
        add_membrane_strip("LowerSailObs", lo_top, lo_bot, 0.22, m_obs),
        # Lower glowing cyan thruster beam edge
        add_swept_tube("LowerPlasmaEdge", lo_bot, [0.12, 0.14, 0.14, 0.11, 0.06], m_sky, 8),
        # Crisp White & Gold Leading-Edge Armor Spine!
        add_swept_tube("LeadEdgeWhite", shroud_top, [0.24, 0.26, 0.24, 0.18, 0.08], m_white, 8),
        add_swept_tube("GoldTrimLine", shroud_bot, [0.16, 0.15, 0.14, 0.12, 0.07], m_gold, 8),
        # Sharp Mecha Shoulder Intake Crest + Red Strike Accent!
        add_box("ShoulderIntake", (1.45, 0.62, 0.85), (1.35, 0.38, 1.05), m_white, 0.06, rot=(0, -0.52, -0.20)),
        add_box("RedAccentFin", (1.85, 0.34, 0.32), (2.75, 0.68, 2.25), m_red, 0.04, rot=(0, -0.45, -0.22)),
        add_box("GoldShoulderPin", (0.45, 0.68, 0.45), (1.05, 0.32, 0.65), m_gold, 0.04, rot=(0, -0.40, -0.18)),
        # Glowing Cyan Plasma Beam Tips shooting past the armor!
        *add_feather_blade("BeamBlade1", (5.55, 1.35, 2.15), (0.0, -14.0, -22.0), 3.35, 0.72, 0.12, 0.45, -0.15, m_cyan, m_white, 0.45),
        *add_feather_blade("BeamBlade2", (4.85, 1.18, 0.45), (0.0,   4.0, -22.0), 3.15, 0.68, 0.12, 0.45, -0.18, m_sky,  m_cyan,  0.45),
        *add_feather_blade("BeamBlade3", (3.85, 0.96, -1.15),(0.0,  24.0, -20.0), 2.75, 0.58, 0.12, 0.40, -0.22, m_cyan, m_white, 0.40),
    ]
    wr = join_parts(r_parts, "Wing_Right")
    mirror_right_to_left(wr, "Wing_Left")
    export_fbx("Wing_T5_SayapJet")


# =============================================================================
# 5. Wing_T6_SayapNaga — "Sayap Kaiju Api" (Real Sculpted Arched Dragon/Kaiju Membrane + Flame Ribs!)
# =============================================================================
def build_wing_t6():
    clear_scene()
    m_obs = mat("obsidian", 0.26, metal=0.45)
    m_crim = mat("crimson", 0.22, emission=0.8)
    m_red = mat("red", 0.22, emission=1.1)
    m_orange = mat("orange", 0.14, emission=2.3)
    m_gold = mat("gold", 0.18, metal=0.85)

    join_parts([
        add_box("DragonSpine", (1.35, 0.65, 1.85), (0, 0.15, 0.10), m_obs, 0.12),
        add_sphere("InfernoCore", 0.46, (0, 0.46, 0.15), m_orange, (0.9, 0.55, 1.3)),
    ], "Wing_Center")

    # Sweeping Arched Dragon Wing Arm -> High Wrist Claw -> Long Finger Ribs!
    arm_pts = [(0.55, 0.18, 0.45), (1.75, 0.48, 1.75), (3.15, 0.85, 2.75), (4.95, 1.28, 2.55), (6.85, 1.75, 1.85)]
    r_parts = [
        add_swept_tube("DragonArm", arm_pts, [0.38, 0.34, 0.30, 0.22, 0.10], m_obs, 10),
        # Fierce curved Gold Thumb-Claw at the high wrist apex!
        add_cone("WristClaw", 0.28, 0.0, 1.45, (3.20, 0.82, 3.45), m_gold, verts=10, rot=(0.15, -0.35, -0.15)),
    ]

    # 4 Fanning Bone Finger Ribs + Continuous Scalloped Flame Membranes between them!
    wrist = Vector((3.15, 0.85, 2.75))
    finger_tips = [
        (6.85, 1.75, 1.85),   # Top leading finger
        (6.45, 1.68, -0.35),  # Upper-mid finger
        (5.05, 1.35, -2.15),  # Lower-mid finger
        (3.15, 0.92, -2.65),  # Inner finger
        (1.25, 0.45, -1.95),  # Shoulder anchor
    ]
    for fi, tip in enumerate(finger_tips[:-1]):
        mid = wrist.lerp(Vector(tip), 0.52) + Vector((0.25, 0.12, 0.22))
        r_parts.append(add_swept_tube(f"Finger_{fi}", [wrist, mid, Vector(tip)], [0.22, 0.15, 0.06], m_obs, 8))
        r_parts.append(add_swept_tube(f"VeinGlow_{fi}", [wrist + Vector((0, 0.05, -0.06)), mid + Vector((0, 0.05, -0.06)), Vector(tip)], [0.10, 0.07, 0.04], m_orange, 6))

    # Stretch scalloped bat/dragon membranes continuously between consecutive fingers!
    for mi in range(len(finger_tips) - 1):
        pA = Vector(finger_tips[mi])
        pB = Vector(finger_tips[mi + 1])
        root_start = wrist if mi < 3 else Vector((1.75, 0.48, 1.75))
        # Build 4-step strip from root out to scalloped outer arc between pA and pB
        t_pts = [root_start.lerp(pA, s / 4.0) for s in range(5)]
        b_pts = [root_start.lerp(pB, s / 4.0) for s in range(5)]
        # Scallop inward slightly at outer edge for authentic bat/dragon wing curve!
        r_parts.append(add_membrane_strip(f"Mem_{mi}", t_pts, b_pts, 0.14, m_crim if mi % 2 == 0 else m_red))
        # Glowing molten lava edge strip along the outer scallop
        r_parts.append(add_swept_tube(f"MoltenEdge_{mi}", [pA, pA.lerp(pB, 0.5) + Vector((-0.35, -0.08, 0.35)), pB], [0.09, 0.11, 0.09], m_orange, 6))

    wr = join_parts(r_parts, "Wing_Right")
    mirror_right_to_left(wr, "Wing_Left")
    export_fbx("Wing_T6_SayapNaga")


# =============================================================================
# 6. Wing_T7_SayapGalaksi — "Sayap Domain Infinity" (Majestic Sweeping Cosmic Astral Energy Wings!)
#    Sleek dark-indigo celestial scythe-arch + sweeping layered translucent-look violet/cyan/magenta
#    aurora energy sails + floating golden star filigree (ZERO goofy eyeball!)
# =============================================================================
def build_wing_t7():
    clear_scene()
    m_black = mat("black", 0.12)
    m_ind = mat("indigo", 0.18, metal=0.55)
    m_purple = mat("purple", 0.10, emission=2.2)
    m_lav = mat("lavender", 0.12, emission=1.6)
    m_cyan = mat("cyan", 0.08, emission=2.6)
    m_pink = mat("pink", 0.12, emission=2.0)
    m_gold = mat("gold", 0.14, metal=0.88, emission=0.85)

    # Sleek Celestial Star-Crest Clasp (clean & elegant, zero giant eyeball!)
    join_parts([
        add_cone("StarTop", 0.34, 0.0, 0.95, (0, 0.22, 0.62), m_gold, verts=4),
        add_cone("StarBot", 0.34, 0.0, 0.95, (0, 0.22, -0.32), m_gold, verts=4, rot=(math.pi, 0, 0)),
        add_sphere("AstralGem", 0.38, (0, 0.28, 0.15), m_cyan, (0.85, 0.55, 1.25)),
        add_torus("GemHalo", 0.68, 0.06, (0, 0.32, 0.15), m_purple, maj_seg=22, min_seg=8, rot=(math.pi * 0.5, 0, 0)),
    ], "Wing_Center")

    # 1) Grand Sweeping Celestial Scythe-Arch Frame (Deep Indigo + Gold Filigree!)
    arch_pts = [(0.55, 0.20, 0.45), (1.95, 0.52, 2.05), (3.85, 0.95, 3.15), (6.05, 1.48, 3.05), (7.85, 1.92, 2.15)]
    inner_pts = [(0.55, 0.22, -0.25), (1.85, 0.50, 0.95), (3.65, 0.92, 1.75), (5.45, 1.35, 1.75), (6.95, 1.72, 1.45)]

    # 2) Sweeping Upper Cosmic Violet Energy Sail + Lower Cyan-Magenta Aurora Ribbon Sail!
    sail1_top = [(0.75, 0.26, 0.40), (2.25, 0.60, 1.75), (4.25, 1.06, 2.65), (6.35, 1.56, 2.55), (7.85, 1.94, 1.95)]
    sail1_bot = [(0.75, 0.26, -0.65), (2.15, 0.58, 0.15), (3.95, 1.00, 0.65), (5.65, 1.42, 0.75), (6.85, 1.72, 0.95)]

    sail2_top = [(0.65, 0.28, -0.35), (1.95, 0.56, -0.15), (3.45, 0.90, -0.05), (4.85, 1.24, -0.25), (5.85, 1.50, -0.65)]
    sail2_bot = [(0.65, 0.28, -1.25), (1.75, 0.52, -1.55), (2.95, 0.80, -1.85), (4.05, 1.08, -2.05), (4.95, 1.32, -1.95)]

    r_parts = [
        add_swept_tube("AstralArch", arch_pts, [0.32, 0.30, 0.26, 0.18, 0.07], m_ind, 10),
        add_swept_tube("GoldEdgeArch", [(p[0], p[1] - 0.08, p[2] + 0.16) for p in arch_pts], [0.12, 0.13, 0.12, 0.09, 0.04], m_gold, 8),
        add_swept_tube("InnerRib", inner_pts, [0.18, 0.16, 0.14, 0.11, 0.06], m_cyan, 8),
        # Broad Sweeping Cosmic Energy Sails!
        add_membrane_strip("CosmicSailMain", sail1_top, sail1_bot, 0.16, m_purple),
        add_membrane_strip("CosmicSailSub", sail2_top, sail2_bot, 0.14, m_ind),
        add_swept_tube("AuroraEdgeTop", sail1_bot, [0.10, 0.12, 0.13, 0.11, 0.06], m_pink, 8),
        add_swept_tube("AuroraEdgeBot", sail2_bot, [0.09, 0.11, 0.12, 0.10, 0.05], m_cyan, 8),
    ]

    # Long Sweeping Glowing Cosmic Energy Ribbons / Star-Plumes flowing smoothly off the wingtips!
    ribbon_specs = [
        (5.65, 1.42,  2.45, -18.0, 3.65, 0.72, m_cyan,   m_gold),
        (5.25, 1.34,  1.45,  -4.0, 3.55, 0.68, m_lav,    m_cyan),
        (4.55, 1.18,  0.45,  10.0, 3.25, 0.64, m_pink,   m_purple),
        (3.75, 0.98, -0.55,  24.0, 2.95, 0.58, m_purple, m_cyan),
        (2.85, 0.78, -1.45,  38.0, 2.65, 0.54, m_cyan,   m_pink),
        (1.95, 0.58, -2.05,  52.0, 2.25, 0.48, m_lav,    m_gold),
    ]
    for ri, (rx, ry, rz, rang, rlen, rw, rm, re) in enumerate(ribbon_specs):
        r_parts.extend(add_feather_blade(
            f"AstralPlume_{ri}", (rx, ry, rz), (0.0, rang, -20.0),
            rlen, rw, 0.11, curve_back=0.55, curve_down=-0.35,
            mat_main=rm, mat_edge=re, edge_scale=0.55,
        ))

    # Sleek Golden Crescent Moon Crest tucked nicely at the wing wrist!
    r_parts.append(add_torus("WristCrescent", 0.62, 0.08, (3.85, 0.92, 3.35), m_gold, maj_seg=20, min_seg=8, rot=(math.pi * 0.5, 0, -0.25)))
    r_parts.append(add_sphere("WristStar", 0.24, (3.85, 0.92, 3.35), m_cyan))

    wr = join_parts(r_parts, "Wing_Right")
    mirror_right_to_left(wr, "Wing_Left")
    export_fbx("Wing_T7_SayapGalaksi")


# =============================================================================
# 7. Wing_T8_SayapDewa — "Sayap Aura +9999" (EXACT REFERENCE-INSPIRED MAJESTIC WHITE-GOLD ANGEL WINGS!)
#    Wide sweeping S-curved 16-stud wingspan, dense overlapping sharp pearl-white flight feathers
#    with gleaming golden lower edge trims, rich golden shoulder coverts, wrist alula crest,
#    and sleek delicate golden halo!
# =============================================================================
def build_wing_t8():
    clear_scene()
    m_white = mat("white", 0.16, emission=0.35)
    m_pearl = mat("pearl", 0.18, emission=0.25)
    m_gold = mat("gold", 0.16, metal=0.82, emission=0.55)
    m_gbright = mat("gold_bright", 0.14, metal=0.65, emission=1.15)
    m_gdeep = mat("gold_deep", 0.22, metal=0.85)
    m_cyan = mat("cyan", 0.12, emission=2.2)

    # Clean, elegant shoulder centerpiece + sleek thin celestial halo floating above shoulders (never blocks face!)
    join_parts([
        add_sphere("ShoulderGem", 0.36, (0, 0.22, 0.25), m_cyan, (0.95, 0.55, 1.25)),
        add_torus("GemBezel", 0.42, 0.08, (0, 0.20, 0.25), m_gold, maj_seg=18, min_seg=8, rot=(math.pi * 0.5, 0, 0)),
        # Sleek thin angelic golden halo floating gracefully behind/above the back!
        add_torus("SacredHalo", 1.35, 0.075, (0, 0.65, 2.35), m_gbright, maj_seg=32, min_seg=10, rot=(math.radians(78), 0, 0)),
    ], "Wing_Center")

    # Grand Majestic Sweeping Angel Wing (15 overlapping primary flight feathers + 13 mid + 13 golden coverts + wrist alula!)
    r_parts = build_anatomical_feathered_right_wing(
        span=7.1, rise=2.85, sweep_y=1.95,
        m_arm=m_gdeep,
        m_primary=m_white,
        m_edge=m_gbright,
        m_mid=m_pearl,
        m_covert=m_gold,
        m_alula=m_gbright,
        num_primaries=15,
        num_mids=13,
        num_coverts=13,
        primary_len_scale=1.16,
    )
    # Extra lush inner golden-trimmed lower plumage right near the lower back for seamless full silhouette!
    for li in range(4):
        u = 0.04 + li * 0.06
        rx, ry, rz = eval_wing_arch(u, 6.2, 2.4, 1.6)
        r_parts.extend(add_feather_blade(
            f"InnerPlume_{li}",
            (rx - 0.15, ry + 0.18, rz - 0.32),
            (0.0, 78.0 - li * 5.0, -14.0),
            2.15 + li * 0.25, 0.62, 0.12,
            curve_back=0.35, curve_down=-0.35,
            mat_main=m_white, mat_edge=m_gbright, edge_scale=0.55,
        ))
    wr = join_parts(r_parts, "Wing_Right")
    mirror_right_to_left(wr, "Wing_Left")
    export_fbx("Wing_T8_SayapDewa")


if __name__ == "__main__":
    build_wing_t2()
    build_wing_t3()
    build_wing_t4()
    build_wing_t5()
    build_wing_t6()
    build_wing_t7()
    build_wing_t8()
    print("[DONE] All 7 Pro Anatomical Feathered Wings sculpted & exported!")
