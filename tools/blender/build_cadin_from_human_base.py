"""Build Cadin from Blender Studio's CC0 stylized male human base mesh.

This is the higher-quality successor to the deterministic primitive prototype.
It preserves the established Godot-facing rig, socket, and animation names while
using continuous human topology, fitted clothing layers, UV textures, and an
organic face/hands/feet silhouette.
"""

from __future__ import annotations

import json
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_cloud_shifter_hero as legacy


ROOT = Path(__file__).resolve().parents[2]
BASE_BLEND = ROOT / "art_source" / "third_party" / "blender_studio_human_base_meshes" / "stylized_male_base.blend"
SOURCE_PATH = ROOT / "art_source" / "blender" / "cadin_human_base.blend"
OUTPUT_DIR = ROOT / "game" / "assets" / "art" / "blender"
GLB_PATH = OUTPUT_DIR / "cadin_human_base.glb"
PREVIEW_PATH = OUTPUT_DIR / "cadin_human_base_preview.png"
TEXTURE_DIR = OUTPUT_DIR / "textures"


def load_texture_image(name: str, filename: str) -> bpy.types.Image:
    path = TEXTURE_DIR / filename
    if not path.exists():
        raise FileNotFoundError(
            f"Missing {path}; run tools/generate_cadin_textures.py before the Blender build"
        )
    image = bpy.data.images.load(str(path), check_existing=False)
    image.name = name
    image.colorspace_settings.name = "sRGB"
    return image


def textured_material(
    name: str,
    image: bpy.types.Image,
    *,
    roughness: float,
    metallic: float = 0.0,
) -> bpy.types.Material:
    value = bpy.data.materials.new(name)
    value.use_nodes = True
    nodes = value.node_tree.nodes
    links = value.node_tree.links
    bsdf = nodes.get("Principled BSDF")
    texture = nodes.new("ShaderNodeTexImage")
    texture.image = image
    links.new(texture.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    return value


def load_body(hero_collection: bpy.types.Collection, skin: bpy.types.Material) -> bpy.types.Object:
    with bpy.data.libraries.load(str(BASE_BLEND), link=False) as (source, target):
        target.objects = ["Cadin_CC0_Base_Body"]
    body = target.objects[0]
    hero_collection.objects.link(body)
    body.data = body.data.copy()
    body.name = "Cadin_Organic_Body"
    body.data.name = "Cadin_Organic_Body_Mesh"
    body.scale = Vector((2.10, 2.10, 2.10))
    bpy.context.view_layer.objects.active = body
    body.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    body.select_set(False)

    minimum_z = min(vertex.co.z for vertex in body.data.vertices)
    for vertex in body.data.vertices:
        vertex.co.z -= minimum_z
        z = vertex.co.z
        # Slightly larger youthful head, narrow waist, and athletic upper chest.
        if z > 3.10:
            blend = min(1.0, (z - 3.10) / 0.35)
            vertex.co.x *= 1.0 + 0.035 * blend
            vertex.co.y *= 1.0 + 0.025 * blend
        elif 1.70 < z < 2.25:
            waist_blend = math.sin((z - 1.70) / 0.55 * math.pi)
            vertex.co.x *= 1.0 - 0.045 * waist_blend
        elif 2.45 < z < 2.95:
            chest_blend = math.sin((z - 2.45) / 0.50 * math.pi)
            vertex.co.x *= 1.0 + 0.025 * chest_blend
    body.data.update()
    body.data.materials.clear()
    body.data.materials.append(skin)
    for polygon in body.data.polygons:
        polygon.use_smooth = True
    return body


def build_armature(hero_collection: bpy.types.Collection) -> bpy.types.Object:
    armature_data = bpy.data.armatures.new("CadinRig")
    armature = bpy.data.objects.new("CadinRig", armature_data)
    hero_collection.objects.link(armature)
    bpy.context.view_layer.objects.active = armature
    armature.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bones: dict[str, bpy.types.EditBone] = {}

    def add(
        name: str,
        head: tuple[float, float, float],
        tail: tuple[float, float, float],
        parent: str | None = None,
        connected: bool = False,
        deform: bool = True,
    ) -> None:
        bone = armature_data.edit_bones.new(name)
        bone.head = head
        bone.tail = tail
        bone.use_deform = deform
        if parent is not None:
            bone.parent = bones[parent]
            bone.use_connect = connected
        bones[name] = bone

    add("root", (0.0, 0.0, 0.0), (0.0, 0.0, 0.35), deform=False)
    add("hips", (0.0, 0.035, 1.53), (0.0, 0.035, 1.86), "root")
    add("spine", (0.0, 0.035, 1.86), (0.0, 0.030, 2.40), "hips", True)
    add("chest", (0.0, 0.030, 2.40), (0.0, 0.025, 2.94), "spine", True)
    add("neck", (0.0, 0.015, 2.94), (0.0, 0.000, 3.22), "chest", True)
    add("head", (0.0, 0.000, 3.22), (0.0, 0.000, 3.72), "neck", True)
    for side, sign in (("L", 1.0), ("R", -1.0)):
        add(f"upper_arm.{side}", (0.39 * sign, 0.020, 2.83), (0.67 * sign, 0.015, 2.30), "chest")
        add(f"forearm.{side}", (0.67 * sign, 0.015, 2.30), (0.79 * sign, -0.005, 1.76), f"upper_arm.{side}", True)
        add(f"hand.{side}", (0.79 * sign, -0.005, 1.76), (0.83 * sign, -0.055, 1.50), f"forearm.{side}", True)
        add(f"upper_leg.{side}", (0.18 * sign, 0.035, 1.55), (0.19 * sign, 0.035, 0.86), "hips")
        add(f"lower_leg.{side}", (0.19 * sign, 0.035, 0.86), (0.19 * sign, 0.015, 0.22), f"upper_leg.{side}", True)
        add(f"foot.{side}", (0.19 * sign, 0.015, 0.22), (0.19 * sign, -0.34, 0.10), f"lower_leg.{side}", True)
    bpy.ops.object.mode_set(mode="OBJECT")
    armature.show_in_front = True
    armature.select_set(False)
    return armature


def bind_body(body: bpy.types.Object, armature: bpy.types.Object) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    body.select_set(True)
    armature.select_set(True)
    bpy.context.view_layer.objects.active = armature
    bpy.ops.object.parent_set(type="ARMATURE_AUTO")
    body.select_set(False)
    armature.select_set(False)


def fitted_region(
    body: bpy.types.Object,
    hero_collection: bpy.types.Collection,
    name: str,
    keep,
    material: bpy.types.Material,
    offset: float,
) -> bpy.types.Object:
    result = body.copy()
    result.data = body.data.copy()
    result.name = name
    hero_collection.objects.link(result)
    result.data.materials.clear()
    result.data.materials.append(material)
    mesh = bmesh.new()
    mesh.from_mesh(result.data)
    mesh.verts.ensure_lookup_table()
    remove = [vertex for vertex in mesh.verts if not keep(vertex.co)]
    bmesh.ops.delete(mesh, geom=remove, context="VERTS")
    mesh.normal_update()
    for vertex in mesh.verts:
        vertex.co += vertex.normal * offset
    mesh.to_mesh(result.data)
    mesh.free()
    result.data.update()
    for polygon in result.data.polygons:
        polygon.use_smooth = True
    return result


def add_uv_sphere(
    name: str,
    location: tuple[float, float, float],
    scale: tuple[float, float, float],
    material: bpy.types.Material,
    bone: str,
    hero_collection: bpy.types.Collection,
) -> bpy.types.Object:
    bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=16, location=location)
    obj = bpy.context.object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return legacy.finish_part(obj, material, bone, hero_collection)


def build_outfit(
    body: bpy.types.Object,
    armature: bpy.types.Object,
    hero_collection: bpy.types.Collection,
    materials: dict[str, bpy.types.Material],
) -> tuple[bpy.types.Object, bpy.types.Object, bpy.types.Object]:
    character_parts: list[bpy.types.Object] = [body]
    shirt = fitted_region(
        body,
        hero_collection,
        "Cream fitted shirt",
        lambda co: (1.72 < co.z < 2.96 and abs(co.x) < 0.49) or (2.08 < co.z < 2.87 and abs(co.x) >= 0.39),
        materials["cream"],
        0.025,
    )
    pants = fitted_region(
        body,
        hero_collection,
        "Navy fitted trousers",
        lambda co: 0.46 < co.z < 1.82 and abs(co.x) < 0.39,
        materials["navy"],
        0.028,
    )
    vest = fitted_region(
        body,
        hero_collection,
        "Navy split vest",
        lambda co: (
            1.82 < co.z < 2.88
            and abs(co.x) < 0.47
            and not (co.y < -0.08 and abs(co.x) < 0.17 and co.z > 1.94)
        ),
        materials["navy_edge"],
        0.050,
    )
    bracers = fitted_region(
        body,
        hero_collection,
        "Leather fitted bracers",
        lambda co: 1.62 < co.z < 2.14 and abs(co.x) > 0.55,
        materials["leather"],
        0.030,
    )
    boots = fitted_region(
        body,
        hero_collection,
        "Leather fitted boots",
        lambda co: co.z < 0.70 and abs(co.x) < 0.36,
        materials["leather"],
        0.035,
    )
    hair_cap = fitted_region(
        body,
        hero_collection,
        "Fitted swept hair cap",
        lambda co: co.z > 3.47 and co.y > -0.16,
        materials["hair"],
        0.035,
    )
    character_parts.extend((shirt, pants, vest, bracers, boots, hair_cap))

    legacy.HERO_PARTS.clear()
    for side, sign in (("L", 1.0), ("R", -1.0)):
        legacy.add_ellipsoid(
            f"Layered shoulder guard {side}",
            (0.43 * sign, -0.005, 2.76),
            (0.135, 0.145, 0.075),
            materials["leather"],
            f"upper_arm.{side}",
            hero_collection,
            subdivisions=3,
        )
        legacy.add_torus(
            f"Bracer silver rim {side}",
            (0.73 * sign, -0.005, 2.04),
            0.105,
            0.018,
            materials["silver"],
            f"forearm.{side}",
            hero_collection,
            rotation=(0.0, math.radians(8) * sign, math.radians(10) * sign),
        )
    legacy.add_elliptical_torus("Fitted leather belt", (0.0, 0.025, 1.83), 0.30, 0.185, 0.035, materials["leather"], "hips", hero_collection)
    legacy.add_beveled_cube("Silver belt clasp", (0.0, -0.200, 1.83), (0.065, 0.020, 0.055), materials["silver"], "hips", hero_collection, bevel=0.020)
    legacy.add_beveled_cube("Harness left", (-0.16, -0.255, 2.39), (0.043, 0.023, 0.56), materials["leather_edge"], "chest", hero_collection, rotation=(0.0, math.radians(-20), 0.0), bevel=0.025)
    legacy.add_beveled_cube("Harness right", (0.16, -0.257, 2.39), (0.039, 0.022, 0.52), materials["leather"], "chest", hero_collection, rotation=(0.0, math.radians(20), 0.0), bevel=0.023)

    legacy.add_ellipsoid("Medallion center", (0.0, -0.287, 2.43), (0.12, 0.020, 0.14), materials["medallion"], "chest", hero_collection, subdivisions=3)
    legacy.add_torus("Medallion bezel", (0.0, -0.282, 2.43), 0.137, 0.023, materials["silver"], "chest", hero_collection, rotation=(math.radians(90), 0.0, 0.0))
    legacy.add_ellipsoid("Medallion green L", (-0.052, -0.310, 2.455), (0.026, 0.013, 0.031), materials["green"], "chest", hero_collection)
    legacy.add_ellipsoid("Medallion green R", (0.052, -0.310, 2.455), (0.026, 0.013, 0.031), materials["green"], "chest", hero_collection)
    legacy.add_ellipsoid("Medallion blue", (0.0, -0.310, 2.375), (0.026, 0.013, 0.031), materials["blue"], "chest", hero_collection)

    eye_white = materials["eye_white"]
    eye_dark = materials["eye_dark"]
    for side, sign in (("L", 1.0), ("R", -1.0)):
        add_uv_sphere(f"Eye white {side}", (0.078 * sign, -0.244, 3.43), (0.046, 0.027, 0.034), eye_white, "head", hero_collection)
        add_uv_sphere(f"Eye iris {side}", (0.078 * sign, -0.269, 3.43), (0.017, 0.007, 0.020), eye_dark, "head", hero_collection)
        legacy.add_tapered_segment(
            f"Expressive brow {side}",
            (0.025 * sign, -0.287, 3.515),
            (0.145 * sign, -0.278, 3.535),
            0.013,
            0.008,
            materials["hair"],
            "head",
            hero_collection,
            vertices=10,
            bevel=0.005,
        )

    layered_locks = [
        (-0.20, -0.12, 3.59, 0.105, 0.052, 0.150, -8, -58, 14),
        (-0.10, -0.16, 3.64, 0.105, 0.050, 0.160, -8, -52, 8),
        (0.02, -0.16, 3.66, 0.100, 0.048, 0.155, -7, -45, 1),
        (0.13, -0.14, 3.63, 0.095, 0.050, 0.148, -7, -38, -7),
        (0.22, -0.09, 3.59, 0.085, 0.054, 0.138, -7, -29, -14),
        (-0.25, -0.04, 3.54, 0.074, 0.058, 0.145, -6, -60, 18),
        (0.25, -0.02, 3.54, 0.072, 0.058, 0.142, -7, -32, -17),
        (-0.16, 0.10, 3.68, 0.085, 0.064, 0.150, 15, -45, 13),
        (0.00, 0.12, 3.70, 0.085, 0.064, 0.150, 17, -28, 2),
        (0.17, 0.10, 3.66, 0.080, 0.063, 0.142, 16, -16, -12),
    ]
    for index, lock in enumerate(layered_locks):
        x, y, z, sx, sy, sz, rx, ry, rz = lock
        legacy.add_ellipsoid(
            f"Layered hair lock {index:02d}",
            (x, y, z),
            (sx, sy, sz),
            materials["hair"],
            "head",
            hero_collection,
            rotation=(math.radians(rx), math.radians(ry), math.radians(rz)),
        )

    hair_locks = [
        ((-0.20, -0.06, 3.55), (-0.33, -0.14, 3.64), 0.075),
        ((-0.12, -0.10, 3.60), (-0.20, -0.22, 3.70), 0.075),
        ((-0.02, -0.12, 3.62), (-0.06, -0.25, 3.73), 0.073),
        ((0.09, -0.11, 3.61), (0.16, -0.23, 3.70), 0.070),
        ((0.19, -0.07, 3.57), (0.31, -0.15, 3.64), 0.068),
        ((-0.18, 0.04, 3.66), (-0.28, 0.05, 3.82), 0.072),
        ((-0.04, 0.06, 3.69), (-0.03, 0.07, 3.88), 0.074),
        ((0.11, 0.05, 3.67), (0.20, 0.06, 3.84), 0.070),
        ((-0.25, 0.05, 3.55), (-0.36, 0.09, 3.60), 0.065),
        ((0.24, 0.06, 3.55), (0.35, 0.11, 3.62), 0.063),
    ]
    for index, (start, end, radius) in enumerate(hair_locks):
        legacy.add_tapered_segment(
            f"Layered swept hair {index:02d}", start, end, radius, 0.018,
            materials["hair"], "head", hero_collection, vertices=12, bevel=0.016,
        )

    character_parts.extend(legacy.HERO_PARTS)
    bpy.ops.object.select_all(action="DESELECT")
    for part in character_parts:
        part.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.join()
    mesh = bpy.context.object
    mesh.name = "Cadin_HumanBase_Mesh"
    mesh.data.name = "Cadin_HumanBase_MeshData"
    legacy.HERO_PARTS.clear()

    socket = bpy.data.objects.new("WeaponSocket", None)
    hero_collection.objects.link(socket)
    socket.empty_display_type = "ARROWS"
    socket.empty_display_size = 0.18
    socket.parent = armature
    socket.parent_type = "BONE"
    socket.parent_bone = "hand.R"
    socket.location = (0.0, -0.09, 0.025)
    socket.rotation_euler = (math.radians(90), 0.0, 0.0)

    legacy.add_beveled_cube("Sword blade", (0.0, 0.0, 1.03), (0.065, 0.026, 0.62), materials["silver"], "hand.R", hero_collection, bevel=0.030)
    legacy.add_beveled_cube("Sword aura fuller", (0.0, -0.030, 1.03), (0.016, 0.010, 0.50), materials["green"], "hand.R", hero_collection, bevel=0.010)
    legacy.add_tapered_segment("Sword guard", (-0.21, 0.0, 0.38), (0.21, 0.0, 0.38), 0.045, 0.045, materials["navy"], "hand.R", hero_collection, vertices=12, bevel=0.020)
    legacy.add_tapered_segment("Sword grip", (0.0, 0.0, -0.01), (0.0, 0.0, 0.33), 0.047, 0.040, materials["leather"], "hand.R", hero_collection, vertices=12, bevel=0.016)
    legacy.add_ellipsoid("Sword pommel", (0.0, 0.0, -0.09), (0.068, 0.050, 0.068), materials["silver"], "hand.R", hero_collection)
    bpy.ops.object.select_all(action="DESELECT")
    for part in legacy.HERO_PARTS:
        part.select_set(True)
    bpy.context.view_layer.objects.active = legacy.HERO_PARTS[0]
    bpy.ops.object.join()
    sword = bpy.context.object
    sword.name = "EquippedWeapon"
    bpy.context.scene.cursor.location = (0.0, 0.0, 0.0)
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    sword.parent = socket
    sword.matrix_parent_inverse = Matrix.Identity(4)
    sword.matrix_basis = Matrix.Identity(4)
    sword.hide_render = True
    legacy.HERO_PARTS.clear()
    return mesh, socket, sword


def build_materials() -> dict[str, bpy.types.Material]:
    images = {
        "skin": load_texture_image("Cadin Skin Texture", "cadin_skin_base.png"),
        "cream": load_texture_image("Cadin Cream Cloth Texture", "cadin_cream_cloth.png"),
        "navy": load_texture_image("Cadin Navy Cloth Texture", "cadin_navy_cloth.png"),
        "leather": load_texture_image("Cadin Leather Texture", "cadin_leather.png"),
        "hair": load_texture_image("Cadin Hair Texture", "cadin_hair.png"),
    }
    return {
        "skin": textured_material("Cadin_Skin_Painted", images["skin"], roughness=0.58),
        "cream": textured_material("Cadin_Cream_Linen_Painted", images["cream"], roughness=0.78),
        "navy": textured_material("Cadin_Navy_Cloth_Painted", images["navy"], roughness=0.70),
        "navy_edge": textured_material("Cadin_Navy_Vest_Painted", images["navy"], roughness=0.62),
        "leather": textured_material("Cadin_Leather_Painted", images["leather"], roughness=0.64),
        "leather_edge": textured_material("Cadin_Leather_Highlight", images["leather"], roughness=0.52),
        "hair": textured_material("Cadin_Hair_Layered", images["hair"], roughness=0.34),
        "silver": legacy.material("Cadin_Silver", (0.46, 0.55, 0.60, 1.0), metallic=0.88, roughness=0.22),
        "medallion": legacy.material("Cadin_Medallion_Inlay", (0.025, 0.040, 0.055, 1.0), metallic=0.40, roughness=0.28),
        "green": legacy.material("Cadin_Green_Stone", (0.035, 0.48, 0.085, 1.0), roughness=0.14, emission=(0.03, 0.55, 0.09, 1.0), emission_strength=2.3),
        "blue": legacy.material("Cadin_Blue_Stone", (0.02, 0.28, 0.78, 1.0), roughness=0.14, emission=(0.02, 0.34, 1.0, 1.0), emission_strength=2.1),
        "eye_white": legacy.material("Cadin_Eye_White", (0.82, 0.87, 0.88, 1.0), roughness=0.22),
        "eye_dark": legacy.material("Cadin_Eye_Slate", (0.035, 0.075, 0.10, 1.0), roughness=0.16),
    }


def export_glb(hero_collection: bpy.types.Collection) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    for obj in hero_collection.objects:
        obj.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=str(GLB_PATH),
        export_format="GLB",
        use_selection=True,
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
    try:
        scene.view_settings.look = "AgX - Medium High Contrast"
    except TypeError:
        scene.view_settings.look = "Medium High Contrast"
    bpy.ops.render.render(write_still=True)


def main() -> None:
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    TEXTURE_DIR.mkdir(parents=True, exist_ok=True)
    SOURCE_PATH.parent.mkdir(parents=True, exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
    legacy.reset_scene()
    legacy.HERO_PARTS.clear()
    hero_collection = legacy.collection("EXPORT_CADIN_HUMAN_BASE")
    studio_collection = legacy.collection("PREVIEW_STUDIO")
    materials = build_materials()
    body = load_body(hero_collection, materials["skin"])
    armature = build_armature(hero_collection)
    bind_body(body, armature)
    mesh, socket, sword = build_outfit(body, armature, hero_collection, materials)
    animations = legacy.build_animations(armature)
    legacy.setup_studio(studio_collection)
    export_glb(hero_collection)
    render_preview()
    bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE_PATH), compress=True)
    summary = {
        "source_base": str(BASE_BLEND),
        "source_license": "CC0-1.0",
        "blend": str(SOURCE_PATH),
        "glb": str(GLB_PATH),
        "preview": str(PREVIEW_PATH),
        "vertices": len(mesh.data.vertices),
        "triangles": sum(max(0, len(polygon.vertices) - 2) for polygon in mesh.data.polygons),
        "materials": len(mesh.data.materials),
        "bones": len(armature.data.bones),
        "animations": animations,
        "weapon_socket": socket.name,
        "weapon_mesh": sword.name,
    }
    print("CADIN_HUMAN_BASE_BUILD " + json.dumps(summary, sort_keys=True))


if __name__ == "__main__":
    main()
