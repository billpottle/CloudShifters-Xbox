"""Build the authored Glade environment prop pack and export Godot-ready GLBs.

The meshes stay deliberately stylized, but they are sculpted, asymmetrical assets
rather than assemblies of Godot primitives.  Each exported prop is joined into a
single mesh with a small material palette so the richer silhouette does not turn
into hundreds of scene nodes or draw calls.
"""

from __future__ import annotations

import math
from pathlib import Path

import bpy
from mathutils import Vector


ROOT = Path(__file__).resolve().parents[2]
SOURCE_DIR = ROOT / "art_source" / "blender"
EXPORT_DIR = ROOT / "game" / "assets" / "art" / "blender" / "environment"
BLEND_PATH = SOURCE_DIR / "glade_environment_pack.blend"
PREVIEW_PATH = EXPORT_DIR / "glade_environment_pack_preview.png"


def clear_scene() -> None:
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for datablocks in (bpy.data.meshes, bpy.data.curves, bpy.data.materials, bpy.data.cameras, bpy.data.lights):
        for datablock in list(datablocks):
            if datablock.users == 0:
                datablocks.remove(datablock)


def material(name: str, color: tuple[float, float, float, float], roughness: float = 0.78) -> bpy.types.Material:
    result = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    result.diffuse_color = color
    result.use_nodes = True
    principled = result.node_tree.nodes.get("Principled BSDF")
    principled.inputs["Base Color"].default_value = color
    principled.inputs["Roughness"].default_value = roughness
    principled.inputs["Specular IOR Level"].default_value = 0.28
    return result


def _frame(tangent: Vector) -> tuple[Vector, Vector]:
    tangent = tangent.normalized()
    reference = Vector((0.0, 1.0, 0.0))
    if abs(tangent.dot(reference)) > 0.92:
        reference = Vector((0.0, 0.0, 1.0))
    side = tangent.cross(reference).normalized()
    up = side.cross(tangent).normalized()
    return side, up


def tapered_path(
    name: str,
    points: list[tuple[float, float, float]],
    radii: list[float],
    sides: int,
    mat: bpy.types.Material,
    phase: float = 0.0,
) -> bpy.types.Object:
    vertices: list[tuple[float, float, float]] = []
    faces: list[tuple[int, ...]] = []
    vectors = [Vector(point) for point in points]
    for ring_index, center in enumerate(vectors):
        if ring_index == 0:
            tangent = vectors[1] - center
        elif ring_index == len(vectors) - 1:
            tangent = center - vectors[ring_index - 1]
        else:
            tangent = vectors[ring_index + 1] - vectors[ring_index - 1]
        side, up = _frame(tangent)
        for side_index in range(sides):
            angle = math.tau * side_index / sides + phase + ring_index * 0.075
            ridge = 1.0 + 0.055 * math.sin(side_index * 3.1 + ring_index * 1.7 + phase * 7.0)
            point = center + (side * math.cos(angle) + up * math.sin(angle)) * radii[ring_index] * ridge
            vertices.append(tuple(point))
    for ring_index in range(len(vectors) - 1):
        start = ring_index * sides
        next_start = (ring_index + 1) * sides
        for side_index in range(sides):
            next_side = (side_index + 1) % sides
            faces.append((start + side_index, start + next_side, next_start + next_side, next_start + side_index))
    faces.append(tuple(reversed(range(sides))))
    last = (len(vectors) - 1) * sides
    faces.append(tuple(last + index for index in range(sides)))
    mesh = bpy.data.meshes.new(f"{name}Mesh")
    mesh.from_pydata(vertices, [], faces)
    mesh.materials.append(mat)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    for polygon in mesh.polygons:
        polygon.use_smooth = True
    return obj


def irregular_blob(
    name: str,
    center: tuple[float, float, float],
    scale: tuple[float, float, float],
    mat: bpy.types.Material,
    seed: float,
    subdivisions: int = 2,
    smooth: bool = True,
) -> bpy.types.Object:
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=subdivisions, radius=1.0, location=center)
    obj = bpy.context.object
    obj.name = name
    sx, sy, sz = scale
    for vertex in obj.data.vertices:
        direction = vertex.co.normalized()
        wobble = (
            1.0
            + 0.11 * math.sin(direction.x * 8.3 + seed * 2.1)
            + 0.075 * math.sin(direction.y * 11.7 - seed * 3.4)
            + 0.055 * math.cos(direction.z * 14.1 + direction.x * 4.2 + seed)
        )
        vertex.co.x *= sx * wobble
        vertex.co.y *= sy * wobble
        vertex.co.z *= sz * wobble
    obj.data.materials.append(mat)
    for polygon in obj.data.polygons:
        polygon.use_smooth = smooth
    return obj


def leaf_spray(
    name: str,
    center: tuple[float, float, float],
    radius: float,
    mat: bpy.types.Material,
    seed: float,
) -> bpy.types.Object:
    vertices: list[tuple[float, float, float]] = []
    faces: list[tuple[int, int, int, int]] = []
    cx, cy, cz = center
    for index in range(8):
        angle = index * 2.39996 + seed
        lift = -0.18 + (index % 4) * 0.13
        radial = radius * (0.48 + (index % 3) * 0.13)
        leaf_center = Vector((cx + math.cos(angle) * radial, cy + lift, cz + math.sin(angle) * radial))
        outward = Vector((math.cos(angle), 0.18 + 0.05 * (index % 2), math.sin(angle))).normalized()
        side = Vector((-outward.z, 0.0, outward.x)).normalized()
        half_width = radius * (0.12 + 0.018 * (index % 2))
        half_length = radius * (0.25 + 0.02 * (index % 3))
        base = len(vertices)
        vertices.extend(
            [
                tuple(leaf_center - outward * half_length),
                tuple(leaf_center - side * half_width),
                tuple(leaf_center + outward * half_length),
                tuple(leaf_center + side * half_width),
            ]
        )
        faces.append((base, base + 1, base + 2, base + 3))
    mesh = bpy.data.meshes.new(f"{name}Mesh")
    mesh.from_pydata(vertices, [], faces)
    mesh.materials.append(mat)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return obj


def objects_since(before: set[bpy.types.Object]) -> list[bpy.types.Object]:
    return [obj for obj in bpy.context.scene.objects if obj not in before and obj.type == "MESH"]


def join_asset(objects: list[bpy.types.Object], name: str) -> bpy.types.Object:
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.join()
    joined = bpy.context.object
    joined.name = name
    joined.data.name = f"{name}Mesh"
    # Authoring helpers use the same Y-up coordinates as Godot.  Convert that
    # geometry into Blender's Z-up space before both previewing and glTF export.
    joined.rotation_euler.x = math.pi * 0.5
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
    return joined


def export_asset(obj: bpy.types.Object, filename: str) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.export_scene.gltf(
        filepath=str(EXPORT_DIR / filename),
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_yup=True,
        export_normals=True,
        export_materials="EXPORT",
    )


def build_tree(name: str, ancient: bool, mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    before = set(bpy.context.scene.objects)
    size = 1.35 if ancient else 1.0
    trunk_points = [
        (0.0, 0.0, 0.0),
        (-0.08 * size, 1.2 * size, 0.05 * size),
        (0.12 * size, 2.5 * size, -0.1 * size),
        (-0.16 * size, 3.9 * size, 0.12 * size),
        (0.13 * size, 5.25 * size, -0.08 * size),
        (0.0, 6.2 * size, 0.0),
    ]
    radii = [0.95, 0.78, 0.62, 0.48, 0.32, 0.16] if ancient else [0.72, 0.61, 0.49, 0.36, 0.24, 0.11]
    radii = [radius * size for radius in radii]
    tapered_path(f"{name}_Trunk", trunk_points, radii, 11, mats["bark"], 0.13)

    branch_defs = [
        ((-0.02, 4.15, 0.02), (-1.25, 5.05, 0.2), (-2.65, 5.5, 0.58)),
        ((0.08, 4.45, -0.08), (1.35, 5.15, -0.38), (2.75, 5.62, -0.8)),
        ((-0.05, 4.9, 0.02), (-0.4, 5.55, 1.22), (-0.65, 5.9, 2.15)),
        ((0.06, 5.0, 0.0), (0.62, 5.72, 0.96), (1.1, 6.02, 1.72)),
    ]
    if ancient:
        branch_defs.extend(
            [
                ((-0.08, 3.65, 0.03), (-1.65, 4.45, -0.92), (-3.3, 4.85, -1.55)),
                ((0.04, 3.82, 0.06), (1.72, 4.62, 0.82), (3.45, 4.98, 1.5)),
            ]
        )
    for index, definition in enumerate(branch_defs):
        points = [tuple(Vector(point) * size) for point in definition]
        tapered_path(
            f"{name}_Branch_{index:02d}",
            points,
            [0.31 * size, 0.19 * size, 0.07 * size],
            8,
            mats["bark_light"] if index % 3 == 0 else mats["bark"],
            index * 0.37,
        )

    root_count = 7 if ancient else 5
    for index in range(root_count):
        angle = math.tau * index / root_count + 0.24
        reach = (2.45 if ancient else 1.65) * size * (0.88 + 0.12 * (index % 3))
        start = (math.cos(angle) * 0.35 * size, 0.18 * size, math.sin(angle) * 0.35 * size)
        middle = (math.cos(angle) * reach * 0.58, 0.08 * size, math.sin(angle) * reach * 0.58)
        end = (math.cos(angle) * reach, 0.015 * size, math.sin(angle) * reach)
        tapered_path(
            f"{name}_Root_{index:02d}",
            [start, middle, end],
            [0.34 * size, 0.2 * size, 0.035 * size],
            7,
            mats["bark"],
            index * 0.23,
        )

    if ancient:
        clusters = [
            ((0.0, 7.85, 0.0), (3.7, 1.65, 3.25), "leaf"),
            ((-3.2, 7.2, 0.45), (2.45, 1.42, 2.25), "leaf_deep"),
            ((3.2, 7.25, -0.42), (2.45, 1.46, 2.2), "leaf"),
            ((-1.35, 9.15, -0.65), (2.15, 1.35, 1.95), "leaf_light"),
            ((1.8, 8.92, 0.68), (2.2, 1.3, 1.9), "leaf_light"),
            ((-4.25, 6.55, -1.15), (1.65, 1.02, 1.45), "leaf_deep"),
            ((4.15, 6.6, 1.0), (1.62, 1.02, 1.42), "leaf_deep"),
        ]
    else:
        clusters = [
            ((0.0, 6.65, 0.0), (2.6, 1.2, 2.28), "leaf"),
            ((-2.1, 6.1, 0.35), (1.65, 1.0, 1.5), "leaf_deep"),
            ((2.15, 6.15, -0.4), (1.72, 1.02, 1.5), "leaf"),
            ((-0.85, 7.55, -0.52), (1.5, 0.95, 1.35), "leaf_light"),
            ((1.12, 7.42, 0.48), (1.55, 0.96, 1.34), "leaf_light"),
        ]
    for index, (center, scale, mat_key) in enumerate(clusters):
        scaled_center = tuple(Vector(center) * size) if ancient else center
        scaled_scale = tuple(Vector(scale) * size) if ancient else scale
        irregular_blob(
            f"{name}_Crown_{index:02d}",
            scaled_center,
            scaled_scale,
            mats[mat_key],
            2.7 + index * 1.63,
            2,
            True,
        )
        if index > 0 or ancient:
            leaf_spray(
                f"{name}_LeafSpray_{index:02d}",
                scaled_center,
                scaled_scale[0] * 0.9,
                mats["leaf_light"] if index % 2 == 0 else mats["leaf"],
                index * 0.72,
            )
    return join_asset(objects_since(before), name)


def build_rock_cluster(name: str, mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    before = set(bpy.context.scene.objects)
    irregular_blob(f"{name}_Main", (0.0, 0.72, 0.0), (1.25, 0.78, 1.02), mats["stone"], 1.3, 2, False)
    irregular_blob(f"{name}_SideA", (-0.72, 0.42, 0.3), (0.67, 0.48, 0.65), mats["stone_light"], 3.8, 2, False)
    irregular_blob(f"{name}_SideB", (0.75, 0.35, -0.22), (0.58, 0.39, 0.62), mats["stone_dark"], 5.4, 2, False)
    irregular_blob(f"{name}_Top", (-0.16, 1.22, 0.02), (0.58, 0.25, 0.48), mats["moss"], 7.2, 1, True)
    return join_asset(objects_since(before), name)


def build_fallen_log(name: str, mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    before = set(bpy.context.scene.objects)
    tapered_path(
        f"{name}_Body",
        [(-3.1, 0.62, 0.0), (-1.6, 0.7, 0.08), (0.0, 0.64, -0.05), (1.65, 0.72, 0.1), (3.15, 0.6, 0.0)],
        [0.64, 0.7, 0.68, 0.58, 0.48],
        10,
        mats["bark"],
        0.25,
    )
    for index, (start, middle, end) in enumerate(
        [
            ((-1.45, 0.9, 0.0), (-1.2, 1.6, 0.18), (-0.8, 2.15, 0.38)),
            ((1.05, 0.88, -0.02), (1.28, 1.42, -0.52), (1.52, 1.78, -0.92)),
        ]
    ):
        tapered_path(f"{name}_Branch_{index}", [start, middle, end], [0.22, 0.13, 0.035], 7, mats["bark_light"], index)
    irregular_blob(f"{name}_Moss", (-0.35, 1.25, 0.15), (1.25, 0.12, 0.38), mats["moss"], 6.7, 1, True)
    return join_asset(objects_since(before), name)


def build_campfire(name: str, mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    before = set(bpy.context.scene.objects)
    for index in range(12):
        angle = math.tau * index / 12.0
        radius = 1.0 + 0.06 * math.sin(index * 2.7)
        irregular_blob(
            f"{name}_RingStone_{index:02d}",
            (math.cos(angle) * radius, 0.24, math.sin(angle) * radius),
            (0.38, 0.25, 0.3),
            mats["stone"] if index % 3 else mats["stone_light"],
            index * 1.7,
            1,
            False,
        )
    for index, angle in enumerate((0.0, math.pi / 3.0, -math.pi / 3.0)):
        direction = Vector((math.cos(angle), 0.0, math.sin(angle)))
        side = direction * 0.95
        tapered_path(
            f"{name}_Log_{index}",
            [tuple(-side + Vector((0, 0.42, 0))), (0.0, 0.48 + index * 0.025, 0.0), tuple(side + Vector((0, 0.42, 0)))],
            [0.2, 0.24, 0.19],
            7,
            mats["charred_wood"] if index % 2 else mats["bark_light"],
            index * 0.5,
        )
    return join_asset(objects_since(before), name)


def look_at(obj: bpy.types.Object, point: tuple[float, float, float]) -> None:
    direction = Vector(point) - obj.location
    obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()


def setup_preview(asset_objects: list[bpy.types.Object], mats: dict[str, bpy.types.Material]) -> None:
    placements = [(-8.0, 2.0, 0.0), (0.0, 3.0, 0.0), (7.5, 2.0, 0.0), (-3.7, -4.2, 0.0), (4.0, -4.0, 0.0)]
    for obj, placement in zip(asset_objects, placements):
        obj.location = placement

    bpy.ops.mesh.primitive_plane_add(size=40.0, location=(0.0, -0.04, 0.0))
    ground = bpy.context.object
    ground.name = "PreviewGround"
    ground.data.materials.append(mats["ground"])

    bpy.ops.object.light_add(type="AREA", location=(-9.0, -10.0, 16.0))
    key = bpy.context.object
    key.name = "WarmKey"
    key.data.energy = 1900.0
    key.data.shape = "DISK"
    key.data.size = 8.0
    key.data.color = (1.0, 0.78, 0.54)
    look_at(key, (0.0, 0.0, 4.0))

    bpy.ops.object.light_add(type="AREA", location=(11.0, -3.0, 11.0))
    fill = bpy.context.object
    fill.name = "SkyFill"
    fill.data.energy = 1100.0
    fill.data.size = 10.0
    fill.data.color = (0.38, 0.58, 1.0)
    look_at(fill, (0.0, 0.0, 4.5))

    bpy.ops.object.camera_add(location=(22.0, -34.0, 18.5))
    camera = bpy.context.object
    camera.name = "PreviewCamera"
    camera.data.lens = 48.0
    look_at(camera, (0.0, 0.0, 5.0))
    bpy.context.scene.camera = camera

    world = bpy.context.scene.world or bpy.data.worlds.new("GladePreviewWorld")
    bpy.context.scene.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.035, 0.075, 0.12, 1.0)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.32

    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE_NEXT"
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 720
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.filepath = str(PREVIEW_PATH)
    scene.render.film_transparent = False
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.look = "AgX - Medium High Contrast"
    scene.render.resolution_percentage = 100


def main() -> None:
    SOURCE_DIR.mkdir(parents=True, exist_ok=True)
    EXPORT_DIR.mkdir(parents=True, exist_ok=True)
    clear_scene()
    mats = {
        "bark": material("Glade Bark", (0.22, 0.075, 0.022, 1.0), 0.78),
        "bark_light": material("Glade Bark Sunward", (0.46, 0.18, 0.045, 1.0), 0.72),
        "charred_wood": material("Charred Wood", (0.055, 0.025, 0.018, 1.0), 0.84),
        "leaf": material("Glade Leaf", (0.065, 0.31, 0.075, 1.0), 0.72),
        "leaf_light": material("Glade Leaf Sunward", (0.27, 0.61, 0.12, 1.0), 0.68),
        "leaf_deep": material("Glade Leaf Deep", (0.018, 0.12, 0.055, 1.0), 0.78),
        "stone": material("Glade Stone", (0.28, 0.34, 0.38, 1.0), 0.82),
        "stone_light": material("Glade Stone Sunward", (0.48, 0.55, 0.56, 1.0), 0.78),
        "stone_dark": material("Glade Stone Cleft", (0.105, 0.14, 0.16, 1.0), 0.86),
        "moss": material("Glade Moss", (0.31, 0.49, 0.105, 1.0), 0.9),
        "ground": material("Preview Meadow", (0.08, 0.23, 0.055, 1.0), 0.9),
    }

    young_tree = build_tree("GladeTreeYoung", False, mats)
    export_asset(young_tree, "glade_tree_young.glb")
    ancient_tree = build_tree("GladeTreeAncient", True, mats)
    export_asset(ancient_tree, "glade_tree_ancient.glb")
    rock = build_rock_cluster("GladeRockCluster", mats)
    export_asset(rock, "glade_rock_cluster.glb")
    fallen_log = build_fallen_log("GladeFallenLog", mats)
    export_asset(fallen_log, "glade_fallen_log.glb")
    campfire = build_campfire("GladeCampfire", mats)
    export_asset(campfire, "glade_campfire.glb")

    setup_preview([young_tree, ancient_tree, rock, fallen_log, campfire], mats)
    bpy.ops.wm.save_as_mainfile(filepath=str(BLEND_PATH))
    bpy.ops.render.render(write_still=True)
    print(f"GLADE_ENVIRONMENT_BLEND {BLEND_PATH}")
    print(f"GLADE_ENVIRONMENT_PREVIEW {PREVIEW_PATH}")


if __name__ == "__main__":
    main()
