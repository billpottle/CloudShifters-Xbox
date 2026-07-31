"""Build an original, Project-Spark-era-inspired Glade village building set.

The preserved playthrough is used only for broad silhouette language: rounded
walls, oversized layered warm roofs, dark timber, small awnings, and playful
roof ornaments. The meshes and materials here are new and redistributable.
"""

from __future__ import annotations

import math
from pathlib import Path

import bpy
from mathutils import Vector


ROOT = Path(__file__).resolve().parents[2]
SOURCE_DIR = ROOT / "art_source" / "blender"
EXPORT_DIR = ROOT / "game" / "assets" / "art" / "blender" / "village"
BLEND_PATH = SOURCE_DIR / "glade_village_buildings.blend"
PREVIEW_PATH = EXPORT_DIR / "glade_village_buildings_preview.png"


def clear_scene() -> None:
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for datablocks in (
        bpy.data.meshes,
        bpy.data.curves,
        bpy.data.materials,
        bpy.data.cameras,
        bpy.data.lights,
    ):
        for datablock in list(datablocks):
            if datablock.users == 0:
                datablocks.remove(datablock)


def material(
    name: str,
    color: tuple[float, float, float, float],
    roughness: float = 0.76,
    metallic: float = 0.0,
    emission: tuple[float, float, float, float] | None = None,
) -> bpy.types.Material:
    result = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    result.diffuse_color = color
    result.use_nodes = True
    principled = result.node_tree.nodes.get("Principled BSDF")
    principled.inputs["Base Color"].default_value = color
    principled.inputs["Roughness"].default_value = roughness
    principled.inputs["Metallic"].default_value = metallic
    principled.inputs["Specular IOR Level"].default_value = 0.3
    if emission is not None:
        principled.inputs["Emission Color"].default_value = emission
        principled.inputs["Emission Strength"].default_value = 1.6
    return result


def apply_bevel(obj: bpy.types.Object, width: float, segments: int = 2) -> None:
    modifier = obj.modifiers.new("Soft authored edges", "BEVEL")
    modifier.width = width
    modifier.segments = segments
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=modifier.name)


def box(
    name: str,
    location: tuple[float, float, float],
    size: tuple[float, float, float],
    mat: bpy.types.Material,
    rotation: tuple[float, float, float] = (0.0, 0.0, 0.0),
    bevel: float = 0.06,
) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=location, rotation=rotation)
    obj = bpy.context.object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel > 0.0:
        apply_bevel(obj, bevel, 2)
    obj.data.materials.append(mat)
    return obj


def cylinder(
    name: str,
    location: tuple[float, float, float],
    radius: float,
    depth: float,
    mat: bpy.types.Material,
    vertices: int = 12,
    scale_xy: tuple[float, float] = (1.0, 1.0),
) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=vertices, radius=radius, depth=depth, location=location
    )
    obj = bpy.context.object
    obj.name = name
    obj.scale.x = scale_xy[0]
    obj.scale.y = scale_xy[1]
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    apply_bevel(obj, min(0.11, radius * 0.08), 2)
    obj.data.materials.append(mat)
    for polygon in obj.data.polygons:
        polygon.use_smooth = True
    return obj


def roof_layer(
    name: str,
    location: tuple[float, float, float],
    lower_radius: float,
    upper_radius: float,
    depth: float,
    scale_xy: tuple[float, float],
    mat: bpy.types.Material,
    rotation_z: float = 0.0,
) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cone_add(
        vertices=12,
        radius1=lower_radius,
        radius2=upper_radius,
        depth=depth,
        location=location,
        rotation=(0.0, 0.0, rotation_z),
    )
    obj = bpy.context.object
    obj.name = name
    obj.scale.x = scale_xy[0]
    obj.scale.y = scale_xy[1]
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    apply_bevel(obj, 0.08, 2)
    obj.data.materials.append(mat)
    return obj


def sphere(
    name: str,
    location: tuple[float, float, float],
    scale: tuple[float, float, float],
    mat: bpy.types.Material,
) -> bpy.types.Object:
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=1.0, location=location)
    obj = bpy.context.object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(mat)
    for polygon in obj.data.polygons:
        polygon.use_smooth = True
    return obj


def cone(
    name: str,
    location: tuple[float, float, float],
    radius: float,
    depth: float,
    mat: bpy.types.Material,
    rotation: tuple[float, float, float] = (0.0, 0.0, 0.0),
    vertices: int = 8,
) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cone_add(
        vertices=vertices,
        radius1=radius,
        radius2=0.02,
        depth=depth,
        location=location,
        rotation=rotation,
    )
    obj = bpy.context.object
    obj.name = name
    obj.data.materials.append(mat)
    return obj


def window(
    prefix: str,
    x: float,
    y: float,
    z: float,
    width: float,
    height: float,
    mats: dict[str, bpy.types.Material],
) -> None:
    box(f"{prefix}_Pane", (x, y, z), (width, 0.07, height), mats["glass"], bevel=0.025)
    for side in (-1.0, 1.0):
        box(
            f"{prefix}_FrameV_{side}",
            (x + side * (width + 0.09), y - 0.015, z),
            (0.09, 0.1, height + 0.14),
            mats["timber"],
            bevel=0.025,
        )
    for side in (-1.0, 1.0):
        box(
            f"{prefix}_FrameH_{side}",
            (x, y - 0.015, z + side * (height + 0.09)),
            (width + 0.18, 0.1, 0.09),
            mats["timber"],
            bevel=0.025,
        )
    box(f"{prefix}_Mullion", (x, y - 0.02, z), (0.055, 0.11, height), mats["timber"], bevel=0.018)


def doorway(prefix: str, y: float, mats: dict[str, bpy.types.Material], scale: float = 1.0) -> None:
    box(prefix + "_Door", (0.0, y, 1.15 * scale), (0.74 * scale, 0.12, 1.15 * scale), mats["door"], bevel=0.11)
    sphere(prefix + "_Arch", (0.0, y - 0.015, 2.28 * scale), (0.82 * scale, 0.18, 0.52 * scale), mats["door"])
    box(prefix + "_Lintel", (0.0, y - 0.06, 2.35 * scale), (1.02 * scale, 0.16, 0.15 * scale), mats["timber"], bevel=0.04)
    for side in (-1.0, 1.0):
        box(prefix + f"_Post_{side}", (side * 0.91 * scale, y - 0.04, 1.22 * scale), (0.14 * scale, 0.16, 1.22 * scale), mats["timber"], bevel=0.035)
    sphere(prefix + "_Knob", (0.43 * scale, y - 0.14, 1.18 * scale), (0.09, 0.055, 0.09), mats["metal"])


def roof_horns(prefix: str, z: float, span: float, mats: dict[str, bpy.types.Material]) -> None:
    for side in (-1.0, 1.0):
        cone(
            prefix + f"_Horn_{side}",
            (side * span, 0.0, z),
            0.18,
            1.45,
            mats["timber_light"],
            (0.0, side * 0.72, side * 0.18),
            7,
        )


def join_asset(objects: list[bpy.types.Object], name: str) -> bpy.types.Object:
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.join()
    joined = bpy.context.object
    joined.name = name
    joined.data.name = f"{name}Mesh"
    return joined


def objects_since(before: set[bpy.types.Object]) -> list[bpy.types.Object]:
    return [obj for obj in bpy.context.scene.objects if obj not in before and obj.type == "MESH"]


def build_roundhouse(name: str, mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    before = set(bpy.context.scene.objects)
    cylinder(name + "_Foundation", (0, 0, 0.34), 3.35, 0.68, mats["stone"], 12, (1.05, 0.88))
    cylinder(name + "_Wall", (0, 0, 2.15), 3.0, 3.5, mats["plaster"], 12, (1.05, 0.88))
    for x in (-2.18, 2.18):
        box(name + f"_FrontBeam_{x}", (x, -2.63, 2.15), (0.13, 0.12, 1.7), mats["timber"], rotation=(0, 0, x * 0.025), bevel=0.04)
    box(name + "_CrossBeam", (0, -2.65, 3.25), (2.75, 0.13, 0.14), mats["timber"], bevel=0.04)
    doorway(name, -2.75, mats)
    window(name + "_LeftWindow", -1.72, -2.73, 2.15, 0.48, 0.62, mats)
    window(name + "_RightWindow", 1.72, -2.73, 2.15, 0.48, 0.62, mats)
    roof_layer(name + "_RoofLower", (0, 0, 4.12), 3.75, 3.25, 0.48, (1.08, 0.92), mats["roof_dark"], 0.08)
    roof_layer(name + "_RoofMiddle", (0, 0, 4.54), 3.35, 2.72, 0.58, (1.06, 0.91), mats["roof"], -0.06)
    roof_layer(name + "_RoofCrown", (0, 0, 5.02), 2.8, 1.8, 0.62, (1.04, 0.9), mats["roof_light"], 0.05)
    roof_layer(name + "_RoofCap", (0, 0, 5.62), 1.86, 0.28, 0.72, (1.02, 0.9), mats["roof_dark"], -0.04)
    cylinder(name + "_Chimney", (2.05, 0.42, 5.35), 0.34, 2.5, mats["stone"], 8, (0.9, 1.0))
    roof_layer(name + "_ChimneyCap", (2.05, 0.42, 6.7), 0.54, 0.43, 0.24, (1, 1), mats["roof_dark"])
    roof_horns(name, 6.18, 0.48, mats)
    return join_asset(objects_since(before), name)


def build_workshop(name: str, mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    before = set(bpy.context.scene.objects)
    cylinder(name + "_Foundation", (0, 0, 0.36), 3.65, 0.72, mats["stone"], 12, (1.25, 0.88))
    cylinder(name + "_Wall", (0, 0, 2.05), 3.3, 3.35, mats["plaster_warm"], 12, (1.25, 0.88))
    doorway(name, -2.94, mats, 1.08)
    window(name + "_LeftWindow", -2.18, -2.94, 2.15, 0.58, 0.66, mats)
    window(name + "_RightWindow", 2.18, -2.94, 2.15, 0.58, 0.66, mats)
    for x in (-3.38, 3.38):
        box(name + f"_CornerBeam_{x}", (x, -2.7, 2.0), (0.15, 0.14, 1.65), mats["timber"], bevel=0.045)
    roof_layer(name + "_RoofLower", (0, 0, 3.95), 4.15, 3.7, 0.48, (1.28, 0.91), mats["roof_dark"], -0.04)
    roof_layer(name + "_RoofMiddle", (0, 0, 4.42), 3.72, 2.9, 0.64, (1.28, 0.9), mats["roof"], 0.04)
    roof_layer(name + "_RoofTop", (0, 0, 4.98), 2.98, 1.42, 0.72, (1.27, 0.9), mats["roof_light"], -0.03)
    roof_layer(name + "_RoofCap", (0, 0, 5.56), 1.45, 0.2, 0.6, (1.18, 0.9), mats["roof_dark"], 0.06)
    box(name + "_AwningBeam", (0, -3.72, 3.05), (2.3, 0.16, 0.14), mats["timber"], bevel=0.04)
    box(name + "_Awning", (0, -3.52, 3.42), (2.55, 1.05, 0.16), mats["roof"], rotation=(0.22, 0, 0), bevel=0.07)
    for x in (-2.25, 2.25):
        box(name + f"_AwningPost_{x}", (x, -4.1, 1.63), (0.12, 0.12, 1.62), mats["timber"], bevel=0.035)
    cylinder(name + "_Vent", (-2.85, 0.55, 5.2), 0.42, 2.65, mats["stone"], 8, (0.9, 1.0))
    roof_horns(name, 6.0, 0.5, mats)
    return join_asset(objects_since(before), name)


def build_tower_home(name: str, mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    before = set(bpy.context.scene.objects)
    cylinder(name + "_Foundation", (0, 0, 0.38), 3.1, 0.76, mats["stone"], 10, (1.02, 0.9))
    cylinder(name + "_LowerWall", (0, 0, 2.45), 2.78, 4.1, mats["plaster"], 10, (1.02, 0.9))
    doorway(name, -2.58, mats, 0.96)
    window(name + "_LowerWindowL", -1.65, -2.52, 2.35, 0.44, 0.62, mats)
    window(name + "_LowerWindowR", 1.65, -2.52, 2.35, 0.44, 0.62, mats)
    roof_layer(name + "_LowerEave", (0, 0, 4.38), 3.35, 2.88, 0.46, (1.05, 0.94), mats["roof_dark"], 0.05)
    cylinder(name + "_UpperWall", (0, 0, 5.55), 2.22, 2.25, mats["plaster_warm"], 10, (1.0, 0.9))
    window(name + "_UpperWindow", 0, -2.02, 5.7, 0.55, 0.66, mats)
    for x in (-1.72, 1.72):
        box(name + f"_UpperBeam_{x}", (x, -2.0, 5.55), (0.12, 0.12, 1.08), mats["timber"], bevel=0.035)
    roof_layer(name + "_UpperEave", (0, 0, 6.8), 2.85, 2.35, 0.5, (1.06, 0.94), mats["roof_dark"], -0.05)
    roof_layer(name + "_UpperRoof", (0, 0, 7.3), 2.42, 1.5, 0.68, (1.04, 0.93), mats["roof"], 0.04)
    roof_layer(name + "_UpperCap", (0, 0, 7.9), 1.52, 0.18, 0.72, (1.02, 0.92), mats["roof_light"], -0.04)
    roof_horns(name, 8.55, 0.48, mats)
    box(name + "_SideBalcony", (2.75, 0.15, 5.15), (1.05, 1.4, 0.13), mats["timber_light"], bevel=0.05)
    for y in (-1.05, 1.05):
        box(name + f"_BalconyRail_{y}", (3.68, y, 5.65), (0.08, 0.08, 0.55), mats["timber"], bevel=0.025)
    return join_asset(objects_since(before), name)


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


def look_at(obj: bpy.types.Object, point: tuple[float, float, float]) -> None:
    direction = Vector(point) - obj.location
    obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()


def setup_preview(buildings: list[bpy.types.Object], mats: dict[str, bpy.types.Material]) -> None:
    placements = [(-8.3, 2.1, 0.0), (0.0, 2.2, 0.0), (8.0, 2.2, 0.0)]
    for building, placement in zip(buildings, placements):
        building.location = placement
    bpy.ops.mesh.primitive_plane_add(size=34.0, location=(0.0, 1.0, -0.04))
    ground = bpy.context.object
    ground.name = "PreviewGround"
    ground.data.materials.append(mats["ground"])
    bpy.ops.object.light_add(type="AREA", location=(-10.0, -10.0, 18.0))
    key = bpy.context.object
    key.data.energy = 2100.0
    key.data.shape = "DISK"
    key.data.size = 9.0
    key.data.color = (1.0, 0.74, 0.48)
    look_at(key, (0.0, 2.0, 4.0))
    bpy.ops.object.light_add(type="AREA", location=(11.0, -2.0, 13.0))
    fill = bpy.context.object
    fill.data.energy = 1250.0
    fill.data.size = 10.0
    fill.data.color = (0.35, 0.58, 1.0)
    look_at(fill, (0.0, 2.0, 4.0))
    bpy.ops.object.camera_add(location=(21.0, -31.0, 15.0))
    camera = bpy.context.object
    camera.data.lens = 52.0
    look_at(camera, (0.0, 2.0, 4.1))
    bpy.context.scene.camera = camera
    world = bpy.context.scene.world or bpy.data.worlds.new("VillagePreviewWorld")
    bpy.context.scene.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.025, 0.07, 0.12, 1.0)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.38
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE_NEXT"
    scene.render.resolution_x = 1440
    scene.render.resolution_y = 820
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.filepath = str(PREVIEW_PATH)
    scene.view_settings.look = "AgX - Medium High Contrast"


def main() -> None:
    SOURCE_DIR.mkdir(parents=True, exist_ok=True)
    EXPORT_DIR.mkdir(parents=True, exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
    clear_scene()
    mats = {
        # The novels describe Glade's buildings as hardened cloud-walls with an
        # iridescent sheen, not ordinary earth plaster. A restrained metallic
        # response preserves that pearly cloud character under the Glade sun.
        "plaster": material("Hardened Pearl Cloud Wall", (0.48, 0.59, 0.66, 1.0), 0.48, 0.1),
        "plaster_warm": material("Sunlit Hardened Cloud Wall", (0.62, 0.52, 0.34, 1.0), 0.5, 0.08),
        "timber": material("Deep Glade Timber", (0.12, 0.048, 0.018, 1.0), 0.7),
        "timber_light": material("Carved Amber Timber", (0.42, 0.17, 0.035, 1.0), 0.68),
        # The Glade's strong sun lifts imported glTF colors considerably, so the
        # source shingles stay saturated and earthy instead of bleaching yellow.
        "roof_dark": material("Roof Shadow", (0.18, 0.035, 0.008, 1.0), 0.79),
        "roof": material("Burnished Orange Shingle", (0.49, 0.105, 0.012, 1.0), 0.74),
        "roof_light": material("Sunlit Orange Shingle", (0.69, 0.24, 0.025, 1.0), 0.7),
        "stone": material("Compressed Cloud Foundation", (0.36, 0.5, 0.58, 1.0), 0.5, 0.08),
        "door": material("Village Door", (0.18, 0.065, 0.02, 1.0), 0.73),
        "metal": material("Cloud Brass", (0.72, 0.47, 0.09, 1.0), 0.32, 0.65),
        "glass": material("Village Window Glow", (0.02, 0.54, 0.72, 1.0), 0.16, 0.08, (0.0, 0.28, 0.48, 1.0)),
        "ground": material("Preview Meadow", (0.065, 0.22, 0.055, 1.0), 0.92),
    }
    roundhouse = build_roundhouse("GladeRoundhouse", mats)
    export_asset(roundhouse, "glade_roundhouse.glb")
    workshop = build_workshop("GladeWorkshop", mats)
    export_asset(workshop, "glade_workshop.glb")
    tower_home = build_tower_home("GladeTowerHome", mats)
    export_asset(tower_home, "glade_tower_home.glb")
    setup_preview([roundhouse, workshop, tower_home], mats)
    bpy.ops.wm.save_as_mainfile(filepath=str(BLEND_PATH))
    bpy.ops.render.render(write_still=True)
    print(f"GLADE_VILLAGE_BLEND {BLEND_PATH}")
    print(f"GLADE_VILLAGE_PREVIEW {PREVIEW_PATH}")


if __name__ == "__main__":
    main()
