"""Build original authored creature replacements for the Glade forests.

The silhouettes are informed by creature roles visible in the preserved Cloud
Shifters playthrough: a very large round storm bird and a dark bristled forest
quadruped.  Geometry and materials here are newly authored and redistributable.
Separate named parts are retained in the GLBs so Godot can animate wings, heads,
and bodies without a heavyweight skeletal rig.
"""

from __future__ import annotations

import math
from pathlib import Path

import bpy
from mathutils import Vector


ROOT = Path(__file__).resolve().parents[2]
SOURCE_DIR = ROOT / "art_source" / "blender"
EXPORT_DIR = ROOT / "game" / "assets" / "art" / "blender" / "creatures"
BLEND_PATH = SOURCE_DIR / "glade_creatures.blend"
PREVIEW_PATH = EXPORT_DIR / "glade_creatures_preview.png"


def clear_scene() -> None:
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for datablocks in (
        bpy.data.meshes,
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
    roughness: float = 0.72,
    emission: tuple[float, float, float, float] | None = None,
) -> bpy.types.Material:
    result = bpy.data.materials.new(name)
    result.diffuse_color = color
    result.use_nodes = True
    principled = result.node_tree.nodes.get("Principled BSDF")
    principled.inputs["Base Color"].default_value = color
    principled.inputs["Roughness"].default_value = roughness
    principled.inputs["Specular IOR Level"].default_value = 0.28
    if emission is not None:
        principled.inputs["Emission Color"].default_value = emission
        principled.inputs["Emission Strength"].default_value = 2.2
    return result


def empty(name: str, parent: bpy.types.Object | None = None) -> bpy.types.Object:
    obj = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(obj)
    obj.parent = parent
    return obj


def ico(
    name: str,
    location: tuple[float, float, float],
    scale: tuple[float, float, float],
    mat: bpy.types.Material,
    parent: bpy.types.Object,
    subdivisions: int = 2,
    rotation: tuple[float, float, float] = (0.0, 0.0, 0.0),
) -> bpy.types.Object:
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=subdivisions, radius=1.0)
    obj = bpy.context.object
    obj.name = name
    obj.parent = parent
    obj.location = location
    obj.scale = scale
    obj.rotation_euler = rotation
    obj.data.materials.append(mat)
    for polygon in obj.data.polygons:
        polygon.use_smooth = True
    return obj


def cylinder(
    name: str,
    location: tuple[float, float, float],
    radius: float,
    depth: float,
    mat: bpy.types.Material,
    parent: bpy.types.Object,
    rotation: tuple[float, float, float] = (0.0, 0.0, 0.0),
    vertices: int = 8,
) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth)
    obj = bpy.context.object
    obj.name = name
    obj.parent = parent
    obj.location = location
    obj.rotation_euler = rotation
    obj.data.materials.append(mat)
    return obj


def cone(
    name: str,
    location: tuple[float, float, float],
    radius: float,
    depth: float,
    mat: bpy.types.Material,
    parent: bpy.types.Object,
    rotation: tuple[float, float, float] = (0.0, 0.0, 0.0),
    vertices: int = 6,
) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cone_add(vertices=vertices, radius1=radius, radius2=0.02, depth=depth)
    obj = bpy.context.object
    obj.name = name
    obj.parent = parent
    obj.location = location
    obj.rotation_euler = rotation
    obj.data.materials.append(mat)
    return obj


def build_stormbird(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    root = empty("GladeStormbird")
    body = empty("Body", root)
    ico("BodyMass", (0.0, 0.0, 2.25), (1.5, 1.18, 1.5), mats["bird_blue"], body, 3)
    ico("Breast", (0.0, -0.96, 2.12), (0.92, 0.38, 1.05), mats["bird_white"], body, 2)
    ico("Face", (0.0, -0.9, 3.18), (0.88, 0.48, 0.72), mats["bird_white"], body, 2)
    ico("Brow", (0.0, -1.18, 3.45), (0.76, 0.18, 0.28), mats["bird_sky"], body, 2)

    for side, label in ((-1.0, "L"), (1.0, "R")):
        ico(f"EyeSocket_{label}", (side * 0.32, -1.32, 3.28), (0.19, 0.12, 0.22), mats["ink"], body, 2)
        ico(f"EyeGlow_{label}", (side * 0.32, -1.415, 3.3), (0.095, 0.055, 0.11), mats["amber"], body, 2)
    cone("Beak", (0.0, -1.55, 2.98), 0.31, 0.78, mats["beak"], body, (math.pi * 0.5, 0.0, 0.0), 5)

    # A three-pronged swept crest makes the profile legible from a distance.
    for index, x in enumerate((-0.3, 0.0, 0.3)):
        cone(
            f"Crest_{index}",
            (x, 0.05 + abs(x) * 0.2, 4.02 + (0.15 if index == 1 else 0.0)),
            0.22,
            1.18 if index == 1 else 0.92,
            mats["bird_sky"],
            body,
            (0.0, (-0.22 if x < 0 else 0.22), 0.0),
            5,
        )

    # Named empty shoulder roots remain separate in the GLB for runtime flapping.
    for side, label in ((-1.0, "L"), (1.0, "R")):
        wing = empty(f"Wing_{label}", root)
        wing.location = (side * 1.02, 0.05, 2.6)
        feather_data = (
            (2.35, 0.55, -0.18, 0.0),
            (2.75, 0.48, 0.04, 0.28),
            (3.05, 0.39, 0.16, 0.56),
            (2.78, 0.32, 0.22, 0.83),
        )
        for index, (length, width, lift, y_offset) in enumerate(feather_data):
            ico(
                f"Wing_{label}_Feather_{index}",
                (side * (length * 0.48), y_offset - 0.25, lift),
                (length * 0.56, 0.22, width),
                mats["bird_sky"] if index < 2 else mats["bird_white"],
                wing,
                2,
                (0.0, side * (0.08 + index * 0.035), side * (0.02 + index * 0.025)),
            )

    tail = empty("Tail", root)
    for index, x in enumerate((-0.62, 0.0, 0.62)):
        ico(
            f"TailFeather_{index}",
            (x, 1.12 + abs(x) * 0.18, 1.92 - abs(x) * 0.18),
            (0.42, 1.18, 0.24),
            mats["bird_white"] if index != 1 else mats["bird_sky"],
            tail,
            2,
            (0.1, 0.0, -x * 0.13),
        )

    for side, label in ((-1.0, "L"), (1.0, "R")):
        leg = empty(f"Leg_{label}", root)
        leg.location = (side * 0.42, -0.12, 0.78)
        cylinder(f"Shin_{label}", (0.0, 0.0, 0.0), 0.105, 0.82, mats["talon"], leg, vertices=7)
        for toe_index, toe_x in enumerate((-0.18, 0.0, 0.18)):
            cone(
                f"Talon_{label}_{toe_index}",
                (toe_x, -0.38, -0.4),
                0.09,
                0.52,
                mats["talon"],
                leg,
                (math.pi * 0.5, 0.0, 0.0),
                5,
            )
    return root


def build_bramble_boar(mats: dict[str, bpy.types.Material]) -> bpy.types.Object:
    root = empty("BrambleBoar")
    body = empty("Body", root)
    ico("BoarBody", (0.0, 0.15, 1.2), (0.92, 1.55, 0.88), mats["boar_hide"], body, 2)
    ico("ShoulderMass", (0.0, -0.72, 1.34), (1.02, 0.82, 0.9), mats["boar_bark"], body, 2)
    head = empty("Head", root)
    head.location = (0.0, -1.22, 1.25)
    ico("BoarHead", (0.0, -0.28, 0.0), (0.78, 0.72, 0.68), mats["boar_hide"], head, 2)
    ico("Snout", (0.0, -0.92, -0.12), (0.55, 0.5, 0.36), mats["boar_bark"], head, 2)
    for side, label in ((-1.0, "L"), (1.0, "R")):
        ico(f"BoarEye_{label}", (side * 0.34, -0.82, 0.18), (0.09, 0.07, 0.1), mats["red_eye"], head, 2)
        cone(
            f"Tusk_{label}",
            (side * 0.48, -1.05, -0.26),
            0.12,
            0.64,
            mats["tusk"],
            head,
            (math.pi * 0.42, side * 0.2, 0.0),
            7,
        )
        ico(
            f"Ear_{label}",
            (side * 0.57, -0.3, 0.57),
            (0.3, 0.13, 0.42),
            mats["boar_bark"],
            head,
            1,
            (0.0, side * 0.34, side * 0.28),
        )

    for index in range(8):
        z = 1.9 + math.sin(index * 0.7) * 0.12
        y = -0.85 + index * 0.26
        cone(
            f"BackBristle_{index}",
            (0.0, y, z),
            0.17 + (index % 3) * 0.025,
            0.78 + (index % 2) * 0.18,
            mats["bramble"],
            body,
            (0.08 * math.sin(index), 0.0, 0.0),
            6,
        )
    for side, label in ((-1.0, "L"), (1.0, "R")):
        for front, suffix in ((-0.62, "Front"), (0.88, "Rear")):
            leg = empty(f"Leg_{label}_{suffix}", root)
            leg.location = (side * 0.58, front, 0.62)
            cylinder("Upper", (0.0, 0.0, 0.0), 0.18, 0.72, mats["boar_hide"], leg, vertices=7)
            ico("Hoof", (0.0, -0.08, -0.4), (0.24, 0.34, 0.2), mats["talon"], leg, 1)
    cone("TailSpike", (0.0, 1.72, 1.34), 0.16, 0.88, mats["bramble"], body, (math.pi * 0.5, 0.0, 0.0), 6)
    return root


def descendants(root: bpy.types.Object) -> list[bpy.types.Object]:
    result = [root]
    for child in root.children:
        result.extend(descendants(child))
    return result


def export_asset(root: bpy.types.Object, filename: str) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    for obj in descendants(root):
        obj.select_set(True)
    bpy.context.view_layer.objects.active = root
    bpy.ops.export_scene.gltf(
        filepath=str(EXPORT_DIR / filename),
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_yup=True,
        export_normals=True,
        export_materials="EXPORT",
    )


def look_at(obj: bpy.types.Object, target: tuple[float, float, float]) -> None:
    direction = Vector(target) - obj.location
    obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()


def build_preview(stormbird: bpy.types.Object, boar: bpy.types.Object) -> None:
    stormbird.location = (-3.2, 0.0, 0.0)
    boar.location = (3.0, 0.25, 0.0)
    camera_data = bpy.data.cameras.new("CreaturePreviewCamera")
    camera = bpy.data.objects.new("CreaturePreviewCamera", camera_data)
    bpy.context.collection.objects.link(camera)
    camera.location = (10.8, -17.5, 7.8)
    camera.data.lens = 55
    look_at(camera, (0.0, 0.0, 2.0))
    bpy.context.scene.camera = camera
    key_data = bpy.data.lights.new("CreatureKey", "AREA")
    key_data.energy = 1150
    key_data.shape = "DISK"
    key_data.size = 6.0
    key = bpy.data.objects.new("CreatureKey", key_data)
    bpy.context.collection.objects.link(key)
    key.location = (-5.5, -7.0, 10.0)
    look_at(key, (0.0, 0.0, 2.0))
    fill_data = bpy.data.lights.new("CreatureFill", "AREA")
    fill_data.energy = 680
    fill_data.color = (0.34, 0.58, 1.0)
    fill_data.size = 5.0
    fill = bpy.data.objects.new("CreatureFill", fill_data)
    bpy.context.collection.objects.link(fill)
    fill.location = (7.0, 1.0, 6.0)
    look_at(fill, (0.0, 0.0, 1.6))
    bpy.ops.mesh.primitive_plane_add(size=26, location=(0.0, 0.0, -0.04))
    ground = bpy.context.object
    ground.name = "PreviewGround"
    ground.data.materials.append(material("PreviewGroundMaterial", (0.035, 0.075, 0.055, 1.0), 0.9))
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE_NEXT"
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 720
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.filepath = str(PREVIEW_PATH)
    scene.world.color = (0.025, 0.045, 0.08)
    bpy.ops.wm.save_as_mainfile(filepath=str(BLEND_PATH))
    bpy.ops.render.render(write_still=True)


def main() -> None:
    SOURCE_DIR.mkdir(parents=True, exist_ok=True)
    EXPORT_DIR.mkdir(parents=True, exist_ok=True)
    clear_scene()
    mats = {
        "bird_blue": material("Stormbird Deep Blue", (0.035, 0.18, 0.48, 1.0), 0.6),
        "bird_sky": material("Stormbird Sky Feathers", (0.12, 0.49, 0.9, 1.0), 0.58),
        "bird_white": material("Stormbird Cloud Feathers", (0.83, 0.95, 1.0, 1.0), 0.72),
        "ink": material("Creature Ink", (0.012, 0.018, 0.03, 1.0), 0.45),
        "amber": material("Stormbird Amber Eyes", (1.0, 0.45, 0.025, 1.0), 0.22, (1.0, 0.13, 0.01, 1.0)),
        "beak": material("Stormbird Beak", (0.88, 0.38, 0.05, 1.0), 0.6),
        "talon": material("Creature Talon", (0.08, 0.095, 0.12, 1.0), 0.48),
        "boar_hide": material("Bramble Boar Hide", (0.075, 0.055, 0.07, 1.0), 0.86),
        "boar_bark": material("Bramble Boar Bark", (0.18, 0.095, 0.055, 1.0), 0.91),
        "bramble": material("Bramble Spines", (0.04, 0.11, 0.065, 1.0), 0.88),
        "red_eye": material("Bramble Red Eyes", (0.9, 0.025, 0.012, 1.0), 0.18, (0.8, 0.0, 0.0, 1.0)),
        "tusk": material("Bramble Tusks", (0.76, 0.72, 0.57, 1.0), 0.7),
    }
    stormbird = build_stormbird(mats)
    export_asset(stormbird, "glade_stormbird.glb")
    boar = build_bramble_boar(mats)
    export_asset(boar, "bramble_boar.glb")
    build_preview(stormbird, boar)
    print(f"Wrote {BLEND_PATH}")
    print(f"Wrote {EXPORT_DIR / 'glade_stormbird.glb'}")
    print(f"Wrote {EXPORT_DIR / 'bramble_boar.glb'}")
    print(f"Wrote {PREVIEW_PATH}")


if __name__ == "__main__":
    main()
