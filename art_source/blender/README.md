# Blender art pipeline

Blender is the source of truth for authored 3D assets. Godot consumes exported
`.glb` files from `game/assets/art/blender`; it should not generate visible
characters from gameplay primitives once an authored replacement exists.

## Cadin vertical slice

`cloud_shifter_hero.blend` contains the source scene for the authored Cadin player:

- one joined, skinned character body mesh and a separate socketed sword mesh;
- 18 named bones;
- 14 PBR material slots;
- a `WeaponSocket` attachment point;
- eight gameplay actions: `Idle`, `Run`, `Sprint`, `Jump`, `Punch`,
  `WeaponAttack`, `AuraCharge`, and `AuraBurst`;
- a studio setup used only for the preview render.

The deterministic builder is
`tools/blender/build_cloud_shifter_hero.py`. Run it with Blender 4.5 LTS or
newer from the repository root:

```sh
/path/to/blender --background --factory-startup \
  --python tools/blender/build_cloud_shifter_hero.py
```

It writes:

- `art_source/blender/cloud_shifter_hero.blend` — editable Blender source;
- `game/assets/art/blender/cloud_shifter_hero.glb` — Godot runtime asset;
- `game/assets/art/blender/cloud_shifter_hero_preview.png` — visual review.

Godot uses the asset through `caden_authored_visual.tscn`. Its
`use_authored_model` export is the reversible feature flag; disabling it reveals
the legacy procedural body. The existing procedural wings remain as a temporary
shared attachment until they receive their own authored Blender replacement.

## Glade environment pack

`glade_environment_pack.blend` contains the first reusable authored environment
set: young and ancient broadleaf trees, a natural boulder cluster, a fallen log,
and a stone-ring campfire. The trees use bent tapered trunks, spreading roots,
branch silhouettes, irregular sculpted crowns, and small leaf sprays; the rocks
use asymmetrical displaced surfaces instead of spheres.

Run the deterministic builder from the repository root:

```sh
/Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup \
  --python tools/blender/build_glade_environment_pack.py
```

It writes one joined, compact GLB per prop to
`game/assets/art/blender/environment`, plus an editable `.blend` source and an
asset-pack preview. Godot keeps collision, distance fading, and placement in
`PropFactory`, applies the versioned painted bark/foliage/stone textures at
runtime, and layers a lightweight animated fire shader and instanced embers over
the solid campfire model. Joining each prop by material keeps the richer art to
one mesh node per placement.

## Glade creature pack

`glade_creatures.blend` contains two original forest enemies derived from the
broad silhouettes and palette roles visible in the preserved playthrough: a
huge round blue-and-white Glade Stormbird and a dark Bramble Boar. Both remain
wholly new meshes and materials. Named empty roots preserve the stormbird's
wings and talons and the boar's head and four legs as independent runtime
animation controls.

Run the deterministic builder from the repository root:

```sh
/Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup \
  --python tools/blender/build_glade_creatures.py
```

It writes the editable `.blend`, one compact GLB per creature under
`game/assets/art/blender/creatures`, and a studio preview. Godot owns collision,
combat statistics, encounter placement, and lightweight procedural animation
in the two creature scenes and `ForestCreatureVisual`.

## Glade village building pack

`glade_village_buildings.blend` contains three original settlement silhouettes:
a rounded cottage, a wider awning-front workshop, and a two-story lookout home.
They combine manuscript canon and the broad painted-fantasy language visible in
the preserved footage—hardened iridescent cloud walls, heavy layered orange
roofs, dark carved timber, small glowing
windows, asymmetrical chimneys, and horn-like roof finials—without copying any
proprietary mesh or texture.

Run the deterministic builder from the repository root:

```sh
/Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup \
  --python tools/blender/build_glade_village_buildings.py
```

It writes three joined GLBs under `game/assets/art/blender/village`, the editable
`.blend` source, and a studio preview. Each placed building is one mesh node with
material slots; `PropFactory` owns variant selection, distance fading, placement,
and simple collision. The Glade uses two of each home plus a third workshop for
Arthur's road-facing outfitter.
