# Building sheets

Tents, dwellings, temples (with their priests' houses and towers), inns, barns and the
artisans' workshops, drawn for each
**region** and in each **people's style**, standing, burned, ruined and flooded
(docs/humans-plan.md, Phases 8k and 10; `world/building_styles.gd`). Everything else on the map, including the unstyled
buildings and their ruins, is in `art/tiles.png`.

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
16 × 16, and a building can stand up into the 8 rows above it. A sheet is 32 cells wide
(512 px) and 41 tall (984 px).

## Rows: kinds of building (`BuildingStyles.KINDS`, `KIND_LABELS`)

| Row | Label                | What it is                                                          |
| --- | -------------------- | ------------------------------------------------------------------- |
| 0   | `tent`               | A band's tent                                                       |
| 1   | `hut`                | Wattle, daub and thatch (mud in the desert, fieldstone in the mountains) |
| 2   | `house`              | Timber, once a town works bronze                                    |
| 3   | `stone_timber_house` | A storey of stone under timber: masonry with a little stone near camp, or iron |
| 4   | `stone_house`        | All of stone: masonry, with stone enough near camp                  |
| 5   | `temple`             | Of timber (mud in the desert)                                       |
| 6   | `stone_temple`       | Of stone                                                            |
| 7   | `inn`                | Lit windows and a sign                                              |
| 8   | `barn`               | Or granary, or farmyard                                             |
| 9   | `pottery`            | A beehive kiln and pots in the yard                                 |
| 10  | `smithy`             | A forge under a lean-to, an anvil                                   |
| 11  | `carpentry`          | A carpenter's shop: stacked planks, a sawhorse                      |
| 12  | `weavery`            | A weaving shed: a loom under a lean-to                              |
| 13  | `dyeworks`           | Dye vats, dyed cloth drying on a line                               |
| 14  | `tannery`            | A hide stretched on a frame over a tanning pit                      |
| 15  | `lodge`              | A masons' lodge: dressed blocks, a carving half done                |
| 16  | `brewhouse`          | Barrels                                                             |
| 17  | `bakehouse`          | A domed oven, its mouth glowing, firewood                           |
| 18  | `chandlery`          | Candles hung to dry, a tallow pot on its fire                       |
| 19  | `goldsmithy`         | A goldsmith's shop: a strongbox bound in gold, a crucible           |
| 20  | `smokehouse`         | Fish hung on a rack over a smoking fire                             |
| 21  | `pottery_works`      | The pottery grown into a works                                      |
| 22  | `ironworks`          | The smithy grown into a works                                       |
| 23  | `joinery`            | The carpentry grown into a works                                    |
| 24  | `cloth_hall`         | The weavery grown into a works                                      |
| 25  | `dyers_hall`         | The dyeworks grown into a works                                     |
| 26  | `tanyard`            | The tannery grown into a works                                      |
| 27  | `masons_yard`        | The lodge grown into a works                                        |
| 28  | `brewery`            | The brewhouse grown into a works                                    |
| 29  | `bakery`             | The bakehouse grown into a works                                    |
| 30  | `candle_works`       | The chandlery grown into a works                                    |
| 31  | `mint`               | The goldsmithy grown into a works                                   |
| 32  | `curing_house`       | The smokehouse grown into a works                                   |
| 33  | `great_temple`       | The stone temple grown great in a big town, gilded at its top       |
| 34  | `priests_house`      | A temple's priests' house, its herb garden beside it                |
| 35  | `temple_tower`       | A temple's tower, standing high beside it                           |
| 36  | `tomb`               | A ruling house's stone tomb, past its town's fields                 |
| 37  | `royal_tomb`         | The tomb of a house that rules a kingdom, rebuilt great and gilded  |
| 38  | `row_houses`         | Three homes sharing their walls: a town's houses packed tighter     |
| 39  | `stone_row`          | Row houses of stone, where the town's houses are of stone           |
| 40  | `tenement`           | Storeys of homes over shops: a planned city's                       |

Rows 1 to 4 are dwellings of the ages: a town rebuilds its old dwellings as it learns to
build better ones, and its temple in stone; rows 38 to 40, the homes it packs tighter. What a dwelling is built of decides how it
stands up to fire, flood and raiders (`Humans.FIRE_CATCHES`, `FLOOD_HARMS`,
`REPAIR_SHARES`).

Rows 9 to 20 are the workshops, one for each trade (`Artisans.Trade`, in its order): a
small building in the style on one side (the left, or the right in the second variant),
its yard on the other with what its trade works with, its sign over the door in the
trade's colour, and smoke from those that keep a fire. The yard's things are drawn in
the first style's colours too, so they take each style's materials (a kiln of white
plaster in whitewash and terracotta); the dyes, the gold, the iron and the wax keep their
own.

Rows 21 to 32 are the works the workshops grow into in big towns, in the same order: each
is its trade's workshop and yard with a long hall rising behind it, across nearly the
whole cell, in the style's way (daub under straw, planks under turf, plaster under tiles,
timber framing under reed; stone under slate in the mountains, a parapeted block of mud in
the desert), a row of windows under its eaves, and a tall chimney smoking over the yard
for the trades that keep a fire. Its ruin is the hall's footprint as well as the
workshop's.

Rows 33 to 35 are a temple's (`world/modules.gd`). Row 33 is a great temple, the stone
temple rebuilt bigger in a town of 150, filling its cell and rising high over the roofs
round it, gilded at its top: a great dome on a ring of columns for roundhouse builders
(two drums under steep roofs in the mountains, a dome between half-domes in the desert),
a long hall between two towers for longhouse builders, a temple of columns under a
pediment for courtyard builders (behind two great pylons in the desert), and a temple of
four roofs one above another for tall-house builders (a stepped mound in the desert).
Rows 34 and 35 are its modules, built on the tiles beside it. Row 34 is a priests'
house: a modest house with a sign of the faith on it and the priests' herb garden fenced
beside it, or for courtyard builders a house round a cloister. Row 35 is a tower, seen
from far off: round under a cone, a bell tower under a spire, a gate tower over an arched
way, or a tower in stages under a needle spire. The faith's sacred places beside a temple
aren't styled, and are in `art/tiles.png`.

Rows 36 and 37 are rulers' tombs (`world/tombs.gd`), out past a town's fields. Row 36 is
a stone tomb: for roundhouse builders a beehive tomb, its corbelled dome turfed over, a
lintel over its door (under a steep stone cone in the mountains, a whitewashed cube under
a dome in the desert); for longhouse builders a long chamber of great slabs under a roof
of stone (a mastaba with a false door in the desert); for courtyard builders a little
temple, columns under a pediment on a stepped base; for tall-house builders a tower tomb,
its door high up, bands of carving round it. Row 37 is a royal tomb, a house's tomb
rebuilt once it rules a kingdom, filling its cell and rising over the land round it,
gilded: a great drum of stone under a mound of turf, crowned by a little drum (a great
dome on a square base in the desert); a great mound ringed by standing stones in a ship's
shape (a stepped pyramid in the desert); a mausoleum, a colonnade on a high base under a
stepped roof, a gilded chariot at its top (a pyramid behind pylons in the desert); or a
great tower in stages, statues in its niches, a gilded spire on top (a stepped tower in
the desert). Turf is green for every people, not recoloured as roofs are. A house's first
tomb, before it knows masonry, is a barrow of earth, unstyled, in `art/tiles.png`.

Rows 38 to 40 are the homes a town packs tighter as it grows (`world/town_plans.gd`,
`dense_home`), each sheltering more households than a house (`Humans.HOUSEHOLDS`). Row 38
is row houses, three homes sharing their walls: a cluster of roundhouses under their own
cones (mud domes on drums in the desert), a row of longhouses end to end under runs of
turf (flat-roofed mud houses at heights of their own), a block of courtyard houses, their
gables to the street (white boxes behind a parapet), or three tall houses shoulder to
shoulder, jettied (mud towers). Row 39 is the same of stone: walls of stone or fieldstone
under tiles or slate. Row 40 is a tenement, a planned city's: a drum of storeys round a
court under a ring of roof, a stone hall with a gallery of homes over it, a white block of
four storeys over shops (a balcony and awnings on some), or a tower of jettied storeys on
a stone foot; in the desert, a parapeted drum, terraces climbing by ladders, a block with
painted shutters, and a mud block six storeys high.

## Column blocks: states (`BuildingStyles.State`, `STATE_LABELS`)

| Columns | State      | How it's drawn                                                          |
| ------- | ---------- | ----------------------------------------------------------------------- |
| 0-7     | `standing` | As built                                                                |
| 8-15    | `damaged`  | Burned: thatch and timber roofs gone to charred rafters, timber burned through, stone walls standing scorched, embers and smoke |
| 16-23   | `ruined`   | Abandoned: low walls or a ring of stubs, a stone corner standing, rubble, weeds |
| 24-31   | `flooded`  | A silt tide line, daub and mud washed out, the roof sagging, puddles     |

A damaged or ruined building is drawn as what stood there, in the look it was built in
(`BuildingStyles.drawn_as`, from `WorldData.remains`), even once its builders are gone.

## Columns in a block: people's styles (`Cultures.STYLE_NAMES`), two variants each

Each style builds in shapes of its own (`BuildingStyles.FORMS`), and each region in its
own way and materials:

| Columns | Style                    | Shapes               | Grassland                         | Desert                          | Alpine                           |
| ------- | ------------------------ | -------------------- | --------------------------------- | ------------------------------- | -------------------------------- |
| 0, 1    | thatch and timber        | Roundhouses          | Golden thatch cones, daub, red tiles | Mud domes and drums, palm beams | Stone drums under steep shingle cones |
| 2, 3    | turf and tar             | Longhouses           | Green turf roofs, tarred timber, slate | Long mud halls, dark tents   | Turf on tarred logs, slate, blackhouses |
| 4, 5    | whitewash and terracotta | Courtyard houses     | White walls round a yard, red clay roofs | Whitewash, flat roofs, domes, pylons | Whitewash and slate      |
| 6, 7    | ochre and reed           | Tall houses, towers  | Ochre walls, pale reed roofs, on stilts and storeys | Mud towers, stepped temples | Log and stone tall houses, A-frames |

What each is called in each style is `BuildingStyles.NAMES` ("stone-and-timber
longhouse", "galleried courtyard house"). Each people builds in one style, by its seed
(`Cultures.style`), wherever its towns are; a town that splits off keeps it. Within a
style's two columns, each building on the map picks one at random. The two show the same
building with small differences: the door one side or the other, smoke or none, a
weathervane or a chimney, the inn's sign.

Every building is drawn from parts (walls, roofs, doors and details, in
`tools/draw_tiles.gd`), in the colours of the first style, and recoloured for the others
(`_restyle`): on the grassland by `STYLE_TO`, in the desert and mountains from each
style's materials (`REGION_MATERIALS`: roof, walls, plaster, timber, tiles, stone and
hides). Painted door posts, inn signs, hay, banners and fire keep their colours in every
style. The burned and flooded forms are worked from the standing one, pixel by what it's
made of (`_burned`, `_flooded`); the ruin from the parts noted as it was drawn
(`_ruined`).

## Adding a region

1. Add it to `BuildingStyles.Region`, `REGION_NAMES` and `SHEETS`, and say in
   `region_at` what land it is.
2. Draw its buildings in `tools/draw_tiles.gd` (`_draw_building`), and give its styles
   their materials (`REGION_MATERIALS`).
3. Give `scenes/world/terrain.gdshader` the sheet (`buildings_<region>`, `sprite_pixel`)
   and its roofs from afar (`ROOFS`), and `TerrainLayer.show_drawing` loads it by name.
