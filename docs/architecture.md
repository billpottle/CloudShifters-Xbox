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

At runtime, the Glade hub remains resident. Glade High School is constructed
only when Cadin crosses its open gate and is released when he returns through
the gate or finishes the school act. Tiberius's territory is constructed only
when its story portal is used; the Glade presentation is hidden while that
region is active and the territory is released on return. Campaign flags,
quests, inventory, and checkpoints stay in `GameState`, so unloading geometry
does not unload progress. A full-screen, input-blocking cloud-shift presentation
covers each region handoff. The recovered-layout diagnostic geometry is also
lazy and is not built until its development toggle is used.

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
low-poly architectural parts, vegetation, rocks, clouds, containers, lights,
dungeon pieces, banners, and figures. A generic modeled relic is the
fallback, so every recovered visible placement has an open representation even
before it receives a bespoke asset.

The Glade houses now exercise that replacement boundary with three compact
Blender-authored GLBs: roundhouse, workshop, and tower-home. `WorldRoot` places
two of each along the central path, rotates their doors toward the road, and
uses another workshop behind Arthur's smaller weapon-and-leather stall. The assets are joined
per building so the richer silhouettes add seven mesh instances rather than
hundreds of runtime primitive nodes; `PropFactory` adds coarse static collision
and semantic groups after instantiation.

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
banks, shader-animated elliptical lakes, curved river ribbons, void currents,
instanced meadow tufts, and GPU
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
normals and concave static collision. The expanded Glade combines a single
250-by-410-unit landform with stronger forest ridges, a carved river channel,
a deep Mist Lake basin, and three separately sculpted, painted, collision-backed
cloud shelves. Quest corridors stay near
their authored height so existing encounters remain stable while surrounding
landforms can rise independently.

The western Glade includes the climbable `SkyreachMountain`, a separate
collision-backed heightfield blended over the resident terrain. Its broad
elliptical rise uses an irregular silhouette, slope-aware grass/rock triplanar
material, and a painted switchback whose sampled grade remains below the normal
character floor limit. The summit connects to four overlapping painted cloud
heightfields, producing a no-wings-required bridge to a high overlook aimed
back toward the village. Curated trees, outcrops, cloud understructure, mist,
and a summit arch keep the ascent visually legible from ground level.

Shimmerbrook's headwater is a terrain-grounded rock spring with translucent
particle spray. It deliberately does not use a vertical billboard waterfall:
waterfalls are only appropriate when a modeled cliff, lip, falling sheet, and
receiving pool support the silhouette.

Water gameplay is separated from rendering. `WaterVolume` areas identify shallow
and deep regions; the player selects the deepest overlapping contact, reduces
speed while wading or swimming, applies buoyancy in deep water, and emits pooled
audio/visual splash feedback while moving. This keeps the same river and lake
geometry usable with future higher-detail water shaders.

The outer forests use dedicated Blender-authored creature GLBs rather than the
humanoid enemy visual. `GladeStormbird` is a giant round blue-and-white aerial
creature with separate wing and talon animation roots; `BrambleBoar` is a dark,
bristled charging quadruped with separate head and leg roots. Their reusable
combat scenes retain the shared health, pursuit, damage, reward, and minimap
interfaces while `ForestCreatureVisual` supplies species-specific movement,
attack, and hit animation.

World-edge recovery is player progression rather than a silent teleport. A
wingless fall below the safe cloud layer increments `GameState.player.rescues`
and returns Cadin to the last checkpoint after a short recovery presentation.
Wings extend the fall threshold substantially; falling beneath that lower layer
still records a rescue. Cloud Wheel misses use the same rescue API and counter.

The third-person camera orbits independently from the character and drives
camera-relative movement. Mouse motion and the controller right stick adjust
yaw and pitch; wheel or D-pad input controls a smoothed zoom range; `Q` or right
stick click recenters behind the character. A `SpringArm3D` keeps the camera in
front of walls and terrain instead of clipping through them.

## Player HUD

`PlayerStatusPanel` draws the gameplay status cluster as resolution-independent
vector UI: a dimensional level crest, a canonical cinematic Cadin portrait inside a
layered metal medallion, a crystal-wing backplate, nameplate, rescue count, cumulative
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
during gameplay. The status panel shows currency but deliberately omits equipped
weapon text; weapon identity and illustrated selection remain in the armory and
field-menu equipment pages.

`Minimap` is a custom-drawn, north-up local navigation view bound to `WorldRoot`
and the player. It projects authored world positions around Cadin, uses a stable
local terrain disc for the expanded Glade, draws Mist Lake and Shimmerbrook into
the simplified route network, edge-clamps distant landmarks, rotates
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

The five music loops, level-up fanfare, and seventeen effects are original synthesized replacements,
stored as compact 32 kHz stereo OGG Vorbis assets. Recovered Spark sound names
define functional categories only; no proprietary waveform is loaded or
shipped. `tools/generate_audio_assets.py` deterministically rebuilds the library
from score and synthesis parameters.

Headless tests load and validate every stream, transition, and event counter but
skip actual playback because Godot's dummy audio driver cannot consume buffers.
Rendered desktop runs additionally assert that both the music and effect players
enter the playing state through the real audio driver.

`--streaming-benchmark` records resident, school-active, Tiberius-active, and
all-regions-equivalent node, collision, construction-time, and static-memory
snapshots. It then releases both streamed regions and verifies that the scene
returns to the Glade-only node footprint.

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
Ambient villagers use the same separated visual and interaction boundary. Sara
and Lynn are static interactables with rotating manuscript-grounded dialogue and
branches for the attacked-Glade and earned-wings story states; adding residents therefore
does not create new quest or save dependencies.

The visual node is deliberately separate from collision and gameplay scripts.
That separation allows each procedural character to be replaced by a
Blender-authored glTF rig without rewriting movement, combat, quests, saves, or
AI; Cadin now exercises that boundary in normal gameplay.
