# Hearthward

[![CI](https://github.com/dakotabuell/Hearthward/actions/workflows/ci.yml/badge.svg)](https://github.com/dakotabuell/Hearthward/actions/workflows/ci.yml)

A 2D top-down sandbox where civilizations rise and fall: a grounded, historical god-game
sandbox, without fantasy. You watch bands of hunter-gatherers round their campfires grow
into villages, kingdoms and seafaring peoples, and the chronicle tells their story.

Released under the [MIT License](LICENSE) (see [License](#license)).

Built with **Godot 4.7.2** (standard build, GDScript). The version is pinned in
[`.godot-version`](.godot-version) and used by both local builds and CI.

## Current state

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
  layout, neighbours and distances are in [hex_grid.gd](world/hex_grid.gd). On screen
  each hexagon is 16 pixels wide and tall, with edges that step one pixel down for
  every two across, so they stay crisp as pixel art.
- Worlds are generated procedurally, so every seed gives a different landscape that
  still makes sense:
  - Each setting is a range, not a fixed number. Normal mountains, for example, cover
    6–9% of the map, and the seed picks the exact amount. The seed also varies how broad
    the uplands are and how mountain ranges run. The ranges are in
    [world_generator.gd](world/world_generator.gd).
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
    [world_data.gd](world/world_data.gd):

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
  [world_simulation.gd](world/world_simulation.gd) and [plants.gd](world/plants.gd).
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
  wolves. The rules are in [wildlife.gd](world/wildlife.gd), and each kind's numbers in
  [species.gd](world/species.gd).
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
  hardship, diplomacy and war), set out in [docs/humans-plan.md](docs/humans-plan.md).
  The rules are in [people.gd](world/people.gd), [towns.gd](world/towns.gd),
  [knowledge.gd](world/knowledge.gd), [items.gd](world/items.gd),
  [diplomacy.gd](world/diplomacy.gd), [leaders.gd](world/leaders.gd),
  [faiths.gd](world/faiths.gd), [weather.gd](world/weather.gd),
  [diseases.gd](world/diseases.gd), [walls.gd](world/walls.gd), [realms.gd](world/realms.gd),
  [armies.gd](world/armies.gd) and [roads.gd](world/roads.gd), and most of their numbers in
  [humans.gd](world/humans.gd).
  - **Peoples and bands.** A new world starts with bands of 12 to 24 people, about three
    bands to a people, camped by water with a fire and hide tents. Peoples start in
    pairs, a few days' walk apart, so they meet as they spread. Each people has its own
    made-up language ([language.gd](world/language.gd)), so the names of its people and
    bands sound alike and unlike their neighbours': the Kavari's bands might be Ostra and
    Tamu. The **People** setting on the New World screen sets how many bands there are.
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
  - **Life and death.** Women have children while their band is fed. People die of old
    age, illness and hunger (mostly in late winter), of thirst if their camp has no water,
    and in fighting.
  - **Water.** A band needs water within 2 tiles of its camp, or a well. Without it, its
    people die of thirst and it moves to water. A band that knows wells may camp up to 8
    tiles from water, fetching it until it has dug its well, which it builds first.
  - **Kin share.** A band going hungry gets food from the best-off band of its own people
    nearby, as hunter-gatherers did, and the chronicle tells of it (once a year at most).
  - **Knowledge.** Bands learn by doing. Every trip teaches a little of the techs its work
    leads to, and a band learns a tech once it has done all its lessons
    ([knowledge.gd](world/knowledge.gd)). The tree is a graph: a tech's lessons only
    count once the band knows the techs it needs, so the lessons set the pace and the
    prerequisites set the order. Most techs are **tools** ([items.gd](world/items.gd)): a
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
    | Town planning           | Living together, building        | Roads, masonry, kingship | A square, ordered quarters, a city's six streets |
    | Brewing ale             | Living together, farming         | Plots, pottery         | Ale at the fireside: a little more cheer (below)  |
    | Inns                    | Living together, trading, road building | Brewing, roads, kingship | An inn in a village or town (below)      |
    | Forestry                | Fetching wood, farming           | Axes, plots, iron      | Planted woods beyond the fields (below)           |
    | Charcoal burning        | Fetching wood, mining, making tools | Axes, copper        | Charcoal for smelting, forging and fires (below)  |
    | Tallow candles          | Hunting, taming, making tools    | Weaving                | Candles of tallow for the winter evenings (below) |
    | Oil lamps               | Fishing, digging clay            | Pottery, nets          | Lamps of fish oil for the winter evenings (below) |
    | Barns                   | Farming, taming, building        | The plough, axes       | Barns: food kept dry, more milk and eggs (below)  |
    | Watermills              | Farming, building, making tools  | Grinding stones, iron  | Watermills by the streams grind the grain (below) |
    | Windmills               | Farming, building                | Watermills, masonry    | Windmills on open ground grind the grain (below)  |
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
    also learns what the bands it knows know: in about a year from its own people
    or its trading partners, and about three times as slowly from strangers. An age is a
    label for what a band knows. Bands start in the Old Stone Age. One that knows three
    of nets, bows, drying, storage pits, baskets, huts, grinding stones, fish traps,
    fishing rods and rafts is in the Middle Stone Age. One that knows plots and two of hoes,
    sickles, pottery, irrigation, grinding stones, hens, cattle and the plough is in the
    New Stone Age.
  - **Homesteads and building.** A band of 12 or more that knows huts and how to keep
    food (drying or storage pits) settles down as a homestead, if there's enough food and
    wood around its camp. A homestead stays put unless it starves, and builds one thing at a time
    while it has food put by: huts by the fire until everyone sleeps in one (huts keep
    people warmer, so they fall ill less and burn less firewood), a drying rack, and a
    storage pit for every 15 people. Its people fetch what each building takes (wood,
    stone from hills, mountains and gravel, and clay from muddy banks, going without
    whatever isn't near), then build it: a hut takes 20 days of work, shared among its
    builders. The map shows the building going up.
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
      builds huts on two rings around its fire, and splits only past 90 people.
  - **Herds.** A town that knows how to keep hens, cattle or horses keeps a tame group of
    each, from the wild animals already on the map ([wildlife.gd](world/wildlife.gd)).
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
    - A chief founds a house. Children belong to their mother's house, so a chief who's a
      man takes a wife into his, and her children carry it on. When a chief dies, the
      eldest of the house in the town takes over. With no heir, a new chief founds a new
      house, or, if the town's rule is weak, it splits over it.
    - Each leader has a temperament, which shows in what their town does. A bold one
      raids more and goes to war sooner, a cautious one raids less and makes peace sooner,
      a generous one shares more, a pious one builds for the faith first, a proud one never
      submits, and a wise one's town learns faster.
    - A council raids less. A chief leads their fighters, who fight a tenth harder, and
      chiefs and shamans don't do the everyday work.
    - **Legitimacy** (0–100) is how far a town accepts its rule. A shaman, a shrine or
      temple and a chief's years raise it; hunger and paying tribute lower it, and raids
      won or lost move it. A hungry band with weak rule is likelier to split in a quarrel.
  - **Faiths.** A band that learns of spirits and totems takes up its kin's faith, or its
    teacher's, or begins one of its own, honouring what it lives with: the deer mother
    for hunters, the spirit of the waters by a lake, the earth mother for farmers, the
    great bull for herders. It has a name in its people's tongue ("Kesha, the Deer
    Mother") and two tenets (war, peace, the hunt, the harvest, the waters, kinship, zeal
    or openness), which nudge what its towns do.
    - Towns of one faith like each other more (+20), and zealous ones dislike the rest.
    - Faiths spread: a town may turn to the faith that pulls on it harder than its own
      holds it, by kin, trade, overlords and allies, shrines and temples.
    - A band that splits in a quarrel may break away into a new faith, and the two pull
      little on each other's towns after.
    - A town that knows shamans has a shaman (a priest, with temples), who heals its
      people and holds them to their faith. Towns raise **standing stones** at a sacred
      place, a **shrine** in camp and, in villages, a **temple**.
    - **Festivals.** At midsummer and after the harvest, a town with standing stones, a
      shrine or a temple hosts the towns of its faith nearby. They feast and come to like
      each other more, and now and then a guest marries into the host's town.
  - **Weather.** Each spring a few weather systems settle over the map for the year, each
    a soft-edged patch: about 2.5 a year, so any one place has a bad year about one year
    in six. They come from the seed and the year, so a world always has the same weather.
    - A **drought** withers the plants: wild food and crops (less beside a ditch), the
      forage that animals and foragers live on, and the fish in the shallows. In a strong
      one, streams and ponds shrink back: a band more than a step from water looks for a
      camp nearer it, and a homestead or village without a well fetches water from
      further, and some die of thirst.
    - A **wet year** grows plants a little better, but in mid-spring the rivers and lakes
      flood the land beside them for a month. Crops there are lost, huts, racks, pits and
      wells damaged, a flooded camp loses a third of its stores, and the water leaves silt
      that enriches the soil.
    - A **hard winter** burns more firewood and brings more illness. In any winter, a band
      out of firewood (and charcoal) falls ill up to twice as often: as much more often as
      wood was of its fuel, since brushwood and dung keep some fires lit (see Fuel, below).
  - **Famine.** A band whose people have had less than 45% of their meals lately is in
    famine, and its allies share food with it as kin do. The chronicle tells of famines
    that a drought, floods, a hard winter or sickness brought on, and of famines that
    spread to three or more bands of a people.
  - **Sickness.** Four sicknesses break out now and then and spread from person to person,
    and between bands along their parties: raiders, traders, tribute bearers and
    festival-goers bring them, and catch them, where they go.
    - The coughing sickness (anywhere, more in winter), the flux (in hungry or crowded
      camps and after floods), the spotted fever (rarely, where cattle are kept; one in
      seven of those who catch it die) and the marsh fever (by the water, in summer).
    - The sick stay at camp: they don't work, go on parties or fight, so an epidemic
      weakens a band. Babies, children and elders die of it more often, and the hungry; a
      shaman and herbal remedies save lives.
    - Survivors of the coughing sickness and the spotted fever are immune for life, so
      they come back once a generation has grown up without them.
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
  - **Damage and ruins.** Raiders who win burn a building, which the band repairs before
    building anything new. A homestead or village that moves away or dies out leaves its
    buildings to fall into ruin, and the ruins crumble over the years.
  - **Moving, splitting and joining.** A band moves camp when it's going hungry, or the
    land around has been stripped, and there is better land near. A band that grows too
    big, or big and hungry, splits: a party leaves to make camp under a new name, and the
    two bands stay kin (a hungry band splits in a quarrel, which they also remember). A
    band that dwindles joins the nearest band of its own people.
  - **Neighbours.** Bands within 30 tiles get to know each other. Each band feels
    something about each band it knows, from -100 to +100, made up of reasons that mostly
    fade with time ([relations.gd](world/relations.gd)):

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

  - **Trade.** About once a season a band sends a trader or two with some of what it has
    most to spare (food, wood, stone or clay) to a neighbour it gets on with. They bring
    back as much worth of what it lacks. Trading partners grow friendlier and learn from
    each other as fast as kin do.
  - **Raids.** A band raids a neighbour when it's hungry and doesn't like them, when it
    has a grudge (rivals of another people get there), or when they're at war, if the
    odds aren't hopeless. About 60% of its grown men set out with spears and walk there.
    They fight the grown-ups who are at the camp (the rest are out working), and if they
    win they carry off food and drive off a few cattle and horses. People die on both
    sides.
  - **War and peace.** A raid that kills, or another raid, turns a feud into war. Allies
    join in, and at war both sides raid each other often. A beaten side gives in: a
    small band is taken in by the victor, and a bigger one becomes its vassal. Weary
    sides make peace and keep a truce for five years.
  - **Alliances and vassals.** Friends who share an enemy ally against it. A band hard
    pressed in a war may put itself under a stronger friend's protection as its vassal.
    Vassals send tribute bearers with food each season, and rise up once they hate their
    overlord and feel strong enough.
  - **Realms and kingdoms** ([realms.gd](world/realms.gd)). A town with no overlord rules
    a realm: itself and its vassals.
    - A chief whose realm is twice as strong as an independent neighbour's demands
      tribute of it. The neighbour's ruler submits or refuses by temperament (the bold
      unless it's hopeless, the cautious early, the generous to friends, the proud
      never), and a refusal is war.
    - A capital ruled by a chief that knows kingship and rules three or more towns
      proclaims a **kingdom** ("the Kingdom of Ostra"), and its chief is crowned king or
      queen. A kingdom ends when its capital submits to another realm.
    - War is the ruler's to make. Of their own will, for land and power, a chief goes to
      war with a weaker neighbour within 40 tiles, and a king with a weaker rival realm
      within 60, as their temperament has it: the bold often, even against their own kin,
      the proud where there's bad blood, the wise and the cautious only with the odds well
      in their favour, the generous never against kin. Over a wrong done them, rulers go to
      war sooner or later by temperament, and councils, which must agree, later still. The
      chronicle names who decided ("Shotor, the bold chief of Yaiyenur, went to war with
      Ostra of the Kavari for the land between them").
    - The map shows each realm's land, tinted and outlined in its colour: the land within
      4 to 12 tiles of its towns (B shows or hides the borders).
  - **Armies** ([armies.gd](world/armies.gd)). A realm at war, ruled by a chief, raises an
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
  - **Walls and castles** ([walls.gd](world/walls.gd)). A threatened village of 30 or more
    that knows palisades raises a **palisade** round its camp, along the edges of the ring
    of tiles round its fire, with wooden lookouts at its corners and a gate. Once it knows
    masonry, a bigger one builds **stone walls**, with towers, and a realm's capital a stone
    **keep**: the castle. Defenders fight 1.6 times as hard behind a palisade, 2.5 behind
    stone walls, and 1.2 times more again with a keep (less against siege craft), so raids
    on walled towns mostly stop. A few armed men keep watch on the walls, and under siege
    all its men stand on them. Breached walls are mended, and a town that's gone leaves
    its walls standing, broken.
  - **Buildings of each age.** Dwellings follow the ages: huts, then timber houses once a
    town works bronze, then stone houses with tiled roofs once it knows masonry. A town
    rebuilds its old dwellings one at a time, and its temple in stone.
  - **Building styles.** Each people builds its tents, dwellings, temples, inns and barns
    in a style of its own, the same through the ages: **thatch and timber** (golden thatch,
    daub, red tiles and grey stone), **turf and tar** (green turf roofs, tarred timber,
    slate and dark stone), **whitewash and terracotta** (white walls, red clay roofs, pale
    limestone) or **ochre and reed** (ochre mud walls, pale reed roofs, sandstone). A town
    that splits off keeps its people's style, so you can tell whose village is whose, and
    from far off its roofs' colour shows.
  - **Regional ways of building.** A town builds the way its land calls for
    ([building_styles.gd](world/building_styles.gd)): on the **grassland** as above; in the
    **desert** (where sand covers half the land round its camp) in mud brick, with flat
    roofs and parapets, beehive huts, stepped temples, domes and caravanserais; in the
    **mountains** (where mountains and pine-clad hills cover a third) in stone below and
    timber above, chalets and bank barns, under steep shingle or slate roofs. Its people's
    style colours it in materials of the region. The town panel names both ("built in turf
    and tar, alpine"). Each region's buildings are on a sheet of their own,
    `art/buildings/<region>.png`, labelled in [art/buildings/README.md](art/buildings/README.md).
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
  - **Roads and growing towns** ([roads.gd](world/roads.gd)). A village that knows roads:
    - lays out **streets** from its fire to its edge, three of them, built by its road
      builders a tile at a time; they pull down the huts, racks and pits in the way, which
      are built again elsewhere, and nothing is built on a street;
    - **grows**: past 100 people it builds in three rings round its fire (a town), and past
      250 in four (a city), clearing its nearest fields, which move further out. Walls it
      has outgrown are rebuilt round its new edge;
    - builds **roads** to its vassals (as a capital) and to towns it trades with: each town
      builds the half nearer it, along the way a path finder picks, joining roads already
      there.

    Streets and roads are dirt at first, and paved once a town knows masonry. Walking a
    dirt road is half as quick again (3 tiles a turn rather than 2), a stone road twice as
    quick, and raiders, traders and armies going far take the roads where that's quicker.
    A town that knows town planning paves a square round its fire, puts its temple, well
    and keep by the square and its smelter, pens and stores at its edge, and as a city
    lays out six streets. Where a street runs out through the walls stands a **gate**: in a
    siege, rams make for the gates and half the defenders hold them, and a broken gate
    lets attackers in until it's mended.
  - **Banners.** Every town flies its realm's banner, in the realm's colour (the colour of
    its borders), by its fire, on its keep and on its gate towers.
  - **Work, leisure and unrest** ([unrest.gd](world/unrest.gd)). In spring and summer, a
    grown-up who asks their town for work and finds none while its stores aren't full is
    **out of work**; with full stores they're at their leisure, and in autumn and winter
    idleness is the slack of the year that the stores are for. Each month a town counts the
    share of its asks that found no work, and its **cheer**: stories, songs and dances by
    the fire, ale once it brews, a festival held or gone to in the last three months, and
    its inns. Want of work (and of bread) stirs **unrest**, less the cheer, and unrest
    wears down legitimacy. Past half, a village's out-of-work leave for the nearest town of
    their people or realm that has work ("For want of work, 33 of Shudia left for
    Nairviar"); past three-quarters it may **riot**: the stores looted, a building set on
    fire, people killed in the fighting, and a leader whose rule is weak overthrown, with
    another (or a new chief, of a new house) in their place.
  - **Eras** ([eras.gd](world/eras.gd)). The Ancient era gives way to the Classical, and
    that to the Medieval, with no year between them: each town moves on as it learns the
    next era's hallmarks (for the Classical roads, kingship and iron working; for the
    Medieval masonry, siege engines and town planning), a third of the way with each,
    turning from one era to the next on the way ("Ancient era, turning Classical"). The
    world's era is its people's, on the whole. The HUD names the world's era, the town
    panel each town's (beside its age: Stone, Copper, Bronze or Iron), and the chronicle
    tells of the first town to come into each era and of the time most people live in it.
    Wars arise in the Ancient era: bands raid from the start, feuds turn to war, and from
    the first chiefs, ambitious ones fight their neighbours for land and demand tribute, so
    the first realms and kingdoms rise from war.
  - **Arms of quality** ([arms.gd](world/arms.gd)). Each town has a skill at making each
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
  - **Inns.** A village or town of 60 or more that knows inns builds one beside a street,
    as far out as it can where travellers come in (in place of a house, if it has no room),
    and another for every 150 people more; with half its people housed, or once it
    grumbles, the inn comes before new houses. Each day it takes on one of the town's
    people to work there for every 40, brewing their ale from the stores, and while it's
    open it cheers the town. Traders, tribute bearers and festival-goers from other towns
    lodge at the inn.
  - **Fuel.** A town keeps a hearth for every five of its people, each burning 0.15 logs a
    winter day for warmth and cooking, and a fifth of that the rest of the year.
    - Dwellings keep the warmth in: a hearth in a hut needs four fifths of what one in a
      tent does, in a timber house 65%, in a stone house half.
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
    culled from its herds some tallow, until it has two winters' worth put by. So fishing
    towns burn lamps, herding towns candles, and towns with neither sit in the dark. With
    all its hearths lit, its craftsmen get 30% more done in a winter day, it learns a fifth
    faster from living together, and it's the cheerier; with some of them lit, that share
    of it.
  - **Fires.** In each winter month a town's hearths may set one of its dwellings alight: a
    1% chance for every 20 hearths (up to 25%), half as likely again with all its lamps and
    candles lit. The fire spreads to each dwelling beside a burning one with a 25% chance
    (stone houses catch, and start fires, less, and a planned town's firebreaks halve it);
    each one burnt is left damaged, and may take one of its people with it. The chronicle
    tells of it.
  - **Barns and mills.** A village builds as many as its fields need. Knowing barns, with
    four fields or more, it builds a barn for every 15 fields, at its edge: a barn keeps
    2,000 days of its food dry, spoiling half as fast, and its byre and hay keep the herds
    in a quarter more milk and eggs. Knowing watermills, it builds a mill for every 20
    fields (none before it has 20), among them, beside a stream; knowing windmills, where
    there's no stream, a windmill on open ground, on a rise if it can. A mill grinds the
    grain and beans of 20 fields, which give half as much food again (grinding stones a
    third). Once half its people are housed, a village builds its barns and mills before
    more dwellings.
  - **Watching.** The HUD counts the people, bands and peoples. Point at a person to see
    who they are and what they're doing ("Ilun, a woman of the Kavari, 24 · foraging ·
    Ostra (band of 23) · well fed", or "raiding Tamu", "reaping wheat", "making a hoe",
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
    makers of arms.
  - On a Medium map, the people grow by about 2% a year once they've settled to what the
    land can feed, and spread across the map as bands split. Baskets, axes and rafts come
    within the first few years, and by year 10 to 12 most bands are in the Middle Stone
    Age. Canoes follow between years 14 and 25, and from then on fishers paddle out onto
    the lakes.
    Homesteads follow, then gardens and the first villages around year 17, plots and
    the New Stone Age around year 25, and the first irrigation ditches toward year 30.
    By then there are 6 to 12 villages, a dozen or more raids and a war or two, and
    about 400–540 people, up from about 250. The first hens are kept in the late 20s,
    and cattle, horses and the plough follow in the early 30s. By year 50 most towns keep
    hens, about two-thirds keep cattle, half or more keep horses, and there are
    700–1,050 people.
- Zoomed out, each tile is one colour. Slopes are shaded so mountain ranges stand out,
  and deep water darkens away from the shore. Zoom in and tiles are drawn with pixel-art
  sprites (see [Art](#art)):
  - Leafy trees and pines, from seedlings to old trees. They stand up out of their
    tiles, over the ones behind, so forests look thick.
  - Grass, tall grass, flowers and berry bushes.
  - Wild and farmed wheat, beans and vegetables, from sprouts to harvest.
  - Farmland, hills, peaks, sand, dirt, gravel and rippling water.
  - Camps: hide tents and lean-tos around a flickering fire, and at homesteads huts,
    drying racks, storage pits, wells, pens, shrines, temples and buildings going up, with
    standing stones at the sacred place nearby. Buildings burned in a raid are drawn
    charred and broken, and abandoned ones as ruins. Later, timber houses, then stone
    houses with red-tiled roofs, stone temples, and the stone keep of a capital; and inns,
    two storeys of timber, the upper jutting over the street, a sign hanging out. Out in
    the woods, charcoal burners' clamps smoulder: low mounds of turf, smoke curling from
    their tops. Among the fields stand barns, long and dark under steep thatch, their doors
    open on the hay; watermills by the streams, wheels turning; and windmills, their sails
    going round. On the shore, docks: landing stages of planks on posts, with barrels,
    crates and nets; and beside them ships going up on the stocks, ribs standing.
  - Ships on the water: plank boats rowed by their crews, and sailing ships under a
    striped square sail, their wake behind them; moored by the dock, or out fishing with a
    net over the side.
  - Walls round a town's camp: a palisade of sharpened stakes with wooden lookouts, or
    stone walls with battlements and corner towers, with gates where its streets run out
    (on the near side, with none), flying the town's banner. Under siege, the town's men
    stand on them; an army's rams and catapults stand before them. Broken-down walls are
    drawn as rubble.
  - Roads and streets: rutted tracks of packed earth, or grey cobbles with a kerb; and a
    banner in the realm's colour by every town's fire.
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
    arms of quality every town's arms are plain.
- Settings: fullscreen, VSync and master volume, saved to `user://settings.cfg`

### Controls in the world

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

The camera starts zoomed out to show the whole map. Space stops the clock and starts it
again at the speed it had. Esc closes the band panel or the chronicle before it opens
the pause menu. The keys are actions in the project's Input Map, so they can
be rebound in Godot under **Project Settings > Input Map**.

**Skip ahead** fast-forwards 1, 10, 50 or 100 years, as fast as the world will run,
without drawing it as it goes. The world runs on exactly as it would if you watched it.
- The screen shows the date, the people, how many days pass each second, and the newest
  line of the chronicle. **Stop** (or Esc) ends it early, at the end of the day it's on.
- At the end the map is drawn afresh and the clock stopped, so you can look around.
- On this Mac a Small map runs about 800 days a second and a Medium one about 200, fewer
  as its people multiply.
- Once a year it checks the world's bookkeeping (see "Fast forward for debugging" below).
  Anything wrong is written to the log, and the screen says so when it's done.

## Art

All the map's pixel art is one sprite sheet, [art/tiles.png](art/tiles.png).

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
  version of each building (charred, with its roof fallen in or its crossbar gone) and
  ruins. Ore outcrops have rows too: green-stained rock for copper, dark rock with glints
  for tin, rust-red earth for iron. Then the buildings of later ages: a stone keep with a
  banner, timber houses, stone houses with tiled roofs, a columned stone temple, and an
  army's rams (a hide-roofed shed on wheels) and catapults.
- Buildings are drawn from a second texture, a byte a tile holding what stands there,
  so the main texture's feature codes are left for the ground and plants.
- Town walls aren't sprites. A third texture holds the walls along each tile's edges, and
  the shader draws them standing along the edges: stakes or stone, battlements, towers
  where three walled edges meet, and gates (with banners) where the roads texture marks
  them. A fourth holds each tile's realm, for the borders and banners, and a fifth the
  roads, drawn as bands joining each road tile to its neighbours' (and to a town's fire).

The first set of sprites was drawn by [tools/draw_tiles.gd](tools/draw_tiles.gd), which
lists the rows in order. To change the art, either edit the PNG in a pixel editor, or
change the script and redraw the sheet. Rerunning the script replaces the PNG, so do one
or the other:

```sh
tools/godot.sh --headless --script tools/draw_tiles.gd
tools/godot.sh --headless --import
```

Adding a kind of sprite means a new row in the script, a matching `ROW_` constant in
[terrain.gdshader](scenes/world/terrain.gdshader), and moving the rows after it down.

The animals have their own sheet, [art/animals.png](art/animals.png), drawn the same way
by [tools/draw_animals.gd](tools/draw_animals.gd):

- Cells are 16 × 16 pixels, with the animal facing right and its feet on row 14.
- Each row is one kind of animal: doe, stag, rabbit, hen, rooster, brown and spotted
  cattle, bay and grey horses, and grey and dark wolves.
- The columns are standing, two walking frames, grazing and lying down, then the young
  standing, walking and lying down.

All animals are drawn in one batch by
[animal_layer.gd](scenes/world/animal_layer.gd) and
[animals.gdshader](scenes/world/animals.gdshader), which walks each one smoothly from
tile to tile.

People have their own sheet too, [art/people.png](art/people.png), drawn by
[tools/draw_people.gd](tools/draw_people.gd) in the same layout: men, women, and men on a
raid with red ochre, each light, tan and dark, standing, walking, working and sitting,
then as children. What they carry is a second sheet, [art/gear.png](art/gear.png), with
the same columns and a row for each kind of tool (shields, swords and armour among them),
two for a canoe and a raft out on the water, two for a shaman's and a chief's insignia,
and rows for metal spears, axes, hoes, sickles and ploughs, iron swords and metal armour.
The shader lays it over the person, so one drawing of a bow or a shield serves everyone,
whatever their sex, skin or age: armour over the body, then what they hold, then their
shield. Clothes are drawn in hide colours, which the shader recolours for peoples who
weave and dye their cloth. They're drawn by [people_layer.gd](scenes/world/people_layer.gd)
with the animals' shader.

Ships have their own sheet, [art/ships.png](art/ships.png), drawn by
[tools/draw_ships.gd](tools/draw_ships.gd): cells of 24 × 24 pixels, bow to the right and
the waterline on row 19, a row for each kind of ship (a plank boat, a sailing ship) and
columns for moored, two frames under way, fishing, and sailing between the day's moves.
[ship_layer.gd](scenes/world/ship_layer.gd) draws them with the animals' shader too, set to
the bigger cells.

## Set up

```sh
git clone https://github.com/dakotabuell/Hearthward.git
cd Hearthward
tools/install-godot.sh
```

The last step downloads the pinned Godot editor, plus the export templates the builds need,
into `.godot-editor/`, which git ignores. Downloads are checked against the release's
SHA-512 sums, and anything already installed is skipped. The first run downloads about
1.4 GB. The editor runs in self-contained mode, so its settings and templates stay in that
folder and don't affect any other Godot install.

### The native core

Parts of the simulation run in C++ for speed: a GDExtension built with
[godot-cpp](https://github.com/godotengine/godot-cpp) (kept in `native/godot-cpp/`,
against Godot's 4.7 API). So far it takes the people's first pass over each day (everyone
idling about camp or walking somewhere), and looks for food for those who ask their town
for work (see "Scale" in [docs/humans-plan.md](docs/humans-plan.md)). Build it with CMake
and a C++17 compiler (Xcode's command line tools on macOS):

```sh
native/build.sh
```

It builds debug and release libraries for this machine into `bin/`, where
`bin/simcore.gdextension` points Godot to them (`native/` itself is hidden from Godot by its
`.gdignore`). `native/build.sh windows-x86_64` cross-compiles them for 64-bit Windows instead,
with MinGW-w64 (see [Windows](#windows)). The CI builds the Linux and Windows libraries
itself; the macOS ones are built on a Mac and committed, so rebuild them after changing
anything in `native/src/`, and restart the editor to load the new library.

Without the library the game runs the same, more slowly, on GDScript alone (Godot logs an
error that the library is missing). The core does exactly what the GDScript does, roll for
roll and path for path, and the smoke test checks it. To run without it, to compare the
two, set `HEARTHWARD_NATIVE=off`:

```sh
HEARTHWARD_NATIVE=off tools/godot.sh --headless res://tests/benchmark.tscn
```

## Run the game

```sh
tools/godot.sh -e    # open the project in the editor, then press Run (F5, or ⌘B on macOS)
tools/godot.sh       # run the game directly
```

Before running the game directly for the first time, open the project in the editor once
(or run `tools/godot.sh --headless --import`) so Godot can import it.

The game starts fullscreen, including when you press Run in the editor. Godot only shows
games that start in a window inside its Game tab, so the game opens in its own
fullscreen window. To start in a window instead, add `-- --windowed`, for example
`tools/godot.sh -- --windowed`. That works like switching Fullscreen off in Settings.

To use a different Godot binary of the same version, set `GODOT=/path/to/Godot`.

## Build

`tools/export.sh` exports a release build with the pinned editor. It refuses to run
with any Godot version other than the one in `.godot-version`.

### macOS

```sh
tools/export.sh macos
```

This writes `build/dist/Hearthward-macos.zip`, a universal app for Apple Silicon and Intel
Macs with the licenses beside it (see [License](#license)), and unpacks it to
`build/macos/Hearthward.app`. (The native core's macOS library is built for Apple Silicon
only, so on an Intel Mac the game runs on GDScript alone.)

The app is ad-hoc signed, not notarized. A copy you build yourself opens normally. A copy
downloaded from CI is blocked by Gatekeeper the first time: allow it under
**System Settings > Privacy & Security > Open Anyway**, or run
`xattr -dr com.apple.quarantine "Hearthward.app"`. Shipping to players needs an
Apple Developer ID certificate and notarization, which Godot supports.

### Linux

```sh
tools/export.sh linux-x86_64    # or: linux-arm64
```

This writes `build/dist/Hearthward-linux-<arch>.tar.gz`: the executable, with the game data
embedded, the native core's library beside it, and the licenses. It needs the Linux library
built first (`native/build.sh`, on Linux), which CI does.

### Windows

```sh
native/build.sh windows-x86_64    # the native core, cross-compiled with MinGW-w64
tools/export.sh windows-x86_64
```

This writes `build/dist/Hearthward-windows-x86_64.zip`: `Hearthward.exe`, with the game data
embedded; `Hearthward.console.exe`, the same game with its output shown in a terminal, for
logs and troubleshooting; the native core's DLL beside them; and the licenses. Cross-compile
the native core on Linux with MinGW-w64 installed (on Debian or Ubuntu,
`apt install g++-mingw-w64-x86-64-win32`), as CI does, or from a Mac in a Linux container:

```sh
docker run --rm -v "$PWD":/src -w /src debian:trixie-slim bash -c \
  'apt-get update && apt-get install -y cmake make python3 g++-mingw-w64-x86-64-win32 && native/build.sh windows-x86_64'
```

MinGW is GCC, with the same C++ library as the Linux build, so the native core does its sums
the same way on both; and its runtime is linked in, so the DLL needs nothing else beside it.

The game isn't code-signed, so the first time it runs Windows SmartScreen warns about it:
choose **More info > Run anyway**. Shipping to players widely needs a code-signing
certificate, which Godot supports.

## CI (GitHub Actions)

[`.github/workflows/ci.yml`](.github/workflows/ci.yml) runs on every push, to any branch
or tag, on pull requests from forks, and when started by hand (**Actions > CI > Run
workflow**):

| Job              | Runner             | What it does                                                            |
| ---------------- | ------------------ | ----------------------------------------------------------------------- |
| `smoke-test`     | `ubuntu-24.04`     | Builds the native core, runs `tests/smoke_test.tscn` headless           |
| `linux-x86_64`   | `ubuntu-24.04`     | Exports the game, boots it headless, keeps the tarball                  |
| `linux-arm64`    | `ubuntu-24.04-arm` | Same as above, on arm64                                                 |
| `windows-x86_64` | `ubuntu-24.04`     | Cross-compiles the native core with MinGW-w64, exports the game as a zip |
| `windows-boot`   | `windows-2025`     | Boots that build on Windows, headless, through its console version      |
| `macos`          | `ubuntu-24.04`     | Exports the universal macOS app as a zip (Godot exports it from Linux)  |

The build jobs only run if the smoke test passes. Download the builds from the run's
**Artifacts**, on the repository's [Actions](https://github.com/dakotabuell/Hearthward/actions)
page; they're kept for 30 days. A newer push to the same branch cancels the run
before it.

Each job sets up with [`.github/actions/setup`](.github/actions/setup/action.yml): it
installs any missing build tools, then runs `tools/install-godot.sh`, with `.godot-editor/`
(about 550 MB) cached per runner architecture, so Godot is downloaded again only when
`.godot-version`, or the templates the script installs, change. GitHub's hosted runners, the
arm64 and Windows ones included, are free for public repositories; a private repository's
runs use its account's Actions minutes.

## Upgrade Godot

1. Put the new version in `.godot-version`, for example `4.7.3-stable`.
2. Run `tools/install-godot.sh`, then `tools/godot.sh -e` once so the new editor updates
   `project.godot`.
3. Commit both files. CI downloads the new version on its next run. You can delete the old
   version's folder from `.godot-editor/`.

## Test

```sh
tools/godot.sh --headless --import
tools/run-checked.sh tools/godot.sh --headless --quit-after 9000 res://tests/smoke_test.tscn
```

`run-checked.sh` fails if Godot exits with an error code or prints an error. Godot can
log a script error and still exit successfully, so the exit code alone isn't enough.
The test writes its own settings file and save folder and removes them when it ends,
so your settings and saves are never touched.

### Fast forward for debugging

```sh
tools/godot.sh --headless --script tools/fast_forward.gd -- --size medium --years 100
```

[tools/fast_forward.gd](tools/fast_forward.gd) runs a world on without a window. It's
for seeing how a world develops over the years, and for finding bugs that only show in
long runs.
- Every few years it prints a line: the people, bands, villages, peoples, faiths, wars,
  sickness, deaths by cause, and what a day cost. With `--chronicle` it prints the
  chronicle as it's written.
- Once a year it checks the world's bookkeeping
  ([world/world_checks.gd](world/world_checks.gd)), and prints any problem with the day
  it was found. For example, a town counting more people than it has, someone in a town
  that's gone, a store gone negative, or a party or war with a town that's gone. A
  problem means some rule changed one list and forgot another. The tool exits with 1 if
  it found any.
- A world runs the same way every time from the same seed, so a problem it finds can be
  found again, and fixed.

| Option         | What it does                                                        |
| -------------- | ------------------------------------------------------------------- |
| `--years N`    | Years to run (50)                                                   |
| `--size S`     | A new world's size: `small`, `medium` or `large` (medium)           |
| `--seed N`     | A new world's seed (1234)                                           |
| `--load NAME`  | Fast-forward a saved world instead, by its name or id               |
| `--every N`    | Print a line every N years (10)                                     |
| `--chronicle`  | Print the chronicle as it's written                                 |
| `--no-check`   | Don't check the world's bookkeeping                                 |
| `--save`       | Save the world at the end, to load it from the main menu and look around |

### Performance

```sh
tools/godot.sh --headless res://tests/benchmark.tscn
```

The benchmark prints, for each map size, how long a world takes to make, get ready and
draw, and how many animals and people live on it. Then it runs the clock at 16×, a frame at a time
at 60 frames a second as the game does, and prints what a day costs, the simulation's
share of each frame on average and at worst, and the share of one CPU core it needs. Run
it before and after changing anything that runs every day or every frame, and compare
runs on the same machine. As of this version, on an Apple Silicon Mac:

| Map    | Animals | People | A day    | Per frame at 16× (worst) | One core at 16× | Making it |
| ------ | ------- | ------ | -------- | ------------------------ | --------------- | --------- |
| Small  | ~350    | ~75    | 1.2 ms   | 0.6 ms (2 ms)            | 4%              | 0.6 s     |
| Medium | ~1,390  | ~250   | 4.6 ms   | 2.5 ms (5 ms)            | 15%             | 2.7 s     |
| Large  | ~5,750  | ~980   | 19.1 ms  | 10.2 ms (24 ms)          | 63%             | 11.3 s    |

Most of a day's cost is the animals (about 11 ms on a Large map) and the land's yearly
turns (3.5 ms); people and their bands cost about 4.9 ms a day. Rule and faith cost
little: about 11 µs a town each month, and sickness about 20 µs. In a window, a Large map
at 16× runs at well over 60 frames a second.
The benchmark covers a world's first two years. Later, as people multiply and keep
animals, a day costs more: about 6 ms on a Medium map in year 45, with 900 people and
380 tame animals among 1,800. Over a century or more a world keeps growing, and cost
grows with its people: about 5 ms a day for every 1,000 on a Medium map, which 16× can
keep up with to about 30 ms. See "Long runs" in [docs/humans-plan.md](docs/humans-plan.md)
for measurements over 150 years. States and armies cost little: realms are counted
monthly, armies are checked daily but do their heavy work (storms, sallies, siege engines)
every five days, and the map's borders are worked out once a month on a worker thread.
A Medium world at year 200, with about 10,000 people in 120 towns, 12 kingdoms and its
armies, costs about 50 ms a day. The native core helps most in big worlds: at year 160
(8,300 people in 102 towns) a day costs 27.6 ms with it and 38.0 ms without. Since fuel and
light (Phase 8g), far fewer towns freeze through the winter, so worlds grow faster: about
7,000 people by year 110 on a Medium map, against 4,800 before, at about 3 ms a day for
every 1,000. Ships cost next to nothing: a Medium Continents world at year 121, with 8,846
people and 66 ships fishing out of 51 docks, costs 24.3 ms a day.

The simulation keeps its daily work small by spreading it out:

- The game moves the world on a little every frame rather than a day at a time, so a
  day's work is spread over the frames it takes. The work always happens in the same
  order (the tiles' turns, the seasonal visits, then the animals' turns), so however
  the frames fall, a world unfolds the same way.
- Each tile's trees and meadow get one turn a year, on a day of their own.
- Only tiles with food plants or farmland are visited monthly, from a list that is kept
  up to date.
- People are packed arrays too, and take a turn every 2 days, staggered. Their band
  decides what work needs doing, once for each person who asks, from a few places it
  looks at, so a person's turn is little more than a step or a day's work.
- The people who are only idling about camp or walking somewhere (most of them) take
  their turns in the native core, in one pass a day; GDScript takes only the turns that
  need a decision. When someone asks for work, the core picks the few places their town
  looks at for food, and works out what each holds.
- Once a month, on a day of its own, each band lists the places worth working near its
  camp, nearest first, from a table of the tiles around a tile worked out once. Sending
  someone to the nearest free woods is then just the first free tile on the list.
- A band weighs its dealings with the others once a month too, looking up what it feels
  about each from an index of every pair's reasons and of who knows whom. The raiders,
  traders and tribute bearers walking between camps are checked once a day, and there
  are only ever a few of them.
- Animals are packed arrays rather than nodes, and each takes a turn every 3 days,
  staggered so a day handles a third of them. Their monthly check (births and deaths)
  and their group's split, if it has grown too big, fall on a day of the month of
  their own. Neighbours come from a table worked out once, and an animal looks three
  ways, not six, when it picks where to step.
- Each tile keeps a list of the animals on it, so finding the animals near a place (for
  wolves on the hunt, or the mouse) only looks at the tiles around it. Likewise the prey
  groups are listed by the 16 × 16 square of the map they're in, so a pack looking for
  prey only looks at the squares around it.
- Wolves warn their prey through a map of dangerous tiles, so a grazing animal checks
  for wolves with a single lookup.
- Wolves find their way to distant prey with [path_finder.gd](world/path_finder.gd), an
  A* search with a cap on how far it looks, and follow the path over several turns
  rather than searching every turn.
- Only tiles whose look changed get redrawn, and the map's texture goes to the graphics
  card four times a second rather than every frame.
- The GPU draws all the animals in one batch, places them and walks them between tiles
  itself, so the CPU only updates an animal when it starts a step or changes what it's
  doing.
- Making a world, getting it ready and drawing its map happen on a worker thread, so
  the game never freezes while a big world loads.

## Layout

```text
art/tiles.png            The map's sprite sheet (see Art)
art/animals.png          The animals' sprite sheet
art/people.png           The people's sprite sheet
art/ships.png            The ships' sprite sheet
docs/humans-plan.md      The design and roadmap for the people, phase by phase
autoload/settings.gd     Settings singleton: load, apply, save
world/                   World data, generation, simulation and saving (no nodes or drawing)
native/src/              The simulation's native core in C++ (see The native core)
native/godot-cpp/        The C++ bindings to Godot it's built with
native/cmake/            The toolchain for cross-compiling it for Windows (MinGW-w64)
bin/                     The native core's libraries, and the .gdextension that loads them
scenes/main_menu/        Title screen (the main scene)
scenes/new_world_menu/   New World screen: name, settings and seed
scenes/load_menu/        List of saved worlds, used by the main and pause menus
scenes/pause_menu/       In-game menu: resume, save, load, settings, quit
scenes/settings_menu/    Settings, used by the main and pause menus
scenes/world/            World scene: terrain and animal drawing, camera, HUD
ui/menu_panel.gd         Base for the overlay menus: open, close, Esc to go back
ui/confirm_button.gd     Button that needs a second press (Delete, Quit unsaved)
ui/theme.tres            Shared UI theme
tests/                   Headless smoke test (run by CI) and benchmark
tools/                   Install, run, export and test scripts, and the sprite drawing scripts
.github/                 CI on GitHub Actions (see CI)
.godot-editor/           Pinned Godot editor and export templates (git-ignored)
LICENSE                  The MIT License, for the game's code and art
THIRD-PARTY-NOTICES.md   The licenses of Godot Engine and godot-cpp, which it's built with
```

## License

Hearthward's code and art are released under the [MIT License](LICENSE): anyone may use,
copy, change, share and sell them, as long as the copyright and license notice stays with
them.

It's built with [Godot Engine](https://godotengine.org) and
[godot-cpp](https://github.com/godotengine/godot-cpp), both also under the MIT License; see
[THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md). Every build `tools/export.sh` makes
carries the game's LICENSE, those notices, and `ENGINE-LICENSES.txt`: the engine's license
and those of the libraries built into it, written by `tools/engine_notices.gd` from the
pinned engine itself.
