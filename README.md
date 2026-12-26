# CloudShifters-Xbox
Project Spark Files for the CloudShifters game

The CloudShifters game was made to run on Project Spark, which made it available for free to Xbox One users as well as Windows 10 users. 
Microsoft picked it as one of the top games for the platform, and featured it on the home screen for the app. The game was comissioned for the Cloud Lands Saga Books (https://www.amazon.com/Cloud-Shifters-Lands-Saga-Book-ebook/dp/B0746D8WFY) and players could win various real world prizes, such as the ability to name a character in future books in the series. 

The game is a zelda-type fighting, puzzle RPG with about 90 minutes of total gameplay.  You can see a video playthrough at (https://www.youtube.com/watch?v=hP47fWrTeB8). The game features saves, jumping through worlds, custom art, a level system, magic, various weapons, etc. 

The game consists of 4 levels

1. GLADE - Get help from your friend Lep, explore your home town and the surrounding forests, and finally defeat the bully Gregor who is blocking the path to school. 

2. GLADE HIGH SCHOOL - Earn your wings by completing a set of challenges (finding rats, collecting dragon eggs, several battles, a puzzle platformer, a maze,etc) and defeating a dragon.

3. GLADE ATTACKED - With your pet dragon Gur, come home to find your village attacked by several potent foes. Earn extra experience in the Monster Arena, and then take on Cypher and his flying gine which grant periodic invincibility.

4. TIBERIUS'S PALACE - Solve the puzzles, avoid the gaze of the eyes, and infiltrate the palace of the leader of the Tlalocs until you come face to face with Tiberius himself. 

Unfotunately, Microsoft shut down the servers for Project Spark in Aug 2016. If you ever had Project Spark installed for Windows 10, you can download these level files from here or from sparkshare.ch and play the game. It is not currently possible to install Project Spark if your Microsoft account didn't previously download it. 

![Level2](https://github.com/billpottle/CloudShifters-Xbox/blob/master/Screen1.jpg)
![Weapons Guide](https://github.com/billpottle/CloudShifters-Xbox/blob/master/Weapons%20guide.jpg)

## Open remake development

This repository now also contains a playable, wholly new Cloud Shifters game
built with open formats. The four Project Spark files are treated as source
regions for one coherent campaign rather than four separate player-facing
levels. The current prototype can be played from Lep's opening quest through
the school badges, attacked Glade, Cypher, the sentry-eye/key infiltration, and
the final Tiberius encounter.

The remake targets Godot 4.7 with GDScript and the Compatibility renderer so the
same gameplay can ship as native desktop builds and a web/PWA build. Original
gameplay footage is tracked with Git LFS. The Project Spark archive and Godot
installers stay local.

### Original gameplay footage

Use the full commentary playthrough as the primary reference for reconstructing
the original game. Compare camera movement, routes, encounter timing, and
challenge rules against the video. The [reference frames](docs/reference_frames/README.md)
provide timestamps for locating each region.

Install Git LFS before cloning. For an existing checkout, run these commands
from the repository root to retrieve and verify the MP4.

```sh
git lfs install
git lfs pull
git lfs fsck
```

The file is `external assets/Cloud Shifters Playthrough with Commentary.mp4`
(1,289,781,289 bytes). Godot runs directly from `game/project.godot`.

### Source data

Generate the open source-data manifest:

```sh
python3 tools/project_spark_extract.py \
  --archive "external assets/Project Spark.7z" \
  --output game/data/source/source_manifest.json \
  --runtime-output game/data/runtime/recovered_layouts.json \
  182738051.lvl 152759218.lvl 153744148.lvl 154329093.lvl
```

The detailed source manifest remains preservation/development data. The compact
runtime layout is the subset loaded by the game and intended for web exports.

Run the extractor tests:

```sh
python3 -m unittest discover -s tests -v
```

Run the engine checks and the full campaign regression with Godot 4.7. These runs use temporary campaign saves.

```sh
godot --headless --path game -- --smoke-test
godot --headless --fixed-fps 60 --path game -- --gameplay-smoke-test
```

Run the lightweight region-streaming benchmark with:

```sh
godot --headless --path game -- --streaming-benchmark
```

The Glade is the resident hub. The school loads when its gate is crossed and is
freed on return; Tiberius's territory loads through its story portal and is
freed when Cadin returns to the Glade. A full-screen cloud-shift loading card
covers both handoffs while global quest and inventory state remains resident.

Prototype controls are `WASD` or the arrow keys to move, `Ctrl`/`Shift` or the
controller left-stick click to sprint, and `E` to interact. `F`, `J`, left-click,
or controller B performs a regular punch or equipped-weapon strike. Hold `G` or
controller Y and release to fire a charged Aura Burst; regular hits restore Aura.
`Space` jumps, `T` previews the attacked Glade state, `R` shows or hides the
recovered source layout, and `F5` saves. On the next launch, Cadin resumes at
the last region checkpoint, including the academy gate or the entrance to
Tiberius's territory. Saves from earlier versions resume in the Glade.
The left stick supports slow walking for precise platform positioning. A jump
pressed just before landing or just after stepping off a ledge still counts.
Shimmerbrook is shallow enough to wade across and produces moving splash rings;
Mist Lake has a shallow shoreline and a deep center where Cadin automatically
swims and can use Jump to push upward.
Press `M`, `Esc`, or controller Start for the field menu. Navigate it with
`W`/`S`, arrow keys, the left stick, or the D-pad; select with `E`, Enter, Space, or controller
A; and go back with `Esc` or controller B.
Move the mouse or controller right stick to orbit the camera, use the mouse
wheel or D-pad up/down to zoom, and press `Q` or the right stick to recenter.
The spring-arm camera automatically moves forward when scenery blocks the view.
After earning wings, hold `Shift` or the controller right bumper to fly; use
`Ctrl` or the controller left-stick click when you want to keep sprinting on the ground.
Falling below the cloud edge without wings now triggers a rescue, returns Cadin
to his last safe checkpoint, restores health, and increments the HUD's persistent
`RESCUED` counter. Wings provide a substantially deeper recovery window, but a
fall beneath the lower cloud layer still requires rescue.

For development, append `-- --school-preview` to the Godot command to begin at
the connected school campus without playing through the Glade opening first.
Use `-- --attacked-preview` to inspect the attacked-Glade story state, wings,
Tal, and Gur. Use `-- --tiberius-preview` to begin in the final region. Automated
visual checks can use `--capture-glade`, `--capture-school`,
`--capture-tiberius`, `--capture-palace`, `--capture-menu`, and
`--capture-cloudwalk`; `--capture-level-up`, `--capture-shop`,
`--capture-creatures`, `--capture-skyreach`, and
`--capture-cloud-wheel` cover the new gameplay presentations. `--capture-loading`
renders the region handoff card; `--capture-mist-lake`, `--capture-river`, and
`--capture-spring` cover Glade's water features, while `--capture-forest`
provides the original-footage forest comparison angle. The PNGs are written under `/tmp/`.

Named cast members now use original modular low-poly character models with
separate faces, hair, clothing, limbs, armguards, wings, and animation hooks.
Gur uses a dedicated small-dragon model with horns, legs, wings, and a tail.

The authored world is intentionally much larger than the early prototype. Its
horizontal layout uses a `1.8x` world-span multiplier, while recovered Spark
placements use a `1.1x` source-layout scale. The school challenges occupy seven
distinct districts instead of one compact row, and Tiberius's territory is a
full desert-and-palace region.

The resident Glade is now a 250-by-410 authored-unit landscape with layered
forest ridges, two outer woodlands, ten optional forest encounters, a winding
shallow river, swimmable Mist Lake, and three elevated cloud-terrain districts.
Its central settlement uses seven compact Blender-authored buildings rather
than the former repeated white boxes: roundhouses, broad workshops, and tall
lookout homes share hardened pearlescent cloud walls, carved timber, glowing
windows, and layered orange roofs, while retaining distinct silhouettes.
Arthur's canonical outfitter is part of that architecture with a smaller
road-facing weapon-and-leather stall. Sara and Lynn add manuscript-grounded
village conversation, including story-aware behavior after the attack and after
Cadin earns wings.
The forest encounters are now four enormous Blender-authored Glade Stormbirds
and six charging Bramble Boars, with articulated wing, stride, attack, and hit
reactions rather than recolored humanoid placeholders. Shimmerbrook begins in a
rock-lined spring and animated spray; the former unsupported waterfall card has
been removed.
Skyreach rises above the western side of the village as a fully collision-backed
mountain rather than distant scenery. A long painted switchback climbs roughly
31 vertical units to a stone summit arch, then four overlapping sculpted cloud
ledges form a walkable sky bridge toward an overlook where the village, river,
school gate, forests, and rainbows remain visible below. The route and overlook
also appear on the Glade minimap.
Cloud districts use collision-backed sculpted heightfields with original painted
cloud art, relics, rocks, mist, and architectural landmarks rather than a row of
primitive stepping puffs.

At Glade High School, the Acorn Grove's three slingers flash an amber lane
before firing. The Monster Arena fields three waves, ending with a stormbird
champion. Two guardians open the stone gates of the Under-Lake Cave, where the
trophy waits in the last chamber.

Climb the Wind Tower to collect its winding key, stop the mill, and recover
health at the summit. On Pete's terraces, read the three claims facing away
from the instructor and choose the seal that makes exactly one claim true.
At Fire Court, stand behind a ball, aim the stripe at its matching sun, moon,
or leaf hearth, and interact to kick. Missed shots return to the tee. Solved
crossings, cleared hearths, and tower milestones carry across saves.

The former open Cloud Maze pickup circle is now a staged Cloud Wheel puzzle.
Thirty-two cloud platforms form an outer jumping ring and upper climbing spiral;
the player must recover the Gale and Storm keys, reach their switches, open two
physical gates, survive falls, and descend into the unlocked Wheel Heart vault.

The canonical aros currency and weapons are functional progression systems
rather than unused save fields. Enemies and challenges award aros, the HUD
displays the balance, and Arthur's illustrated village outfitter sells the
original Basic Sword and Crystal Sword tiers. Purchased weapons appear in
Cadin's hand and change regular
attack damage, reach, and timing.

Ground is generated as triangulated heightfields with walkable collision rather
than one giant box. Broad hills, campus ridges, forest rises, and desert dunes
provide gradual elevation around safe quest corridors. Village and school paths
are sampled Catmull-Rom ribbons with irregular painted edges, and challenge
districts use organic footprints instead of rectangular floor slabs.

The presentation layer now uses a procedural gradient sky, filmic tone mapping,
warm key and cool fill lighting, distance fog, painted billboard cloud banks,
animated reflective water, fireflies and magic dust, and instanced meadow
foliage. A new original pebble-and-earth path texture replaces the oversized
desert swirl on Glade and school roads. The school has bespoke tower and hall
silhouettes, while Tiberius's palace has crenellations, glowing spires, inner
dunes, and animated void currents. The recovered-layout visualization remains
available with `R`, but starts hidden so the authored art direction is the
default view.

The gameplay HUD keeps the hierarchy visible in the preserved playthrough while
rebuilding it as a more dimensional crystal-wing interface: an upper-left level
crest, encyclopedia-aligned cinematic Cadin medallion, cumulative green experience bar,
red health bar, blue aura bar, and cumulative rescue counter. Layered glass,
metal, specular highlights, and opaque resource tracks remain readable over both
bright and dark regions. Permanent development text has been removed. Compact
quest counters remain near the top center, dialogue uses the upper-right message
panel, and interaction prompts appear only when Cadin is close enough to use
something.

Named characters now take their appearance and palettes from the Cloud Shifters
encyclopedia character sheets. Cadin's cream-and-navy layers, leather harness,
green-stone medallion, and dark swept hair carry into the player model; Lep,
Talvarian, Gregor, Kade, Cypher, and Tiberius use their canonical colors, hair,
wing states, and silhouettes. Gur is a blue-gray plated rock dragon with amber
eyes, horns, dorsal spikes, claws, and mesh wing membranes rather than a generic
orange block creature.

A circular north-up minimap occupies the lower-right corner. It draws visible
land silhouettes and shorelines along with nearby roads and water, rotates
Cadin's center arrow with his heading, shows nearby enemies, clamps distant
destinations to the map edge, and names the primary quest target below the map.
At school, the gold marker tracks the nearest remaining target for the badge
shown on the HUD, or the next key, switch, or heart in the Cloud Wheel sequence.
Its landmarks and palette switch automatically for Glade, the school districts,
attacked Glade, and Tiberius's territory.

The remake also includes an original replacement soundtrack organized around
the cue roles recovered from the Spark levels: Glade exploration, school
challenges, attacked Glade, Tiberius's territory, and boss combat. `AudioManager`
crossfades automatically as the world and quests change. A dedicated 4.8-second
level-up fanfare ducks the exploration score while the full-screen ascension
presentation is visible. Sixteen original sound effects cover combat, coins,
purchases, switches, damage, jumping, pickups, doors, portals, sentries,
interaction, quest completion, and leveling. See
[`game/assets/audio/README.md`](game/assets/audio/README.md) for provenance and
the deterministic regeneration command.

An original low-poly prop factory maps recovered Spark catalog names to open
replacement houses, doors, windows, timber frames, trees, flowers, mushrooms,
rocks, clouds, lamps, signs, crates, barrels, fences, dungeon pieces, academy
halls, palace towers, banners, and character silhouettes. Original grass, path,
stone, timber, cloud, and Tiberius-sand textures provide a consistent
painted-fantasy material language. Unrecognized
catalog entries still receive a modeled relic fallback instead of an invisible
or debug-box placeholder.

See [docs/architecture.md](docs/architecture.md) for the unified-world and open
content design, and [docs/project-spark-format.md](docs/project-spark-format.md)
for the recovered binary-format facts and confidence boundaries.
