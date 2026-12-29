#!/usr/bin/env python3
"""
Blender Python (bpy) 3D Environment & Background Asset Generator — "BOING! Bed to Space"
Run with:
    /home/pramudyanuar/.local/opt/blender/blender --background --python tools/generate_3d_env_blender.py

Generates all 11 Stylized Glossy Low-Poly Cartoon Environment & Background .FBX models:
  1. Env_BedroomStarter.fbx    (0m-30m cozy cutaway room + broken roof hole)
  2. Env_Townhouse.fbx         (Ground Park 3-story stylized brick townhouse)
  3. Env_CloudFluffy.fbx       (100m-1,000m chunky 3D cloud)
  4. Env_HotAirBalloon.fbx     (100m-1,000m colorful hot air balloon)
  5. Env_FloatingIsland.fbx    (100m-1,500m floating sky island + crystal)
  6. Env_MiniPlane.fbx         (500m-10,000m cartoon plane + separate propeller)
  7. Env_Satellite.fbx         (2,500m-10,000m gold weather satellite)
  8. Env_Asteroid.fbx          (10,000m-50,000m low-poly cratered asteroid)
  9. Env_CrescentMoon.fbx      (10,000m-50,000m glowing cartoon moon)
 10. Env_RingedPlanet.fbx      (50,000m+ stylized cosmic ringed planet)
 11. Env_TrueEndingPortal.fbx  (50,000m+ giant galaxy portal ring)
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


def make_mat(name: str, hex_color: str, roughness: float = 0.45, metallic: float = 0.0, emission: float = 0.0):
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


def apply_bevel(obj, width: float = 0.12, segments: int = 2) -> None:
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
    if smooth:
        set_smooth(res)
    return res


def add_box(name: str, size: tuple[float, float, float], loc: tuple[float, float, float], mat, bevel: float = 0.12, rot=(0, 0, 0)):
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


def add_sphere(name: str, radius: float, loc: tuple[float, float, float], mat, scale=(1, 1, 1), segs: int = 16, rings: int = 10):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=rings, radius=radius, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(scale=True)
    obj.data.materials.append(mat)
    return obj


def add_torus(name: str, maj_r: float, min_r: float, loc: tuple[float, float, float], mat, maj_seg: int = 28, min_seg: int = 10, rot=(0, 0, 0)):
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
# 1. ENV_BEDROOMSTARTER (Cutaway Cozy Bedroom + Broken Roof Ring!)
# =============================================================================
def build_env_bedroom():
    clear_scene()
    m_wood = make_mat("HoneyWood", "#D99B52", 0.52)
    m_wall = make_mat("WarmCream", "#FFF5E4", 0.55)
    m_trim = make_mat("WoodDark", "#8B5A2B", 0.55)
    m_sky = make_mat("WindowSky", "#78C7FF", 0.2, emission=1.2)
    m_red = make_mat("PosterRed", "#FF5757", 0.45)
    m_gold = make_mat("LampGold", "#FFB830", 0.3, emission=0.8)
    m_blue = make_mat("RugBlue", "#4DA6FF", 0.65)

    parts = [
        # Cozy Honey-Wood Floor + Framed Carpet Rug + Corner Toy Box
        add_box("Floor", (26.0, 26.0, 1.0), (0, 0, 0.5), m_wood, 0.16),
        add_cyl("RugOuter", 8.2, 0.16, (0, 0, 1.04), m_gold, verts=28),
        add_cyl("RugInner", 7.4, 0.20, (0, 0, 1.06), m_blue, verts=28),
        # Warm Cream Walls with Honey-Wood Crown & Baseboard Molding (front -Y open for camera!)
        add_box("BackWall", (26.0, 1.3, 16.0), (0, 12.5, 8.5), m_wall, 0.16),
        add_box("LeftWall", (1.3, 26.0, 16.0), (-12.5, 0, 8.5), m_wall, 0.16),
        add_box("RightWall", (1.3, 26.0, 16.0), (12.5, 0, 8.5), m_wall, 0.16),
        add_box("TrimBack", (25.2, 0.5, 1.3), (0, 11.75, 1.65), m_trim, 0.10),
        add_box("TrimLeft", (0.5, 25.2, 1.3), (-11.75, 0, 1.65), m_trim, 0.10),
        add_box("TrimRight", (0.5, 25.2, 1.3), (11.75, 0, 1.65), m_trim, 0.10),
        add_box("CrownBack", (25.4, 0.7, 0.9), (0, 11.7, 15.8), m_trim, 0.10),
        # Detailed Window on Back Wall with Curtains & Curtain Rod!
        add_box("WinFrame", (7.8, 0.8, 6.4), (-4.5, 11.75, 9.5), m_trim, 0.14),
        add_box("WinGlass", (6.6, 0.4, 5.2), (-4.5, 11.6, 9.5), m_sky, 0.05),
        add_box("WinCrossV", (0.38, 0.65, 5.4), (-4.5, 11.5, 9.5), m_trim, 0.05),
        add_box("WinCrossH", (6.8, 0.65, 0.38), (-4.5, 11.5, 9.5), m_trim, 0.05),
        add_cyl("CurtainRod", 0.22, 9.8, (-4.5, 11.2, 13.0), m_gold, verts=12, rot=(0, math.pi / 2, 0)),
        add_box("CurtainL", (1.35, 0.65, 7.2), (-8.4, 11.35, 9.4), m_red, 0.22),
        add_box("CurtainR", (1.35, 0.65, 7.2), (-0.6, 11.35, 9.4), m_red, 0.22),
        # Framed Space Poster on Back Wall
        add_box("PosterFrame", (4.8, 0.42, 6.2), (5.8, 11.75, 9.5), m_trim, 0.10),
        add_box("PosterArt", (4.0, 0.28, 5.4), (5.8, 11.6, 9.5), m_blue, 0.05),
        add_sphere("PosterPlanet", 1.15, (5.8, 11.38, 9.6), m_gold, (1.0, 0.28, 1.0), segs=14, rings=8),
        # Cozy Bookshelf on Left Wall
        add_box("ShelfBody", (2.6, 7.8, 9.8), (-10.7, 4.0, 5.9), m_trim, 0.14),
        add_box("BookRow1", (1.6, 6.2, 1.4), (-10.2, 4.0, 3.5), m_red, 0.08),
        add_box("BookRow2", (1.6, 6.2, 1.4), (-10.2, 4.0, 6.2), m_blue, 0.08),
        add_box("BookRow3", (1.6, 6.2, 1.4), (-10.2, 4.0, 8.9), m_gold, 0.08),
        # Nightstand + Glowing Warm Lamp on Right Wall
        add_box("Nightstand", (3.4, 3.8, 3.4), (10.1, 7.0, 2.7), m_wood, 0.14),
        add_box("Drawer", (0.4, 2.8, 1.1), (8.4, 7.0, 3.2), m_trim, 0.06),
        add_cyl("LampStem", 0.35, 1.7, (10.1, 7.0, 5.1), m_trim, verts=12),
        add_cone("LampShade", 1.55, 0.75, 1.65, (10.1, 7.0, 6.4), m_gold, verts=16),
        # Chunky Broken Roof Perimeter with Overhang Eaves (leaves 14x14 hole in center!)
        add_box("RoofBack", (28.0, 7.0, 1.5), (0, 10.2, 16.9), m_trim, 0.18),
        add_box("RoofFront", (28.0, 6.0, 1.5), (0, -10.6, 16.9), m_trim, 0.18),
        add_box("RoofLeft", (7.0, 15.0, 1.5), (-10.2, 0, 16.9), m_trim, 0.18),
        add_box("RoofRight", (7.0, 15.0, 1.5), (10.2, 0, 16.9), m_trim, 0.18),
    ]
    # Broken jagged plank shards sticking into the hole
    for i, (px, py, rotz) in enumerate([(-6.2, 5.2, 0.35), (6.0, 4.8, -0.4), (-5.8, -5.5, -0.3), (6.2, -5.0, 0.45)]):
        parts.append(add_box(f"Shard_{i}", (3.4, 1.1, 0.35), (px, py, 16.9), m_wood, 0.06, rot=(0.15, -0.1, rotz)))

    join_objects(parts, "Env_BedroomStarter", pivot=(0, 0, 0))
    export_fbx("Env_BedroomStarter")


# =============================================================================
# 2. ENV_TOWNHOUSE (Scarlet Skips Park 3-Story Cartoon Brick Townhouse!)
# =============================================================================
def build_env_townhouse():
    clear_scene()
    m_brick = make_mat("WarmBrick", "#C85A44", 0.58)
    m_roof = make_mat("SlateRoof", "#2A2E45", 0.5)
    m_trim = make_mat("CreamTrim", "#FFF5E4", 0.48)
    m_glass = make_mat("WarmWindow", "#FFE596", 0.2, emission=1.1)
    m_door = make_mat("DoorBlue", "#4DA6FF", 0.42)
    m_stone = make_mat("StoopStone", "#B8BEC8", 0.65)

    parts = [
        # Main 3-story chunky brick body (22x16x26 studs)
        add_box("Body", (22.0, 16.0, 24.0), (0, 0, 12.0), m_brick, 0.25),
        # Stone foundation & front steps
        add_box("Foundation", (23.0, 17.0, 2.2), (0, 0, 1.1), m_stone, 0.18),
        add_box("Steps", (6.2, 3.6, 1.4), (0, -9.8, 0.7), m_stone, 0.12),
        # Cornice roof trim & pitched roof cap
        add_box("Cornice", (23.6, 17.6, 1.6), (0, 0, 24.4), m_trim, 0.2),
        add_box("RoofCap", (22.6, 16.6, 3.2), (0, 0, 26.4), m_roof, 0.35),
        add_box("Chimney", (2.8, 2.8, 5.2), (7.0, 3.5, 29.0), m_brick, 0.15),
        # Front door
        add_box("DoorFrame", (4.4, 0.8, 6.8), (0, -8.1, 4.6), m_trim, 0.12),
        add_box("DoorLeaf", (3.6, 0.5, 6.2), (0, -8.25, 4.4), m_door, 0.08),
    ]
    # 3 floors of glowing cartoon windows across front & sides
    for floor_z in (6.5, 13.5, 20.0):
        for wx in (-6.5, 0.0, 6.5):
            if floor_z < 8.0 and wx == 0.0:
                continue  # skip door spot
            parts.append(add_box("WinFrame", (3.8, 0.8, 4.2), (wx, -8.1, floor_z), m_trim, 0.1))
            parts.append(add_box("WinGlass", (3.0, 0.4, 3.4), (wx, -8.25, floor_z), m_glass, 0.05))

    join_objects(parts, "Env_Townhouse", pivot=(0, 0, 0))
    export_fbx("Env_Townhouse")


# =============================================================================
# 3. ENV_CLOUDFLUFFY (Chunky Glossy 3D Cloud Cluster)
# =============================================================================
def build_env_cloud():
    clear_scene()
    m_cloud = make_mat("CloudCream", "#FFFDF7", 0.5)
    m_shade = make_mat("CloudPastel", "#D4EAFF", 0.52)

    puffs = [
        add_sphere("Center", 4.2, (0, 0, 2.6), m_cloud, (1.25, 1.0, 0.85), segs=16, rings=10),
        add_sphere("PuffL", 3.2, (-4.2, 0.4, 1.8), m_cloud, (1.15, 0.95, 0.8), segs=14, rings=9),
        add_sphere("PuffR", 3.4, (4.3, -0.3, 1.9), m_cloud, (1.15, 0.95, 0.82), segs=14, rings=9),
        add_sphere("PuffTop", 3.0, (0.6, -0.5, 4.5), m_cloud, (1.1, 1.0, 0.85), segs=14, rings=9),
        add_sphere("PuffFront", 2.7, (-1.6, -2.5, 1.6), m_shade, (1.2, 0.9, 0.72), segs=12, rings=8),
        add_sphere("PuffBack", 2.8, (1.8, 2.4, 1.7), m_shade, (1.2, 0.9, 0.72), segs=12, rings=8),
    ]
    join_objects(puffs, "Env_CloudFluffy", pivot=(0, 0, 2.2))
    export_fbx("Env_CloudFluffy")


# =============================================================================
# 4. ENV_HOTAIRBALLOON (Colorful Cartoon Hot Air Balloon)
# =============================================================================
def build_env_balloon():
    clear_scene()
    m_red = make_mat("CoralRed", "#FF5757", 0.38)
    m_gold = make_mat("WarmGold", "#FFB830", 0.35)
    m_sky = make_mat("SkyBlue", "#4DA6FF", 0.38)
    m_wood = make_mat("BasketWood", "#B87A42", 0.62)
    m_rope = make_mat("RopeCream", "#E8D5B7", 0.65)

    parts = [
        add_sphere("Envelope", 5.2, (0, 0, 9.5), m_red, (1.0, 1.0, 1.22), segs=20, rings=12),
        add_torus("BandTop", 4.5, 0.55, (0, 0, 12.2), m_gold, maj_seg=20, min_seg=8),
        add_torus("BandMid", 5.25, 0.62, (0, 0, 9.5), m_sky, maj_seg=20, min_seg=8),
        add_torus("BandBot", 4.1, 0.5, (0, 0, 6.6), m_gold, maj_seg=20, min_seg=8),
        add_cone("Neck", 2.4, 1.4, 2.2, (0, 0, 4.4), m_red, verts=16),
        add_box("Basket", (2.8, 2.8, 2.2), (0, 0, 1.1), m_wood, 0.2),
        add_box("BasketRim", (3.1, 3.1, 0.4), (0, 0, 2.2), m_gold, 0.08),
    ]
    for sx in (-1.1, 1.1):
        for sy in (-1.1, 1.1):
            parts.append(add_cyl("Rope", 0.09, 2.4, (sx, sy, 3.2), m_rope, verts=8))

    join_objects(parts, "Env_HotAirBalloon", pivot=(0, 0, 6.5))
    export_fbx("Env_HotAirBalloon")


# =============================================================================
# 5. ENV_FLOATINGISLAND (Sky Island + Grass Cap + Mini Tree + Glowing Crystal)
# =============================================================================
def build_env_floating_island():
    clear_scene()
    m_rock = make_mat("IslandRock", "#8C7666", 0.68)
    m_grass = make_mat("CartoonGrass", "#62C755", 0.52)
    m_trunk = make_mat("MiniTrunk", "#8B5A2B", 0.62)
    m_leaf = make_mat("MiniLeaf", "#38D96C", 0.45)
    m_crystal = make_mat("CyanCrystal", "#53F6C8", 0.18, emission=2.0)

    parts = [
        # Tapered rocky underside
        add_cone("RockCone", 0.8, 7.2, 9.5, (0, 0, -4.75), m_rock, verts=10),
        add_cone("RockSide1", 0.5, 3.4, 5.5, (-4.2, 2.0, -3.5), m_rock, verts=8),
        add_cone("RockSide2", 0.5, 3.0, 5.0, (4.4, -1.8, -3.2), m_rock, verts=8),
        # Lush beveled grass cap
        add_cyl("GrassCap", 7.6, 1.8, (0, 0, 0.6), m_grass, verts=14),
        # Mini stylized tree
        add_cyl("Trunk", 0.55, 3.8, (-2.8, 1.5, 3.1), m_trunk, verts=10),
        add_sphere("LeafMain", 2.2, (-2.8, 1.5, 5.6), m_leaf, (1.1, 1.1, 0.9), segs=12, rings=8),
        add_sphere("LeafSub", 1.5, (-1.6, 2.2, 4.9), m_leaf, (1.0, 1.0, 0.85), segs=10, rings=7),
        # Glowing cyan crystals
        add_cone("Crystal1", 0.9, 0.0, 3.8, (3.0, -1.2, 3.2), m_crystal, verts=6, rot=(0.18, -0.15, 0)),
        add_cone("Crystal2", 0.6, 0.0, 2.5, (4.1, -0.4, 2.5), m_crystal, verts=6, rot=(-0.2, 0.25, 0.4)),
    ]
    join_objects(parts, "Env_FloatingIsland", pivot=(0, 0, 0))
    export_fbx("Env_FloatingIsland")


# =============================================================================
# 6. ENV_MINIPLANE (Chunky Cartoon Propeller Plane — 2 Sub-Meshes: Body + Prop)
# =============================================================================
def build_env_mini_plane():
    clear_scene()
    m_cream = make_mat("PlaneCream", "#FFF5E4", 0.35)
    m_red = make_mat("CoralRed", "#FF5757", 0.35)
    m_gold = make_mat("WarmGold", "#FFB830", 0.28, metallic=0.6)
    m_glass = make_mat("CockpitGlass", "#7CF4FF", 0.15)
    m_dark = make_mat("WheelDark", "#1E1B3A", 0.6)

    body_parts = [
        # Chunky fuselage (facing -Y in Blender -> -Z forward in Roblox!)
        add_sphere("Fuselage", 2.2, (0, 0, 0), m_cream, (0.9, 2.1, 0.9), segs=16, rings=10),
        add_cyl("NoseCowling", 1.55, 1.2, (0, -4.1, 0), m_red, verts=16, rot=(math.pi / 2, 0, 0)),
        # Main wings & wingtips
        add_box("MainWing", (11.5, 2.6, 0.55), (0, -0.6, -0.2), m_red, 0.18),
        add_box("WingTipL", (1.2, 2.5, 0.58), (-5.8, -0.6, -0.2), m_gold, 0.14),
        add_box("WingTipR", (1.2, 2.5, 0.58), (5.8, -0.6, -0.2), m_gold, 0.14),
        # Tail stabilizer & fin
        add_box("TailH", (4.6, 1.4, 0.4), (0, 4.0, 0.2), m_red, 0.12),
        add_box("TailV", (0.45, 1.8, 2.6), (0, 4.0, 1.4), m_red, 0.12),
        # Canopy bubble
        add_sphere("Canopy", 1.25, (0, -0.2, 1.55), m_glass, (0.85, 1.25, 0.85), segs=14, rings=8),
        # Landing wheels
        add_cyl("WheelL", 0.65, 0.45, (-1.6, -1.6, -2.0), m_dark, verts=12, rot=(0, math.pi / 2, 0)),
        add_cyl("WheelR", 0.65, 0.45, (1.6, -1.6, -2.0), m_dark, verts=12, rot=(0, math.pi / 2, 0)),
    ]
    join_objects(body_parts, "Env_MiniPlane_Body", pivot=(0, 0, 0))

    prop_parts = [
        add_sphere("Hub", 0.55, (0, -4.85, 0), m_gold, segs=12, rings=8),
        add_box("BladeV", (0.42, 0.16, 3.8), (0, -4.85, 0), m_gold, 0.06),
        add_box("BladeH", (3.8, 0.16, 0.42), (0, -4.85, 0), m_gold, 0.06),
    ]
    join_objects(prop_parts, "Env_MiniPlane_Prop", pivot=(0, -4.85, 0))
    export_fbx("Env_MiniPlane")


# =============================================================================
# 7. ENV_SATELLITE (Gold Weather Satellite + Blue Solar Wings)
# =============================================================================
def build_env_satellite():
    clear_scene()
    m_gold = make_mat("FoilGold", "#FFB830", 0.25, metallic=0.8)
    m_solar = make_mat("SolarBlue", "#2866CC", 0.22, metallic=0.4)
    m_frame = make_mat("SilverFrame", "#DCE6F2", 0.35, metallic=0.6)
    m_cyan = make_mat("BeaconCyan", "#7CF4FF", 0.15, emission=2.5)

    parts = [
        add_cyl("Core", 1.8, 3.8, (0, 0, 0), m_gold, verts=12),
        add_cyl("Dish", 1.5, 0.35, (0, -2.1, 0), m_frame, verts=16, rot=(math.pi / 2, 0, 0)),
        add_sphere("Beacon", 0.45, (0, 0, 2.3), m_cyan, segs=12, rings=8),
        add_cyl("Boom", 0.22, 11.5, (0, 0, 0), m_frame, verts=8, rot=(0, math.pi / 2, 0)),
        add_box("SolarL", (4.6, 2.6, 0.25), (-4.6, 0, 0), m_solar, 0.06),
        add_box("SolarR", (4.6, 2.6, 0.25), (4.6, 0, 0), m_solar, 0.06),
    ]
    join_objects(parts, "Env_Satellite", pivot=(0, 0, 0))
    export_fbx("Env_Satellite")


# =============================================================================
# 8. ENV_ASTEROID (Low-Poly Stylized Space Asteroid)
# =============================================================================
def build_env_asteroid():
    clear_scene()
    m_rock = make_mat("SpaceRock", "#5C5873", 0.72)
    m_crater = make_mat("CraterDark", "#3C3852", 0.78)

    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=3.5, location=(0, 0, 0))
    rock = bpy.context.active_object
    rock.name = "RockMain"
    for i, v in enumerate(rock.data.vertices):
        bump = 0.85 + 0.28 * math.sin(v.co.x * 1.4 + v.co.y * 1.7 + v.co.z * 1.1)
        v.co *= bump
    rock.data.materials.append(m_rock)

    parts = [
        rock,
        add_torus("Crater1", 1.1, 0.25, (2.2, -1.6, 1.2), m_crater, maj_seg=12, min_seg=6, rot=(0.6, 0.9, 0)),
        add_torus("Crater2", 0.85, 0.22, (-2.0, -1.5, -1.3), m_crater, maj_seg=12, min_seg=6, rot=(-0.7, -0.8, 0)),
    ]
    join_objects(parts, "Env_Asteroid", pivot=(0, 0, 0), smooth=False)
    export_fbx("Env_Asteroid")


# =============================================================================
# 9. ENV_CRESCENTMOON (Glowing Cartoon Crescent Moon Landmark)
# =============================================================================
def build_env_crescent_moon():
    clear_scene()
    m_moon = make_mat("MoonGlow", "#FFEFA8", 0.42, emission=0.85)
    m_crater = make_mat("MoonCrater", "#E5C870", 0.55)

    # Build thick cartoon crescent by arranging overlapping smooth spheres along an arc!
    parts = []
    num_pts = 11
    for i in range(num_pts):
        t = i / (num_pts - 1)
        ang = math.radians(-115 + t * 230)
        rad = 11.0
        # Thickest in the middle, tapered at the tips
        thickness = 1.1 + 3.4 * math.sin(t * math.pi)
        px = math.cos(ang) * rad
        pz = math.sin(ang) * rad
        parts.append(add_sphere(f"Arc_{i}", thickness, (px, 0, pz), m_moon, (1.0, 0.72, 1.0), segs=14, rings=9))

    # Decorative craters on the crescent
    parts.append(add_cyl("CraterA", 1.6, 0.6, (10.5, -2.8, 2.2), m_crater, verts=14, rot=(math.pi / 2, 0, 0)))
    parts.append(add_cyl("CraterB", 1.1, 0.6, (9.8, -2.5, -3.5), m_crater, verts=12, rot=(math.pi / 2, 0, 0)))

    join_objects(parts, "Env_CrescentMoon", pivot=(0, 0, 0))
    export_fbx("Env_CrescentMoon")


# =============================================================================
# 10. ENV_RINGEDPLANET (Cosmic Purple-Magenta Ringed Planet)
# =============================================================================
def build_env_ringed_planet():
    clear_scene()
    m_planet = make_mat("CosmicPlanet", "#8A2BE2", 0.35, emission=0.35)
    m_band = make_mat("PlanetPink", "#FF4FD8", 0.32, emission=0.45)
    m_ring = make_mat("RingGold", "#FFD75E", 0.25, emission=1.1)
    m_ring2 = make_mat("RingCyan", "#7CF4FF", 0.25, emission=1.3)

    parts = [
        add_sphere("PlanetCore", 8.5, (0, 0, 0), m_planet, segs=22, rings=14),
        add_torus("EquatorBand", 8.45, 0.65, (0, 0, 0.5), m_band, maj_seg=24, min_seg=8, rot=(0.25, 0.15, 0)),
        add_torus("OuterRing", 15.0, 1.15, (0, 0, 0), m_ring, maj_seg=32, min_seg=8, rot=(0.42, 0.22, 0)),
        add_torus("InnerRing", 12.2, 0.55, (0, 0, 0), m_ring2, maj_seg=28, min_seg=8, rot=(0.42, 0.22, 0)),
    ]
    join_objects(parts, "Env_RingedPlanet", pivot=(0, 0, 0))
    export_fbx("Env_RingedPlanet")


# =============================================================================
# 11. ENV_TRUEENDINGPORTAL (Giant 40x40 Galaxy Portal Ring at 50,000m!)
# =============================================================================
def build_env_true_ending_portal():
    clear_scene()
    m_dark = make_mat("PortalFrame", "#1E1B3A", 0.28, metallic=0.75)
    m_purple = make_mat("PortalPurple", "#7C4DFF", 0.18, emission=2.6)
    m_pink = make_mat("PortalMagenta", "#FF4FD8", 0.18, emission=2.8)
    m_gold = make_mat("PortalGold", "#FFD75E", 0.22, metallic=0.6, emission=1.5)

    parts = [
        # Horizontal 40-stud ring (player flies straight UP through the center!)
        add_torus("OuterFrame", 20.0, 2.2, (0, 0, 0), m_dark, maj_seg=32, min_seg=10),
        add_torus("NeonRing1", 17.6, 0.85, (0, 0, 0.4), m_purple, maj_seg=32, min_seg=8),
        add_torus("NeonRing2", 16.0, 0.55, (0, 0, -0.4), m_pink, maj_seg=32, min_seg=8),
    ]
    for i in range(8):
        ang = i * (math.pi / 4)
        px, py = math.cos(ang) * 20.5, math.sin(ang) * 20.5
        parts.append(add_cone(f"Crown_{i}", 1.8, 0.0, 4.8, (px, py, 3.2), m_gold, verts=6))

    join_objects(parts, "Env_TrueEndingPortal", pivot=(0, 0, 0))
    export_fbx("Env_TrueEndingPortal")


if __name__ == "__main__":
    build_env_bedroom()
    build_env_townhouse()
    build_env_cloud()
    build_env_balloon()
    build_env_floating_island()
    build_env_mini_plane()
    build_env_satellite()
    build_env_asteroid()
    build_env_crescent_moon()
    build_env_ringed_planet()
    build_env_true_ending_portal()
    print("ALL 11 3D ENVIRONMENT & BG .FBX MODELS GENERATED IN:", OUT_DIR)
