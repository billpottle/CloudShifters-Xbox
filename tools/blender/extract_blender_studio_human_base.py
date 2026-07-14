"""Extract the CC0 Blender Studio stylized male human base into this project.

Open the official bundle with Blender, then run this script:

  blender --background /path/to/human_base_meshes_bundle.blend \
    --python tools/blender/extract_blender_studio_human_base.py
"""

from __future__ import annotations

from pathlib import Path

import bpy
from mathutils import Vector


ROOT = Path(__file__).resolve().parents[2]
OUTPUT = ROOT / "art_source" / "third_party" / "blender_studio_human_base_meshes" / "stylized_male_base.blend"
TARGET_NAMES = {
    "GEO-body_male_stylized",
    "GEO-body_male_stylized.eye.L",
    "GEO-body_male_stylized.eye.R",
}


def main() -> None:
    targets = [bpy.data.objects[name] for name in sorted(TARGET_NAMES)]
    body = bpy.data.objects["GEO-body_male_stylized"]

    for obj in list(bpy.data.objects):
        if obj not in targets:
            bpy.data.objects.remove(obj, do_unlink=True)

    clean_collection = bpy.data.collections.new("Blender Studio Stylized Male Base")
    bpy.context.scene.collection.children.link(clean_collection)
    for obj in targets:
        for source_collection in list(obj.users_collection):
            source_collection.objects.unlink(obj)
        clean_collection.objects.link(obj)

    bounds = [body.matrix_world @ Vector(corner) for corner in body.bound_box]
    minimum = Vector((min(point.x for point in bounds), min(point.y for point in bounds), min(point.z for point in bounds)))
    maximum = Vector((max(point.x for point in bounds), max(point.y for point in bounds), max(point.z for point in bounds)))
    translation = Vector((-(minimum.x + maximum.x) * 0.5, -(minimum.y + maximum.y) * 0.5, -minimum.z))
    for obj in targets:
        obj.location += translation
        obj.hide_viewport = False
        obj.hide_render = False
        obj.hide_set(False)
        if obj.type == "MESH":
            for polygon in obj.data.polygons:
                polygon.use_smooth = True

    body.name = "Cadin_CC0_Base_Body"
    body.data.name = "Cadin_CC0_Base_Body_Mesh"
    bpy.data.objects["GEO-body_male_stylized.eye.L"].name = "Cadin_CC0_Base_Eye.L"
    bpy.data.objects["GEO-body_male_stylized.eye.R"].name = "Cadin_CC0_Base_Eye.R"

    for collection in list(bpy.data.collections):
        if collection != clean_collection and collection.users == 0:
            bpy.data.collections.remove(collection)

    bpy.context.scene["source_asset"] = "Blender Studio Human Base Meshes v1.4.1"
    bpy.context.scene["source_license"] = "CC0-1.0"
    bpy.context.scene["source_url"] = "https://download.blender.org/demo/asset-bundles/human-base-meshes/human-base-meshes-bundle-v1.4.1.zip"
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(OUTPUT), check_existing=False)
    print(f"CADIN_CC0_BASE_EXTRACTED {OUTPUT}")


if __name__ == "__main__":
    main()
