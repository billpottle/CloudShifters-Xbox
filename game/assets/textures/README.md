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

All six source images are square 1024×1024 PNGs. Ground materials use triplanar
mapping through `PropFactory`, so the same surfaces work on procedural prototype
geometry and future imported models. The cloud bank is loaded as an unshaded
`Sprite3D` by `WorldVisualFactory`.
