# Performance

What the simulation costs, and how it keeps its daily work small. To measure it, run the
benchmark (see [testing.md](testing.md#benchmark)), before and after changing
anything that runs every day or every frame, and compare runs on the same machine.

Most of a day's cost is the animals (about 11 ms on a Large map) and the land's yearly
turns (3.5 ms); people and their bands cost about 4.9 ms a day. Rule and faith cost
little: about 11 µs a town each month, and sickness about 20 µs. In a window, a Large map
at 16× runs at well over 60 frames a second.
The benchmark covers a world's first two years. Later, as people multiply and keep
animals, a day costs more: about 6 ms on a Medium map in year 45, with 900 people and
380 tame animals among 1,800. Over a century or more a world keeps growing, and cost
grows with its people: about 5 ms a day for every 1,000 on a Medium map, which 16× can
keep up with to about 30 ms. See "Long runs" in [docs/humans-plan.md](humans-plan.md)
for measurements over 150 years. States and armies cost little: realms are counted
monthly, armies are checked daily but do their heavy work (storms, sallies, siege engines)
every five days, and the map's borders are worked out once a month on a worker thread.
A Medium world at year 200, with about 10,000 people in 120 towns, 12 kingdoms and its
armies, costs about 50 ms a day. The native core helps most in big worlds: at year 160
(8,300 people in 102 towns) a day costs 27.6 ms with it and 38.0 ms without. Since fuel and
light (Phase 8g), far fewer towns freeze through the winter, so worlds grow faster: about
7,000 people by year 110 on a Medium map, against 4,800 before, at about 3 ms a day for
every 1,000. Ships cost next to nothing: a Medium Continents world at year 121, with 8,846
people and 66 ships fishing out of 51 docks, costs 24.3 ms a day. Towns that grow into
cities (2026-12-13 to 15) changed little of that: its 300-year Medium runs ended with 9,000
to 10,500 people at 29 to 39 ms a day, 3.2 to 4.1 ms for every 1,000, which is about as
much as 16× keeps up with (see "Scale" in [docs/humans-plan.md](humans-plan.md) for what's
next).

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
- The people who are only idling about camp, going to work, going home or moving camp
  (most of them) take their turns in the native core, in one pass a day; GDScript takes
  the turns that need a decision, and the few other walks (a hunter on the chase, a reaper
  taking the harvest to a barn: about 0.65 ms a day on a world of 10,000 people). When
  someone asks for work, the core picks the few places their town looks at for food, and
  works out what each holds.
- Once a month, on a day of its own, each band lists the places worth working near its
  camp, nearest first, from a table of the tiles around a tile worked out once. Sending
  someone to the nearest free woods is then just the first free tile on the list.
- A town builds only where its builders can get to (`Towns.reachable`, a short search that
  stops at the fire, or once it has found 24 open tiles), so nobody is sent out day after
  day to a site walled in by solid buildings, searching for a way that isn't there, the
  dearest kind of search. Giving up such sites saved a late world about 2 ms a day.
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
- Wolves find their way to distant prey with [path_finder.gd](../world/path_finder.gd), an
  A* search with a cap on how far it looks, and follow the path over several turns
  rather than searching every turn.
- Only tiles whose look changed get redrawn, and the map's texture goes to the graphics
  card four times a second rather than every frame.
- The GPU draws all the animals in one batch, places them and walks them between tiles
  itself, so the CPU only updates an animal when it starts a step or changes what it's
  doing.
- Making a world, getting it ready and drawing its map happen on a worker thread, so
  the game never freezes while a big world loads.
