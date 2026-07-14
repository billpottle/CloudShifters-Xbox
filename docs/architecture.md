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

Authored horizontal coordinates are expanded by a shared world-span multiplier
so distances read as a journey rather than a small test arena. Recovered Spark
placements retain their own source-layout scale, then pass through the same
world transform. Character dimensions and vertical traversal values are not
inflated with the terrain.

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

## Environment art layer

`PropFactory` is the replacement-art boundary between recovered catalog intent
and distributable geometry. It classifies source URLs and creates reusable
low-poly houses, architectural parts, vegetation, rocks, clouds, containers,
lights, dungeon pieces, banners, and figures. A generic modeled relic is the
fallback, so every recovered visible placement has an open representation even
before it receives a bespoke asset.

The factory also owns the original painted-fantasy material set: Glade grass,
castle stone, dark timber, and Tiberius sand. Materials use triplanar mapping so
the textures remain usable across procedural primitives and future imported
glTF replacements without hand-authored UVs on every prototype mesh.

Environment models are assembled from text-native Godot primitives for fast
iteration and small web downloads. Their scene and gameplay interfaces are kept
stable so individual pieces can later be replaced with Blender-authored glTF
models without changing recovered placement data, quests, collision triggers,
or save state.

`WorldVisualFactory` owns non-gameplay presentation layers that can be shared by
authored and recovered environments. It creates alpha-matted billboard cloud
banks, shader-animated water and void currents, instanced meadow tufts, and GPU
particle fields for fireflies, academy magic, embers, and Tiberius void dust.
`WorldRoot` combines those layers with a procedural sky, filmic tone mapping,
distance fog, and warm/cool directional lighting. This keeps visual polish
separate from collision and quest logic and lets lower-end web exports reduce
ambience density without changing the campaign.

The default view is the curated authored remake. Recovered assembly placement
proxies start hidden and remain available as an in-game preservation/debug
overlay, avoiding accidental composition conflicts with the finished Glade.

## Terrain and camera layer

`TerrainFactory` builds reusable triangulated heightfields, organic ground
patches, and Catmull-Rom path ribbons at runtime. Heightfields use smooth sampled
normals and concave static collision, giving the Glade, campus perimeter, forest
rise, and Tiberius dunes gradual walkable elevation. Quest corridors stay near
their authored height so existing encounters remain stable while surrounding
landforms can rise independently.

The third-person camera orbits independently from the character and drives
camera-relative movement. Mouse motion and the controller right stick adjust
yaw and pitch; wheel or D-pad input controls a smoothed zoom range; `Q` or right
stick click recenters behind the character. A `SpringArm3D` keeps the camera in
front of walls and terrain instead of clipping through them.

## Player HUD

`PlayerStatusPanel` draws the gameplay status cluster as resolution-independent
vector UI: a dimensional level crest, a canonical cinematic Cadin portrait inside a
layered metal medallion, a crystal-wing backplate, nameplate, rescues, cumulative
experience, health, and aura. Each resource track has an opaque inset, specular
band, lower occlusion pass, and independent value hierarchy so it remains
readable over bright sky and dark terrain. Level thresholds reproduce the values
observed in the playthrough (`100`, `250`, `475`, through `3,400` at level 9),
and derived health/aura growth is persisted with the player state.

The player uses a Blender-authored, skinned Cadin model with canonical
cream-and-navy layers, crossed leather harness, three-stone medallion, dark
swept hair, a hand-mounted weapon socket, and eight locomotion/combat actions.
The authored visual controller maps movement, sprinting, jumping, fist attacks, weapon
attacks, Aura Charge, and Aura Burst to the imported animation library. A
reversible feature flag retains the procedural body as a safe fallback, and its
feathered wings remain temporarily shared. Other humanoids and dragons continue
to use `HumanoidVisual` and `DragonVisual` while their authored replacements are
built. The procedural humanoid generator applies encyclopedia-derived palettes
and silhouette flags to the named cast.
`DragonVisual` gives Gur a plated blue-gray body, emissive amber eyes, horns,
spikes, claws, articulated tail volumes, and two-sided triangular wing membranes.

The HUD keeps persistent information compact. Objectives are short counters at
the top center, dialogue is a temporary upper-right panel, and interaction
prompts appear near the bottom only while relevant. Preservation metadata,
region diagnostics, control instructions, and build slogans are not rendered
during gameplay.

`Minimap` is a custom-drawn, north-up local navigation view bound to `WorldRoot`
and the player. It projects authored world positions around Cadin, fills an
authored regional land silhouette with a contrasting shoreline and surrounding
void, draws a simplified route network, edge-clamps distant landmarks, rotates
the player arrow from the character's visual heading, and layers nearby live
enemies over quest-aware destination markers. Region-specific ranges and
palettes keep the large school and Tiberius layouts readable without exposing
preservation/debug metadata.

## Audio layer

`AudioManager` is an autoloaded music director and pooled effect player. It
keeps two music players for smooth crossfades and ten reusable SFX players for
overlapping action sounds. Region context selects Glade, school, attacked, or
Tiberius ambience; active Ins Kade, Cypher, and Tiberius quests temporarily
select the boss loop.

The five music loops and twelve effects are original synthesized replacements,
stored as compact 32 kHz stereo OGG Vorbis assets. Recovered Spark sound names
define functional categories only; no proprietary waveform is loaded or
shipped. `tools/generate_audio_assets.py` deterministically rebuilds the library
from score and synthesis parameters.

Headless tests load and validate every stream, transition, and event counter but
skip actual playback because Godot's dummy audio driver cannot consume buffers.
Rendered desktop runs additionally assert that both the music and effect players
enter the playing state through the real audio driver.

## Runtime systems

- `GameState` owns campaign flags, player progression, and versioned saves.
- `WorldRoot` owns streamed regions and story-state overlays.
- Player, combat, inventory, quest, dialogue, and companion logic are reusable
  systems rather than scripts tied to a specific source level.
- Web and desktop releases share gameplay code. Rendering quality can scale by
  platform while the Compatibility renderer remains the baseline.
- The Tiberius region owns the sentry-eye visibility hazard, hidden key, locked
  palace, shield-gin boss phases, region atmosphere, and campaign-completion
  state while relying on the same interaction, combat, quest, and save systems.

## Character art layer

Named NPCs use an original modular low-poly rig assembled from open, text-native
Godot resources. Cadin is the first Blender-authored replacement and establishes
the glTF pipeline for upgrading the remaining cast without proprietary Spark
models. The procedural rig remains useful for NPC iteration and as a fallback.

The visual node is deliberately separate from collision and gameplay scripts.
That separation allows each procedural character to be replaced by a
Blender-authored glTF rig without rewriting movement, combat, quests, saves, or
AI; Cadin now exercises that boundary in normal gameplay.
