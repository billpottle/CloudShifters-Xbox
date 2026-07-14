"""Build the first Blender-authored Cloud Shifters character vertical slice.

Run with Blender 4.5 LTS or newer:
  blender --background --factory-startup --python tools/blender/build_cloud_shifter_hero.py

The script intentionally keeps the source deterministic. It creates a rigged,
single-mesh stylized hero, a studio preview, a reusable .blend source file, and
a Godot-ready .glb export.
"""

from __future__ import annotations

import json
import math
from pathlib import Path

import bpy
from mathutils import Matrix, Vector


ROOT = Path(__file__).resolve().parents[2]
OUTPUT_DIR = ROOT / "game" / "assets" / "art" / "blender"
SOURCE_DIR = ROOT / "art_source" / "blender"
BLEND_PATH = SOURCE_DIR / "cloud_shifter_hero.blend"
GLB_PATH = OUTPUT_DIR / "cloud_shifter_hero.glb"
PREVIEW_PATH = OUTPUT_DIR / "cloud_shifter_hero_preview.png"

HERO_PARTS: list[bpy.types.Object] = []


def reset_scene() -> None:
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for datablocks in (bpy.data.meshes, bpy.data.curves, bpy.data.armatures, bpy.data.materials):
        for datablock in list(datablocks):
            if datablock.users == 0:
                datablocks.remove(datablock)


def collection(name: str) -> bpy.types.Collection:
    value = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(value)
    return value


def move_to_collection(obj: bpy.types.Object, target: bpy.types.Collection) -> None:
    for source in list(obj.users_collection):
        source.objects.unlink(obj)
    target.objects.link(obj)


def material(
    name: str,
    color: tuple[float, float, float, float],
    *,
    metallic: float = 0.0,
    roughness: float = 0.48,
    emission: tuple[float, float, float, float] | None = None,
    emission_strength: float = 0.0,
) -> bpy.types.Material:
    value = bpy.data.materials.new(name)
    value.diffuse_color = color
    value.use_nodes = True
    bsdf = value.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = color
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if emission is not None:
        emission_input = bsdf.inputs.get("Emission Color") or bsdf.inputs.get("Emission")
        if emission_input is not None:
            emission_input.default_value = emission
        strength_input = bsdf.inputs.get("Emission Strength")
        if strength_input is not None:
            strength_input.default_value = emission_strength
    return value


def finish_part(
    obj: bpy.types.Object,
    mat: bpy.types.Material,
    bone: str,
    hero_collection: bpy.types.Collection,
) -> bpy.types.Object:
    move_to_collection(obj, hero_collection)
    obj.data.materials.append(mat)
    for polygon in obj.data.polygons:
        polygon.use_smooth = True
    group = obj.vertex_groups.new(name=bone)
    group.add(list(range(len(obj.data.vertices))), 1.0, "REPLACE")
    HERO_PARTS.append(obj)
    return obj


def add_ellipsoid(
    name: str,
    location: tuple[float, float, float],
    scale: tuple[float, float, float],
    mat: bpy.types.Material,
    bone: str,
    hero_collection: bpy.types.Collection,
    *,
    subdivisions: int = 2,
    rotation: tuple[float, float, float] = (0.0, 0.0, 0.0),
) -> bpy.types.Object:
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=subdivisions, radius=1.0, location=location)
    obj = bpy.context.object
    obj.name = name
    obj.scale = scale
    obj.rotation_euler = rotation
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return finish_part(obj, mat, bone, hero_collection)


def add_tapered_segment(
    name: str,
    start: tuple[float, float, float],
    end: tuple[float, float, float],
    start_radius: float,
    end_radius: float,
    mat: bpy.types.Material,
    bone: str,
    hero_collection: bpy.types.Collection,
    *,
    vertices: int = 16,
    bevel: float = 0.07,
) -> bpy.types.Object:
    start_v = Vector(start)
    end_v = Vector(end)
    direction = end_v - start_v
    bpy.ops.mesh.primitive_cone_add(
        vertices=vertices,
        radius1=start_radius,
        radius2=end_radius,
        depth=direction.length,
        location=(start_v + end_v) * 0.5,
    )
    obj = bpy.context.object
    obj.name = name
    obj.rotation_euler = direction.to_track_quat("Z", "Y").to_euler()
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel > 0.0:
        modifier = obj.modifiers.new("Soft sculpted edges", "BEVEL")
        modifier.width = bevel
        modifier.segments = 3
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.modifier_apply(modifier=modifier.name)
    return finish_part(obj, mat, bone, hero_collection)


def add_beveled_cube(
    name: str,
    location: tuple[float, float, float],
    scale: tuple[float, float, float],
    mat: bpy.types.Material,
    bone: str,
    hero_collection: bpy.types.Collection,
    *,
    rotation: tuple[float, float, float] = (0.0, 0.0, 0.0),
    bevel: float = 0.12,
) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cube_add(location=location, rotation=rotation)
    obj = bpy.context.object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    modifier = obj.modifiers.new("Hand-shaped bevel", "BEVEL")
    modifier.width = bevel
    modifier.segments = 4
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=modifier.name)
    return finish_part(obj, mat, bone, hero_collection)


def add_torus(
    name: str,
    location: tuple[float, float, float],
    major_radius: float,
    minor_radius: float,
    mat: bpy.types.Material,
    bone: str,
    hero_collection: bpy.types.Collection,
    *,
    rotation: tuple[float, float, float] = (0.0, 0.0, 0.0),
) -> bpy.types.Object:
    bpy.ops.mesh.primitive_torus_add(
        major_radius=major_radius,
        minor_radius=minor_radius,
        major_segments=32,
        minor_segments=8,
        location=location,
        rotation=rotation,
    )
    obj = bpy.context.object
    obj.name = name
    return finish_part(obj, mat, bone, hero_collection)


def add_elliptical_torus(
    name: str,
    location: tuple[float, float, float],
    radius_x: float,
    radius_y: float,
    tube_radius: float,
    mat: bpy.types.Material,
    bone: str,
    hero_collection: bpy.types.Collection,
    *,
    major_segments: int = 32,
    minor_segments: int = 8,
) -> bpy.types.Object:
    """Create a fitted ring without the barrel shape of a circular torus."""
    vertices: list[tuple[float, float, float]] = []
    faces: list[tuple[int, ...]] = []
    for major in range(major_segments):
        angle = math.tau * major / major_segments
        cos_major = math.cos(angle)
        sin_major = math.sin(angle)
        for minor in range(minor_segments):
            tube_angle = math.tau * minor / minor_segments
            radial = math.cos(tube_angle) * tube_radius
            vertices.append(
                (
                    location[0] + (radius_x + radial) * cos_major,
                    location[1] + (radius_y + radial) * sin_major,
                    location[2] + math.sin(tube_angle) * tube_radius,
                )
            )
    for major in range(major_segments):
        next_major = (major + 1) % major_segments
        for minor in range(minor_segments):
            next_minor = (minor + 1) % minor_segments
            faces.append(
                (
                    major * minor_segments + minor,
                    next_major * minor_segments + minor,
                    next_major * minor_segments + next_minor,
                    major * minor_segments + next_minor,
                )
            )
    mesh_data = bpy.data.meshes.new(f"{name}_Mesh")
    mesh_data.from_pydata(vertices, [], faces)
    mesh_data.update()
    obj = bpy.data.objects.new(name, mesh_data)
    hero_collection.objects.link(obj)
    return finish_part(obj, mat, bone, hero_collection)


def add_profiled_body(
    name: str,
    rings: list[tuple[float, float, float]],
    mat: bpy.types.Material,
    bone: str,
    hero_collection: bpy.types.Collection,
    *,
    segments: int = 32,
) -> bpy.types.Object:
    """Create a shallow, tapered torso from elliptical width/depth profiles."""
    vertices: list[tuple[float, float, float]] = []
    faces: list[tuple[int, ...]] = []
    for z, radius_x, radius_y in rings:
        for segment in range(segments):
            angle = math.tau * segment / segments
            vertices.append((radius_x * math.cos(angle), radius_y * math.sin(angle), z))
    for ring_index in range(len(rings) - 1):
        for segment in range(segments):
            next_segment = (segment + 1) % segments
            lower = ring_index * segments + segment
            upper = (ring_index + 1) * segments + segment
            faces.append((lower, lower - segment + next_segment, upper - segment + next_segment, upper))
    bottom_center = len(vertices)
    vertices.append((0.0, 0.0, rings[0][0]))
    top_center = len(vertices)
    vertices.append((0.0, 0.0, rings[-1][0]))
    for segment in range(segments):
        next_segment = (segment + 1) % segments
        faces.append((bottom_center, next_segment, segment))
        top_start = (len(rings) - 1) * segments
        faces.append((top_center, top_start + segment, top_start + next_segment))
    mesh_data = bpy.data.meshes.new(f"{name}_Mesh")
    mesh_data.from_pydata(vertices, [], faces)
    mesh_data.update()
    obj = bpy.data.objects.new(name, mesh_data)
    hero_collection.objects.link(obj)
    bevel_modifier = obj.modifiers.new("Tailored edge softness", "BEVEL")
    bevel_modifier.width = 0.045
    bevel_modifier.segments = 3
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=bevel_modifier.name)
    return finish_part(obj, mat, bone, hero_collection)


def add_front_panel(
    name: str,
    points: list[tuple[float, float]],
    y: float,
    thickness: float,
    mat: bpy.types.Material,
    bone: str,
    hero_collection: bpy.types.Collection,
) -> bpy.types.Object:
    """Create a thin tailored clothing panel from front-view x/z points."""
    vertices = [(x, y - thickness, z) for x, z in points]
    vertices.extend((x, y + thickness, z) for x, z in points)
    point_count = len(points)
    faces: list[tuple[int, ...]] = [tuple(range(point_count)), tuple(range(point_count, point_count * 2))]
    for index in range(point_count):
        next_index = (index + 1) % point_count
        faces.append((index, next_index, point_count + next_index, point_count + index))
    mesh_data = bpy.data.meshes.new(f"{name}_Mesh")
    mesh_data.from_pydata(vertices, [], faces)
    mesh_data.update()
    obj = bpy.data.objects.new(name, mesh_data)
    hero_collection.objects.link(obj)
    bevel_modifier = obj.modifiers.new("Tailored panel edge", "BEVEL")
    bevel_modifier.width = 0.035
    bevel_modifier.segments = 3
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=bevel_modifier.name)
    return finish_part(obj, mat, bone, hero_collection)


def build_armature(hero_collection: bpy.types.Collection) -> bpy.types.Object:
    armature_data = bpy.data.armatures.new("CadenRig")
    armature = bpy.data.objects.new("CadenRig", armature_data)
    hero_collection.objects.link(armature)
    bpy.context.view_layer.objects.active = armature
    armature.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")

    bones: dict[str, bpy.types.EditBone] = {}

    def add_bone(
        name: str,
        head: tuple[float, float, float],
        tail: tuple[float, float, float],
        parent: str | None = None,
        connected: bool = False,
    ) -> None:
        bone = armature_data.edit_bones.new(name)
        bone.head = head
        bone.tail = tail
        if parent is not None:
            bone.parent = bones[parent]
            bone.use_connect = connected
        bones[name] = bone

    add_bone("root", (0.0, 0.0, 0.0), (0.0, 0.0, 0.35))
    add_bone("hips", (0.0, 0.0, 1.05), (0.0, 0.0, 1.48), "root")
    add_bone("spine", (0.0, 0.0, 1.48), (0.0, 0.0, 2.16), "hips", True)
    add_bone("chest", (0.0, 0.0, 2.16), (0.0, 0.0, 2.82), "spine", True)
    add_bone("neck", (0.0, 0.0, 2.82), (0.0, 0.0, 3.18), "chest", True)
    add_bone("head", (0.0, 0.0, 3.18), (0.0, 0.0, 3.92), "neck", True)

    for side, sign in (("L", 1.0), ("R", -1.0)):
        add_bone(f"upper_arm.{side}", (0.48 * sign, 0.0, 2.70), (0.71 * sign, -0.01, 2.24), "chest")
        add_bone(f"forearm.{side}", (0.71 * sign, -0.01, 2.24), (0.77 * sign, -0.08, 1.75), f"upper_arm.{side}", True)
        add_bone(f"hand.{side}", (0.77 * sign, -0.08, 1.75), (0.78 * sign, -0.16, 1.49), f"forearm.{side}", True)
        add_bone(f"upper_leg.{side}", (0.23 * sign, 0.0, 1.43), (0.26 * sign, 0.0, 0.83), "hips")
        add_bone(f"lower_leg.{side}", (0.26 * sign, 0.0, 0.83), (0.27 * sign, -0.02, 0.28), f"upper_leg.{side}", True)
        add_bone(f"foot.{side}", (0.27 * sign, -0.02, 0.28), (0.27 * sign, -0.40, 0.13), f"lower_leg.{side}", True)

    bpy.ops.object.mode_set(mode="OBJECT")
    armature.show_in_front = True
    armature.data.display_type = "OCTAHEDRAL"
    armature.select_set(False)
    return armature


def build_hero(hero_collection: bpy.types.Collection) -> tuple[bpy.types.Object, bpy.types.Object, bpy.types.Object, bpy.types.Object]:
    """Build Caden from the encyclopedia/HUD portrait silhouette language."""
    skin = material("Caden_Skin", (0.43, 0.145, 0.045, 1.0), roughness=0.58)
    skin_light = material("Caden_Skin_Highlight", (0.62, 0.25, 0.09, 1.0), roughness=0.55)
    hair = material("Caden_Hair_Black", (0.008, 0.012, 0.022, 1.0), roughness=0.32)
    eye_white = material("Caden_Eye_White", (0.77, 0.82, 0.83, 1.0), roughness=0.28)
    eye_dark = material("Caden_Eye_Slate", (0.055, 0.095, 0.12, 1.0), roughness=0.2)
    navy = material("Caden_Navy_Cloth", (0.018, 0.055, 0.13, 1.0), roughness=0.66)
    navy_edge = material("Caden_Navy_Edge", (0.04, 0.15, 0.27, 1.0), roughness=0.56)
    cream = material("Caden_Cream_Linen", (0.62, 0.60, 0.50, 1.0), roughness=0.76)
    leather = material("Caden_Leather", (0.13, 0.045, 0.018, 1.0), roughness=0.7)
    leather_edge = material("Caden_Leather_Edge", (0.32, 0.11, 0.035, 1.0), roughness=0.58)
    silver = material("Caden_Silver", (0.42, 0.49, 0.52, 1.0), metallic=0.84, roughness=0.24)
    medallion_dark = material("Caden_Medallion_Inlay", (0.035, 0.05, 0.065, 1.0), metallic=0.45, roughness=0.3)
    green_stone = material(
        "Caden_Green_Stone", (0.04, 0.45, 0.07, 1.0), metallic=0.08, roughness=0.16,
        emission=(0.04, 0.48, 0.08, 1.0), emission_strength=2.0,
    )
    blue_stone = material(
        "Caden_Blue_Stone", (0.02, 0.22, 0.55, 1.0), metallic=0.1, roughness=0.16,
        emission=(0.02, 0.28, 0.8, 1.0), emission_strength=1.8,
    )

    # A shallow V-shaped chest and narrow waist create Cadin's young, fit
    # silhouette. The old oval torso and circular belt made him look barrelled.
    add_profiled_body(
        "Cream fitted shirt",
        [
            (1.73, 0.31, 0.175),
            (1.88, 0.35, 0.190),
            (2.18, 0.39, 0.205),
            (2.50, 0.44, 0.220),
            (2.72, 0.48, 0.225),
            (2.82, 0.38, 0.195),
        ],
        cream,
        "chest",
        hero_collection,
    )
    add_front_panel("Navy vest L", [(-0.42, 1.93), (-0.30, 1.82), (-0.16, 1.96), (-0.12, 2.42), (-0.18, 2.69), (-0.41, 2.65)], -0.210, 0.024, navy, "chest", hero_collection)
    add_front_panel("Navy vest R", [(0.42, 1.93), (0.30, 1.82), (0.16, 1.96), (0.12, 2.42), (0.18, 2.69), (0.41, 2.65)], -0.210, 0.024, navy, "chest", hero_collection)
    for side, sign in (("L", -1.0), ("R", 1.0)):
        add_tapered_segment(f"Vest inner piping lower {side}", (0.16 * sign, -0.248, 1.96), (0.12 * sign, -0.248, 2.42), 0.015, 0.015, navy_edge, "chest", hero_collection, vertices=10, bevel=0.006)
        add_tapered_segment(f"Vest inner piping upper {side}", (0.12 * sign, -0.248, 2.42), (0.18 * sign, -0.248, 2.69), 0.015, 0.015, navy_edge, "chest", hero_collection, vertices=10, bevel=0.006)
    add_beveled_cube("Harness slash left", (-0.18, -0.260, 2.34), (0.052, 0.026, 0.57), leather_edge, "chest", hero_collection, rotation=(0.0, math.radians(-23), 0.0), bevel=0.032)
    add_beveled_cube("Harness slash right", (0.18, -0.262, 2.34), (0.046, 0.026, 0.52), leather, "chest", hero_collection, rotation=(0.0, math.radians(23), 0.0), bevel=0.030)
    add_ellipsoid("Leather shoulder L", (0.48, -0.005, 2.67), (0.205, 0.195, 0.125), leather, "upper_arm.L", hero_collection)
    add_ellipsoid("Leather shoulder R", (-0.48, -0.005, 2.67), (0.205, 0.195, 0.125), leather, "upper_arm.R", hero_collection)

    # Visible skin between the jaw and a split high collar keeps the head
    # physically connected while retaining the portrait's raised navy collar.
    add_tapered_segment("Visible neck", (0.0, 0.0, 2.86), (0.0, -0.006, 3.18), 0.130, 0.150, skin, "neck", hero_collection, vertices=24, bevel=0.032)
    add_beveled_cube("Raised collar L", (-0.145, 0.020, 2.94), (0.080, 0.110, 0.115), navy, "neck", hero_collection, rotation=(0.0, math.radians(-12), math.radians(-5)), bevel=0.055)
    add_beveled_cube("Raised collar R", (0.145, 0.020, 2.94), (0.080, 0.110, 0.115), navy, "neck", hero_collection, rotation=(0.0, math.radians(12), math.radians(5)), bevel=0.055)
    add_beveled_cube("Back collar", (0.0, 0.100, 2.97), (0.205, 0.045, 0.120), navy, "neck", hero_collection, bevel=0.050)
    add_beveled_cube("Cream collar L", (-0.078, -0.094, 2.90), (0.044, 0.020, 0.095), cream, "neck", hero_collection, rotation=(0.0, math.radians(-20), math.radians(-8)), bevel=0.020)
    add_beveled_cube("Cream collar R", (0.078, -0.094, 2.90), (0.044, 0.020, 0.095), cream, "neck", hero_collection, rotation=(0.0, math.radians(20), math.radians(8)), bevel=0.020)
    add_beveled_cube("Left coat tail", (0.19, 0.095, 1.67), (0.145, 0.050, 0.45), navy, "hips", hero_collection, rotation=(math.radians(-7), 0.0, math.radians(-4)), bevel=0.08)
    add_beveled_cube("Right coat tail", (-0.19, 0.095, 1.67), (0.145, 0.050, 0.45), navy, "hips", hero_collection, rotation=(math.radians(-7), 0.0, math.radians(4)), bevel=0.08)

    add_elliptical_torus("Leather belt", (0.0, 0.0, 1.75), 0.345, 0.205, 0.045, leather, "hips", hero_collection)
    add_beveled_cube("Silver belt buckle", (0.0, -0.224, 1.75), (0.075, 0.025, 0.065), silver, "hips", hero_collection, bevel=0.025)

    # Encyclopedia medallion: silver circular housing with two green stones and
    # the blue lower stone, instead of the previous oversized cyan brooch.
    add_ellipsoid("Medallion dark center", (0.0, -0.285, 2.40), (0.130, 0.020, 0.150), medallion_dark, "chest", hero_collection, subdivisions=3)
    add_torus("Medallion silver bezel", (0.0, -0.280, 2.40), 0.148, 0.026, silver, "chest", hero_collection, rotation=(math.radians(90), 0.0, 0.0))
    add_ellipsoid("Medallion green L", (-0.056, -0.308, 2.425), (0.029, 0.014, 0.034), green_stone, "chest", hero_collection)
    add_ellipsoid("Medallion green R", (0.056, -0.308, 2.425), (0.029, 0.014, 0.034), green_stone, "chest", hero_collection)
    add_ellipsoid("Medallion blue", (0.0, -0.308, 2.335), (0.029, 0.014, 0.033), blue_stone, "chest", hero_collection)

    # Narrower young-adult face, slate eyes, strong brows, and layered swept
    # locks. The overlap reads as tousled hair rather than a plastic helmet.
    add_profiled_body(
        "Sculpted young face",
        [
            (3.10, 0.145, 0.145),
            (3.17, 0.195, 0.188),
            (3.30, 0.235, 0.215),
            (3.43, 0.268, 0.232),
            (3.56, 0.255, 0.218),
            (3.66, 0.205, 0.180),
        ],
        skin_light,
        "head",
        hero_collection,
        segments=40,
    )
    add_ellipsoid("Hair crown", (0.0, 0.055, 3.57), (0.260, 0.215, 0.175), hair, "head", hero_collection, subdivisions=3)
    hair_locks = [
        (-0.21, -0.15, 3.63, 0.105, 0.052, 0.155, -10, -62, 14),
        (-0.10, -0.18, 3.68, 0.105, 0.050, 0.165, -9, -56, 8),
        (0.02, -0.18, 3.70, 0.100, 0.048, 0.155, -8, -49, 1),
        (0.14, -0.16, 3.67, 0.095, 0.050, 0.150, -8, -41, -7),
        (0.23, -0.11, 3.62, 0.085, 0.055, 0.140, -8, -31, -15),
        (-0.27, -0.06, 3.54, 0.072, 0.058, 0.150, -7, -66, 20),
        (0.26, -0.04, 3.54, 0.070, 0.058, 0.145, -8, -35, -18),
        (-0.17, 0.12, 3.68, 0.085, 0.065, 0.155, 16, -48, 14),
        (0.00, 0.14, 3.70, 0.085, 0.065, 0.155, 18, -31, 2),
        (0.18, 0.12, 3.66, 0.080, 0.064, 0.145, 17, -18, -12),
    ]
    for index, lock in enumerate(hair_locks):
        x, y, z, sx, sy, sz, rx, ry, rz = lock
        add_ellipsoid(
            f"Swept hair lock {index:02d}", (x, y, z), (sx, sy, sz), hair, "head", hero_collection,
            rotation=(math.radians(rx), math.radians(ry), math.radians(rz)),
        )
    hair_spikes = [
        ((-0.20, 0.04, 3.67), (-0.34, 0.03, 3.74), 0.070),
        ((-0.12, 0.08, 3.70), (-0.20, 0.09, 3.84), 0.072),
        ((-0.02, 0.08, 3.72), (0.01, 0.08, 3.87), 0.072),
        ((0.10, 0.08, 3.70), (0.18, 0.08, 3.84), 0.070),
        ((0.19, 0.03, 3.66), (0.33, 0.02, 3.75), 0.068),
        ((-0.25, 0.08, 3.58), (-0.36, 0.10, 3.62), 0.064),
        ((0.24, 0.09, 3.58), (0.35, 0.12, 3.64), 0.062),
        ((-0.18, -0.10, 3.68), (-0.27, -0.21, 3.73), 0.062),
        ((-0.04, -0.14, 3.72), (-0.09, -0.24, 3.77), 0.062),
        ((0.11, -0.13, 3.70), (0.18, -0.22, 3.74), 0.060),
    ]
    for index, (start, end, radius) in enumerate(hair_spikes):
        add_tapered_segment(
            f"Tapered hair spike {index:02d}", start, end, radius, 0.022,
            hair, "head", hero_collection, vertices=12, bevel=0.018,
        )
    add_ellipsoid("Left ear", (0.268, -0.004, 3.39), (0.043, 0.035, 0.078), skin, "head", hero_collection)
    add_ellipsoid("Right ear", (-0.268, -0.004, 3.39), (0.043, 0.035, 0.078), skin, "head", hero_collection)
    add_ellipsoid("Nose", (0.0, -0.238, 3.38), (0.026, 0.026, 0.052), skin_light, "head", hero_collection)
    for side, sign in (("L", 1.0), ("R", -1.0)):
        eye_rotation = (0.0, math.radians(-7.0 * sign), 0.0)
        add_ellipsoid(f"Eye white {side}", (0.092 * sign, -0.229, 3.47), (0.057, 0.012, 0.025), eye_white, "head", hero_collection, rotation=eye_rotation)
        add_ellipsoid(f"Eye iris {side}", (0.092 * sign, -0.242, 3.47), (0.022, 0.007, 0.020), eye_dark, "head", hero_collection)
        brow_z = 3.548 + (0.006 if sign < 0 else 0.0)
        add_tapered_segment(f"Brow {side}", (0.030 * sign, -0.244, brow_z), (0.155 * sign, -0.237, brow_z + 0.028), 0.014, 0.009, hair, "head", hero_collection, vertices=10, bevel=0.006)
    add_tapered_segment("Confident mouth", (-0.068, -0.239, 3.255), (0.072, -0.240, 3.268), 0.007, 0.007, leather_edge, "head", hero_collection, vertices=10, bevel=0.004)

    # Seat the head into the neck joint. Keeping this as one post-build offset
    # guarantees the face, ears, eyes, brows, and layered hair move together.
    for part in HERO_PARTS:
        if part.vertex_groups.get("head") is not None:
            part.location.z -= 0.065

    # Fitted sleeves, leather bracers, navy trousers, and layered boots retain
    # the portrait palette while keeping clear joints for animation.
    for side, sign in (("L", 1.0), ("R", -1.0)):
        add_tapered_segment(f"Cream upper sleeve {side}", (0.48 * sign, 0.0, 2.61), (0.70 * sign, -0.02, 2.25), 0.155, 0.115, cream, f"upper_arm.{side}", hero_collection)
        add_tapered_segment(f"Leather bracer {side}", (0.70 * sign, -0.02, 2.24), (0.75 * sign, -0.075, 1.94), 0.125, 0.105, leather, f"forearm.{side}", hero_collection)
        add_tapered_segment(f"Bare forearm {side}", (0.75 * sign, -0.075, 1.94), (0.77 * sign, -0.09, 1.79), 0.103, 0.086, skin, f"forearm.{side}", hero_collection)
        add_torus(f"Bracer rim {side}", (0.75 * sign, -0.065, 1.94), 0.108, 0.030, leather_edge, f"forearm.{side}", hero_collection, rotation=(0.0, math.radians(8) * sign, math.radians(8) * sign))
        add_ellipsoid(f"Hand {side}", (0.78 * sign, -0.115, 1.64), (0.090, 0.070, 0.140), skin_light, f"hand.{side}", hero_collection)

        add_tapered_segment(f"Navy trouser thigh {side}", (0.225 * sign, 0.01, 1.47), (0.255 * sign, 0.0, 0.86), 0.175, 0.145, navy, f"upper_leg.{side}", hero_collection)
        add_tapered_segment(f"Boot shaft {side}", (0.255 * sign, 0.0, 0.84), (0.27 * sign, -0.02, 0.31), 0.145, 0.120, leather, f"lower_leg.{side}", hero_collection)
        add_torus(f"Boot cuff {side}", (0.26 * sign, -0.005, 0.70), 0.150, 0.045, leather_edge, f"lower_leg.{side}", hero_collection)
        add_beveled_cube(f"Boot {side}", (0.27 * sign, -0.13, 0.18), (0.145, 0.255, 0.130), leather, f"foot.{side}", hero_collection, bevel=0.09)
        add_beveled_cube(f"Boot toe cap {side}", (0.27 * sign, -0.335, 0.17), (0.125, 0.105, 0.090), leather_edge, f"foot.{side}", hero_collection, bevel=0.07)

    bpy.ops.object.select_all(action="DESELECT")
    for part in HERO_PARTS:
        part.select_set(True)
    bpy.context.view_layer.objects.active = HERO_PARTS[0]
    bpy.ops.object.join()
    mesh = bpy.context.object
    mesh.name = "Caden_Mesh"

    armature = build_armature(hero_collection)
    modifier = mesh.modifiers.new("Caden rig", "ARMATURE")
    modifier.object = armature
    mesh.parent = armature

    weapon_socket = bpy.data.objects.new("WeaponSocket", None)
    hero_collection.objects.link(weapon_socket)
    weapon_socket.empty_display_type = "ARROWS"
    weapon_socket.empty_display_size = 0.22
    weapon_socket.parent = armature
    weapon_socket.parent_type = "BONE"
    weapon_socket.parent_bone = "hand.R"
    weapon_socket.location = (0.0, -0.10, 0.03)
    weapon_socket.rotation_euler = (math.radians(90), 0.0, 0.0)

    # A separate authored sword follows the hand socket. Godot can hide it for
    # fists and reveal it for purchased weapons without rebuilding the body.
    HERO_PARTS.clear()
    add_beveled_cube("Sword blade", (0.0, 0.0, 1.10), (0.075, 0.030, 0.68), silver, "hand.R", hero_collection, bevel=0.035)
    add_beveled_cube("Sword aura fuller", (0.0, -0.035, 1.10), (0.018, 0.012, 0.55), green_stone, "hand.R", hero_collection, bevel=0.012)
    add_tapered_segment("Sword guard", (-0.23, 0.0, 0.39), (0.23, 0.0, 0.39), 0.050, 0.050, navy_edge, "hand.R", hero_collection, vertices=12, bevel=0.022)
    add_tapered_segment("Sword grip", (0.0, 0.0, -0.02), (0.0, 0.0, 0.34), 0.052, 0.045, leather, "hand.R", hero_collection, vertices=12, bevel=0.018)
    add_ellipsoid("Sword pommel", (0.0, 0.0, -0.10), (0.075, 0.055, 0.075), silver, "hand.R", hero_collection)
    bpy.ops.object.select_all(action="DESELECT")
    for part in HERO_PARTS:
        part.select_set(True)
    bpy.context.view_layer.objects.active = HERO_PARTS[0]
    bpy.ops.object.join()
    sword = bpy.context.object
    sword.name = "EquippedWeapon"
    bpy.context.scene.cursor.location = (0.0, 0.0, 0.0)
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    sword.parent = weapon_socket
    sword.matrix_parent_inverse = Matrix.Identity(4)
    sword.matrix_basis = Matrix.Identity(4)
    sword.hide_render = True
    HERO_PARTS.clear()

    return mesh, armature, weapon_socket, sword


def build_animations(armature: bpy.types.Object) -> list[str]:
    """Author in-place gameplay clips against Caden's compact game rig."""
    scene = bpy.context.scene
    scene.render.fps = 24
    armature.animation_data_create()
    animation_names: list[str] = []

    def pose(
        frame: int,
        rotations: dict[str, tuple[float, float, float]] | None = None,
        locations: dict[str, tuple[float, float, float]] | None = None,
    ) -> None:
        scene.frame_set(frame)
        rotations = rotations or {}
        locations = locations or {}
        for bone in armature.pose.bones:
            bone.rotation_mode = "XYZ"
            values = rotations.get(bone.name, (0.0, 0.0, 0.0))
            bone.rotation_euler = tuple(math.radians(value) for value in values)
            bone.location = locations.get(bone.name, (0.0, 0.0, 0.0))
            bone.scale = (1.0, 1.0, 1.0)
            bone.keyframe_insert(data_path="rotation_euler", frame=frame, group=bone.name)
            bone.keyframe_insert(data_path="location", frame=frame, group=bone.name)

    def action(
        name: str,
        keyframes: list[tuple[int, dict[str, tuple[float, float, float]], dict[str, tuple[float, float, float]]]],
        *,
        loop: bool,
    ) -> None:
        value = bpy.data.actions.new(name)
        value.use_fake_user = True
        value["cloud_shifters_loop"] = loop
        armature.animation_data.action = value
        for frame, rotations, locations in keyframes:
            pose(frame, rotations, locations)
        animation_names.append(name)

    idle_neutral: dict[str, tuple[float, float, float]] = {
        "upper_arm.L": (2.0, 0.0, -2.0),
        "upper_arm.R": (-2.0, 0.0, 2.0),
    }
    action(
        "Idle",
        [
            (1, idle_neutral, {}),
            (25, {**idle_neutral, "chest": (2.0, 0.0, 0.0), "head": (-1.0, 0.0, -1.5)}, {"root": (0.0, 0.0, 0.025)}),
            (49, idle_neutral, {}),
        ],
        loop=True,
    )

    run_a = {
        "hips": (0.0, 8.0, 0.0), "chest": (5.0, -7.0, 0.0),
        "upper_leg.L": (38.0, 0.0, 1.0), "lower_leg.L": (-20.0, 0.0, 0.0),
        "upper_leg.R": (-34.0, 0.0, -1.0), "lower_leg.R": (36.0, 0.0, 0.0),
        "upper_arm.L": (-31.0, 0.0, -3.0), "forearm.L": (-13.0, 0.0, 0.0),
        "upper_arm.R": (31.0, 0.0, 3.0), "forearm.R": (-18.0, 0.0, 0.0),
    }
    run_b = {
        "hips": (0.0, -8.0, 0.0), "chest": (5.0, 7.0, 0.0),
        "upper_leg.L": (-34.0, 0.0, 1.0), "lower_leg.L": (36.0, 0.0, 0.0),
        "upper_leg.R": (38.0, 0.0, -1.0), "lower_leg.R": (-20.0, 0.0, 0.0),
        "upper_arm.L": (31.0, 0.0, -3.0), "forearm.L": (-18.0, 0.0, 0.0),
        "upper_arm.R": (-31.0, 0.0, 3.0), "forearm.R": (-13.0, 0.0, 0.0),
    }
    run_pass_a = {
        "chest": (4.0, 0.0, 0.0),
        "upper_leg.L": (-7.0, 0.0, 0.0), "lower_leg.L": (-46.0, 0.0, 0.0),
        "upper_leg.R": (9.0, 0.0, 0.0), "lower_leg.R": (8.0, 0.0, 0.0),
        "upper_arm.L": (4.0, 0.0, -2.0), "upper_arm.R": (-4.0, 0.0, 2.0),
    }
    run_pass_b = {
        "chest": (4.0, 0.0, 0.0),
        "upper_leg.L": (9.0, 0.0, 0.0), "lower_leg.L": (8.0, 0.0, 0.0),
        "upper_leg.R": (-7.0, 0.0, 0.0), "lower_leg.R": (-46.0, 0.0, 0.0),
        "upper_arm.L": (-4.0, 0.0, -2.0), "upper_arm.R": (4.0, 0.0, 2.0),
    }
    action(
        "Run",
        [
            (1, run_a, {}), (7, run_pass_a, {"root": (0.0, 0.0, 0.045)}),
            (13, run_b, {}), (19, run_pass_b, {"root": (0.0, 0.0, 0.045)}), (25, run_a, {}),
        ],
        loop=True,
    )

    sprint_a = {
        "spine": (10.0, 0.0, 0.0), "chest": (12.0, -9.0, 0.0), "head": (-7.0, 0.0, 0.0),
        "upper_leg.L": (55.0, 0.0, 0.0), "lower_leg.L": (-24.0, 0.0, 0.0),
        "upper_leg.R": (-48.0, 0.0, 0.0), "lower_leg.R": (58.0, 0.0, 0.0),
        "upper_arm.L": (-46.0, 0.0, -5.0), "forearm.L": (-28.0, 0.0, 0.0),
        "upper_arm.R": (46.0, 0.0, 5.0), "forearm.R": (-32.0, 0.0, 0.0),
    }
    sprint_b = {
        "spine": (10.0, 0.0, 0.0), "chest": (12.0, 9.0, 0.0), "head": (-7.0, 0.0, 0.0),
        "upper_leg.L": (-48.0, 0.0, 0.0), "lower_leg.L": (58.0, 0.0, 0.0),
        "upper_leg.R": (55.0, 0.0, 0.0), "lower_leg.R": (-24.0, 0.0, 0.0),
        "upper_arm.L": (46.0, 0.0, -5.0), "forearm.L": (-32.0, 0.0, 0.0),
        "upper_arm.R": (-46.0, 0.0, 5.0), "forearm.R": (-28.0, 0.0, 0.0),
    }
    sprint_pass = {"spine": (12.0, 0.0, 0.0), "chest": (12.0, 0.0, 0.0), "head": (-7.0, 0.0, 0.0), "lower_leg.L": (-42.0, 0.0, 0.0)}
    sprint_pass_mirror = {"spine": (12.0, 0.0, 0.0), "chest": (12.0, 0.0, 0.0), "head": (-7.0, 0.0, 0.0), "lower_leg.R": (-42.0, 0.0, 0.0)}
    action(
        "Sprint",
        [
            (1, sprint_a, {}), (5, sprint_pass, {"root": (0.0, 0.0, 0.07)}),
            (10, sprint_b, {}), (14, sprint_pass_mirror, {"root": (0.0, 0.0, 0.07)}), (19, sprint_a, {}),
        ],
        loop=True,
    )

    action(
        "Jump",
        [
            (1, {}, {}),
            (5, {"spine": (13.0, 0.0, 0.0), "chest": (10.0, 0.0, 0.0), "upper_leg.L": (25.0, 0.0, 0.0), "upper_leg.R": (25.0, 0.0, 0.0), "lower_leg.L": (-48.0, 0.0, 0.0), "lower_leg.R": (-48.0, 0.0, 0.0), "upper_arm.L": (-28.0, 0.0, 0.0), "upper_arm.R": (-28.0, 0.0, 0.0)}, {"root": (0.0, 0.0, -0.12)}),
            (10, {"spine": (-4.0, 0.0, 0.0), "upper_leg.L": (-15.0, 0.0, 0.0), "upper_leg.R": (8.0, 0.0, 0.0), "lower_leg.R": (-22.0, 0.0, 0.0), "upper_arm.L": (38.0, 0.0, -8.0), "upper_arm.R": (38.0, 0.0, 8.0)}, {"root": (0.0, 0.0, 0.14)}),
            (17, {"upper_leg.L": (20.0, 0.0, 0.0), "lower_leg.L": (-36.0, 0.0, 0.0), "upper_leg.R": (-12.0, 0.0, 0.0), "lower_leg.R": (-18.0, 0.0, 0.0), "upper_arm.L": (22.0, 0.0, -8.0), "upper_arm.R": (22.0, 0.0, 8.0)}, {"root": (0.0, 0.0, 0.20)}),
            (25, {"spine": (9.0, 0.0, 0.0), "upper_leg.L": (19.0, 0.0, 0.0), "upper_leg.R": (19.0, 0.0, 0.0), "lower_leg.L": (-40.0, 0.0, 0.0), "lower_leg.R": (-40.0, 0.0, 0.0), "upper_arm.L": (-15.0, 0.0, 0.0), "upper_arm.R": (-15.0, 0.0, 0.0)}, {"root": (0.0, 0.0, -0.07)}),
            (33, {}, {}),
        ],
        loop=False,
    )

    action(
        "Punch",
        [
            (1, {}, {}),
            (5, {"hips": (0.0, -10.0, 0.0), "chest": (0.0, -24.0, 0.0), "upper_arm.R": (-28.0, 20.0, 42.0), "forearm.R": (-58.0, 0.0, 0.0), "upper_arm.L": (15.0, 0.0, -12.0)}, {}),
            (9, {"hips": (0.0, 12.0, 0.0), "chest": (2.0, 31.0, 0.0), "upper_arm.R": (72.0, -14.0, -18.0), "forearm.R": (-8.0, 0.0, 0.0), "hand.R": (0.0, 0.0, -18.0), "upper_arm.L": (-18.0, 0.0, -10.0)}, {"root": (0.0, -0.035, 0.0)}),
            (13, {"chest": (0.0, 8.0, 0.0), "upper_arm.R": (24.0, 0.0, 4.0), "forearm.R": (-26.0, 0.0, 0.0)}, {}),
            (19, {}, {}),
        ],
        loop=False,
    )

    action(
        "WeaponAttack",
        [
            (1, {}, {}),
            (6, {"hips": (0.0, -12.0, 0.0), "chest": (-4.0, -32.0, 0.0), "upper_arm.R": (-46.0, 26.0, 54.0), "forearm.R": (-62.0, 0.0, 0.0), "hand.R": (0.0, 60.0, 0.0), "upper_arm.L": (30.0, 0.0, -22.0)}, {}),
            (11, {"hips": (0.0, 15.0, 0.0), "chest": (9.0, 38.0, 0.0), "upper_arm.R": (76.0, -25.0, -44.0), "forearm.R": (-18.0, 0.0, 0.0), "hand.R": (0.0, -45.0, 0.0), "upper_arm.L": (-22.0, 0.0, -12.0)}, {"root": (0.0, -0.05, 0.0)}),
            (17, {"chest": (3.0, 10.0, 0.0), "upper_arm.R": (28.0, 0.0, -8.0), "forearm.R": (-28.0, 0.0, 0.0)}, {}),
            (25, {}, {}),
        ],
        loop=False,
    )

    charge_pose = {
        "spine": (8.0, 0.0, 0.0), "chest": (-5.0, 0.0, 0.0), "head": (7.0, 0.0, 0.0),
        "upper_arm.L": (48.0, -18.0, -28.0), "forearm.L": (-72.0, 0.0, 0.0), "hand.L": (0.0, 0.0, 32.0),
        "upper_arm.R": (48.0, 18.0, 28.0), "forearm.R": (-72.0, 0.0, 0.0), "hand.R": (0.0, 0.0, -32.0),
        "upper_leg.L": (7.0, 0.0, 0.0), "upper_leg.R": (7.0, 0.0, 0.0),
    }
    charge_peak = {**charge_pose, "chest": (-8.0, 0.0, 0.0), "head": (9.0, 0.0, 0.0), "forearm.L": (-78.0, 0.0, 0.0), "forearm.R": (-78.0, 0.0, 0.0)}
    action(
        "AuraCharge",
        [
            (1, {}, {}), (10, charge_pose, {"root": (0.0, 0.0, -0.04)}),
            (28, charge_peak, {"root": (0.0, 0.0, -0.065)}),
            (46, charge_pose, {"root": (0.0, 0.0, -0.04)}),
        ],
        loop=True,
    )

    action(
        "AuraBurst",
        [
            (1, charge_peak, {"root": (0.0, 0.0, -0.065)}),
            (5, {"spine": (-8.0, 0.0, 0.0), "chest": (-14.0, 0.0, 0.0), "head": (10.0, 0.0, 0.0), "upper_arm.L": (72.0, -8.0, -16.0), "forearm.L": (-18.0, 0.0, 0.0), "hand.L": (0.0, 0.0, 18.0), "upper_arm.R": (72.0, 8.0, 16.0), "forearm.R": (-18.0, 0.0, 0.0), "hand.R": (0.0, 0.0, -18.0)}, {"root": (0.0, 0.04, 0.02)}),
            (12, {"chest": (-3.0, 0.0, 0.0), "upper_arm.L": (22.0, 0.0, -7.0), "upper_arm.R": (22.0, 0.0, 7.0), "forearm.L": (-24.0, 0.0, 0.0), "forearm.R": (-24.0, 0.0, 0.0)}, {}),
            (19, {}, {}),
        ],
        loop=False,
    )

    armature.animation_data.action = bpy.data.actions.get("Idle")
    scene.frame_set(1)
    return animation_names


def setup_studio(studio_collection: bpy.types.Collection) -> bpy.types.Object:
    backdrop = material("Studio_Backdrop", (0.012, 0.025, 0.055, 1.0), roughness=0.82)
    platform_mat = material("Studio_Platform", (0.028, 0.12, 0.18, 1.0), metallic=0.2, roughness=0.4)
    ring_mat = material(
        "Studio_Aura",
        (0.0, 0.32, 0.82, 1.0),
        roughness=0.16,
        emission=(0.0, 0.36, 1.0, 1.0),
        emission_strength=7.0,
    )

    bpy.ops.mesh.primitive_cylinder_add(vertices=64, radius=2.15, depth=0.18, location=(0.0, 0.0, -0.10))
    platform = bpy.context.object
    platform.name = "Studio pedestal"
    move_to_collection(platform, studio_collection)
    platform.data.materials.append(platform_mat)
    bevel = platform.modifiers.new("Pedestal bevel", "BEVEL")
    bevel.width = 0.13
    bevel.segments = 4

    bpy.ops.mesh.primitive_plane_add(size=30.0, location=(0.0, 0.0, -0.21))
    floor = bpy.context.object
    floor.name = "Studio floor"
    move_to_collection(floor, studio_collection)
    floor.data.materials.append(backdrop)

    bpy.ops.mesh.primitive_torus_add(
        major_radius=2.12,
        minor_radius=0.035,
        major_segments=96,
        minor_segments=8,
        location=(0.0, 0.55, 2.12),
        rotation=(math.radians(90), 0.0, 0.0),
    )
    ring = bpy.context.object
    ring.name = "Studio aura ring"
    move_to_collection(ring, studio_collection)
    ring.data.materials.append(ring_mat)

    world = bpy.context.scene.world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.005, 0.012, 0.030, 1.0)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.32

    def area_light(name: str, location: tuple[float, float, float], energy: float, color: tuple[float, float, float], size: float) -> None:
        data = bpy.data.lights.new(name, "AREA")
        data.energy = energy
        data.color = color
        data.shape = "DISK"
        data.size = size
        obj = bpy.data.objects.new(name, data)
        studio_collection.objects.link(obj)
        obj.location = location
        direction = Vector((0.0, 0.0, 2.0)) - obj.location
        obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()

    area_light("Warm key", (4.2, -4.6, 6.4), 1150.0, (1.0, 0.68, 0.42), 4.0)
    area_light("Cloud fill", (-4.0, -2.1, 3.8), 850.0, (0.36, 0.68, 1.0), 3.5)
    area_light("Aura rim", (0.0, 2.8, 4.6), 1350.0, (0.05, 0.45, 1.0), 2.5)

    camera_data = bpy.data.cameras.new("Hero camera")
    camera = bpy.data.objects.new("Hero camera", camera_data)
    studio_collection.objects.link(camera)
    camera.location = (5.6, -8.2, 4.35)
    target = Vector((0.0, 0.0, 1.95))
    camera.rotation_euler = (target - camera.location).to_track_quat("-Z", "Y").to_euler()
    camera.data.lens = 67.0
    bpy.context.scene.camera = camera
    return camera


def export_glb(hero_collection: bpy.types.Collection) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    for obj in hero_collection.objects:
        obj.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=str(GLB_PATH),
        export_format="GLB",
        use_selection=True,
        # Applying object transforms during glTF export is unsafe for armatures.
        # All visual transforms are already applied before the parts are joined.
        export_apply=False,
        export_animations=True,
        export_animation_mode="ACTIONS",
        export_anim_slide_to_zero=True,
        export_anim_single_armature=True,
        export_yup=True,
        export_skins=True,
        export_materials="EXPORT",
    )


def render_preview() -> None:
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE_NEXT"
    scene.render.resolution_x = 720
    scene.render.resolution_y = 900
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.film_transparent = False
    scene.render.filepath = str(PREVIEW_PATH)
    scene.render.image_settings.color_depth = "8"
    scene.render.resolution_percentage = 100
    scene.render.use_file_extension = True
    scene.render.engine = "BLENDER_EEVEE_NEXT"
    scene.view_settings.look = "AgX - Medium High Contrast"
    bpy.ops.render.render(write_still=True)


def main() -> None:
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    SOURCE_DIR.mkdir(parents=True, exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
    reset_scene()
    hero_collection = collection("EXPORT_HERO")
    studio_collection = collection("PREVIEW_STUDIO")
    mesh, armature, socket, sword = build_hero(hero_collection)
    animations = build_animations(armature)
    setup_studio(studio_collection)
    export_glb(hero_collection)
    render_preview()
    bpy.ops.wm.save_as_mainfile(filepath=str(BLEND_PATH), compress=True)

    summary = {
        "blender": bpy.app.version_string,
        "blend": str(BLEND_PATH),
        "glb": str(GLB_PATH),
        "preview": str(PREVIEW_PATH),
        "mesh_objects": 2,
        "vertices": len(mesh.data.vertices),
        "triangles": sum(max(0, len(poly.vertices) - 2) for poly in mesh.data.polygons),
        "materials": len(mesh.data.materials),
        "bones": len(armature.data.bones),
        "animations": animations,
        "weapon_socket": socket.name,
        "weapon_mesh": sword.name,
    }
    print("CLOUD_SHIFTER_BLENDER_BUILD " + json.dumps(summary, sort_keys=True))


if __name__ == "__main__":
    main()
