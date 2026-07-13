# Cloud Shifters remake architecture

The remake is one coherent campaign. The four Project Spark `.lvl` files are
source regions, not a constraint on the new game's structure.

## Design principles

- Ship only newly created, redistributable game assets.
- Preserve source facts in documented JSON rather than opaque engine blobs.
- Keep campaign progression, inventory, quests, and saves global.
- Stream regions as needed so web builds do not load the entire world at once.
- Model story changes as stateful variants of a shared place where practical.
- Version save data from the first playable build.

## World organization

The source regions map into one campaign:

1. Glade is the home region and campaign hub.
2. Glade High School is a connected region containing the badge challenges.
3. Glade Attacked becomes a story-state variant of Glade, not a duplicate level.
4. Tiberius's territory is a later region reached through the story.

Godot scenes are implementation units, not player-facing levels. Characters,
props, UI, encounters, buildings, region chunks, and state overlays may each be
their own reusable scene.

## Open content layer

Canonical source and authored content should use:

- JSON for recovered metadata, dialogue, quests, items, and world-state rules.
- glTF/GLB for models, skeletons, and animations.
- PNG, WebP, or KTX2 for textures.
- OGG or WAV for audio.
- Text-based Godot `.tscn` files for runtime scene composition.

The Project Spark catalog is reference material. Its URIDs and resource paths
help identify intent, but the new game must map them to replacement assets.
The extractor also records raw placement matrices as candidates. They are kept
separate from authored remake scenes until nested assembly coordinate spaces
have been resolved.

The detailed source manifest is not loaded in normal gameplay. A compact runtime
layout contains only proven grouped roots, composed leaf placements, and summary
metadata, keeping web downloads small while the reverse-engineering record
remains available.

## Runtime systems

- `GameState` owns campaign flags, player progression, and versioned saves.
- `WorldRoot` owns streamed regions and story-state overlays.
- Player, combat, inventory, quest, dialogue, and companion logic are reusable
  systems rather than scripts tied to a specific source level.
- Web and desktop releases share gameplay code. Rendering quality can scale by
  platform while the Compatibility renderer remains the baseline.

## Character art layer

Named characters use an original modular low-poly rig assembled from open,
text-native Godot resources. The rig separates the head, face, hair, torso,
arms, hands, legs, boots, clothing accents, armguard, and feathered wings, with
shared idle, walk, attack, and wing-flap animation hooks. Palette, scale, and
body proportions create distinct cast members without proprietary Spark models.

The visual node is deliberately separate from collision and gameplay scripts.
It can therefore be replaced later by a Blender-authored glTF rig without
rewriting movement, combat, quests, saves, or AI.
