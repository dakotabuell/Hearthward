# Building sheets

Tents, dwellings, temples, inns and barns, drawn for each **region** and in each
**people's style** (docs/humans-plan.md, Phase 8k; `world/building_styles.gd`). Everything
else on the map, including the unstyled buildings, is in `art/tiles.png`.

`tools/draw_tiles.gd` draws these sheets from scratch, so either edit them by hand or
redraw them, not both:

    tools/godot.sh --headless --script tools/draw_tiles.gd
    tools/godot.sh --headless --import

## Files: one per region

| File            | Region (`BuildingStyles.Region`) | Way of building                                    |
| --------------- | -------------------------------- | -------------------------------------------------- |
| `grassland.png` | `GRASSLAND`                      | Thatch and timber halls, daub, red tiles, grey stone |
| `desert.png`    | `DESERT`                         | Mud brick, flat roofs with parapets, domes, ziggurats |
| `alpine.png`    | `ALPINE`                         | Stone bases, timber above, steep shingle or slate roofs |

A town builds for the region of the land within 6 tiles of its fire: **desert** where sand
covers half of it, **alpine** where mountains (and pine woods on hills) cover over a third,
**grassland** anywhere else (`BuildingStyles.region_at`).

## Cells

Each cell is 16 × 24 pixels, as in `art/tiles.png`. The tile's hexagon fills the bottom
16 × 16, and a building can stand up into the 8 rows above it. A sheet is 8 cells wide
(128 px) and 8 tall (192 px).

## Rows: kinds of building (`BuildingStyles.KINDS`, `KIND_LABELS`)

| Row | Label          | Grassland                      | Desert                              | Alpine                                   |
| --- | -------------- | ------------------------------ | ----------------------------------- | ---------------------------------------- |
| 0   | `tent`         | Hide tent, round hide hut, lean-to | Long low tent of woven hair, striped | Hide tent, round hide hut, lean-to   |
| 1   | `hut`          | Round hut, thatched cone       | Beehive dome of mud                 | Fieldstone drum, steep shingle cone      |
| 2   | `house`        | Timber house, daub, thatch     | Mud-brick house, flat roof, beam ends | Chalet: stone below, timber above, balcony |
| 3   | `stone_house`  | Stone house, red-tiled roof    | Stone house, flat roof, arched door | Stone house, steep slate roof, chimney   |
| 4   | `temple`       | Timber hall, tall thatch       | Stepped mud-brick temple, shrine on top | Stave hall, two tiers of steep roof |
| 5   | `stone_temple` | Columns and a tiled pediment   | Domed stone temple, finial          | Stone chapel with a bell tower           |
| 6   | `inn`          | Two storeys, upper jutting, sign | Caravanserai: arched gate, flat roof | Three-storey chalet, balconies, sign  |
| 7   | `barn`         | Long barn, steep thatch, great doors | Mud granary, vents, ladder     | Bank barn: stone byre, timber loft       |

Rows 2 and 3 are dwellings of the ages: a town's huts give way to timber houses once it
works bronze, and to stone houses once it knows masonry; its temple is rebuilt in stone.

## Columns: people's styles (`Cultures.STYLE_NAMES`), two variants each

| Columns | Style                      | Grassland                         | Desert                            | Alpine                            |
| ------- | -------------------------- | --------------------------------- | --------------------------------- | --------------------------------- |
| 0, 1    | thatch and timber          | Golden thatch, daub, red tiles    | Mud and palm beams                | Wooden shingles, pale plaster     |
| 2, 3    | turf and tar               | Green turf roofs, tarred timber, slate | Dark mud and tar             | Turf roofs on tarred timber, slate |
| 4, 5    | whitewash and terracotta   | White walls, red clay roofs, limestone | Whitewash, terracotta domes  | Whitewash and slate               |
| 6, 7    | ochre and reed             | Ochre walls, pale reed roofs, sandstone | Ochre mud under reed mats   | Ochre plaster and shingles        |

Each people builds in one style, by its seed (`Cultures.style`), wherever its towns are; a
town that splits off keeps it. Within a style's two columns, each building on the map picks
one at random. The two show the same building with small differences: the door one side or
the other, smoke or none, a weathervane or a chimney, the inn's sign.

Every building is drawn in the colours of the first style and recoloured for the others
(`_restyle` in `tools/draw_tiles.gd`): on the grassland by `STYLE_TO`, in the desert and
mountains from each style's materials (`REGION_MATERIALS`: roof, walls, plaster, timber,
tiles, stone and hides). Painted door posts, inn signs, hay, banners and fire keep their
colours in every style.

## Adding a region

1. Add it to `BuildingStyles.Region`, `REGION_NAMES` and `SHEETS`, and say in
   `region_at` what land it is.
2. Draw its buildings in `tools/draw_tiles.gd` (`_draw_building`), and give its styles
   their materials (`REGION_MATERIALS`).
3. Give `scenes/world/terrain.gdshader` the sheet (`buildings_<region>`, `sprite_pixel`)
   and its roofs from afar (`ROOFS`), and `TerrainLayer.show_drawing` loads it by name.
