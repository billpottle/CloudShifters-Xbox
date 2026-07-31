# Replacement environment textures

These textures are original replacement art created for the open Cloud Shifters
remake. Project Spark screenshots were used only as visual references for the
game's broad painted-fantasy mood and color families; no Spark texture or UI
asset was extracted or redistributed.

- `glade_grass.png`: vivid, hand-painted green turf for Glade and school lawns.
- `castle_stone.png`: cool, chunky fantasy masonry for schools and palaces.
- `dark_timber.png`: dark carved wood for houses, framing, doors, and props.
- `glade_path.png`: warm packed earth and small pebbles for Glade and school roads.
- `soft_cloud_sprite.png`: alpha-matted painted cloud bank for distant sky layers.
- `tiberius_sand.png`: warm alien-desert swirls for paths and Tiberius terrain.
- `glade_meadow_painted_v1.png`: dense painterly grass, clover, and subtle earth
  variation for the main rolling Glade terrain.
- `glade_bark_painted_v1.png`: living broadleaf bark used on the authored tree
  and fallen-log meshes.
- `glade_boulder_painted_v1.png`: cracked blue-gray fieldstone and sparse lichen
  used on natural rock clusters and campfire stones.
- `glade_foliage_painted_v1.png`: layered broadleaf detail for the sculpted tree
  canopy masses.
- `cloud_terrain_painted_v1.png`: orthographic painterly cumulus swirls used as
  triplanar surface art on walkable, sculpted cloud terrain. It was generated
  as a new raster asset with OpenAI's built-in image generation tool from an
  orthographic top-down prompt for softly interlocking spiral cumulus forms,
  pale blue shadow valleys, warm white crowns, no horizon, text, objects, or UI.

The original replacement set is square 1024×1024 PNG art. The versioned Glade
surface source art was generated at 1254×1254; the runtime cloud surface is
optimized to 1024×1024. Ground and authored prop
materials use triplanar mapping through `PropFactory`, so the same surfaces wrap
rolling procedural terrain and imported Blender meshes without visible UV
stretching. The cloud bank is loaded as an unshaded `Sprite3D` by
`WorldVisualFactory`.
