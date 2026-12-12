# Art

How the game's pixel art is laid out, and how to change it. Every sheet is drawn by a script
in `tools/`, run from the project folder; the building sheets, drawn for each region and
people's style, have their own legend in [buildings/README.md](buildings/README.md).

The map's pixel art (the ground, plants, and the buildings that aren't drawn in a people's
style) is one sprite sheet, [tiles.png](tiles.png).

- Each row is one kind of sprite, and each cell is 16 pixels wide and 24 tall. The tile's
  hexagon fills the bottom 16 × 16 of its cell.
- Trees, pines, bushes and camps can use the 8 rows above the hexagon, which are drawn
  over the tiles behind. Everything else only shows inside its hexagon.
- Columns 0–3 are four variants, and each tile picks one at random. Columns 4–7 are each
  variant's seasonal layer: leaves (they turn in autumn and fall in winter), snow on
  pines, and petals on flowers. Water rows hold animation frames there instead, and the
  campfire's flickering flames are its four columns.
- Ground sprites mostly shade the tile's own colour with see-through black and white, so
  they suit every soil, slope and season.
- Farms have rows of their own: crops in gardens (clumps inside a wattle fence) as well as
  in plots, and irrigation ditches. So do wells, pens (a wattle fence round trodden earth,
  with straw or a trough), shrines (a carved post under a canopy), temples (a timber hall
  on stone), standing stones, smelters (a clay furnace glowing with charcoal), the damaged
  version of each unstyled building (charred, with its roof fallen in or its crossbar
  gone) and ruins, among them a keep's (a broken tower), a mill's (stumps round a fallen
  millstone) and a dock's (rotten piles in the water). Ore outcrops have rows too:
  green-stained rock for copper, dark rock with glints for tin, rust-red earth for iron.
  Then the buildings of later ages: a stone keep with a banner, and an army's rams (a
  hide-roofed shed on wheels) and catapults; among the fields, watermills and windmills,
  and from the Classical and Medieval ages a brickworks (a bottle kiln smoking by stacks of
  bricks and tiles), an oil press under its shed, a sawmill, a fulling mill and a hammer
  mill by the streams, their wheels turning, and a horse mill, its horse walking round.
  Beside a temple stands its faith's sacred place: a grove of dark evergreens round an
  offering stone, a still pool in a ring of stones, carved and painted poles, a cairn hung
  with cloths, or a fire altar, its flames flickering before a disc of the sun. Past a
  town's fields stand its rulers' barrows: mounds of turf ringed by kerbstones, a doorway
  of two uprights and a lintel in their sides. In a town's square stand a fountain, its
  water falling from its bowl in four frames; a statue of its ruler on a plinth, of
  bronze gone green or gilded; and a monument to its realm's victories.
  Dwellings, temples (great temples, priests' houses and towers among them), inns, barns,
  workshops and works, rulers' stone and royal tombs, and their burned, ruined and flooded
  forms, are on the building sheets.
- Buildings are drawn from a second texture, a byte a tile holding what stands there,
  so the main texture's feature codes are left for the ground and plants; and a styled
  building's look from another, two bytes a tile: its region and people's style, and for
  a damaged or ruined one what stood there (and whether a flood damaged it).
- Town walls aren't sprites. A third texture holds the walls along each tile's edges, and
  the shader draws them standing along the edges: stakes or stone, battlements, towers
  where three walled edges meet, and gates (with banners) where the roads texture marks
  them. A fourth holds each tile's realm, for the borders and banners, and a fifth the
  roads, drawn as bands joining each road tile to its neighbours' (and to a town's fire).

The first set of sprites was drawn by [tools/draw_tiles.gd](../tools/draw_tiles.gd), which
lists the rows in order. To change the art, either edit the PNG in a pixel editor, or
change the script and redraw the sheet. Rerunning the script replaces the PNG, so do one
or the other:

```sh
tools/godot.sh --headless --script tools/draw_tiles.gd
tools/godot.sh --headless --import
```

Adding a kind of sprite means a new row in the script, a matching `ROW_` constant in
[terrain.gdshader](../scenes/world/terrain.gdshader), and moving the rows after it down.

The animals have their own sheet, [animals.png](animals.png), drawn the same way
by [tools/draw_animals.gd](../tools/draw_animals.gd):

- Cells are 16 × 16 pixels, with the animal facing right and its feet on row 14.
- Each row is one kind of animal: doe, stag, rabbit, hen, rooster, brown and spotted
  cattle, bay and grey horses, and grey and dark wolves.
- The columns are standing, two walking frames, grazing and lying down, then the young
  standing, walking and lying down.

All animals are drawn in one batch by
[animal_layer.gd](../scenes/world/animal_layer.gd) and
[animals.gdshader](../scenes/world/animals.gdshader), which walks each one smoothly from
tile to tile.

People have their own sheet too, [people.png](people.png), drawn by
[tools/draw_people.gd](../tools/draw_people.gd) in the same layout: men, women, and men on a
raid with red ochre, each light, tan and dark, standing, walking, working and sitting,
then as children. What they carry is a second sheet, [gear.png](gear.png), with
the same columns and a row for each kind of tool (shields, swords and armour among them),
two for a canoe and a raft out on the water, two for a shaman's and a chief's insignia,
and rows for metal spears, axes, hoes, sickles and ploughs, iron swords and metal armour.
The shader lays it over the person, so one drawing of a bow or a shield serves everyone,
whatever their sex, skin or age: armour over the body, then what they hold, then their
shield. Clothes are drawn in hide colours, which the shader recolours for peoples who
weave and dye their cloth. They're drawn by [people_layer.gd](../scenes/world/people_layer.gd)
with the animals' shader.

Ships have their own sheet, [ships.png](ships.png), drawn by
[tools/draw_ships.gd](../tools/draw_ships.gd): cells of 24 × 24 pixels, bow to the right and
the waterline on row 19, a row for each kind of ship (a plank boat, a sailing ship) and
columns for moored, two frames under way, fishing, and sailing between the day's moves.
[ship_layer.gd](../scenes/world/ship_layer.gd) draws them with the animals' shader too, set to
the bigger cells.
