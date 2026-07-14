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
