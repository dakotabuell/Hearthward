# Hearthward: the game as it stands

Everything the game does today, system by system: how worlds are made, how the land, its
animals and its people live, and how you watch them. To set up, run, debug or build the game,
see the [README](../README.md); for the design behind it and what comes next,
[humans-plan.md](humans-plan.md).

## Controls

| Action     | Keyboard           | Mouse                     | Trackpad                  |
| ---------- | ------------------ | ------------------------- | ------------------------- |
| Move       | WASD or arrow keys | Right- or middle-drag     | Two-finger swipe          |
| Zoom       | `+` and `-`        | Scroll wheel              | Pinch                     |
| Pause time | Space              | **Pause** (bottom)        | **Pause** (bottom)        |
| Time speed | `1`, `2`, `3`      | **1×**, **4×**, **16×**   | **1×**, **4×**, **16×**   |
| Skip ahead | `F`                | **Skip ahead** (bottom)   | **Skip ahead** (bottom)   |
| Borders    | `B`                |                           |                           |
| Pause menu | Esc                | **Menu** (top right)      | **Menu** (top right)      |
| Band panel |                    | Click a person or camp    | Click a person or camp    |
| Chronicle  |                    | **Chronicle** (top right) | **Chronicle** (top right) |
| History    | `H`                | **History** (top right)   | **History** (top right)   |

The camera starts zoomed out to show the whole map. Space stops the clock and starts it
again at the speed it had. Esc closes the band panel, the chronicle or the History panel
before it opens the pause menu. The keys are actions in the project's Input Map, so they can
be rebound in Godot under **Project Settings > Input Map**.

**Skip ahead** fast-forwards 1, 10, 50 or 100 years, as fast as the world will run,
without drawing it as it goes. The world runs on exactly as it would if you watched it.
- The screen shows the date, the people, how many days pass each second, and the newest
  line of the chronicle. **Stop** (or Esc) ends it early, at the end of the day it's on.
- At the end the map is drawn afresh and the clock stopped, so you can look around.
- On this Mac a Small map runs about 800 days a second and a Medium one about 200, fewer
  as its people multiply.
- Once a year it checks the world's bookkeeping (see [testing.md](testing.md#fast-forward)).
  Anything wrong is written to the log, and the screen says so when it's done.

## The game, system by system

- The game runs fullscreen. Switch Fullscreen off in Settings to play in a window that
  covers most of the screen.
- Main menu: **New World**, **Load World**, **Settings**, **Quit**
- **New World** is where you set up a world, then press **Create World**:

  | Setting   | Choices                                                    |
  | --------- | ---------------------------------------------------------- |
  | Name      | Shown in the HUD and the list of saves                     |
  | Landscape | Grassland, Coast, Continents (the first shown), Islands     |
  | Size      | Small (256 × 256), Medium (512 × 512), Large (1024 × 1024) |
  | Mountains | None, Few, Normal, Many                                    |
  | Hills     | None, Few, Normal, Many                                    |
  | Forests   | None, Few, Normal, Many                                    |
  | Water     | None, Few, Normal, Many                                    |
  | Wildlife  | None, Few, Normal, Many                                    |
  | People    | None, Few, Normal, Many                                    |
  | Seed      | Any number or text; **New Seed** picks a random one        |

  **Randomize** picks a new seed and random amounts of mountains, hills, forests, water
  and wildlife. The world opens straight away and shows how far it has got while it's
  made: under a second for Small, about 2 seconds for Medium and 10 for Large. Loading a
  saved world shows the same screen while the map is drawn.
- The map is made of **hexagonal tiles**: rows of hexagons with a point at the top, every
  other row shifted half a tile. Each tile has six neighbours, so rivers, shores and
  forests spread in six directions, and people will walk that way too. The grid's
  layout, neighbours and distances are in [hex_grid.gd](../world/hex_grid.gd). On screen
  each hexagon is 16 pixels wide and tall, with edges that step one pixel down for
  every two across, so they stay crisp as pixel art.
- Worlds are generated procedurally, so every seed gives a different landscape that
  still makes sense:
  - Each setting is a range, not a fixed number. Normal mountains, for example, cover
    6–9% of the map, and the seed picks the exact amount. The seed also varies how broad
    the uplands are and how mountain ranges run. The ranges are in
    [world_generator.gd](../world/world_generator.gd).
  - Land is grass, hills, mountains and, along the crest of each range, impassable
    mountains.
  - The **landscape** decides the shape of the land. Grassland is all one land, with
    lakes. The rest have seas:
    - **Coast**: the sea along one side of the map (a quarter to a third of it), with
      islands offshore.
    - **Continents**: two or three great lands with a sea channel between each and the
      next (40–50% sea); their peoples start apart, and can't meet without ships.
    - **Islands**: islands large and small scattered over the sea (about 70% sea).

    The land climbs from the beach, so rivers run down to the sea and mountains stand
    inland. Hills, mountains, forests and rivers take their shares of the land, not of
    the map. Where there are several great lands, the peoples start spread over them.
  - Water comes in two depths:
    - Lakes and seas fill the lowest ground: deep in the middle, shallow along the
      shore. Low ground that runs off the edge of the map reads as a sea.
    - Rivers rise in the mountains and hills and run downhill into lakes, seas or off
      the map. They start as shallow streams and run deep further down.
  - Sand, dirt and gravel line the water. Deserts are planned for later.
    - Lakes and seas have sandy beaches, two tiles deep in places, with muddy dirt
      stretches and some grass running down to the water.
    - Lowland rivers have dirt banks and the odd gravel bar.
    - Any shore on hills or mountains is gravel.
  - Walking costs, compared with open grass, are in
    [world_data.gd](../world/world_data.gd):

    | Terrain             | On foot                                    |
    | ------------------- | ------------------------------------------ |
    | Grass               | 1×                                         |
    | Dirt                | 1×                                         |
    | Farmland            | 1×                                         |
    | Sand                | 1.25×                                      |
    | Gravel              | 1.25×                                      |
    | Hills               | 1.5×                                       |
    | Mountain            | 2×                                         |
    | Shallow water       | 2× (wading)                                |
    | Deep water          | Not walkable: needs a boat or swimming     |
    | Impassable mountain | Not walkable                               |

  - Nearly all land can be reached on foot:
    - Where an impassable ridge would wall off a valley, the generator cuts a narrow
      mountain pass through it.
    - Where deep water up to 2 tiles wide cuts land off, it adds a shallow ford.
    - Deep rivers also get a ford every 30 tiles.
    - Land beyond wider water is an island, which needs a boat.
  - Vegetation is a separate layer on top of the ground:
    - Most grassland and hills have short grass, with patches of tall grass and flower
      meadows in red, yellow, white and violet.
    - Forests (the Forests setting) are leafy trees in the lowlands and pines on high
      ground, which take over on hills and mountains. Lone trees are scattered between.
    - Nothing grows in water, on sand, dirt or gravel, or on impassable mountains.
  - Every tile has a fertility value: highest on grass, lower on hills and mountains,
    and zero in water and on impassable peaks. Dirt banks are rich river silt, while
    sand and gravel grow almost nothing. Land within two tiles of a river or lake is
    extra fertile. Greener grass means richer soil.
  - The same settings and seed always produce the same world. Changing one setting
    keeps the rest: more forests adds trees to the same landscape.
- **Time** passes from the moment a world opens. A year has four 90-day seasons, starting
  in spring, and the date shows at the bottom of the screen. At normal speed (1×) a day
  takes half a second and a year three minutes. 4× and 16× speed it up, and Pause stops it.
- **The land lives**, and holds what people will gather and farm. The rules are in
  [world_simulation.gd](../world/world_simulation.gd) and [plants.gd](../world/plants.gd).
  People to do the gathering, cutting and farming come later.
  - **Lumber.** Every wooded tile holds some logs:
    - Young trees hold few. They gain more as they grow, up to a limit set by the kind of
      tree (40 logs for leafy trees, 32 for pines) and by the soil.
    - Trees start dying of old age at 80 years and are all gone by 160. A young tree of
      the same kind takes their place or, more often on poor soil, a meadow.
    - Meadows next to trees get seedlings: quickly in the gaps inside a forest, slowly
      at its edges. Forests come and go a little but hold their ground.
    - A new world's forests have trees of every age.
    - Cutting lumber thins a stand, which grows back over about ten years. Cutting the
      last of it fells the trees.
  - **Wild food.** Patches of wild wheat, beans and vegetables grow on fertile
    grassland, with berry bushes along forest edges. Each ripens in its season and can
    be gathered for three months. Beans ripen in mid-summer, wheat and berries in late
    summer, and vegetables in early autumn. Whatever is left after that is lost until
    the next year.
  - **Farming.** Wheat, beans and vegetables can be sown as crops on grassland, hills
    or dirt, which becomes farmland:
    - A crop yields about three times as much as the same plant growing wild.
    - It has to be harvested within its three ripe months, or it spoils.
    - A crop sown during its ripe months only ripens the next year.
  - **Fertility.** Every harvest wears the soil down, wheat the most, while beans put
    some back. Harvesting the same crop as last time wears it down three times as fast,
    so rotating crops pays. Farmland with no crop on it recovers towards its natural
    fertility, about a fifth of the way each year. Poor soil grows smaller trees and
    smaller harvests.
  - **Woods and meadows renew the land.** Leaf litter and roots make the soil under trees
    richer year by year, up to a fifth above what it was (3% of the way a year), and under
    meadows half as much, half as fast, so worn-out land left to them recovers over
    decades. A field resting beside woods recovers up to twice as fast, beside meadows
    half as fast again. Tall grass blooms three times as often with woods all round, twice
    with flowers. And the wild animals a world supports grow with its woods (each tile
    counting 1.3), less with its meadows (1) and least with bare ground and fields (0.4),
    so clearing the woods drives wildlife off and planting them brings it back.
- **Wild animals** live on the land: deer, rabbits, chickens, cattle, horses and
  wolves. The rules are in [wildlife.gd](../world/wildlife.gd), and each kind's numbers in
  [species.gd](../world/species.gd).
  - **Deer** live in small herds along forest edges. They graze the meadows, browse
    seedlings and berries, raid crops, and keep to the woods in winter.
  - **Rabbits** live in warrens near cover (tall grass, bushes, forest edges) and forage
    close to home. They have several litters a year and short lives, so their numbers
    boom and bust.
  - **Chickens** live in feral flocks that roost at a forest edge near water and scratch
    about nearby for seeds, grain and insects.
  - **Cattle** graze open grassland in tight herds, rest a lot, and keep away from woods
    and steep slopes.
  - **Horses** roam grassland and hills in bands, further than cattle, and now and then
    break into a gallop.
  - **Wolves** live in packs of five to nine: a breeding pair and their young of the last
    year or two. Each pack holds a territory around a den in the woods, a good way from
    the next pack's, and stays near the den while the pups are small. Only the lead
    she-wolf has pups, once a year in spring, and only when the hunting is good.
    - A pack goes hunting as soon as any of it is hungry. Its leader looks for prey in
      the pack's own territory first, then further afield, finding a way round lakes and
      ridges, and leaves other packs' territories alone. Wolves live on deer, take
      cattle and horses now and then, and hardly bother with rabbits and chickens; when
      deer grow scarce they turn to whatever is common instead.
    - Close in, the pack picks out the young, the old and the weak and runs one down,
      faster than its prey. Every extra wolf at the kill helps.
    - The grown wolves eat first, the oldest first, and the young get what's left, so in
      hard times the pups starve first and the pack shrinks rather than starving all at
      once. What they can't eat stays as a carcass they come back to, and they scavenge
      deer, cattle and horses that died of hunger, illness or old age.
    - Mice, hares, birds and fish (which the map doesn't show) tide them over lean spells.
    - Animals that sense wolves close by run, which costs them condition. Deer and
      horses outrun them for a while; rabbits, chickens and cattle are slower.
    - Young wolves leave a pack that has grown too big and look far and wide for a
      territory of their own, roaming until they find one. A pack that has lost its male
      or female takes one in from a pack nearby, and a lone wolf joins a pack with room.
      Each spring a pack that has moved away from its den, or whose territory has run
      short of prey, makes a new den.
    - With no prey, wolves starve. Their numbers rise and fall with their prey's, but over
      20-year test runs no map has lost its wolves for long: a Large map keeps about 200,
      give or take 15%.
  - Herds follow a leader, who looks ahead for the greenest grazing and takes them to
    water every couple of weeks (in winter they make do with snow). Big herds spread out
    so they don't eat their patch bare. Warrens and flocks stay near home.
  - **They shape the land.** Every tile has forage, which animals eat down and which
    grows back over about a month in spring and summer, slower in autumn, and not at
    all in winter.
    - Grazing turns tall grass and flowers into short grass.
    - Meadows nobody grazes for a year slowly grow tall and bloom again.
    - Animals eat ripe wild food and crops, which is food people won't get. Grazing
      herds can ruin young crops.
    - Browsing deer and rabbits kill seedlings, which slows the spread of forests.
  - **Life and death.** Young are born in their season (rabbits from early spring,
    cattle and horses in spring, deer in early summer) if the mother is well fed and
    there's room. Animals die of old age, illness, hard winters, hunger and wolves, so
    each kind settles at what the land can feed. A grazing animal cut off from water for
    months weakens and dies of thirst (wolves get their water from their prey). A warren
    or flock that grows too big sends its young adults off to found a new one, and a herd
    splits. If a kind all but dies out, newcomers wander in from beyond the edge of the
    map each spring. Small maps help their animals more: newcomers come sooner, and the
    month after a kind dies out rather than the next spring.
  - The HUD counts each kind. Zoom in and point at an animal to see what it is, its age,
    what it's doing, its group and how well fed it is, for example
    "Wolf: she-wolf, 3 years old · hunting deer · pack of 5 · hungry".
- **People** live on the land as hunter-gatherers, learn new ways and make tools, settle
  down and farm, trade, raid and go to war. You watch them; they decide for themselves.
  These are the first phases of a longer plan (ages, building, farming, herding, religion,
  hardship, diplomacy and war), set out in [docs/humans-plan.md](humans-plan.md).
  The rules are in [people.gd](../world/people.gd), [towns.gd](../world/towns.gd),
  [knowledge.gd](../world/knowledge.gd), [items.gd](../world/items.gd),
  [diplomacy.gd](../world/diplomacy.gd), [leaders.gd](../world/leaders.gd),
  [faiths.gd](../world/faiths.gd), [weather.gd](../world/weather.gd),
  [diseases.gd](../world/diseases.gd), [walls.gd](../world/walls.gd), [realms.gd](../world/realms.gd),
  [armies.gd](../world/armies.gd) and [roads.gd](../world/roads.gd), and most of their numbers in
  [humans.gd](../world/humans.gd).
  - **Peoples and bands.** A new world starts with bands of 12 to 24 people, about three
    bands to a people, camped by water with a fire and hide tents. Peoples start in
    pairs, a few days' walk apart, so they meet as they spread. Each people has its own
    made-up language ([language.gd](../world/language.gd)), so the names of its people and
    bands sound alike and unlike their neighbours': the Kavari's bands might be Ostra and
    Tamu. Its sounds change as the ages pass, and its names with them (**Names**, below).
    The **People** setting on the New World screen sets how many bands there are.
  - **A band's work.** Each band decides what needs doing and sends its people out:
    gathering wild grain, beans, vegetables and berries when they ripen, foraging roots,
    greens and nuts in the meadows and woods (which leaves less for the grazing animals),
    fishing from the shore, fetching firewood for the winter, and hunting deer, cattle and
    horses (game runs from hunters as it does from wolves). Children help from 10, only
    grown-ups hunt, and people work until they're 55. Firewood is dead wood and branches,
    fetched from up to 12 tiles away, so the trees stay standing. Once a band has about
    five months of food put by, its people stop fetching food, and rest or see to other
    work.
  - **Stores and seasons.** Everything is brought back to camp and eaten from the band's
    stores, which spoil slowly. Plants grow back from spring to autumn but not in winter,
    so the band has to put food by in summer and autumn to last through the cold.
  - **Life and death.** Women have children while their band is fed, but not while they
    nurse: a mother nurses each child for two years before she has another (one year in a
    village, where children are weaned sooner, on porridge), and each birth puts her life
    at risk (one in a hundred). People die of old age, illness and hunger (mostly in late
    winter), of thirst if their camp has no water, in childbirth, and in fighting. Crowding
    breeds sickness: past 100 people, a town sees half as much everyday illness again for
    each hundred more, up to two and a half times as much (clean camps halve the rise). So
    a world grows quickly while there's land to spare, and slowly once it's full.
  - **Water.** A band needs water within 2 tiles of its camp, or a well. Without it, its
    people die of thirst and it moves to water. A band that knows wells may camp up to 8
    tiles from water, fetching it until it has dug its well, which it builds first.
  - **Kin share.** A band going hungry gets food from the best-off band of its own people
    nearby, as hunter-gatherers did, and the chronicle tells of it (once a year at most).
  - **Knowledge.** Bands learn by doing. Every trip teaches a little of the techs its work
    leads to, and a band learns a tech once it has done all its lessons
    ([knowledge.gd](../world/knowledge.gd)). The tree is a graph: a tech's lessons only
    count once the band knows the techs it needs, so the lessons set the pace and the
    prerequisites set the order. Most techs are **tools** ([items.gd](../world/items.gd)): a
    band that knows one makes it from wood, stone and clay, keeps a stock, and lends one
    to each worker who'll use it. A tool's bonus goes only to whoever carries it, and
    tools wear out and are made again. The chronicle tells of a band's first of each
    ("Ostra of the Kavari made their first hoe"). The other techs are ways of doing things.

    | Tech                    | Taught by                        | Needs                  | What it gives                                     |
    | ----------------------- | -------------------------------- | ---------------------- | ------------------------------------------------- |
    | Fire-hardened spears    | Hunting, fishing                 |                        | Spears: hunts succeed more; spearfishing          |
    | Baskets                 | Gathering, foraging              |                        | Baskets: carry and gather a quarter more          |
    | Polished stone axes     | Fetching wood                    |                        | Axes: half as much again firewood                 |
    | Drying and smoking food | Fishing, hunting                 |                        | Food spoils half as fast                          |
    | Fishing rods            | Fishing                          | Spears                 | Rods: catch 1.3 times as much                     |
    | Fish traps              | Fishing                          | Spears, baskets        | Traps: catch 1.5 times as much                    |
    | Fishing nets            | Fishing                          | Fishing rods           | Nets: catch 1.5 times as much                     |
    | Bows and arrows         | Hunting, fetching wood           | Spears                 | Bows: hunts succeed more, from 2 tiles            |
    | Grinding stones         | Gathering                        | Baskets                | Grinding stones: more food from grain and beans   |
    | Storage pits            | Gathering, fishing, hunting      | Drying                 | Pits: spoiling halved again                       |
    | Huts                    | Fetching wood, digging clay      | Axes                   | Homesteads (below)                                |
    | Rafts                   | Fetching wood, fishing           | Axes, baskets          | Rafts: cross deep water (below)                   |
    | Spirits and totems      | Hunting, fishing, gathering, foraging |                   | A faith of its own, or its kin's (below)          |
    | Shamans                 | Living together, hunting         | Spirits                | A shaman: heals, and holds the town to its faith  |
    | Sacred places           | Living together, gathering       | Spirits                | Standing stones at a sacred place                 |
    | Seasonal festivals      | Living together                  | Sacred places          | Festivals at midsummer and after the harvest      |
    | Shrines                 | Living together, building        | Shamans, huts          | A shrine in the camp                              |
    | Priests and temples     | Living together, building        | Shrines, chiefs        | A temple in the village, kept by a priest         |
    | Councils of elders      | Living together, trading         | Huts                   | A council leads (below)                           |
    | Chiefs                  | Living together, raiding         | Councils, plots        | Chiefs, and their houses (below)                  |
    | Herbal remedies         | Gathering, foraging, nursing the sick | Shamans           | Fewer die of sickness, and less everyday illness  |
    | Clean camps             | Living together, building        | Herbal remedies, wells | Less flux, and less illness in villages           |
    | Copper working          | Quarrying, digging clay, making tools | Pottery, axes     | Mines, a smelter, copper tools (below)            |
    | Bronze casting          | Mining, making tools             | Copper working         | Bronze, from copper and tin                       |
    | Iron working            | Mining, making tools             | Bronze casting         | Iron, from the commonest ore                      |
    | Shields                 | Raiding, hunting                 | Spears, baskets        | Shields: fight harder, die less                   |
    | Armour                  | Raiding, making tools            | Shields, chiefs        | Armour: leather, then metal                       |
    | Swords                  | Raiding, making tools            | Bronze casting         | Swords, of bronze or iron                         |
    | Weaving                 | Living together, farming, gathering | Plots               | Clothes of undyed wool and linen                  |
    | Dyeing                  | Gathering, making tools          | Weaving                | Clothes in their people's colours                 |
    | Palisades               | Building, raiding, war           | Axes, chiefs           | A palisade round the village (below)              |
    | Siege craft             | Raiding, war, building, making tools | Palisades          | Ladders and rams: walls count for half as much    |
    | Masonry                 | Living together, quarrying, building, mining | Palisades, copper | Stone walls, a keep, stone houses and temples |
    | Kingship                | Bearing tribute, war             | Chiefs, bronze         | A kingdom, once it rules three towns (below)      |
    | Siege engines           | War, making tools, building      | Siege craft, bronze    | Catapults that batter down walls                  |
    | Roads                   | Trading, bearing tribute, building | Chiefs, copper       | Streets, roads between towns, towns that grow     |
    | Town planning           | Living together, building        | Roads, masonry, kingship | A square, its people's plan, rows of houses from 60 people, tenements |
    | Brewing ale             | Living together, farming         | Plots, pottery         | Ale at the fireside: a little more cheer (below)  |
    | Inns                    | Living together, trading, road building | Brewing, roads, kingship | An inn in a village or town (below)      |
    | Forestry                | Fetching wood, farming           | Axes, plots, iron      | Planted woods beyond the fields (below)           |
    | Charcoal burning        | Fetching wood, mining, making tools | Axes, copper        | Charcoal for smelting, forging and fires (below)  |
    | Tallow candles          | Hunting, taming, making tools    | Weaving                | Candles of tallow for the winter evenings (below) |
    | Oil lamps               | Fishing, digging clay            | Pottery, nets          | Lamps of fish oil for the winter evenings (below) |
    | Barns                   | Farming, taming, building        | The plough, axes       | Barns: food kept dry, more milk and eggs (below)  |
    | Watermills              | Farming, building, making tools  | Grinding stones, iron  | Watermills by the streams grind the grain (below) |
    | Windmills               | Farming, building                | Watermills, masonry    | Windmills on open ground grind the grain (below)  |
    | Brick and tile kilns    | Digging clay, building, making tools, potters' shifts | Pottery, charcoal, roads | A brickworks: roofs of tile (below) |
    | Horse mills             | Farming, taming, building        | Grinding stones, horses, roads | A horse mill turned by its horses or cattle (below) |
    | Oil presses             | Farming, gathering, making tools | Grinding stones, pottery, iron | Oil pressed from the harvest for lamps (below) |
    | Sawmills                | Fetching wood, building, carpenters' shifts | Watermills, forestry | A sawmill: planks, and more furniture (below) |
    | Fulling mills           | Building, weavers' shifts        | Watermills, weaving    | A fulling mill: more cloth (below)                |
    | Hammer mills            | Mining, building, smiths' shifts | Watermills, charcoal   | A hammer mill: more metalware, tools sooner (below) |
    | Guilds                  | Living together, trading, workshop shifts | Town planning, fulling mills | Workshops grow into works (below) |
    | Engineering             | Living together, building, road building, digging stone | Masonry | Stone bridges (below, under Roads) |
    | Dugout canoes           | Fishing, fetching wood           | Axes, nets, rafts      | Canoes: cross water, fish out on it (1.8 × catch) |
    | Plank boats             | Fishing, fetching wood, making tools | Canoes, bronze     | A dock, and boats of planks to fish from (below)  |
    | Sailing ships           | Sailing, fishing, trading        | Plank boats, weaving   | Ships under sail: bigger, faster, further (below) |
    | Gardens                 | Gathering                        | Baskets                | Gardens by the camp (below)                       |
    | Digging sticks          | Farming                          | Gardens                | Digging sticks: sow two fields a turn             |
    | Plots                   | Farming                          | Digging sticks, huts   | Plots, rotation and fallow (below)                |
    | Hoes                    | Farming                          | Plots, axes            | Hoes: sow three fields a turn                     |
    | Sickles                 | Farming                          | Plots, grinding stones | Sickles: reap twice as fast                       |
    | Pottery                 | Digging clay, farming            | Storage pits, gardens  | Pots: each keeps 100 days of food from spoiling   |
    | Irrigation              | Farming                          | Plots, hoes            | Ditches: fields beside one yield half as much again |
    | Wells                   | Digging clay, building, farming  | Plots, hoes            | Wells: camp away from water (below)               |
    | Keeping hens            | Gathering, farming, hunting      | Gardens                | Hens: eggs and meat (below)                       |
    | Herding cattle          | Hunting, farming, taming         | Hens, plots            | Cattle: milk and meat, and oxen for the plough    |
    | Taming horses           | Hunting, taming                  | Cattle                 | Horses: raiders on horseback fight harder         |
    | The plough              | Farming                          | Cattle, hoes           | Ploughs: with an ox, sow six fields a turn        |

    "Living together" teaches a town a lesson a month for every ten of its people. A band
    also learns what the bands it knows know: in about a year from its own people or its
    trading partners, and about three times as slowly from strangers (faster for a people
    open to strangers or a faith of openness, though never faster than from its own, and
    slower for an insular one). An age is a label for what a band knows. Bands start in the
    Old Stone Age. One that knows three of nets, bows, drying, storage pits, baskets, huts,
    grinding stones, fish traps, fishing rods and rafts is in the Middle Stone Age. One that
    knows plots and two of hoes, sickles, pottery, irrigation, grinding stones, hens, cattle
    and the plough is in the New Stone Age. (There are more techs than one number's 64 bits
    hold, so a town keeps the last of them, the Medieval mills and guilds, in a second.)
  - **Homesteads and building.** A band of 12 or more that knows huts and how to keep
    food (drying or storage pits) settles down as a homestead, if there's enough food and
    wood around its camp. A homestead stays put unless it starves, and builds one thing at a time
    while it has food put by: huts by the fire until everyone sleeps in one (huts keep
    those who sleep in them warmer, so the more of its people sleep under a roof, the less
    they fall ill in winter and the less firewood they burn), a drying rack, and a
    storage pit for every 15 people. Its people fetch what each building takes (wood,
    stone from hills, mountains and gravel, and clay from muddy banks, going without
    whatever isn't near), then build it: a hut takes 20 days of work, shared among its
    builders. They work standing on the site, so a town only builds where they can get to,
    never on ground its other buildings wall in. The map shows the building going up, and
    the town panel what it's building or gathering materials for.
  - **Homes of their own** ([people.gd](../world/people.gd)). Each household lives in one of
    its town's dwellings, nearest its fire first, as many as each shelters. Those left
    without one, and anyone whose home has burned, been pulled down or been rebuilt, live by
    the town's fire as before. People idle round their home, and ask their town for work
    from there, so the field they farm, the game and the wild animals they go for and the
    food they forage are looked for from where they live and not from the fire: a reaper's
    field ends up a tile nearer them than the fire does. The town's stores stay one total,
    and what they carry comes home to them.
  - **Choosing what to build.** Repairs come first, then breached walls, then a well where
    water is far. Everything else a town weighs ([towns.gd](../world/towns.gd),
    `choose_building`): each building it wants scores how much it matters, times how short
    of it the town is, times how readily its ways build for that purpose (a row of
    weights over its leanings, as its other choices have: see Peoples' ways). It builds
    the best there's room for.
    - Shelter matters most while many are in tents: a dwelling scores 2 for a town all in
      tents, falling as they're housed (never under 0.5).
    - Walls score 3 at war, 1 while only threatened; an inn 2 once the town grumbles, 1
      otherwise; barns, mills, docks and ships 1; shrines, standing stones and temples 0.8;
      the next trade's workshop 0.7 (see Trades and workshops); a brickworks, an oil press
      and the trades' mills 0.6 (see Manufacturing); storage pits up to 0.6; a tomb owed to its
      ruling house 0.6 (see Tombs); a workshop grown into a works, a drying rack, a pen and a
      smelter 0.5; a temple's priests' house, tower and sacred place 0.4 (see Temples
      spread); a fountain, a statue and a victory monument in its square 0.35 (see Roads and
      growing towns); old dwellings rebuilt finer, the temple in stone or as a great temple, or the
      ruling house's tomb as a royal tomb, 0.3; ditches 0.25. So once half its people are housed, a town's walls, inn, barns and mills
      come before more dwellings, its workshops once two thirds are, and its racks and pens
      before the last few.
    - Its ways move them: a devout town builds its temple before its huts (a temple scores
      2.1 at devout 0.8), a worldly one after its barns; the warlike and insular wall
      themselves in sooner; the mercantile and open build docks, ships and inns sooner (and
      the mercantile workshops and works); the warlike and mercantile their smelters,
      brickworks, presses and mills; the self-sufficient and close-knit barns, racks and pits;
      the hierarchical rebuild their dwellings and temple finer sooner, and raise its
      towers, their rulers' tombs, statues and monuments sooner; the devout build its
      priests' house and sacred place sooner; the mercantile, open and worldly their
      fountains; the hierarchical, mercantile and close-knit pack their homes in rows and
      tenements sooner, and the open spread them out (see Homes packed tighter).
  - **Gardens, plots and villages.** Farming grows gradually.
    - **Gardens.** A band that knows gardens sows a few near its camp each spring, from
      the seed of wild wheat, beans and vegetables, and reaps them when they ripen. A
      garden is a fenced patch, its crops in clumps, and yields half what a plot does.
    - **Plots.** A homestead that knows plots lays out fields in blocks, 3 to 7 tiles
      from its fire, about one for every two or three people. As it sows its gardens
      again they become plots. It rotates its crops (beans after wheat, vegetables after
      beans) and leaves worn-out fields fallow to rest.
    - **Irrigation.** A town that knows irrigation digs ditches from the water to its
      fields; a field beside one yields half as much again.
    - **Farm work.** Sowing in spring and reaping when ripe come before other work. A
      good plot of wheat feeds about one person for a year.
    - **Villages.** A homestead with four or more fields is a village. It stays put,
      builds huts on two rings around its fire, and splits only past 90 people (a
      close-knit people's village grows to about 140 first, an open people's splits at
      about 70, and none before 45). It wants a
      hut for every five of its people, however many; short of them, with no open ground
      left in its rings, it fells woods there for one (a village that settled in the woods
      must); with no room at all (ground its houses wall in isn't room), it
      builds out over its nearest fields into a third ring (once it has 40 people) and a
      fourth (100), whether it knows roads or not, in winter once the harvest is in, and
      sows new ground further out in spring ([town_plans.gd](../world/town_plans.gd)). Its
      size makes it a village, a town (100 people) or a city (250). Its barns, pens,
      storage pits, drying racks and smelter go out in its **yards**, the first two rings
      of its fields past its houses, on open ground or on a fallow field cleared for them
      (never one with a crop growing), beside each other where they can be: so its
      rings are left to its homes, workshops, wells and the rest. Any it built within its
      rings before (or grew over) it takes down as it needs the room, and builds again in
      its yards.
    - **Homes packed tighter** ([town_plans.gd](../world/town_plans.gd)). As a village grows
      and learns, its homes shelter more households on a tile. A house of two storeys, of
      stone and timber or of stone, shelters two. A town of 100 people that builds houses
      (a planned village from 60) packs them in **rows of houses** sharing their walls,
      three households to a row, of stone where its houses are of stone; and a planned city
      of 250 that knows masonry, with stone near it or kilns for brick, builds
      **tenements**, storeys of homes over shops, six households to a tile. Short of
      shelter, it builds them new while it has room. Once it has none, a town whose ways
      lean to packing in rebuilds its homes as them, the one sheltering fewest first,
      rather than build out over its fields: the hierarchical, the mercantile, the
      close-knit and the warlike pack in, and the open spread out (and once a town can build
      out no further, it packs in whatever its ways). A household takes up a trade only in
      a home of its own, never in a row or a tenement.
    - **Plans of their own** ([town_plans.gd](../world/town_plans.gd)). Until it knows
      town planning, a village grows as it will: its huts round its fire, nearest first, its
      one street along its lane, and three out from its fire once it builds in three rings.
      Once it knows town planning, its people's style lays it out along its main street
      (its lane), with a square round its fire once it's a town (100 people), its temple,
      well and keep by the square, and its homes past it:
      - **roundhouses** in rings round the fire, nearest first;
      - **longhouses** out at the edge, apart while there's room, each with its barn, pen or
        racks beside it, as a farmstead; as a city, a second street across the first. A
        longhouse town's homes go out among its fields, past its rings and as far as its
        yards reach and one ring past, each beside as many of its yards as it can, on open
        ground or on a field whose crop is in: the core keeps its square, temple, inn,
        workshops and walls, and its reapers' fields lie beside them;
      - **courtyard houses** packed together in blocks, from the centre out, between two
        streets crossing at the fire; as a city, a third;
      - **tall houses** in rows along straight streets, one either side of the main street
        three rows out; as a city, a street across them all.

      Its noxious and fiery trades (potters, smiths, dyers and tanners) go out to its edge
      or down by the water, and its clean ones near its centre, by a street. Nothing is
      built where its plan will lay a street. Its ways bend the plan (the people counts are
      for a town leaning 0.7):
      - the hierarchical lay their square sooner (at 50 people) and, from 250 people (125),
        their **grand street**: a roundhouse town of four rings a **ring road** round its
        third ring, between its homes, and others a **grand avenue**, a second street beside
        the main one; the egalitarian lay their square later (200);
      - the mercantile lay a **market square** on the main street, two tiles out from the
        fire, from 150 people (75), and put their inn and clean trades round it;
      - the devout pave a **precinct** round their temple and what stands beside it, from
        150 people (75), leaving room beside the temple for what it may yet take;
      - the warlike raise their keep as a **citadel**, on a hill in their rings if there is
        one, else at their edge, towards their nearest neighbour; the rest keep it by the
        fire.

      The town panel names its plan ("laid out in rings round its fire, with a square and a
      market square").
  - **Herds.** A town that knows how to keep hens, cattle or horses keeps a tame group of
    each, from the wild animals already on the map ([wildlife.gd](../world/wildlife.gd)).
    - **Catching.** By the time people know how, their hunters have mostly cleared the
      wild herds near their camps. So a town without a breeding pair of a kind sends a
      catcher on an expedition every couple of months, up to 100 tiles out. The catcher
      picks out one of the sex the town lacks (the young are easiest), catches it alive and
      leads it home. Kin give a pair to a town of their people that has none, towns of
      other peoples trade one for food, and a band that splits takes a share of its herds
      with it.
    - **Living with people.** Tame animals graze around their town's pen, or its fire:
      hens close by, and a herd led out up to 6 tiles and back. Their keepers water them,
      feed them hay and straw when the grazing runs short (as it does in late winter),
      keep them off the crops and see off wolves and hunters, so they don't run and
      nothing hunts them. They breed however many wild ones the land holds, up to a
      herd's worth; past that their keepers take the eggs and wean the young.
    - **What they give.** Each month a town takes eggs from its hens and milk from its
      cows and mares, and slaughters the animals it doesn't want for their meat, young
      males first. It keeps a hen for each person, a head of cattle for every 3 and a horse
      for every 6 or 7, up to a herd's worth (12 hens, 10 cattle or 10 horses).
    - **Pens.** A homestead with animals builds them a wattle pen beside its camp.
    - **The plough.** A sower with a plough and an ox (a grown bull) to pull it sows six
      fields a turn, and a town with ploughs lays out a plot for every 1½ people.
    - **Horses.** Raiders on horseback fight up to 1.3 times as hard, as far as their
      horses go round.
  - **Boats.** The land is split by lakes and deep rivers into stretches people can walk
    around (the map fords narrow water, so mostly only islands are cut off). Without boats
    a band works, settles, raids and trades only on its own stretch of land.
    - **Rafts** come first: logs lashed together, made like tools, a few for every band
      by the water. Anyone carrying one can cross deep water.
    - **Canoes** come later, and replace rafts. A fisher with a canoe paddles out up to 10
      tiles onto a lake or river and fishes the deep water, which holds more fish than
      the shallows a shore fisher reaches. Canoes are carried overland to other water.
    - A band with boats ferries its people when it moves camp or splits, and can choose a
      site across the water. Raiders, traders and tribute bearers bound across the water
      take a boat each, and only as many go as there are boats.
    - **Docks and ships.** A settled town that knows plank boats, with open water (a lake
      or sea of 300 tiles or more) beside the shore within its fields' reach, builds a
      dock on that shore, then a ship for every 40 of its people (one to four), each going
      up on the stocks at a slipway beside the dock and launched to moor there: a plank
      boat (four hands, 3 tiles a day, 12 tiles out, a hold of 160 days of food), or once
      it knows sail a sailing ship (six hands, 4 tiles a day, 20 out, 320). Out of
      winter, while its stores aren't full, some of those asking for work are sent to crew
      one; they walk to the dock and go aboard. Crewed, a ship sails out across the water,
      away from the dock, fishes there (moving on as the fish thin out) for up to three
      days or until its hold is full, and sails home, where its hands go ashore and carry
      the catch home. A ship lasts 40 years. (Carrying travellers, trade and war at sea
      are to come: docs/humans-plan.md, Phase 8h.)
  - **Leaders.** Every band has a leader, named in its panel. At first it's the eldest
    grown-up. A town that knows councils is led by a council of elders, and one that
    knows chiefs by a chief, for life.
    - A chief founds a house, named after them in their people's tongue: "the Tamids", or,
      among peoples who name houses so, "the house of Tamo" (**Names**, below). Children
      belong to their mother's house, so a chief who's a man takes a wife into his, and
      her children carry it on. When a chief dies, the
      eldest of the house in the town takes over. With no heir, a new chief founds a new
      house, or, if the town's rule is weak, it splits over it.
    - Each leader has a temperament, which leans what their town does, along with its
      people's ways and its faith (**Ways**, below). A bold one raids more and goes to war
      sooner, a cautious one raids less and makes peace sooner, a generous one shares
      more, a pious one builds for the faith first, a proud one never submits, and a wise
      one's town learns faster.
    - A council, which must agree, raids less and goes to war later. A chief leads their
      fighters, who fight a tenth harder, and chiefs and shamans don't do the everyday
      work.
    - **Legitimacy** (0–100) is how far a town accepts its rule. A shaman, a shrine or
      temple, its ruling house's tomb, a statue of its chief and a chief's years raise it;
      hunger and paying tribute lower it, and raids won or lost move it. A hungry band with
      weak rule is likelier to split in a quarrel.
    - **Tombs** ([tombs.gd](../world/tombs.gd)). When the first of a ruling house's chiefs
      dies in power, their town raises the house a tomb, where its dead are laid. It stands
      a little way off, past the town's rings, among or beyond its fields: on a rise if
      there's one, and beside the tombs already there, so a town that has had several
      houses has a burial ground. It's a **barrow**, a mound of turf over a chamber of
      stone, or, once the town knows masonry, with stone near its camp, a **stone tomb** in
      its people's style. A house that comes to rule a kingdom rebuilds its tomb as a
      **royal tomb**, where it stands. While its tomb stands, the house holds its town the
      more firmly, whatever its fortunes: 5 legitimacy, 10 for a royal tomb. The chronicle
      tells of each ("Ostra raised a barrow for the dead of the house of Tamo"). A tomb
      outlasts its house: a barrow stands on when its town is gone, and a stone tomb falls
      into a ruin that lasts longer than any other.
  - **Faiths.** A band that learns of spirits and totems takes up its kin's faith, or its
    teacher's, or begins one of its own, honouring what it lives with: the deer mother
    for hunters, the spirit of the waters by a lake, the earth mother for farmers, the
    great bull for herders. It has a name in its people's tongue ("Kesha, the Deer
    Mother") and two tenets (war, peace, the hunt, the harvest, the waters, kinship, zeal
    or openness), which nudge what its towns do.
    - Towns of one faith like each other more (+20), and zealous ones dislike the rest.
    - Faiths spread: a town may turn to the faith that pulls on it harder than its own
      holds it, by kin, trade, overlords and allies, shrines and temples, and the devotion
      of the towns on each side (a zealous faith, a pious leader, a devout people).
    - A band that splits in a quarrel may break away into a new faith, and the two pull
      little on each other's towns after.
    - A town that knows shamans has a shaman (a priest, with temples), who heals its
      people and holds them to their faith. Towns raise **standing stones** at a sacred
      place, a **shrine** in camp and, in villages, a **temple**.
    - **Temples grow** ([modules.gd](../world/modules.gd)). A town that knows masonry, with
      stone near its camp, rebuilds its temple in stone, and once it has 150 people, its
      stone temple as a **great temple**, the biggest building it has. A great temple holds
      its town to its faith harder than a temple (6 against 4, where a shrine adds 2), pulls
      on the towns that know it harder than a temple (twice, against half again), and lends
      its chief 20 legitimacy, against a temple's 15.
    - **Temples spread.** One at a time, as the town grows and can spare it, a temple takes
      buildings beside it, and the bigger it has grown, the more:
      - a **priests' house**, from 60 people once it knows priests: the temple's priests
        live there and keep the town's learning, so it forgets its fragile techs half as
        often, and it holds the town to its faith 1 more;
      - a **tower**, from 100 people once its temple is of stone (a great temple takes
        two): seen from far off, each makes the faith pull a quarter harder on the towns
        that know the town;
      - its faith's **sacred place**, from 40 people once it knows sacred places, as its
        spirit has it: a grove for the old forest and the deer mother; a pool for the
        spirit of the waters; carved poles for the ancestors, the wolf, the bull and the
        horse; a cairn for the mountain; and a fire altar for the earth and the sun. It
        holds the town to its faith 1 more, and its festivals draw one more guest from each
        town that comes.

      A temple stands at the edge of its town, so they go on open ground beside it, or a
      field just past the town's rings, cleared for them, or else where a house stood, its
      household building again elsewhere (a priests' house's becomes the priests'). They
      weigh against the town's other buildings at 0.4 (see Choosing what to build): the
      devout build a priests' house and sacred place sooner, the hierarchical a tower. The
      chronicle tells of the first of each ("Ostra planted a sacred grove beside their
      temple, for Kesha, the Deer Mother"), and of a great temple. Other buildings will
      take modules of their own later.
    - **Festivals.** At midsummer and after the harvest, a town with standing stones, a
      shrine or a temple hosts the towns of its faith nearby. They feast and come to like
      each other more, and now and then a guest marries into the host's town.
  - **Ways** ([leanings.gd](../world/leanings.gd)). Each people has ways of its own: six
    leanings, each one way or the other. It can be warlike or peaceable, mercantile or
    self-sufficient, devout or worldly, open to strangers or insular, close-knit or
    loose-knit, and hierarchical or egalitarian. Each people is born strong in one, leaning
    in another and mild in the rest, from the world's seed.
    - A town's leanings add up its people's ways, its leader's temperament, its faith's
      tenets (war, peace, kinship, zeal and openness) and its rule. They make everything it
      chooses more or less likely:
      - raids, wars and armies;
      - demanding tribute, and bowing to a demand;
      - making peace, rising against an overlord, and seeking a protector;
      - claiming a throne;
      - trading and sharing food with kin;
      - holding to its faith and drawing others to it;
      - learning from strangers;
      - where a party that splits away settles: where trade is easy, or by the land's
        timber, stone, clay and soil (see Where new villages go);
      - how big its villages grow before they split, and how its towns are laid out (see
        Villages, and Plans of their own);
      - and what it builds next (see Choosing what to build).

      So a warlike people's chiefs go to war of their own will more often, and fall on
      their neighbours though they like them better. A mercantile people trades more,
      covets riches, builds docks and inns sooner, and settles new villages along the
      roads among its neighbours, round market squares. A devout people's faith pulls
      harder and holds firmer, and it builds its temple first and paves a precinct round
      it. An open people learns faster from strangers, and its villages split sooner. A
      close-knit people shares more, seldom turns on its own, and lets its villages grow
      bigger before they split, and a loose-knit one's chiefs are readier to turn. A
      hierarchical people bows sooner, rises later, rebuilds finer sooner, and lays out
      squares and grand streets; a warlike one raises citadels.
    - What befalls a people moves its ways a little each year, compared with what befalls
      the world's other peoples. Each of these moves it:
      - Winning fights and wars makes it more warlike, and its dead in battle more
        peaceable.
      - Raids by other peoples make it insular, and a little more warlike.
      - Trade makes it mercantile, and learning from strangers open.
      - Famine and sickness make it devout.
      - Sharing with its kin makes it close-knit, and quarrels loose-knit.
      - Rising up and refusing tribute make it egalitarian, and bowing to tribute or to a
        king hierarchical.

      Each year it drifts a twentieth of the way back to how it was born, and never more
      than 0.6 from it. The annals tell when a people grows into a way or out of one ("The
      Kavari grew warlike.").
    - The band panel names its people's ways, and where its own leanings go further, why
      ("Ways: the Kavari are warlike and close-knit · Ostra, with its bold chief and its
      faith of war: very warlike, egalitarian").
  - **Names** ([names.gd](../world/names.gd), [language.gd](../world/language.gd)). Each
    people's tongue has a name of its own (the Kavari speak Kavarin), and its sounds change
    as the ages pass, and the names it has given with them.
    - **Sound changes.** Now and then a people's tongue changes a sound: a to e everywhere,
      t between vowels to d, k before e and i to ch, a first h dropped, a last d to t; or
      long words lose their last vowel or one in the middle, or short words gain one at
      the end. Each tongue's changes come one after another from the world's seed, each
      changing some of its words, and none undoing or repeating an earlier one.
    - **Drift brings them sooner.** A tongue moves towards its next change a little each
      year, and more the more its people's ways moved that year (**Ways**, above): about
      every 120 years for a people whose ways stand still, and sooner for one whose
      fortunes keep moving them.
    - **What changes with it.** At a change, the people's names for themselves and their
      tongue, and the names of their towns, of their realms that still stand and of their
      houses, change with it, so the Kavari may become the Kevari, Ostra Ostre, and the
      Tamids the Temids. A town keeps its old name if another town already has the new
      one. People keep the names they were given, but those born from then on are named
      as the tongue is now. Gods' names and fallen realms' names never change, and the
      chronicle keeps what it told as it told it. The annals tell of each change ("The
      tongue of the Kavari changed, as a became e: the Kavari became the Kevari and Kavarin
      became Kevarin; Ostra became Ostre, Tamar became Temar and Kesh became Kech, and 4
      more towns took new names; the Tamids became the Temids").
    - **Kingdoms take land names.** A realm is named after its capital until it's
      proclaimed a kingdom, when it takes a land name in its people's tongue, after its
      people ("the Kingdom of Kavaria") or after its capital ("the Kingdom of Ostrand"), as
      its people's habit has it, whichever no realm has had; if both have been taken, a
      name is coined afresh.
    - The band panel names its people's tongue and how far it has come ("Tongue: Kavarin
      (3 sound changes since the world began)").
  - **Weather.** Each spring a few weather systems settle over the map for the year, each
    a soft-edged patch: about 2.5 a year, so any one place has a bad year about one year
    in six. They come from the seed and the year, so a world always has the same weather.
    - A **drought** withers the plants: wild food and crops (less beside a ditch), the
      forage that animals and foragers live on, and the fish in the shallows. In a strong
      one, streams and ponds shrink back: a band more than a step from water looks for a
      camp nearer it, and a homestead or village without a well fetches water from
      further, and some die of thirst.
    - A **wet year** grows plants a little better, but in mid-spring the rivers and lakes
      flood the land beside them for a month. Crops there are lost; racks, pits and wells
      are damaged, and dwellings by what they're built of (every hut, three timber houses
      in five, three stone-and-timber houses in ten, one stone house in seven); a flooded
      camp loses a third of its stores; and the water leaves silt that enriches the soil.
    - A drought dries thatch and timber: dwellings catch fire more readily, up to 60% more,
      and in its summer the cooking fires set some alight too (see Fires, below).
    - A **hard winter** burns more firewood, brings more illness, and sets more house fires
      (up to three quarters more), with the hearths banked high. In any winter, a band
      out of firewood (and charcoal) falls ill up to twice as often: as much more often as
      wood was of its fuel, since brushwood and dung keep some fires lit (see Fuel, below).
  - **Famine.** A band whose people have had less than 45% of their meals lately is in
    famine, and its allies share food with it as kin do. The chronicle tells of famines
    that a drought, floods, a hard winter or sickness brought on, and of famines that
    spread to three or more bands of a people.
  - **Sickness.** Five sicknesses break out now and then and spread from person to person,
    and between bands along their parties: raiders, traders, tribute bearers and
    festival-goers bring them, and catch them, where they go. Soldiers who take a town
    where one is going round bring it home.
    - The coughing sickness (anywhere, more in winter), the flux (in hungry or crowded
      camps and after floods), the spotted fever (rarely, where cattle are kept; one in
      seven of those who catch it die) and the marsh fever (by the water, in summer).
    - The sick stay at camp: they don't work, go on parties or fight, so an epidemic
      weakens a band. Babies, children and elders die of it more often, and the hungry; a
      shaman and herbal remedies save lives.
    - **The swelling sickness**, a great plague, breaks out very rarely, in a town of 100
      or more that trades with others: the more towns it trades with, the likelier. It
      kills about a third of those who catch it, the strong almost as readily as the
      weak, and no shaman or herb can help. While it goes round a town, traders carry it
      on to the towns it trades with, tribute bearers to its overlord and its vassals, and
      those fleeing it to the towns near it, each way it could go adding to the chance. So it travels the trade routes and the realms,
      and can take a quarter of a people within a year or two; peoples that don't know
      each other are spared each other's plagues.
    - Survivors of the coughing sickness, the spotted fever and the swelling sickness are
      immune for life, so they come back once a generation has grown up without them.
  - **Hard times shake the rest.** A band in famine or an epidemic holds to its faith half
    as firmly, and now and then a prophet leads it into a new faith. An epidemic lowers
    legitimacy, as hunger does.
  - **Metals.** The map holds ore: copper in hills and mountains, tin (rarer) in mountains,
    and iron (commonest) in hills and in the wet ground beside water. Outcrops show it,
    unless trees hide it, and each tile of ore holds 200 loads before it's spent.
    - A band that works a metal builds a **smelter** (a furnace of stone and clay) and
      sends **miners** to ore within 40 tiles of camp. Each load of ore they bring home is
      smelted into a bar over a load of charcoal; without charcoal, over a wood fire, it
      burns three logs a load and gets only three quarters of a bar out.
    - With bars, a band makes its axes, hoes, sickles, ploughs and spears of metal: copper,
      then bronze (three parts copper to one of tin), then iron. Metal tools work better
      (×1.25 copper, ×1.4 bronze, ×1.5 iron) and wear out less. A band that has all the
      tools it wants still replaces its stone ones with metal.
    - The ages follow the metals: the Copper Age, the Bronze Age, the Iron Age.
    - **Gold and silver** lie, rarer still, in hills and mountains, drawn as gleaming
      outcrops. A band that works metal may find the gold or silver within its miners'
      reach, and the annals tell of it ("Gold was found in the hills near Kesh"). Once its
      stores are full, some of its people dig it at their leisure, and each load is worked
      into a quarter of a bar, without a smelter: its **treasure**, shown in its panel.
      Treasure raises its ruler's standing, by up to 10 for a treasure worth 100 bars of
      silver (a bar of gold is worth four). A twentieth of it goes each year in gifts and
      offerings. Tribute bearers carry a share of it to the overlord, and raiders and
      conquering armies carry off half.
    - A homestead or village (or a band that knows axes) with little deadwood left fells
      standing trees, clearing the woods near a town for its fields (they seed back slowly
      from the woods' edge) and coppicing those beyond its fields and round a band's camp:
      leafy trees' stumps sprout again and grow back twice as fast as a thinned stand.
  - **War gear.** Bands make **shields** (wicker and hide), **armour** (hardened leather,
    then metal scales) and **swords** (bronze or iron): enough for two in five of their
    grown men, and a sword for a third of them, and for all of them at war.
    - Raiders arm themselves from their band's stock as they set out: the best weapon
      there is (a sword, a metal spear, a spear, or a club), a shield and armour. The kit
      comes home with them, or is lost with them if they fall.
    - In a fight each raider counts by their kit, and shields and armour cut their chance
      of dying. Defenders count by their band's stock.
  - **Clothing.** Each people has its colours. Bands dress in hides at first, in undyed
    wool and linen once they weave, and in their people's colours once they dye their
    cloth.
  - **Damage and ruins.** Raiders who win burn a building, their torches finding thatch and
    timber before stone (a hut beside a stone house is the one burned three times in four).
    The band repairs it before building anything new, as it stood (or better, if it now
    builds better): a hut or timber house for half of what building it took, a
    stone-and-timber house for 40%, a stone house for 30%, its walls having stood through
    the fire; flood damage for 60% of that, with only the silt to dig out and the daub to
    lay on again. The chronicle told of it as it first went up, and doesn't again as it's
    mended. A homestead or village that moves away or dies out leaves its buildings to fall
    into ruin: its dwellings, racks and pits, and its temples (with their priests' houses and
    towers), smelters, keep, inns, barns, mills and docks, its rulers' stone tombs and its
    fountain. Its standing stones, its temple's sacred place, its rulers' barrows, and the
    statue and monument in its square stand on. The ruins crumble over the years, those of
    wattle and timber within a few, those of stone over generations, and a tomb's longest
    of all.
  - **Moving, splitting and joining.** A band moves camp when it's going hungry, or the
    land around has been stripped, and there is better land near. A band that grows too
    big, or big and hungry, splits: a party leaves to make camp under a new name, and the
    two bands stay kin (a hungry band splits in a quarrel, which they also remember). A
    band that dwindles joins the nearest band of its own people.
  - **Where new villages go** ([towns.gd](../world/towns.gd), `_site_worth`). A party of 12
    or more that splits away from a people who can settle down (who build huts, and dry or
    store food) looks over ten good places 12 to 30 tiles off and takes the one worth most
    to it. A foraging band's party follows the food instead, as a band moving camp does.
    - **Food first.** Only a place with half again the food the party needs to settle is
      weighed for the rest. If none of the ten has that much, the party takes the one with
      the most food, as it always did. About two places in three have enough.
    - **Then what the land offers a village.** Each adds up to half as much again:
      - timber: 80 tiles of trees within 12;
      - stone: 60 tiles of hills, mountains or gravel within 12;
      - clay: 20 muddy banks within 8;
      - good soil: fertile open ground within 8.

      The middling place has about a third of the timber it could use, half the clay and
      soil, and no stone.
    - **And the ease of trading**, which adds as much as the party's ways weigh it:
      - towns it could trade with 19 to 40 tiles off, the nearer counting more (a share of
        four close by). Nearer towns would be rivals for its land, not partners;
      - a road within 3 tiles, half as much again (about one place in six has one);
      - an **oasis**, three quarters as much again.

      The mercantile and the open weigh trade more, and the close-knit less (see Ways).
      So a mercantile people's villages spread along the roads among their neighbours, and
      a close-knit, self-sufficient people's into the woods and the hills.
    - **An oasis** is a camp whose water is the only water for a day's walk: no more than 12
      tiles of it within 12, between at least two towns to trade with, so travellers
      between them would stop there. Lone ponds and springs are rare on today's maps,
      about one good camp in 150 to 500, so oases are too. When there are deserts, the same
      rule will make real ones.
    - **What it settled for.** The chronicle says what the party came for, if anything
      stood out (a share of three quarters or more): "12 of Aba left to make camp at the
      edge of the woods, for its timber, and called themselves Obu", "...for its stone",
      "...for its clay", "...for its rich soil", "...where trade was easy", or "...left to
      make camp at an oasis". The town panel remembers it ("founded for its stone").
    - **Moves and the first camps** still go by food alone.
  - **Neighbours.** Bands within 30 tiles get to know each other. Each band feels
    something about each band it knows, from -100 to +100, made up of reasons that mostly
    fade with time ([relations.gd](../world/relations.gd)):

    | Reason                           | Felt by          | Value                        |
    | -------------------------------- | ---------------- | ---------------------------- |
    | Same people                      | Both             | +15                          |
    | Kin (one split from the other)   | Both             | +40, fading over generations |
    | Rivals for land (camps close by) | Both             | Down to -30                  |
    | Split in a quarrel               | Both             | -30, fading                  |
    | Traded with                      | Both             | +5 a trade, up to +20        |
    | Allies                           | Both             | +20 while allied             |
    | Fought side by side              | Both             | +10, fading                  |
    | At war                           | Both             | -30 while at war             |
    | Raided us                        | The raided       | -25 a raid, down to -60      |
    | Killed our people                | The bereaved     | -5 a death, down to -20      |
    | Attacked our friends             | Allies, overlord | -10 a raid, down to -30      |
    | Tribute we pay                   | The vassal       | -10, growing to -30          |

  - **Trade.** About once a season (more often for a mercantile people, less for a
    self-sufficient one) a band sends a trader or two with some of what it has
    most to spare (food, wood, stone or clay) to a neighbour it gets on with. They bring
    back as much worth of what it lacks. Trading partners grow friendlier and learn from
    each other as fast as kin do.
    - **Caravans.** A band rich enough sends a **caravan** instead of a pair of traders
      ([caravans.gd](../world/caravans.gd)): traders, and drovers with the band's cattle
      and horses as pack animals, or a cart where it has draught animals and knows roads.
      How many go is decided by what the band is worth, its stores to spare, its treasure and
      its trading ties, capped by its size, by the share of its people that may be away with
      caravans at once, and by how many it may have out. It takes the good it has most
      worth of to spare, as much as its carriers can take, out of its stores as it sets out,
      and walks to the neighbour that wants it most, along the roads where that's quicker.
      There it trades as traders do, at the scale of its cargo, and goes home. A poor band
      still sends only traders, so trade grows with a band's wealth rather than switching
      over to it at once. What a caravan carries is saved with it, so one on the way
      survives a save and a load.
  - **Trading hubs.** Once a year, a homestead or village that trades regularly with five
    towns or more, and with as many as any of them does, becomes a **trading hub**: the
    busiest market among the towns it trades with. The chronicle tells of it ("Tuvo became a
    trading hub, trading with Aba, Obu, Shai, Kesh and Varo"). Trading regularly means a
    trading tie of 10 or more, about a trade every year or two.
    - **At an oasis**, three partners are enough, whoever else they trade with ("The oasis of
      Tuvo became a trading hub...").
    - **Staying a hub.** It stays one until it trades regularly with two fewer than it took,
      or one of the towns it trades with comes to trade with two more towns than it does.
    - **What it brings:**
      - traders are half again as keen to go there as to a town that isn't one;
      - its market keeps a tenth of what they bring, and they take back worth for the rest;
      - it wants an inn from 30 people instead of 60, for the travellers.
    - **The town panel** lists the towns each town trades with regularly ("Trades regularly
      with Aba and Obu"), and says if it's a hub ("A trading hub, trading with...").
  - **Raids.** A band raids a neighbour when it's hungry and doesn't like them, when it
    has a grudge (rivals of another people get there), or when they're at war, if the
    odds aren't hopeless. About 60% of its grown men set out with spears and walk there.
    They fight the grown-ups who are at the camp (the rest are out working), and if they
    win they carry off food and drive off a few cattle and horses. People die on both
    sides.
  - **War and peace.** A raid that kills, or another raid, turns a feud into war. Allies
    join in, and at war both sides raid each other often. A beaten side gives in: a
    small band is taken in by the victor, and a bigger one becomes its vassal, and won't
    rise against it for five years. Weary sides make peace and keep a truce for five
    years.
  - **Alliances and vassals.** Friends who share an enemy ally against it. A band hard
    pressed in a war may put itself under a stronger friend's protection as its vassal,
    unless its ruler is too proud (a proud one, or a bold one of an egalitarian people).
    Vassals send tribute bearers with food each season, and rise up once they hate their
    overlord and feel strong enough, but only if they could hold out against its realm.
  - **Realms and kingdoms** ([realms.gd](../world/realms.gd)). A town with no overlord rules
    a realm: itself and its vassals.
    - A chief whose realm is twice as strong as an independent neighbour's demands
      tribute of it. The neighbour's ruler submits or refuses by their leanings (the bold
      unless it's hopeless, the cautious early, the proud never; a hierarchical people
      sooner, an egalitarian one later), and a refusal is war.
    - A capital ruled by a chief that knows kingship and rules three or more towns
      proclaims a **kingdom**, which takes a land name in its people's tongue ("the
      Kingdom of Kavaria": **Names**, above), and its chief is crowned king or queen. A
      kingdom ends when its capital submits to another realm or is conquered, or when it
      breaks apart (below).
    - War is the ruler's to make. Of their own will, for land and power, a chief goes to
      war with a weaker neighbour within 40 tiles, and a king with a weaker rival realm
      within 60, as their leanings have it: the bold often, even against their own kin,
      the proud where there's bad blood, the cautious only with the odds well in their
      favour, the generous never against kin, and the chiefs of a warlike people or a faith
      of war more often than most. Over a wrong done them, rulers go to war sooner or later
      by their leanings, and councils, which must agree, later still. The
      chronicle names who decided ("Shotor, the bold chief of Yaiyenur, went to war with
      Ostra of the Kavari for the land between them").
    - **Wars of want and riches.** Rulers go to war of their own will up to three times as
      readily when their town lacks something a neighbour has: land, when its people go
      hungry or idle; an ore it needs for its metal and has none of within reach; or wood,
      when it's felling its last trees. They go to war two and a half times as readily
      with a town that has found gold or silver, and up to four times with one that also
      holds a great treasure, more for a mercantile ruler. For ore, wood or riches they go
      as far as 60 tiles. A loose-knit people's rulers turn on their own kin the more
      readily, and a close-knit people's less. The chronicle says what drew them
      ("Shotor, the bold chief of Yaiyenur, went to war with Ostra of the Kavari for its
      gold"; "Short of tin, Shotor, the bold chief of Yaiyenur, went to war with Ostra of
      the Kavari for the tin near it"; and, for a ruler loose-knit enough to be known
      for it, "Heedless of kinship, Shotor, the bold chief of Yaiyenur, went to war with
      Anai").
    - The map shows each realm's land, tinted and outlined in its colour: the land within
      4 to 12 tiles of its towns (B shows or hides the borders).
    - **Cohesion.** Each realm holds together more or less well, from 0 to 100. Its
      cohesion moves a little each month towards 50, plus or minus its reasons:
      - a new realm, or a new house on its throne (+25, fading over 30 years);
      - the same house ruling too long (−8 for each of its rulers after the second);
      - a foreign foe in the last 10 years (+15): a war with another people, or a raid or
        a demand for tribute by one;
      - a long peace (after 20 years);
      - its capital's legitimacy;
      - too many vassals (more than five);
      - towns of other peoples, and of other faiths;
      - famine or sickness in its capital;
      - battles and sieges won and lost;
      - a victory monument in its capital's square (+5).

      The band panel shows it, with its reasons ("Cohesion 62 · a new house +18, a foreign
      foe +15, legitimacy +9"). The higher it is, the more men and tribute the realm's
      vassals send, and the harder they are to stir to rebellion; the lower, the readier
      they are to rise. Each vassal that rises makes the others resent their overlord too
      ("others rose against them").
    - **Reach.** A vassal more than 40 tiles from its capital, counted along the way (a
      dirt road shortens it by a third, a stone road by half), comes to feel "far from the
      throne", so roads hold a big realm together.
    - **Wars for the throne.** When a realm's ruler dies, the succession may be contested:
      if the throne passes to a new house (there's no grown heir), the capital's
      legitimacy is under 50, or the realm's cohesion is under 40. Then a claimant may
      rise, if they choose to by their leanings:
      - the eldest grown member of the late ruler's house living in a vassal town;
      - or a vassal ruler ready to claim it (a bold or proud one, as a rule) at least half
        as strong as the capital.

      The other vassals take sides by how they feel about each side, by kin and by faith.
      The claimant's side breaks away and goes to war for the throne ("On the death of
      Tamo, king of Ostra, Ilun of the house of Kesh claimed the throne, and Ushet and Mara
      rose with them").
      - If the claimant's army takes the capital, the claimant takes the throne, and their
        house rules the realm.
      - If the capital's army takes the claimant's town, the claimant is put to death.
      - If peace comes first, the realm stays split.
    - **Collapse.** Under cohesion 20 a realm falls apart. Each month, each vassal that
      doesn't feel well of its overlord breaks away, with a chance of one in ten and
      without a war. A realm left with no vassals breaks apart, and a kingdom with it. The
      strongest of the freed towns demand tribute of their neighbours, so new realms grow
      from the pieces.
    - **Frontier peoples.** A town raided by a realm of another people, or pressed for
      tribute by another people's chief, draws together with the towns of its own people
      it knows nearby ("a common foe"), and its realm gains a foreign foe's cohesion. A
      warlike ruler, of any people, goes to war with a realm whose cohesion has
      fallen under 30, or with any of its towns, twice as readily, and from as far as 60
      tiles ("Shotor, the bold chief of Yaiyenur, went to war with Anai, seeing the
      Kingdom of Kavaria weakened"). The realm comes to its town's defence.
  - **Armies** ([armies.gd](../world/armies.gd)). A realm at war, ruled by a chief, raises an
    army of 15 or more to take an enemy town: its capital's men and half of each willing
    vassal's, each armed from their own town's stock. They march to posts in a ring round
    the town.
    - An unwalled town fights them in the field. If the army wins, the town falls.
    - A walled town is besieged. Its people shut themselves in and live on their stores,
      and its men stand on its walls. Every five days the army storms the walls if its
      odds are good, the defenders sally out if theirs are, and a starving town
      surrenders. Sickness may break out in the camp, and an army that has lost too many,
      or been there half a year, goes home.
    - An army that knows siege craft brings up **rams**, and one that knows siege engines
      sets up **catapults**: they batter down the walls a stretch at a time, and once the
      walls are breached they count for nothing.
    - A realm sends an army to relieve a town of its own under siege, which fights the
      besiegers.
    - A town that falls is plundered and becomes the victor's vassal (a small one is taken
      in). When a capital falls, its vassals pass to the victor and the war ends. A taken
      town won't rise again for 10 years.
  - **Walls and castles** ([walls.gd](../world/walls.gd)). A threatened village of 30 or more
    that knows palisades raises a **palisade** round its camp, along the edges of the ring
    of tiles round its fire, with wooden lookouts at its corners and a gate. Once it knows
    masonry, a bigger one builds **stone walls**, with towers, and a realm's capital a stone
    **keep**: the castle. Defenders fight 1.6 times as hard behind a palisade, 2.5 behind
    stone walls, and 1.2 times more again with a keep (less against siege craft), so raids
    on walled towns mostly stop. A few armed men keep watch on the walls, and under siege
    all its men stand on them. Breached walls are mended, and a town that's gone leaves
    its walls standing, broken.
    - **Walls close round the core, and suburbs grow outside them.** A town's walls stand
      round the rings it had when it raised them and no longer follow its edge as it grows,
      so the rings it grows after are **suburbs** outside them. They have no walls to fight
      behind, and burn three times as readily as the ground within.
    - **New walls take the suburbs in.** Once a town feels threatened again and a year has
      gone since its last, it raises walls round its new edge. Feeling threatened is weighed:
      at war, a ruler with vassals, 60 people or more, raided often enough (the more often,
      the sooner, and its people's ways bend that), or a trading hub rich in treasure.
    - **The old walls** it keeps as an inner wall, a citadel round the old town, if its ways
      lean that way (the warlike and the ordered), or pulls down and lays a street where they
      stood.
  - **Buildings of each age.** Dwellings follow the ages: huts of wattle, daub and thatch;
    timber houses once a town works bronze; houses of stone below and timber above once it
    knows masonry, or works iron, with a little stone near camp; and stone houses once it
    knows masonry with stone enough near camp (60 tiles of hills, mountains or gravel within
    reach, as about half the camps near any stone have). Then the homes a growing town packs
    tighter: rows of houses, of timber or of stone, and tenements (see Homes packed tighter).
    A town rebuilds its old dwellings one at a time, and its temple in stone, and later as
    a great temple (see Temples grow). What a
    dwelling is built of decides how readily it burns (a timber house four fifths as
    readily as a hut, a stone-and-timber house about half, a stone house under a third; a
    row of timber houses a little more readily than a house, a row of stone like a stone
    house, a tenement about half), how a flood harms it, what mending it costs, how warm it
    keeps, and how long its ruin lasts.
  - **Building styles.** Each people builds its tents, dwellings, temples, inns, barns and
    workshops in a style of its own, the same through the ages, in shapes and colours of its
    own:
    - **thatch and timber** builds **roundhouses**, round under cones, in golden thatch,
      daub, red tiles and grey stone;
    - **turf and tar** builds **longhouses**, long low halls with carved gable ends, in green
      turf roofs, tarred timber, slate and dark stone;
    - **whitewash and terracotta** builds **courtyard houses**, wings round a walled yard
      under low roofs, in white walls, red clay roofs and pale limestone;
    - **ochre and reed** builds **tall houses**, raised, storeyed and gable-fronted, and
      towers, in ochre mud walls, pale reed roofs and sandstone.

    Their homes packed tighter take the same shapes: a cluster of roundhouses, and a round
    tenement of storeys round an open court; a longhouse row, and a galleried tenement over
    a stone hall; a block of courtyard houses, and a courtyard tenement over shops; a row of
    tall houses, and a tall tenement of jettied storeys (in the desert, mud domes, flat
    roofs, terraces climbing by ladders and mud blocks six storeys high).
    A town that splits off keeps its people's style, so you can tell whose village is
    whose, and from far off its roofs' colour shows. Pointing at a building names it ("a
    longhouse (turf and tar)").
  - **Damaged and ruined buildings** are drawn as what they were, in the style they were
    built in, even once their builders are gone. Burned, a thatched or timber building
    loses its roof to charred rafters and its timber to gaps, while stone walls stand
    scorched. Flooded, its daub and mud wash out below a tide line of silt, its roof sags
    and puddles stand round it. In ruin, it's low walls or a ring of stubs, with a stone
    corner still standing, rubble and weeds; a keep is a broken tower among its fallen
    walls, a mill stumps of stone round its fallen millstone, a dock rotten piles in the
    water with a few boards still across them.
  - **Regional ways of building.** A town builds the way its land calls for
    ([building_styles.gd](../world/building_styles.gd)): on the **grassland** as above; in the
    **desert** (where sand covers half the land round its camp) in mud brick, with flat
    roofs and parapets, beehive huts, stepped temples, domes and caravanserais; in the
    **mountains** (where mountains and pine-clad hills cover a third) in stone below and
    timber above, chalets and bank barns, under steep shingle or slate roofs. Its people's
    style shapes and colours it in materials of the region. The town panel names both
    ("builds longhouses of turf and tar, alpine"). Each region's buildings are on a sheet of their own,
    `art/buildings/<region>.png`, labelled in [art/buildings/README.md](../art/buildings/README.md).
    For now, worlds are grassland, so only towns in mountain valleys build the alpine way.
  - **Buildings take up their tile.** Dwellings, temples, the keep, inns, smelters, pens,
    barns, mills and charcoal clamps are solid: people and animals can go into one (as the
    end of their way) and come out again, but never pass through, so they go round them,
    or along the streets. Tents, fires, racks, pits, wells, gardens, building sites,
    shrines, standing stones and ruins they walk over. Someone who has gone into a building
    with a roof isn't drawn till they come out. So that a camp's fire can always be
    reached, a homestead or village keeps a **lane** straight through its camp, out from the
    fire both ways to its edge, free of solid buildings (its streets, once it lays them,
    stay clear too); a town that grew up before buildings took up their tiles has what
    stands on its lane pulled down, to be built again elsewhere.
  - **Roads and growing towns** ([roads.gd](../world/roads.gd)). A village that knows roads:
    - lays out **streets** from its fire to its edge, in proportion to it: a village of two
      rings one, along its lane, both ways; one of three rings or more three, every other
      way round, one of them along its lane, and they stay on the lines they were first
      laid along; once it knows town planning, those its people's plan lays out (see Plans
      of their own). Its road builders lay them a tile at a time. They pull down the racks
      and pits in the way (built again in its yards), and a hut only if its household has
      room to build again (a street out from the fire waits for one that hasn't, and a
      square or a ring road goes round it); nothing is built on a street.
      Walls a town has outgrown, as it grows (Villages, above), are rebuilt round its new
      edge;
    - builds **roads** to its vassals (as a capital) and to towns it trades with: each town
      builds the half nearer it, along the way a path finder picks, joining roads already
      there.

    Streets and roads are dirt at first, and paved once a town knows masonry. Walking a
    dirt road is half as quick again (3 tiles a turn rather than 2), a stone road twice as
    quick, and raiders, traders and armies going far take the roads where that's quicker.
    A town that knows town planning paves a square round its fire once it's a town (100
    people, sooner or later as its ways lean), and puts its temple, well and keep by the
    square (see Plans of their own). Once it knows masonry too, its square paved in stone,
    it puts up one of each in the square ([decorations.gd](../world/decorations.gd)), on
    the paving and off its main streets, so they take no room from its houses: a
    **fountain**, which cheers its people; a **statue** of its chief, once they've ruled it
    ten years, which lends their rule 5 legitimacy; and, as a realm's capital with its
    glory high from battles and sieges won (three within a year and a half, about), a
    **monument** to its victories, which holds the realm together (cohesion +5) after the
    glory has faded. People walk round them. Where a street runs out through the walls
    stands a **gate**: in a siege, rams make for the gates and half the defenders hold
    them, and a broken gate lets attackers in until it's mended.

    Roads have a condition, and worn down by use and the weather they go to ruin: more than
    12 tiles from any town's edge a dirt road loses a point of condition a year, gone in
    about 15, and a stone road half a point, dropped to dirt in about 30. A road worn
    below half its condition walks, and is gone round in a route, as one kind worse; worn
    out, a stone road drops to dirt and a dirt road to nothing. A town's road builders keep
    the roads to its vassals and trading partners up, mending the condition of the tiles on
    the half nearer it each year, and mending a stone road takes stone from its stores: so
    stone is dear to build and mend but fast and long wearing, dirt cheap and soon mended
    but soon worn, and a realm that cannot keep its stone roads up watches them crumble.
    A road bears the look of its builders (Roads.look_of): their style in the region of the
    land it runs through, packed earth with ruts, a corduroy of logs, limed earth or ochre
    earth with reeds, cobbles, dark setts, fitted paving with kerbs and drains, or slabs,
    the desert marking its tracks with cairns and the mountains keeping dry-stone walls
    along them. A road keeps its look after its builders are gone, and a road laid again
    bears the look of whoever laid it.
    Where the way to a vassal or a trading partner crosses deep water, a town that can
    builds a **bridge** ([bridges.gd](../world/bridges.gd)) and lays its road over it:
    timber trestles, which need copper tools and cross up to 3 tiles of water; timber on
    stone piers, which need masonry and cross up to 6; or stone arches, which need
    engineering and cross up to 10. A town builds the cheapest that will cross, or a
    lasting kind where it leans to build for generations. People and armies cross at the
    speed of the road. An unkept bridge wears like a road, in about 15 years if of timber,
    30 on stone piers and 60 of stone; a fire nearby may burn a wooden one, a flood beside
    it may carry a timber one off, and an army taking a town breaks the bridges near it. A
    stone bridge leaves its piers, over which the next costs half the stone.
  - **Banners.** Every town flies its realm's banner, in the realm's colour (the colour of
    its borders), by its fire, on its keep and on its gate towers.
  - **Work, leisure and unrest** ([unrest.gd](../world/unrest.gd)). In spring and summer, a
    grown-up who asks their town for work and finds none while its stores aren't full is
    **out of work**; with full stores they're at their leisure, and in autumn and winter
    idleness is the slack of the year that the stores are for. Each month a town counts the
    share of its asks that found no work, and its **cheer**: stories, songs and dances by
    the fire, ale once it brews, a festival held or gone to in the last three months, its
    inns, and a fountain in its square. Want of work (and of bread) stirs **unrest**, less the cheer, and unrest
    wears down legitimacy. Past half, a village's out-of-work leave for the nearest town of
    their people or realm that has work ("For want of work, 33 of Shudia left for
    Nairviar"); past three-quarters it may **riot**: the stores looted, a building set on
    fire, people killed in the fighting, and a leader whose rule is weak overthrown, with
    another (or a new chief, of a new house) in their place.
  - **Eras** ([eras.gd](../world/eras.gd)). The Ancient era gives way to the Classical, and
    that to the Medieval, with no year between them: each town moves on as it learns the
    next era's hallmarks (for the Classical roads, kingship, iron working and brick and
    tile kilns, a quarter of the way with each; for the Medieval masonry, siege engines,
    town planning, fulling mills, hammer mills and guilds, a sixth of the way with each),
    turning from one era to the next on the way ("Ancient era, turning Classical"). The
    world's era is its people's, on the whole. The HUD names the world's era, the town
    panel each town's (beside its age: Stone, Copper, Bronze or Iron), and the chronicle
    tells of the first town to come into each era and of the time most people live in it.
    Wars arise in the Ancient era: bands raid from the start, feuds turn to war, and from
    the first chiefs, ambitious ones fight their neighbours for land and demand tribute, so
    the first realms and kingdoms rise from war. When most of the world's people no longer
    live in towns of an era they once did, the annals tell of a **dark age** ("A dark age:
    most of the world's people no longer live in towns of the Medieval era"), and of the
    era's return.
  - **Lost knowledge.** Some advanced techs need enough people to keep them alive:
    masonry, siege engines, town planning, watermills, windmills, plank boats, sails, brick
    and tile kilns, sawmills, fulling mills, hammer mills, guilds and engineering.
    - A town keeps one while the towns it's in touch with that know it have 400 people or
      more between them. Those towns are itself, its realm, its allies and its trading
      partners.
    - With fewer, it may forget the tech, with a chance of one in ten a year, and the
      techs that need it go first ("Ostra of the Kavari forgot how to build walls and keeps
      of dressed stone").
    - It can't learn the tech again until it could keep it, when the towns it's in touch
      with that know it have 400 people with its own; or until someone works it out again,
      with a chance of one in 25 a year, so a generation on or so. Then it learns it
      sooner than the first time, as it kept half the lessons, but only from a town it's
      in touch with, not from every neighbour. Until then the band panel says so ("Has
      forgotten masonry: too few to keep it").
    - What it built still stands, but stone walls it can no longer mend stay broken.
  - **Arms of quality** ([arms.gd](../world/arms.gd)). Each town has a skill at making each
    of its arms (spears, bows, swords, shields, armour), which grows with practice: every
    one made, and every trip out with one (hunting and fishing teach its bowyers and spear
    makers, raids and wars its swordsmiths and armourers; working metal teaches its smiths),
    and fades without. What it makes is as good as its skill, give or take: crude, plain,
    fine or masterwork; and a town at war, or short of weapons, makes them faster and
    cruder. So a hunting village comes to make fine bows, warlike or not, and a town of
    smiths fine swords, or many middling ones in a hurry. Better weapons strike harder and
    more often critically, striking past shields and armour; better shields and armour
    guard better; and a fighter takes the best weapon their town has, so a village whose
    bows are finer than its spears sends archers. Fine bows and spears hunt better too.
    The town panel grades each town's arms, and the chronicle tells of renowned makers.
  - **Forestry.** A village or town that knows forestry keeps a tile of woods for each of
    its people within reach of its woodcutters (12 tiles). Where it has fewer, in winter, while the trees are bare and the fields
    need nobody, a share of those who ask for work go out and plant saplings, a patch of up
    to four tiles a trip, on open ground beyond where its fields will ever reach (or any
    neighbour's): pines on hills and poor soil, leafy trees elsewhere. They grow into woods
    as wild ones do, giving wood once they're five years old, and like all woods beyond the
    fields they're coppiced when cut, so the stumps sprout again. The town panel shows its
    woods ("Woods: 112 tiles within reach (keeps 130, planting more)").
  - **Inns.** A village or town of 60 or more (a trading hub of 30) that knows inns builds one
    beside a street, as far out as it can where travellers come in (by its market square, if
    it lays one; in place of a house, if it has no room), and another for every 150 people more; with half its people housed, or once it
    grumbles, the inn comes before new houses (see Choosing what to build). Each day it takes on one of the town's
    people to work there for every 40, brewing their ale from the stores, and while it's
    open it cheers the town. Traders, tribute bearers and festival-goers from other towns
    lodge at the inn.
  - **Trades and workshops** ([artisans.gd](../world/artisans.gd)). A village takes up
    trades as it grows, each with a workshop of its own: a **pottery** (potters), a
    **smithy** (smiths), a **carpenter's shop**, a **weaving shed**, **dye works**, a
    **tannery**, a **masons' lodge**, a **brewhouse**, a **bakehouse**, a **chandlery**, a
    **goldsmith's shop** and a **smokehouse** (fish smokers).
    - **What each needs.** Its tech and something to work from: potters need pottery and
      clay pits within reach, smiths a metal, carpenters a metal and woods, weavers weaving
      and fields of flax, dyers dyeing and a weaving shed, tanners cattle or horses, masons
      masonry and stone, brewers brewing and fields, bakers grinding and fields, chandlers
      candles and herds, goldsmiths gold or silver, and fish smokers drying and a shore.
      Dyers, masons and goldsmiths, the fine trades, wait for a town of 100.
    - **How many.** A village builds its first workshop at 30 people, and another for every
      35 more, one of each trade, by a street if it can (a planned town puts its noxious
      trades at its edge and its clean ones near its centre: see Plans of their own).
    - **Home and workshop.** A workshop is its artisans' home as well: it shelters a
      household as a dwelling does, and keeps them as warm as a timber house. So a village
      with no room left (and most fill their two rings) turns one of its houses into a
      workshop, by a street if it can, rather than go without: its household takes up the
      trade. A workshop's hearth, kiln or forge can set it alight as a house's can.
    - **Which, and in what order**, is each town's own. Each trade it could take up is
      weighed by how much its land offers (a town by clay pits makes pots, one on the shore
      smokes fish, one with herds tans hides; any town working metal has tools for a smith
      to mend, ore near or not), by its ways (the warlike keep smiths and
      tanners, the devout chandlers and masons, the hierarchical goldsmiths and dyers, the
      worldly and open brewers, the close-knit bakers and potters), by a trade it favours
      above the rest, from its founding, and by a little fancy of its own. So two villages
      of one people, side by side, still differ.
    - **Work.** Each day each workshop takes on one of the town's people for every 80 of
      them (at least one) for a shift, while it has ten days' food a head put by. A shift
      turns materials into a load of goods: clay into pots, the town's worn tools and scrap
      into metalware (its metal goes into its tools), wood into furniture, flax into cloth,
      cloth into dyed cloth, hides into leather, stone into carvings, grain into ale or
      bread, tallow rendered from the herds into candles, gold and silver into jewellery,
      fish into smoked fish. With too little to hand it makes less, and a town sends for
      clay, stone or wood when it has less than a month's work of them. Brewers, bakers and
      fish smokers work only from a surplus: they use none of the food a town needs for its
      next 30 days, as brewing stopped in a dearth. Goods wear out, a tenth a month.
    - **What goods do.** Two and a half loads a head is plenty. Everyday goods in plenty
      cheer a town, more the more kinds (10 with four kinds); cloth and leather keep up to
      30% of the winter coughs away; and the fine goods, dyed cloth, carvings and jewellery,
      raise its ruler's legitimacy by up to 5.
    - **Tools.** Toolmakers work at the workshop their tool belongs to, where the town has
      one, half as fast again: metal tools and swords at the smithy, wooden ones at the
      carpenter's, nets, baskets and traps at the weaving shed, pots at the pottery, stone
      axes and grinding stones at the masons' lodge, hide armour at the tannery.
    - **What shifts teach.** A shift teaches the town a lesson towards its trade's next
      step, once it could learn it: the potters' brick and tile kilns, the smiths' hammer
      mills, the carpenters' sawmills, the weavers' fulling mills (see Manufacturing).
    - **Works.** A village of 150 that knows guilds grows one of its workshops into a
      **works**, and another for every 75 people more: the trade it weighs best first. The
      workshop is rebuilt bigger where it stands, as a **pottery works**, an **ironworks**, a
      **joinery**, a **cloth hall**, a **dyers' hall**, a **tanyard**, a **masons' yard**, a
      **brewery**, a **bakery**, a **candle works**, a **mint** or a **curing house**, and the
      chronicle tells of it ("Ostra's pottery grew into a pottery works"). A works takes on
      three times the hands a workshop does, so it makes three times the goods and uses
      three times the materials, and the town sends for them sooner. It burns, floods and
      is mended as its workshop does.
    - **Drawn** as a small building in the town's style, its yard beside it with its trade's
      work: a beehive kiln and pots, a forge under a lean-to and an anvil, stacked planks,
      a loom, dye vats and coloured cloth on a line, a hide on a frame, dressed stone and a
      carving, barrels, a domed oven, candles hung to dry, a strongbox and a crucible, fish
      over a smoking fire; its sign over the door in its trade's colour, smoke from those
      that keep a fire. Its artisans are seen at work in the yard. A works is its workshop
      with a long hall rising behind it in the town's style, and a tall chimney smoking over
      the yard for the trades that keep a fire. Workshops burn by what
      they're built of and what's in them (a carpenter's shavings and a chandler's tallow
      like thatch, a stone smithy hardly), flood, and are repaired as they were.
    - The town panel lists its trades and goods ("Trades: potters and smiths · pots in
      plenty, little metalware"), and the chronicle tells of each town's first workshop of
      each trade.
  - **Fuel.** A town keeps a hearth for every five of its people, each burning 0.15 logs a
    winter day for warmth and cooking, and a fifth of that the rest of the year.
    - Dwellings keep the warmth in: a hearth in a hut needs four fifths of what one in a
      tent does, in a timber house (or a workshop) 65%, in a stone-and-timber house 57%,
      in a stone house half; and behind the shared walls of a row of houses 55%, of a row
      of stone 42%, and between the floors of a tenement 45%.
    - Not every fire is wood. A band burns brushwood and dung for 30% of its fuel, and a
      village straw from its fields too, for half; where trees are scarce (fewer tiles of
      them within reach than it has people) up to 70%.
    - From autumn, or when it runs low, a town lays in its winter's firewood and a fifth
      more; in winter more of those asked go for it. One with deadwood to spare lays in
      twice that, and trades what it can spare to towns that lack it. A town that knows
      roads and has oxen or horses carts three times the wood home a trip.
    - **Charcoal.** A town that knows charcoal burning and works metal sends burners to the
      woods beyond its fields. Each cuts 12 logs (coppicing), stacks them under turf in a
      clamp, tends it as it smoulders for three turns, and carries home four loads of
      charcoal. Smelting a load of ore takes a load of charcoal, and forging a piece of
      metal half a load; without it, over a wood fire, a forged piece comes out a little
      cruder. A town out of firewood burns its charcoal in its hearths (a load as warm as
      two logs). Towns in rich woods burn more, to sell, and charcoal is traded.
  - **Light.** Through the long winter evenings, a town that knows how burns lamps of fish
    oil and candles of tallow: a tenth of a load a hearth each winter day, lamps first. Its
    fishers bring home oil from the fish, its hunters tallow from the game, and each beast
    culled from its herds some tallow, until it has two winters' worth put by; a town with
    an oil press burns lamps whether it fishes or not, its farmers bringing in oil with
    the harvest (see Manufacturing). So fishing towns burn lamps, herding towns candles,
    and towns with neither sit in the dark. With
    all its hearths lit, its craftsmen get 30% more done in a winter day, it learns a fifth
    faster from living together, and it's the cheerier; with some of them lit, that share
    of it.
  - **Fires.** In each winter month a town's hearths may set one of its homes (a dwelling
    or a workshop) alight: a 1% chance for every 20 hearths (up to 25%), half as likely
    again with all its lamps and candles lit, and up to three quarters more in a hard
    winter. In a drought's summer months its cooking fires may too, up to half as often.
    The home catches by what it's built of, and the fire spreads to each dwelling or
    workshop beside a burning one with a 25% chance, as readily as that one catches (a
    planned town's firebreaks halve it, and roofs of tile from a brickworks quarter it;
    from one row of timber houses to the next, through their shared walls and roofs, it
    spreads twice as readily); in a drought everything catches more readily.
    Each one burnt is left damaged, and for each household it sheltered may take one of its
    people with it (one in five), so a burning tenement is the deadliest. The chronicle
    tells of it, on a winter's night or a dry summer's day.
  - **Barns and mills.** A village builds as many as its fields need. Knowing barns, with
    four fields or more, it builds a barn for every 15 fields, at its edge: a barn keeps
    2,000 days of its food dry, spoiling half as fast, and its byre and hay keep the herds
    in a quarter more milk and eggs. A reaper laden nearer a barn than the fire takes the
    harvest there, and goes back to the nearest ripe field (no more than 4 tiles from the
    barn) to reap again, until their trip's four turns of work are done. So a big village,
    whose fields lie far out, brings more of its harvest in before it spoils. Knowing
    watermills, it builds a mill for every 20 fields (none before it has 20), among them,
    beside a stream; knowing windmills, where there's no stream, a windmill on open ground,
    on a rise if it can; and knowing horse mills, with horses or cattle to turn one, a horse
    mill among its fields. Where it could build either, it builds the one its land and herds
    suit: a windmill on a rise to catch the wind, a horse mill on the flat once it keeps six
    horses and cattle, and otherwise a windmill. A mill grinds the grain and beans of 20
    fields, which give half as much food again (grinding stones a third). Once half its
    people are housed, a village builds its barns and mills before more dwellings (see
    Choosing what to build).
  - **Manufacturing** ([industry.gd](../world/industry.gd)). The crafts of the Classical and
    Medieval eras build out among a village's fields, as its mills stand, and are left as
    ruins when it goes. Each is weighed with the rest of what it would build, for industry.
    - **Brickworks.** Knowing brick and tile kilns, with clay pits within reach, a village
      builds a brickworks, and roofs its houses and workshops with its tiles: a fire spreads
      from one to the next a quarter as often. The chronicle tells of it ("Ostra built a
      brickworks, and roofed their houses with its tiles").
    - **Oil press.** Knowing oil presses, with ten fields, a village builds an oil press:
      its farmers bring in oil with the harvest, home or to a barn (a hundredth of a load
      for each day of food they reap), until it has its two winters' store, and it lights
      its lamps with it.
    - **Mills turned by water.** By a stream among its fields, as a watermill stands, a
      village builds a **sawmill** for its carpenters (knowing sawmills), a **fulling mill**
      for its weavers (fulling mills) and a **hammer mill** for its smiths (hammer mills),
      once it has their workshop. A shift at a workshop with its mill makes half as much
      again; planks sawn at the sawmill go further, so building takes three quarters of the
      wood; and toolmakers at a smithy with a hammer mill get on half as fast again.
    - The town panel tells of it ("Industry: Roofs of tile · lamps of pressed oil · the
      smiths' and carpenters' mills · a works").
  - **Watching.** The HUD counts the people, bands and peoples. Point at a person to see
    who they are and what they're doing ("Ilun, a woman of the Kavari, 24 · foraging ·
    Ostra (band of 23) · well fed", or "raiding Tamu", "reaping wheat", "making a hoe",
    "throwing pots",
    "fishing in a canoe", "Tamo, a man of the Kavari, chief of Ostra"). People are drawn
    with what they carry: a bow or spear, a fishing rod, net or trap, a basket on the
    back, an axe, a hoe or sickle, and out on the water, sitting in their canoe or on their
    raft. Chiefs wear a crown of feathers and a red mantle, and shamans carry a feathered
    staff. The band panel names the leader (with their temperament, house and legitimacy),
    the faith (with its tenets and following) and the shaman, and the HUD counts the
    faiths. The sick are drawn pale, sitting by the fire ("sick with the spotted fever").
    The map tints land in a drought towards straw, lays deeper snow in a hard winter and
    draws floodwater over flooded land; pointing at a tile says "drought this year" or
    "flooded". The band panel names the weather at its camp and any sickness (how many
    are sick and have died), and the HUD counts the bands with sickness. Warriors carry
    their swords, spears, shields and armour, metal tools gleam bronze, and each people
    wears its colours. Pointing at ore says "copper ore (150 loads left)", at a miner
    "mining copper ore", and at a smith "forging bronze axe". The band panel lists the
    band's bars of metal, and which of its tools are metal ("6 axes (4 of bronze)").
    Click a person or a camp for their band's panel: its people, stores, buildings, tools
    (and the tool being made), fields, herds, its age, what it knows and is learning, who
    it's at war or allied with, its overlord, vassals and trading partners, its work (and
    how many are out of work, its cheer and its unrest), its fuel ("Fuel: 12 hearths
    burning 0.9 logs a winter day, its dwellings keeping in 20% of the warmth, brushwood,
    dung and straw for 55% of the fuel · lays in 97") and light ("Light: Lamps and candles ·
    40 winter evenings of oil and 12 of tallow put by · 60% of its hearths lit this
    evening"), and what it
    feels about the bands it knows and why. Point at a tame animal to see whose it
    is ("Cow: cow, 4 years old · grazing · Ostra's herd of 6"). The HUD counts the wars
    going on, and the livestock beside the wildlife.
    The **Chronicle** button opens the world's history: bands splitting and dying out,
    peoples meeting, famines, discoveries, first tools, first buildings, gardens and
    plots, bands settling down, villages, the first animals each band keeps, first trades,
    raids (and the cattle driven off in them), wars, alliances, submission, rebellion and
    peace, riots, people leaving for want of work, the coming of each era, and renowned
    makers of arms. The chronicle keeps only its newest thousand entries. Its **Annals**
    tab keeps the great events in full:
    - realms begun, risen against and fallen;
    - kingdoms proclaimed, the rulers of realms and wars for the throne;
    - capitals taken, great plagues and famines;
    - the eras and dark ages;
    - faiths begun and forsaken, and peoples dying out.

    The **History** button (or H) opens a chart of the world's people over the years and,
    below it, each realm's share of them year by year in its colour on the map, with the
    annals marked along it, so you can watch empires swell and break. Point at the chart to
    see a year's realms, or an event. The band panel of a realm's town tells of the realm:
    when and under whom it began, its height, its last five rulers and how each reign ended,
    and its cohesion with the reasons.
  - On a Medium map, the people grow slowly at first, then by about 2% a year once farming
    spreads, until the land fills after year 200; and they spread across the map as bands
    split. Baskets, axes and rafts come within the first few years, and by year 10 to 12
    most bands are in the Middle Stone Age. Canoes follow between years 14 and 25, and
    from then on fishers paddle out onto the lakes.
    Homesteads follow, then gardens and the first villages from about year 14, plots and
    the New Stone Age around year 25, and the first irrigation ditches toward year 30.
    By then there are 7 to 11 villages and about 300–370 people, up from about 250, and
    raids are still rare. The first hens are kept around year 20, cattle in the late
    20s, and horses and the plough between years 29 and 40. By year 50 there are
    390–530 people; by year 150, 3,000 to 5,000; by year 300, 12,000 to 18,000.
- Zoomed out, each tile is one colour. Slopes are shaded so mountain ranges stand out,
  and deep water darkens away from the shore. Zoom in and tiles are drawn with pixel-art
  sprites (see [Art](../art/README.md)):
  - Leafy trees and pines, from seedlings to old trees. They stand up out of their
    tiles, over the ones behind, so forests look thick.
  - Grass, tall grass, flowers and berry bushes.
  - Wild and farmed wheat, beans and vegetables, from sprouts to harvest.
  - Farmland, hills, peaks, sand, dirt, gravel and rippling water.
  - Camps: hide tents and lean-tos around a flickering fire, and at homesteads huts,
    drying racks, storage pits, wells, pens, shrines, temples and buildings going up, with
    standing stones at the sacred place nearby. Later, timber houses, then houses of stone
    below and timber above, then stone houses, stone temples, and the stone keep of a
    capital. Great temples rise over the roofs round them, gilded at the top, each people's
    its own way: a great dome on a ring of columns, a long hall between two towers, a
    temple of columns under a pediment (behind great pylons in the desert), or four roofs
    one above another (a stepped mound in the desert). Beside a temple stand its priests'
    house, its herb garden fenced beside it, its towers (round under a cone, a bell tower
    under a spire, a gate tower, or a tower in stages under a needle spire), and its sacred
    place: a grove of dark evergreens round an offering stone, ribbons in their branches;
    a still pool in a ring of stones, gold glinting at its bottom; painted poles topped with
    faces, horns, wolves' ears and horses' heads; a cairn with cloths strung down from its
    top stone; or a fire altar, its flames flickering before a disc of the sun. And inns,
    two storeys of timber, the upper jutting over the street, a sign hanging out. Out in
    the woods, charcoal burners' clamps smoulder: low mounds of turf, smoke curling from
    their tops. Among the fields stand barns, long and dark under steep thatch, their doors
    open on the hay; watermills by the streams, wheels turning; and windmills, their sails
    going round. Later, brickworks, their bottle kilns smoking by stacks of bricks and
    tiles; oil presses under their sheds, jars of oil beside them; sawmills, fulling mills
    (cloth stretched on tenter frames) and hammer mills (a forge's chimney smoking, the
    hammer rising and falling) by the streams, wheels turning; and horse mills, a horse
    walking round the sweep. Past the fields, rulers' tombs: barrows, grassy mounds ringed
    by kerbstones, a doorway of three great stones in their sides; stone tombs in each
    people's style (a beehive tomb, its dome turfed over; a long chamber of great slabs; a
    little temple on a stepped base; a tower tomb, its door high up); and royal tombs
    rising over the land round them, gilded (a great drum of stone under a mound of turf; a
    great mound ringed by standing stones in a ship's shape; a mausoleum, a colonnade under
    a stepped roof, a chariot on top; a great tower in stages, statues in its niches), each
    its region's way too, a pyramid or a mastaba in the desert. In a town's square, a
    fountain, water falling from its bowl into its basin; a statue of its chief on a
    plinth, in bronze, standing, seated on a throne or on horseback; and a victory
    monument: a carved column under a gilded winged victory, an obelisk, a stone carved
    with the battle, or a trophy of the beaten foe's arms. On the shore, docks: landing
    stages of planks on posts, with barrels, crates and nets; and beside them ships going
    up on the stocks, ribs standing.
  - Ships on the water: plank boats rowed by their crews, and sailing ships under a
    striped square sail, their wake behind them; moored by the dock, or out fishing with a
    net over the side.
  - Walls round a town's camp: a palisade of sharpened stakes with wooden lookouts, or
    stone walls with battlements and corner towers, with gates where its streets run out
    (on the near side, with none), flying the town's banner. Under siege, the town's men
    stand on them; an army's rams and catapults stand before them. Broken-down walls are
    drawn as rubble.
  - Roads and streets: in their builders' look, packed earth with ruts, a corduroy of logs,
    limed earth or ochre earth with reeds, cobbles, dark setts, fitted paving with kerbs and
    drains, or slabs; desert tracks marked with cairns, and mountain roads with dry-stone
    walls; bridges with decks and rails in their builders' style; and a banner in the
    realm's colour by every town's fire.
  - Realms' borders: each realm's land lightly tinted, and outlined, in its colour (B).
  - Farms: gardens (crops in clumps inside a wattle fence), plots (crops in rows, or
    bare and resting), and irrigation ditches.
- The map changes with the seasons:
  - Leafy trees turn orange, red or yellow in autumn and drop their leaves in winter,
    leaving bare branches. Snow settles on pines.
  - Grass dries late in the year and dulls in winter, and flowers die back.
  - Food plants grow, ripen, and are picked or go over.
- Point at a tile to see its ground and what grows there, with its fertility. Trees show
  their logs and age, and food plants show how much food is ready or when they ripen.
  Water shows whether you can wade through it.
- The **pause menu** opens with Esc or the **Menu** button while playing, and the world
  stays paused while it is open. Its options are **Resume**, **Save**, **Load**,
  **Settings** and **Quit to Main Menu**. If you haven't saved the world, Quit asks you
  to press it a second time.
- **Saving**:
  - Each world is one file in `user://saves/`. On macOS that is
    `~/Library/Application Support/Godot/app_userdata/Hearthward/saves/`.
  - Saving a world again replaces its earlier save.
  - **Load World** on the main menu and **Load** in the pause menu list your saves,
    newest first, with each world's year. **Delete** asks you to press it a second time.
  - Saves from older versions of the game still load. Their land starts living from the
    first day of spring, with trees of every age. Maps saved before the hexagons had
    square tiles, and load with every other row shifted half a tile. Worlds saved before
    the wild animals get new ones, worlds saved before the wolves get wolf packs, and
    worlds saved before people get bands of people. The bands of worlds saved before
    knowledge and building start out knowing nothing new, those of worlds saved before
    raids and wars start at peace, and those of worlds saved before tools get the tools
    their knowledge allows. The animals of worlds saved before herding are all wild, and
    towns saved before later techs or tools were added keep what they had, with the new
    ones still to learn or make. Towns saved before rule and faith choose their leaders
    afresh, and follow no faith until they learn of the spirits. The people of worlds
    saved before sickness are all well, and immune to nothing. The weather isn't saved: it
    comes from the seed, and a flood under way is drawn again when a world loads. Worlds
    saved before metals get their ore laid from their seed, as a new world would. Worlds
    saved before states and armies have no walls, kingdoms or armies yet, worlds saved
    before roads have none, with every town in two rings round its fire, in worlds saved
    before work and leisure nobody is out of work or restless, and in worlds saved before
    arms of quality every town's arms are plain. Worlds saved before the rise and fall of
    realms start their annals and history afresh: their realms are numbered anew, each at
    the cohesion its reasons give it, and every mother is free to have another child.
    Worlds saved before burned and ruined buildings remembered what stood there draw them
    as any burned hut or ruin, and the towns of worlds saved before the artisans have made
    no goods yet. The tongues of worlds saved before names changed have been through no
    sound changes yet, and their houses keep their names as "the house of Tamo" for good.
    Worlds saved before roads bore their builders' look have roads that bear none, drawn as
    their kinds alone until they're laid again. Worlds saved before caravans have no
    caravans on the way.
- Settings: fullscreen, VSync and master volume, saved to `user://settings.cfg`
