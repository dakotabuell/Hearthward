class_name People
extends RefCounted
## The world's people, one slot each in packed arrays (as Wildlife keeps its animals), which
## keeps thousands of them quick to simulate. Each belongs to a town (Towns), which hands
## out the work. Every day each person takes a turn:
## - At camp, someone who has rested and is old enough to work asks their town for work
##   and sets off for it. Young children and elders stay about camp.
## - On the way they walk a tile a day; there, they work (gather ripe wild food, forage,
##   fish or cut firewood) until they can carry no more or the place is bare, moving on
##   to a richer tile nearby now and then, then head home.
## - A hunter tracks the herd, warren or flock it was sent after, picks out an animal and
##   runs it down, two tiles a day, scaring the game as wolves do. Someone sent to catch
##   animals to keep does the same, but quietly, and brings one home alive.
## - Anyone carrying a boat (a canoe or raft) can cross deep water, and a fisher with a
##   canoe paddles out to fish the water itself. A town with boats ferries its people when
##   it moves camp.
## - A hand sent to crew a ship (Towns.Job.SAIL) walks to the dock and goes aboard
##   (Task.ABOARD): from then on the ship takes them where it goes (Ships), until it puts
##   them ashore again, with their share of its catch to carry home.
## - A reaper laden near a barn of their town, nearer than its fire, takes the harvest there
##   (Task.STORE) and goes back to reaping, until their trip is done (_store).
## People take a turn every Humans.TURN_DAYS days, staggered so that each day a share of
## them do, and walk and work that many days' worth each turn.
## - Back at camp they put what they carried into the town's stores and rest a day.
## Once a month, each person on their own day of it, they may die (of old age, illness or
## hunger), a child grows up, and a mother whose band is fed may have a child.
##
## Everything random comes from the world seed and the date, so a world's people always
## live the same lives.

## What a person is doing. Saves store these numbers: only ever add new ones at the end.
## (The native core walks REST, GO, RETURN and MOVE, and leaves the rest to the GDScript.)
enum Task { REST, GO, WORK, RETURN, HUNT, MOVE, ABOARD, STORE }
## What a person is doing, for drawing them (the columns of art/people.png follow it).
enum Pose { STAND, WALK, WORK, SIT }
enum Death { OLD_AGE, ILLNESS, HUNGER, KILLED, THIRST, FIRE, CHILDBIRTH, PLAGUE }
const DEATH_NAMES: Array[String] = ["old age", "illness", "hunger", "fighting", "thirst", "fire", "childbirth",
		"the swelling sickness"]
enum _Roll { DEATH, BIRTH, SEX, IDLE, ATTACK, MOVE_ON, SPLIT, CHILDBIRTH }
## The day of a woman's last child for one who has had none.
const NO_CHILD := -(1 << 30)
## Bits of People.kit: a raider's shield, their armour and whether it's metal, and (the
## KIT_ORE_BITS from KIT_ORE_SHIFT) the WorldData.Ore a miner is carrying home.
const KIT_SHIELD := 1
const KIT_ARMOUR := 2
const KIT_METAL_ARMOUR := 4
const KIT_ORE_SHIFT := 4
const KIT_ORE_BITS := 7
## How a step in each HexGrid.Direction (east, south-east, south-west, west, north-west,
## north-east) changes a tile's axial coordinates (see _closer).
const STEPS_Q: Array[int] = [1, 0, -1, -1, 0, 1]
const STEPS_R: Array[int] = [0, 1, 1, 0, -1, -1]
## Turns a worker stays at work before heading home with whatever they have (a reaper's
## walks to a barn and back between them don't count: _store), a hunter keeps after game
## before giving up, and someone on a party waits at the other camp for the rest of it (see
## Parties).
const LONGEST_TRIP := 4
const LONGEST_HUNT := 6
const LONGEST_WAIT := 8
## A soldier at their post goes home after this many turns, whatever their army does (it
## should have sent them home long before: see Armies).
const LONGEST_SERVICE := 250
## The tools each kind of work takes, the best first (see _take_tool).
const NO_TOOLS: Array[int] = []
const HUNTING_TOOLS: Array[int] = [Items.Kind.BOW, Items.Kind.SPEAR]
const FISHING_TOOLS: Array[int] = [Items.Kind.CANOE, Items.Kind.NET, Items.Kind.FISH_TRAP, Items.Kind.FISHING_ROD,
		Items.Kind.SPEAR]
const GATHERING_TOOLS: Array[int] = [Items.Kind.BASKET]
const WOOD_TOOLS: Array[int] = [Items.Kind.AXE]
const REAPING_TOOLS: Array[int] = [Items.Kind.SICKLE]
const SOWING_TOOLS: Array[int] = [Items.Kind.HOE, Items.Kind.DIGGING_STICK]
const PLOUGHING_TOOLS: Array[int] = [Items.Kind.PLOUGH, Items.Kind.HOE, Items.Kind.DIGGING_STICK]
## How far, in tiles searched, people on a party look for a way round what's in their way;
## other people look PATH_BUDGET.
const PATH_BUDGET := 150
const PARTY_PATH_BUDGET := 600

# One value per person slot. An empty slot has town -1.
var town := PackedInt32Array()
var male := PackedByteArray()
var born := PackedInt32Array()  # The day they were born; before the world began for the first people.
var tile := PackedInt32Array()
var names := PackedStringArray()
var look := PackedByteArray()  # Skin (top two bits) and where they stand in a tile.
var task := PackedByteArray()  # A Task.
var job := PackedByteArray()  # A Towns.Job.
## Where they're going or working (a tile), the animal a hunter is after (or -1 - group
## while tracking a group), the animal someone is leading home (as -2 - animal), or for
## someone resting, the day they're ready for work.
var target := PackedInt32Array()
var carried := PackedFloat32Array()  # Days of food, or logs of firewood, carried home.
var busy := PackedByteArray()  # Days at the current job.
## The tool they took for their trip: an Items.Kind plus one (and Items.METAL_BIT for a metal
## one), or 0. A raider's weapon is their tool.
var tool := PackedByteArray()
## What else they carry (bits of KIT_*): a raider's shield and armour, a miner's ore.
var kit := PackedByteArray()
var house := PackedInt32Array()  # Their house (WorldData.houses), their mother's, or -1 (see Leaders).
## The dwelling they live in (a tile), their household's (Towns._give_homes), or -1: the
## town's fire (People.home_tile). A household of their own, as it is now.
var home := PackedInt32Array()
## The day a woman last had a child, or NO_CHILD: she nurses it for Humans.NURSING_MONTHS (in
## a village, VILLAGE_NURSING_MONTHS).
var last_child := PackedInt32Array()
## Sickness (see Diseases): what they're sick with (a Diseases.Kind plus one, or 0), the day
## they'll be better, and the sicknesses they're immune to (bits of Diseases.Kind).
var sick := PackedByteArray()
var sick_until := PackedInt32Array()
var immune := PackedByteArray()
var pose := PackedByteArray()
var facing_left := PackedByteArray()

# Not saved.
## Where each person walked from and on which day the walk began, for drawing them.
var last_tile := PackedInt32Array()
var step_day := PackedInt32Array()
## People whose look or place changed since they were last drawn (the world scene clears it).
var changed := PackedInt32Array()
## How many people there are, and deaths since the world was loaded, by Death.
var count := 0
var deaths := PackedInt32Array()
var _free := PackedInt32Array()
## Who stands on each tile (see Wildlife's lists).
var _tile_first := PackedInt32Array()
var _tile_next := PackedInt32Array()
## The rest of the way for people walking round something in their way (person: the tiles
## still to walk, the last their goal), so they search for a way round once a trip.
var _paths := {}
## Travellers' ways along the roads (Roads.travel_route), which they follow towards their
## goal for as long as it takes them nearer (person: the tiles left to walk).
var _routes := {}
## The native core (see Native), which takes the first of the day's two passes over the
## people (see advance_part), or null where it isn't built: then they take it here, the
## same way.
var _core: Object
## Today's people whose turns take a decision, in order (see advance_part), how many of them
## have taken it, and the day they're for.
var _deciding := PackedInt32Array()
var _decided := 0
var _deciding_day := -1


func slot_count() -> int:
	return town.size()


## Works out what isn't saved. Call it once a world is made or loaded, before Towns'.
func prepare(world: WorldData) -> void:
	world.ensure_neighbour_table()
	_free.clear()
	_paths.clear()
	_routes.clear()
	_core = Native.core()
	_deciding.clear()
	_deciding_day = -1
	if tool.size() != town.size():
		# Saves from before tools: nobody carries one.
		tool.resize(town.size())
		tool.fill(0)
	if house.size() != town.size():
		# Saves from before rule: nobody is of a house yet.
		house.resize(town.size())
		house.fill(-1)
	if home.size() != town.size():
		# Saves from before homes of their own: everybody lives by the town's fire for now
		# (Towns.prepare gives them dwellings as they load).
		home.resize(town.size())
		home.fill(-1)
	if kit.size() != town.size():
		# Saves from before metals: nobody carries a shield, armour or ore.
		kit.resize(town.size())
		kit.fill(0)
	if sick.size() != town.size():
		# Saves from before sickness: everyone is well, and immune to nothing.
		for list: Variant in [sick, sick_until, immune]:
			list.resize(town.size())
			list.fill(0)
	if last_child.size() != town.size():
		# Saves from before the rise and fall of realms: nobody is nursing.
		last_child.resize(town.size())
		last_child.fill(NO_CHILD)
	count = 0
	deaths.resize(Death.size())
	last_tile = tile.duplicate()
	step_day.resize(town.size())
	step_day.fill(world.day)
	_tile_first.resize(world.terrain.size())
	_tile_first.fill(-1)
	_tile_next.resize(town.size())
	_tile_next.fill(-1)
	for i in town.size():
		if town[i] < 0:
			_free.append(i)
		else:
			count += 1
			_link(i, tile[i])


## The people of a new band: grown men and women, children and a few elders, named in
## their people's language, at the band's camp.
func found_band(world: WorldData, t: int, band_size: int, rng: RandomNumberGenerator) -> void:
	var at := world.towns.home[t]
	var places := PackedInt32Array([at])
	for k in range(at * 6, at * 6 + 6):
		var next := world.neighbour_table[k]
		if next >= 0 and Humans.can_walk(world.terrain[next]) and world.terrain[next] != WorldData.Terrain.SHALLOW_WATER:
			places.append(next)
	for k in band_size:
		# A grown pair first, then mostly young people, as in a real band.
		var years := rng.randf_range(18.0, 35.0) if k < 2 else (rng.randf_range(0.0, 14.0) if rng.randf() < 0.4
				else rng.randf_range(14.0, 62.0))
		var is_male := k == 0 or (k != 1 and rng.randf() < Humans.MALE_SHARE)
		add(world, t, places[rng.randi_range(0, places.size() - 1)], world.day - int(years * WorldData.DAYS_PER_YEAR),
				is_male, rng.randi())


## Puts a new person in a free slot, of town `t` at tile `at`, and returns the slot.
func add(world: WorldData, t: int, at: int, birthday: int, is_male: bool, name_seed: int) -> int:
	var i: int
	if _free.is_empty():
		i = town.size()
		town.append(t)
		male.append(0)
		born.append(0)
		tile.append(at)
		names.append("")
		look.append(0)
		task.append(Task.REST)
		job.append(Towns.Job.NONE)
		target.append(world.day)
		carried.append(0.0)
		busy.append(0)
		tool.append(0)
		kit.append(0)
		house.append(-1)
		home.append(-1)
		last_child.append(NO_CHILD)
		sick.append(0)
		sick_until.append(0)
		immune.append(0)
		pose.append(Pose.STAND)
		facing_left.append(0)
		last_tile.append(at)
		step_day.append(world.day)
		_tile_next.append(-1)
	else:
		i = _free[-1]
		_free.resize(_free.size() - 1)
		town[i] = t
		tile[i] = at
		task[i] = Task.REST
		job[i] = Towns.Job.NONE
		target[i] = world.day
		carried[i] = 0.0
		busy[i] = 0
		tool[i] = 0
		kit[i] = 0
		house[i] = -1
		home[i] = -1
		last_child[i] = NO_CHILD
		sick[i] = 0
		sick_until[i] = 0
		immune[i] = 0
		pose[i] = Pose.STAND
		last_tile[i] = at
		step_day[i] = world.day
	male[i] = 1 if is_male else 0
	born[i] = birthday
	var people := world.towns.culture[t]
	names[i] = world.cultures.language(people).person_name(name_seed)
	# Each people has its own look, and a few of them look like their neighbours.
	var skin := int(world.cultures.seeds[people] % 3)
	if (name_seed & 7) == 0:
		skin = (skin + 1 + (name_seed >> 3 & 1)) % 3
	look[i] = (skin << 6) | (hash([world.world_seed, i, birthday]) & 63)
	facing_left[i] = look[i] & 1
	_link(i, at)
	world.towns.size[t] += 1
	if is_child(i, world.day):
		world.towns.children[t] += 1
	elif is_man(i, world.day):
		world.towns.men[t] += 1
	count += 1
	changed.append(i)
	return i


func remove(world: WorldData, i: int, cause: Death) -> void:
	if world.towns.leader[town[i]] == i:
		world.towns.late_leader[town[i]] = names[i]  # For the chronicle, when the next takes over.
		world.history.reign_over(world, town[i], world.day, History.DIED[cause])
		Tombs.died(world, town[i])  # Their house owes them a tomb, if it has none.
	_unlink(i, tile[i])
	_paths.erase(i)
	_routes.erase(i)
	if tool[i] > 0:
		world.towns.lose_tool(town[i], tool[i])  # Lost with them, and their shield and armour.
		tool[i] = 0
	if kit[i] & (KIT_SHIELD | KIT_ARMOUR):
		for held in _kit_held(i):
			world.towns.lose_tool(town[i], held)
	kit[i] = 0
	if sick[i] != 0:
		world.towns.sick_count[town[i]] -= 1
		sick[i] = 0
	world.towns.size[town[i]] -= 1
	if is_child(i, world.day):
		world.towns.children[town[i]] -= 1
	elif is_man(i, world.day):
		world.towns.men[town[i]] -= 1
	deaths[cause] += 1
	if cause == Death.KILLED:
		Leanings.feel(world, town[i], Leanings.Felt.KILLED)  # Their people's dead weigh on its ways.
	count -= 1
	town[i] = -1
	_free.append(i)
	changed.append(i)


## The tile a person of town `t` goes home to: the dwelling they live in, if it still
## stands, else the town's fire. A household whose home is outside the town's walls, and
## those are up (or it's besieged), flees inside them (Towns._wall_ring).
func home_tile(world: WorldData, i: int) -> int:
	var t := town[i]
	if t < 0:
		return tile[i]
	var towns := world.towns
	var at := home[i]
	if at >= 0 and Towns._is_dwelling(world.structure[at]):
		var ring := towns._wall_ring[t]
		if ring == 0 or towns.besieged[t] == 0 or PathFinder.distance(world, at, towns.home[t]) <= ring:
			return at
	return towns.home[t]


## Moves a person to another town (whose camp they then make for).
func change_town(world: WorldData, i: int, t: int) -> void:
	var town_before := town[i]
	var child := 1 if is_child(i, world.day) else 0
	var man := 1 if is_man(i, world.day) else 0
	world.towns.size[town[i]] -= 1
	world.towns.children[town[i]] -= child
	world.towns.men[town[i]] -= man
	town[i] = t
	world.towns.size[t] += 1
	world.towns.children[t] += child
	world.towns.men[t] += man
	home[i] = -1  # No home of their own in their new town yet (Towns._give_homes gives them one).
	if tool[i] > 0:
		world.towns.move_tool(town_before, t, tool[i])
	if kit[i] & (KIT_SHIELD | KIT_ARMOUR):
		for held in _kit_held(i):
			world.towns.move_tool(town_before, t, held)
	if sick[i] != 0:
		# Their sickness comes with them, and goes round their new town if none is.
		var towns := world.towns
		towns.sick_count[town_before] -= 1
		towns.sick_count[t] += 1
		if towns.disease[t] < 0:
			towns.disease[t] = sick[i] - 1
			towns.outbreak_began[t] = world.day
			towns.outbreak_dead[t] = 0


## Every member of a town. It looks at every person, so it's for things that happen
## seldom.
func members(t: int) -> PackedInt32Array:
	var found := PackedInt32Array()
	for i in town.size():
		if town[i] == t:
			found.append(i)
	return found


## Sends a town's people to its camp, as when it moves: they drop their work and go. Those
## away on a party, or aboard a ship, come back to it when they're done.
func send_to_camp(world: WorldData, t: int) -> void:
	for i in members(t):
		if Towns.is_party_job(job[i]) or task[i] == Task.ABOARD:
			continue
		task[i] = Task.MOVE
		target[i] = world.towns.home[t]
		busy[i] = 0


func is_child(i: int, day: int) -> bool:
	return day - born[i] < Humans.CHILD_YEARS * WorldData.DAYS_PER_YEAR


func is_elder(i: int, day: int) -> bool:
	return day - born[i] >= Humans.ELDER_YEARS * WorldData.DAYS_PER_YEAR


## Has someone setting out on a long trip go along the roads, by `way` (Roads.travel_route).
func follow(i: int, way: PackedInt32Array) -> void:
	if not way.is_empty():
		_routes[i] = way


## A grown man, not yet an elder: the ones who go raiding.
func is_man(i: int, day: int) -> bool:
	return male[i] == 1 and not is_child(i, day) and not is_elder(i, day)


## The people within `reach` steps of a tile.
@warning_ignore("integer_division")
func near(world: WorldData, center: int, reach: int) -> PackedInt32Array:
	var found := PackedInt32Array()
	if _tile_first.size() != world.terrain.size():
		return found
	var w := world.size.x
	var cy := center / w
	var cx := center - cy * w
	for y in range(maxi(cy - reach, 0), mini(cy + reach, world.size.y - 1) + 1):
		for x in range(maxi(cx - reach - 1, 0), mini(cx + reach + 1, w - 1) + 1):
			var at := y * w + x
			if PathFinder.distance(world, at, center) > reach:
				continue
			var i := _tile_first[at]
			while i >= 0:
				found.append(i)
				i = _tile_next[i]
	return found


## "Ilun, a woman of the Kavari, 24 · fishing · Ostra (band of 23) · well fed", for the HUD.
@warning_ignore("integer_division")
func describe(world: WorldData, i: int, day: int) -> String:
	var t := town[i]
	var towns := world.towns
	var age := day - born[i]
	var years := age / WorldData.DAYS_PER_YEAR
	var who: String
	if is_child(i, day):
		who = ("boy" if male[i] else "girl") if years >= 2 else "baby"
	elif is_elder(i, day):
		who = "old man" if male[i] else "old woman"
	else:
		who = "man" if male[i] else "woman"
	var age_text := "%d" % years if years >= 1 else "%d months" % (age / WorldData.DAYS_PER_MONTH)
	var doing := "at camp"
	var party := ""
	if job[i] == Towns.Job.WAR:
		party = world.armies.describe(world, i)
	elif job[i] == Towns.Job.CARAVAN:
		party = world.caravans.describe(world, i)
	elif Towns.is_party_job(job[i]):
		party = world.parties.describe(world, i)
	match task[i]:
		Task.GO:
			doing = party if not party.is_empty() else "off " + _work_name(world, i)
		Task.WORK:
			doing = party if not party.is_empty() else _work_name(world, i)
		Task.RETURN:
			doing = "heading home"
			if job[i] == Towns.Job.RAID:
				doing = "bringing home plunder" if carried[i] > 0.0 else "heading home from a raid"
			elif job[i] == Towns.Job.WAR:
				doing = "bringing home plunder" if carried[i] > 0.0 else "heading home from the war"
			elif job[i] == Towns.Job.TRADE:
				doing = "bringing home goods"
			elif job[i] == Towns.Job.FARM and carried[i] > 0.0:
				doing = "bringing in the harvest"
			elif job[i] == Towns.Job.SAIL and carried[i] > 0.0:
				doing = "bringing home the catch"
			elif job[i] == Towns.Job.TAME and target[i] <= -2 and -2 - target[i] < world.wildlife.slot_count() \
					and world.wildlife.species[-2 - target[i]] != Species.NONE:
				var led := -2 - target[i]
				var kind := world.wildlife.species[led]
				var animal: String = Species.FEMALE_NAMES[kind]
				if world.wildlife.is_young(led, day):
					animal = Species.YOUNG_NAMES[kind]
				elif world.wildlife.male[led]:
					animal = Species.MALE_NAMES[kind]
				doing = "leading a %s home" % animal
			elif carried[i] > 0.0 and job[i] == Towns.Job.MINE:
				doing = "bringing home %s ore" % WorldData.ORE_NAMES[(kit[i] >> KIT_ORE_SHIFT) & KIT_ORE_BITS]
			elif carried[i] > 0.0:
				doing = "bringing home " + ["food", "firewood", "stones", "clay", "charcoal"][[Towns.Job.WOOD,
						Towns.Job.STONE, Towns.Job.CLAY, Towns.Job.CHARCOAL].find(job[i]) + 1]
		Task.HUNT:
			var quarry := target[i]
			var wildlife := world.wildlife
			var kind := wildlife.species[quarry] if quarry >= 0 and quarry < wildlife.slot_count() else Species.NONE
			if job[i] == Towns.Job.TAME:
				kind = towns.taming(t) if kind == Species.NONE else kind
				doing = "taming " + (Species.PLURALS[kind] if kind != Species.NONE else "animals")
			else:
				doing = "hunting " + (Species.NAMES[kind] if kind != Species.NONE else "game")
		Task.MOVE:
			doing = "making for camp"
		Task.ABOARD:
			doing = world.ships.describe(i)
		Task.STORE:
			doing = "taking the harvest to the barn" if carried[i] > 0.0 else "going back to the harvest"
	var boat := boat_of(world, i)
	if boat != Items.NONE and is_on_water(world, i):
		doing += " in a canoe" if boat == Items.Kind.CANOE else " on a raft"
	if sick[i] != 0:
		doing = "sick with %s%s" % [Diseases.NAMES[sick[i] - 1], "" if task[i] == Task.REST else ", " + doing]
	if towns.leader[t] == i:
		match Leaders.rule(towns, t):
			Leaders.Rule.CHIEF:
				who += ", chief of " + towns.town_name[t]
			Leaders.Rule.COUNCIL:
				who += ", who speaks for the council"
			_:
				who += ", who leads " + towns.town_name[t]
	elif towns.shaman[t] == i:
		who += ", the %s" % ("priest" if towns.knows(t, Knowledge.Tech.PRIESTS) else "shaman")
	var fed := "well fed" if towns.ration[t] >= 0.9 else ("hungry" if towns.ration[t] >= 0.6 else "starving")
	return "%s, a %s of the %s, %s · %s · %s (band of %d) · %s" % [names[i], who,
			world.cultures.people_name(towns.culture[t]), age_text, doing, towns.town_name[t], towns.size[t], fed]


## Whether someone is out on the water (wading, or in a boat).
func is_on_water(world: WorldData, i: int) -> bool:
	var ground := world.terrain[tile[i]]
	return ground == WorldData.Terrain.SHALLOW_WATER or ground == WorldData.Terrain.DEEP_WATER


## What someone's work is called: "fishing", "reaping wheat", "making a hoe".
func _work_name(world: WorldData, i: int) -> String:
	match job[i]:
		Towns.Job.FARM:
			var field := target[i]
			if field >= 0 and world.food[field] >= WorldSimulation.TRACE and Plants.IS_FOOD[world.vegetation[field]] == 1:
				return "reaping " + Plants.FOOD[world.vegetation[field]].name
			return "sowing"
		Towns.Job.CRAFT:
			var t := town[i]
			var kind := world.towns.craft_kind[t]
			if kind == Towns.NO_TOOL:
				return "making tools"
			if world.towns.craft_metal[t]:
				return "forging %s %s" % [Items.METALS[world.towns.metal_grade(t)], Items.NAMES[kind]]
			return "making " + Items.amount(kind, 1)
		Towns.Job.MINE:
			var ore := world.ore[target[i]] if target[i] >= 0 and target[i] < world.ore.size() else 0
			return "mining " + (WorldData.ORE_NAMES[ore] + " ore" if ore > 0 else "ore")
		Towns.Job.SHOP:
			return Artisans.work_name(world, target[i])
	return Towns.JOB_NAMES[job[i]]


# --- The day -----------------------------------------------------------------------------------

## The people's part of a day, from `from` to `to` (shares of it), so a day's work can be
## spread over several frames. It starts with the towns' day (Towns.start_day) and a
## thirtieth of the people's monthly checks; then the people whose turn it is take it, in
## two passes. In the first, all at once, everyone idling about camp or walking somewhere
## does so, in order (natively, where the core is built: see _walk_all). In the second,
## spread over the rest of the people's part of the day, the others, whose turns take a
## decision (asking for work, working, hunting, coming home, falling sick), take theirs, in
## order. Either way the day unfolds the same, however it's split up.
##
## A world loaded part way through the people's part of its day takes the first pass again
## for those who hadn't yet had their turn when it was saved.
func advance_part(world: WorldData, from: float, to: float) -> void:
	if to <= from or town.is_empty():
		return
	var day := world.day
	if from == 0.0:
		world.towns.start_day(world, day)
		_monthly_checks(world, day)
	if _deciding_day != day:
		var first := day % Humans.TURN_DAYS
		var turns := maxi(ceili(float(town.size() - first) / Humans.TURN_DAYS), 0)
		_deciding = _walk_all(world, day, first, int(turns * from), turns)
		_decided = 0
		_deciding_day = day
	var end := _deciding.size() if to >= 1.0 else int(_deciding.size() * to)
	while _decided < end:
		var i := _deciding[_decided]
		_decided += 1
		if town[i] >= 0:
			_turn(world, i, town[i], day)


## The first pass over the people whose turn it is today (the `from`th to the `to`th of
## them, every Humans.TURN_DAYS from `first`): everyone idling about camp or walking
## somewhere does so (_walks). Returns the rest, whose turns take a decision, in order. The
## native core does the same as _walks, if it's built.
func _walk_all(world: WorldData, day: int, first: int, from: int, to: int) -> PackedInt32Array:
	if _core != null:
		return _walk_all_natively(world, day, first, from, to)
	var deciding := PackedInt32Array()
	for k in range(from, to):
		var i := first + k * Humans.TURN_DAYS
		if town[i] >= 0 and not _walks(world, i, town[i], day):
			deciding.append(i)
	return deciding


## A turn that takes no decision, as _turn would take it: idling about camp, or walking to
## work, home or a new camp. Returns false, having done nothing, if their turn takes one.
func _walks(world: WorldData, i: int, t: int, day: int) -> bool:
	if sick[i] != 0 or world.towns.sick_count[t] > 0:
		return false
	match task[i]:
		Task.REST:
			if _ready_for_work(world, i, t, day):
				return false
			_idle(world, i, t, day)
		Task.GO:
			_go(world, i, day)
		Task.RETURN:
			var at := home_tile(world, i)
			if job[i] == Towns.Job.TAME or PathFinder.distance(world, tile[i], at) <= 1:
				return false
			if not _step_to(world, i, at, Roads.walk(world, tile[i]), day):
				_place(world, i, at)
		Task.MOVE:
			if PathFinder.distance(world, tile[i], target[i]) <= 1:
				return false
			_move(world, i, day)
		_:
			return false
	return true


## The first pass, by the native core: it walks the people as _walks does, with the arrays
## it changes handed back.
func _walk_all_natively(world: WorldData, day: int, first: int, from: int, to: int) -> PackedInt32Array:
	var towns := world.towns
	var done: Dictionary = _core.call(&"walk_people", {
		"day": day, "first": first, "from": from, "to": to, "width": world.size.x, "seed": world.world_seed,
		"town": town, "task": task, "target": target, "tile": tile, "last_tile": last_tile, "step_day": step_day,
		"pose": pose, "facing_left": facing_left, "busy": busy, "born": born, "sick": sick, "job": job,
		"tool": tool, "tile_first": _tile_first, "tile_next": _tile_next, "paths": _paths, "routes": _routes,
		"home": towns.home, "sick_count": towns.sick_count, "shaman": towns.shaman, "leader": towns.leader,
		"known": towns.known, "items": towns.items, "people_home": home, "wall_ring": towns._wall_ring,
		"besieged": towns.besieged,
		"terrain": world.terrain, "structure": world.structure, "neighbours": world.neighbour_table, "roads": world.roads,
		"bridges": world.bridges,
	})
	task = done.task
	target = done.target
	tile = done.tile
	last_tile = done.last_tile
	step_day = done.step_day
	pose = done.pose
	facing_left = done.facing_left
	busy = done.busy
	_tile_first = done.tile_first
	_tile_next = done.tile_next
	changed.append_array(done.changed)
	return done.deciding


func _turn(world: WorldData, i: int, t: int, day: int) -> void:
	if sick[i] != 0 or world.towns.sick_count[t] > 0:
		if Diseases.turn(world, i, t, day):
			return  # They died of it.
		if sick[i] != 0 and task[i] == Task.REST:
			_set_pose(i, Pose.SIT)  # Lying sick by the fire.
			return
	match task[i]:
		Task.REST:
			_rest(world, i, t, day)
		Task.GO:
			_go(world, i, day)
		Task.WORK:
			_work(world, i, t, day)
		Task.RETURN:
			_return(world, i, t, day)
		Task.HUNT:
			_hunt(world, i, t, day)
		Task.MOVE:
			if PathFinder.distance(world, tile[i], target[i]) <= 1:
				task[i] = Task.RETURN
				_return(world, i, t, day)
			else:
				_move(world, i, day)
		Task.ABOARD:
			pass  # The ship takes them where it goes (Ships), and puts them ashore.
		Task.STORE:
			_store(world, i, t, day)


## Someone going aboard a ship (Ships), or aboard one as it sails on: they're where it is,
## and not drawn (the ship is).
func go_aboard(world: WorldData, i: int, at: int, day: int) -> void:
	if task[i] != Task.ABOARD:
		task[i] = Task.ABOARD
		pose[i] = Pose.SIT
		_paths.erase(i)
		_routes.erase(i)
		changed.append(i)
	if tile[i] != at:
		_unlink(i, tile[i])
		_link(i, at)
		last_tile[i] = at
		tile[i] = at
		step_day[i] = day


## Someone put ashore from a ship at its dock (`at`), carrying home their `share` of its
## catch.
func go_ashore(world: WorldData, i: int, at: int, share: float, day: int) -> void:
	_place(world, i, at)
	step_day[i] = day
	job[i] = Towns.Job.SAIL
	carried[i] = share
	task[i] = Task.RETURN
	target[i] = home_tile(world, i)
	busy[i] = 0
	pose[i] = Pose.STAND


## On their way to work: there, they set to it; with no way there, they head home.
func _go(world: WorldData, i: int, day: int) -> void:
	if not _step_to(world, i, target[i], Roads.walk(world, tile[i]), day,
			PARTY_PATH_BUDGET if Towns.is_party_job(job[i]) else PATH_BUDGET):
		_head_home(world, i)
	elif tile[i] == target[i]:
		task[i] = Task.WORK
		busy[i] = 0


## On their way to their town's new camp.
func _move(world: WorldData, i: int, day: int) -> void:
	if not _step_to(world, i, target[i], Roads.walk(world, tile[i]), day):
		_place(world, i, target[i])  # They find their way there all the same.


## Whether someone at camp is rested, of an age to work, and not too important for it, so
## asks their town for work.
func _ready_for_work(world: WorldData, i: int, t: int, day: int) -> bool:
	var age := day - born[i]
	return day >= target[i] and age >= Humans.WORK_YEARS * WorldData.DAYS_PER_YEAR \
			and age < Humans.ELDER_YEARS * WorldData.DAYS_PER_YEAR and not world.towns.is_dignitary(t, i)


## At camp: a rested grown-up asks the town for work; everyone else sits by the fire or
## wanders about the camp.
func _rest(world: WorldData, i: int, t: int, day: int) -> void:
	if _ready_for_work(world, i, t, day):
		var work := world.towns.find_work(world, t, i, day, day - born[i] < Humans.CHILD_YEARS * WorldData.DAYS_PER_YEAR)
		if work.x != Towns.Job.NONE:
			job[i] = work.x
			target[i] = work.y
			busy[i] = 0
			task[i] = Task.HUNT if work.x == Towns.Job.HUNT or work.x == Towns.Job.TAME else Task.GO
			if work.x == Towns.Job.GUARD:
				arm(world, i, t)  # On watch, armed.
			else:
				_take_tool(world, i, t)
			return
		target[i] = day + 2 * Humans.TURN_DAYS  # Nothing worth doing: rest a while.
	_idle(world, i, t, day)


## Someone with nothing to do: now and then they get up and wander about their home, or sit
## down by its fire, or stand. (At camp, without a home of their own yet, they stay by the
## town's fire: home_tile.)
func _idle(world: WorldData, i: int, t: int, day: int) -> void:
	if (i + day) % 3 != 0:
		return  # Only now and then does anyone at camp get up and move about.
	var at := home_tile(world, i)
	var roll := Towns._roll(world, i, day, _Roll.IDLE)
	if PathFinder.distance(world, tile[i], at) > 1:
		_step_to(world, i, at, Roads.walk(world, tile[i]), day)
	elif roll < 0.15:
		var next := world.neighbour_table[at * 6 + int(roll * 40.0) % 6]
		if next >= 0 and Humans.can_walk(world.terrain[next]) and world.terrain[next] != WorldData.Terrain.SHALLOW_WATER:
			_walk(world, i, next, day)
	else:
		_set_pose(i, Pose.SIT if roll > 0.5 else Pose.STAND)


## A day's work where they stand. Once they can carry no more, the place is bare, or
## they've been out LONGEST_TRIP days, they head home; when the place is bare but they could
## carry more, they move on to the richest tile next to it first.
func _work(world: WorldData, i: int, t: int, day: int) -> void:
	var here := tile[i]
	var towns := world.towns
	if Towns.is_party_job(job[i]):
		# On a party: wait for the rest of it (Parties does its business). Raiders brandish
		# their spears. Soldiers stay at their posts as long as their army needs them
		# (Armies).
		var soldier := job[i] == Towns.Job.WAR
		_set_pose(i, Pose.WORK if job[i] == Towns.Job.RAID or (soldier and (day + i) % 4 == 0) else Pose.STAND)
		busy[i] = mini(busy[i] + 1, 255)
		if busy[i] >= (LONGEST_SERVICE if soldier else LONGEST_WAIT):
			_head_home(world, i)
		return
	if job[i] == Towns.Job.GUARD:
		# On the walls: on watch for a few turns, or manning them under siege until it's over.
		if busy[i] == 0:
			changed.append(i)  # Now drawn up on the wall.
		busy[i] = mini(busy[i] + 1, 255)
		_set_pose(i, Pose.WORK if (day + i) % 5 == 0 else Pose.STAND)
		if not towns.besieged[t] and busy[i] > Humans.WATCH_TURNS:
			_head_home(world, i)
		return
	if job[i] == Towns.Job.ROAD:
		# A turn's work on the town's road, then on along it to the next tile, until it's laid
		# or they've been out LONGEST_TRIP turns.
		_set_pose(i, Pose.WORK)
		busy[i] += 1
		var next := world.road_works.work_on(world, t, here, Humans.TURN_DAYS)
		if next < 0 or busy[i] >= LONGEST_TRIP:
			_head_home(world, i)
		elif next != here:
			target[i] = next
			task[i] = Task.GO
		return
	if job[i] == Towns.Job.BUILD:
		# A turn's work on the town's building, until it's up.
		_set_pose(i, Pose.WORK)
		busy[i] += 1
		if not towns.build(world, t, here, Humans.TURN_DAYS, day) or busy[i] >= LONGEST_TRIP:
			_head_home(world, i)
		return
	if job[i] == Towns.Job.PLANT:
		# A turn's planting: saplings on the open ground here (if it's still open), then on
		# to the open ground beside it, for up to LONGEST_TRIP turns.
		_set_pose(i, Pose.WORK)
		WorldSimulation.plant_trees(world, here)
		busy[i] += 1
		var next := towns.next_planting(world, t, here, day) if busy[i] < LONGEST_TRIP else -1
		if next < 0:
			_head_home(world, i)
		else:
			target[i] = next
			task[i] = Task.GO
		return
	if job[i] == Towns.Job.CHARCOAL:
		# Charcoal burning: the wood cut and stacked under turf in a clamp, tended as it
		# smoulders for Humans.CLAMP_TURNS turns, then opened and the charcoal carried home.
		_set_pose(i, Pose.WORK)
		if busy[i] == 0:
			var cut := WorldSimulation.take_wood(world, world.cell_of(here), Humans.CLAMP_WOOD, true)
			carried[i] = cut / Humans.CHARCOAL_WOOD
			if cut > 0.0:
				towns.light_clamp(world, here)
		busy[i] += 1
		if busy[i] > Humans.CLAMP_TURNS or carried[i] <= 0.0:
			towns.put_out_clamp(world, here)
			_head_home(world, i)
		return
	if job[i] == Towns.Job.SAIL:
		# At the dock: aboard the ship that wants hands, or home if none does any more.
		if not world.ships.board(world, i, t, day):
			_head_home(world, i)
		return
	if job[i] == Towns.Job.INN:
		# A shift at the inn: serving, brewing and keeping the fire.
		_set_pose(i, Pose.WORK)
		busy[i] += 1
		if busy[i] >= Humans.INN_TURNS:
			_head_home(world, i)
		return
	if job[i] == Towns.Job.SHOP:
		# A shift at a workshop: its goods made at the end of it (Artisans).
		_set_pose(i, Pose.WORK)
		busy[i] += 1
		if busy[i] >= Artisans.SHIFT_TURNS:
			Artisans.work(world, t, here, day)
			_head_home(world, i)
		return
	if job[i] == Towns.Job.CRAFT:
		# A turn's work on the tool the town is making, faster at a workshop, and faster again
		# at a smithy with a hammer mill.
		_set_pose(i, Pose.WORK)
		busy[i] += 1
		var trade := Artisans.trade_of(world.structure[here])
		var days := Humans.TURN_DAYS * (Artisans.WORKSHOP_CRAFT if trade >= 0 else 1.0) \
				* (Industry.HAMMER_CRAFT if trade == Artisans.Trade.SMITH and Industry.has_mill_for(towns, t, trade) else 1.0)
		if not towns.craft(world, t, days, day) or busy[i] >= LONGEST_TRIP:
			_head_home(world, i)
		return
	if job[i] == Towns.Job.FARM:
		_farm(world, i, t, day)
		return
	var got := 0.0
	var load := _load(world, i)
	var want := minf(load - carried[i], Humans.GATHER_PER_TURN * (Knowledge.BASKET_LOAD
			if _has(i, Items.Kind.BASKET) else 1.0))
	match job[i]:
		Towns.Job.GATHER:
			var units := WorldSimulation.take_food(world, world.cell_of(here), want / Humans.WILD_FOOD_DAYS)
			got = units * Humans.WILD_FOOD_DAYS
			var plants := world.vegetation[here]
			if plants == WorldData.Vegetation.WHEAT or plants == WorldData.Vegetation.BEANS:
				got *= towns.grinding(t)
		Towns.Job.FORAGE:
			# A turn's foraging covers the tile and the ground around it.
			got = _take_forage(world, here, want, day)
			for k in range(here * 6, here * 6 + 6):
				var next := world.neighbour_table[k]
				if got >= want:
					break
				if next >= 0:
					got += _take_forage(world, next, want - got, day)
		Towns.Job.FISH:
			# Fishing tools catch more for the fish they take from the water, and so does a faith
			# that holds the waters sacred.
			var catch := Items.CATCH[Items.kind_of(tool[i])] if tool[i] > 0 else 1.0
			if Faiths.holds(world, t, Faiths.Tenet.WATERS):
				catch *= Faiths.BLESSED
			var taken := _take_fish(world, here, want / catch, day)
			if taken * catch < want:
				taken += _take_fish(world, here, want / catch - taken, day)
			got = taken * catch
		Towns.Job.WOOD:
			if towns.is_felling(t):
				# Felling, down to the stumps: beyond a town's fields (and anywhere round a band's
				# camp), woods are coppiced, and the stumps sprout again; nearer, they're cleared,
				# making room for fields.
				got = WorldSimulation.take_wood(world, world.cell_of(here), want, towns.settled[t] == 0
						or PathFinder.distance(world, here, towns.home[t]) > towns.field_far(t))
			else:
				got = minf(want, deadwood(world, here))
				world.wood[here] -= got
		Towns.Job.STONE:
			got = Humans.STONE_LOAD  # Stony ground never runs out of stones.
		Towns.Job.CLAY:
			got = Humans.CLAY_LOAD
		Towns.Job.MINE:
			got = _dig_ore(world, i, here, minf(load - carried[i], Humans.MINE_PER_TURN))
	carried[i] += got
	busy[i] += 1
	_set_pose(i, Pose.WORK)
	if carried[i] >= load - 0.5 or busy[i] >= LONGEST_TRIP:
		_head_home(world, i)
	elif got < want * 0.5:
		var next := _richer_neighbour(world, i, here, day)
		if next >= 0:
			_walk(world, i, next, day)
		elif carried[i] > 0.0 or got <= 0.0:
			_head_home(world, i)


func _return(world: WorldData, i: int, t: int, day: int) -> void:
	var at := home_tile(world, i)  # Home to their own dwelling, if they have one (People.home_tile).
	if PathFinder.distance(world, tile[i], at) <= 1:
		match job[i]:
			Towns.Job.WOOD:
				world.towns.wood[t] += carried[i]
			Towns.Job.CHARCOAL:
				world.towns.charcoal[t] += carried[i]
			Towns.Job.STONE:
				world.towns.stone[t] += carried[i]
			Towns.Job.CLAY:
				world.towns.clay[t] += carried[i]
			Towns.Job.MINE:
				world.towns.smelt(t, (kit[i] >> KIT_ORE_SHIFT) & KIT_ORE_BITS, carried[i])
				kit[i] &= ~(KIT_ORE_BITS << KIT_ORE_SHIFT)
			_:
				world.towns.food[t] += carried[i]
				world.towns.render(t, job[i], carried[i])  # Oil from the fish, tallow from the game.
		# Every trip teaches the town a little (Knowledge), even a hunt that came to nothing,
		# and its makers of the arms they took (Arms).
		if job[i] != Towns.Job.NONE:
			world.towns.learn_by_doing(world, t, job[i], day)
			if tool[i] > 0:
				Arms.practise(world, t, Items.kind_of(tool[i]), Arms.USE, day)
			if kit[i] & KIT_SHIELD:
				Arms.practise(world, t, Items.Kind.SHIELD, Arms.USE, day)
			if kit[i] & KIT_ARMOUR:
				Arms.practise(world, t, Items.Kind.ARMOUR, Arms.USE, day)
		if tool[i] > 0:
			world.towns.return_tool(world, t, tool[i], i, day)
			tool[i] = 0
		if kit[i] & (KIT_SHIELD | KIT_ARMOUR):
			for held in _kit_held(i):
				world.towns.return_tool(world, t, held, i, day)
			kit[i] &= ~(KIT_SHIELD | KIT_ARMOUR | KIT_METAL_ARMOUR)
		carried[i] = 0.0
		job[i] = Towns.Job.NONE
		task[i] = Task.REST
		target[i] = day + 1
		_set_pose(i, Pose.SIT)
	elif not _step_to(world, i, at, Roads.walk(world, tile[i]), day, PARTY_PATH_BUDGET if job[i] == Towns.Job.TAME else PATH_BUDGET):
		# No way home they can see (their band moved camp far round a lake, say): they
		# find their way back all the same.
		_place(world, i, at)
	if job[i] == Towns.Job.TAME and target[i] <= -2:
		world.wildlife.lead(world, -2 - target[i], t, tile[i], day)  # The animal they caught.


## A hunter's day: tracking the group of animals it was sent after until it's close, then
## running down one of them and trying to bring it down. Someone out to catch an animal
## (Job.TAME) goes on an expedition: only their tries count against their time, they don't
## scare the game, they pick out one of the sex the town wants, and they lead it home alive.
func _hunt(world: WorldData, i: int, t: int, day: int) -> void:
	var wildlife := world.wildlife
	var here := tile[i]
	var taming := job[i] == Towns.Job.TAME
	var budget := PARTY_PATH_BUDGET if taming else PATH_BUDGET
	if not taming:
		busy[i] += 1
	if busy[i] > (LONGEST_HUNT * 2 if taming else LONGEST_HUNT) or PathFinder.distance(world, here,
			world.towns.home[t]) > (Humans.TAME_SEARCH + Humans.HUNT_RANGE if taming else Humans.HUNT_RANGE * 2):
		_head_home(world, i)
		return
	if not taming:
		wildlife.scare(world, here, day)
	var quarry := target[i]
	if quarry < 0:
		# Tracking a group: close in, then pick out the weakest of it.
		var group := -1 - quarry
		var there := wildlife.group_position(group) if group < wildlife.herd_species.size() \
				and wildlife.herd_species[group] != Species.NONE else -1
		if there < 0:
			_head_home(world, i)
			return
		if PathFinder.distance(world, here, there) > 3:
			if not _step_to(world, i, there, Humans.RUN, day, budget):
				_head_home(world, i)
			return
		var best := -1
		var best_score := 0.0
		var sex := world.towns.taming_sex(t) if taming else 2
		for animal in wildlife.animals_near(world, world.cell_of(here), 4):
			if wildlife.herd[animal] != group:
				continue
			var score := wildlife.weakness(animal, day) * (2.0 if wildlife.male[animal] == sex else 1.0)
			if score > best_score:
				best_score = score
				best = animal
		if best < 0:
			_head_home(world, i)
			return
		target[i] = best
		quarry = best
	if quarry >= wildlife.slot_count() or wildlife.species[quarry] == Species.NONE or wildlife.owner_of(quarry) >= 0:
		_head_home(world, i)  # It died, or someone has it now.
		return
	var kind := wildlife.species[quarry]
	var towns := world.towns
	var bows := _has(i, Items.Kind.BOW) and not taming
	var spear := Knowledge.SPEAR_HUNTING * _metal_bonus(world, i) if bows or _has(i, Items.Kind.SPEAR) else 1.0
	if PathFinder.distance(world, here, wildlife.tile[quarry]) > (2 if bows else 1):
		if not _step_to(world, i, wildlife.tile[quarry], Humans.RUN, day, budget):
			_head_home(world, i)
		return
	_set_pose(i, Pose.WORK)
	if taming:
		busy[i] += 1
		if Towns._roll(world, i, day, _Roll.ATTACK) < Humans.TAME_SUCCESS[kind] * wildlife.weakness(quarry, day):
			towns.tamed(world, t, quarry, day)
			_head_home(world, i)
			target[i] = -2 - quarry  # They lead it home.
		return
	var made := Arms.handling_factor(Arms.quality(towns, t, Items.Kind.BOW)) if bows \
			else (Arms.handling_factor(Arms.quality(towns, t, Items.Kind.SPEAR)) if _has(i, Items.Kind.SPEAR) else 1.0)
	var odds := Humans.HUNT_SUCCESS[kind] * wildlife.weakness(quarry, day) \
			* spear * made \
			* (Knowledge.BOW_HUNTING if bows else 1.0) \
			* (Faiths.BLESSED if Faiths.holds(world, t, Faiths.Tenet.HUNT) else 1.0)
	if Towns._roll(world, i, day, _Roll.ATTACK) < odds:
		carried[i] = Humans.MEAT_DAYS[kind] * (0.5 if wildlife.is_young(quarry, day) else 1.0)
		wildlife.kill(world, quarry)
		_head_home(world, i)


func _head_home(world: WorldData, i: int) -> void:
	task[i] = Task.RETURN
	target[i] = home_tile(world, i)  # Home to their own dwelling, if they have one.


## What a worker can carry home from their job: firewood, stone, clay, food or a harvest,
## more with a basket or an axe.
func _load(world: WorldData, i: int) -> float:
	match job[i]:
		Towns.Job.WOOD:
			return Humans.WOOD_LOAD * (Knowledge.AXE_CUT * _metal_bonus(world, i) if _has(i, Items.Kind.AXE) else 1.0) \
					* (Humans.CART if world.towns.has_carts(town[i]) else 1.0)
		Towns.Job.STONE:
			return Humans.STONE_LOAD
		Towns.Job.CLAY:
			return Humans.CLAY_LOAD
		Towns.Job.MINE:
			return Humans.ORE_LOAD
		Towns.Job.FARM:
			return Humans.HARVEST_LOAD
	return Humans.LOAD * (Knowledge.BASKET_LOAD if _has(i, Items.Kind.BASKET) else 1.0)


## Whether someone took a tool of this kind for their trip. (Items.kind_of, without the call:
## this runs several times a turn.)
func _has(i: int, kind: int) -> bool:
	return (tool[i] & 127) == kind + 1


## How much better the tool someone holds works for being metal (Items.METAL_BONUS, by the
## best metal their town works), or 1.
func _metal_bonus(world: WorldData, i: int) -> float:
	if tool[i] & Items.METAL_BIT == 0:
		return 1.0
	return Items.METAL_BONUS[world.towns.metal_grade(town[i])]


## The war gear someone carries besides their weapon, as held tools (see Towns.lend_tool):
## a shield, and armour.
func _kit_held(i: int) -> PackedInt32Array:
	var held := PackedInt32Array()
	if kit[i] & KIT_SHIELD:
		held.append(Items.Kind.SHIELD + 1)
	if kit[i] & KIT_ARMOUR:
		held.append(Items.Kind.ARMOUR + 1 + (Items.METAL_BIT if kit[i] & KIT_METAL_ARMOUR else 0))
	return held


## Arms someone for a raid from their town's stock (see Towns.lend_tool): the weapon free
## that does the most damage as their town makes it (Arms.weapon_damage: a sword, a spear or
## a bow, metal first; so a town whose bows are better made than its spears sends archers),
## a shield and armour, as there are. Whatever tool they held from their work goes back first.
func arm(world: WorldData, i: int, t: int) -> void:
	var towns := world.towns
	if tool[i] > 0:
		towns.put_back(t, tool[i])
		tool[i] = 0
	var best := -1
	var best_damage := 0.0
	for kind: int in Arms.WEAPONS:
		var k := t * Items.Kind.size() + kind
		if towns.in_use[k] >= towns.items[k]:
			continue  # None free.
		var damage := Arms.weapon_damage(towns, t, kind, towns.metal_in_use[k] < towns.metal_items[k])
		if damage > best_damage:
			best_damage = damage
			best = kind
	if best >= 0:
		tool[i] = towns.lend_tool(t, best)
	if towns.lend_tool(t, Items.Kind.SHIELD) != 0:
		kit[i] |= KIT_SHIELD
	var armour := towns.lend_tool(t, Items.Kind.ARMOUR)
	if armour != 0:
		kit[i] |= KIT_ARMOUR | (KIT_METAL_ARMOUR if Items.is_metal(armour) else 0)
	changed.append(i)


## Digs up to `want` loads of ore from a tile, and returns how many. A tile whose ore runs
## out is bare from then on.
func _dig_ore(world: WorldData, i: int, here: int, want: float) -> float:
	var ore := world.ore[here]
	if ore == WorldData.Ore.NONE:
		return 0.0
	var dug := mini(int(want), world.ore_left[here])
	world.ore_left[here] -= dug
	if world.ore_left[here] == 0:
		world.ore[here] = WorldData.Ore.NONE
		world.changed_tiles.append(here)
	kit[i] = (kit[i] & ~(KIT_ORE_BITS << KIT_ORE_SHIFT)) | (ore << KIT_ORE_SHIFT)
	return float(dug)


## The boat someone crosses the water in: the one they carry, or the best of their town's
## boats for someone it's ferrying to a new camp. Items.NONE if they go on foot.
func boat_of(world: WorldData, i: int) -> int:
	var carried := Items.kind_of(tool[i])
	if carried == Items.Kind.CANOE or carried == Items.Kind.RAFT:
		return carried
	if task[i] == Task.MOVE:
		return world.towns.best_boat(town[i])
	return Items.NONE


## Where someone can go, as bits of WorldData.Terrain: on foot (Humans.ACCESS), or with a
## boat across deep water too (Humans.BOAT_ACCESS).
func access_of(world: WorldData, i: int) -> int:
	return Humans.BOAT_ACCESS if boat_of(world, i) != Items.NONE else Humans.ACCESS


## Takes the best boat free in town `t`'s stock for a trip over the water (a party's),
## putting back whatever else they carried. Returns whether they have a boat.
func take_boat(world: WorldData, i: int, t: int) -> bool:
	var carried := Items.kind_of(tool[i])
	if carried in Items.BOATS:
		return true
	if carried >= 0:
		world.towns.put_back(t, tool[i])
		tool[i] = 0
	for kind in Items.BOATS:
		var held := world.towns.lend_tool(t, kind)
		if held != 0:
			tool[i] = held
			return true
	return false


## Takes the tool someone's job wants from their town's stock, if one is free: a bow (or
## else a spear) to hunt, the best fishing tool to fish (a spear at worst), a basket to
## gather or forage, an axe for wood, and for farm work a sickle to reap, or to sow a plough
## (with an ox to pull it), a hoe or a digging stick.
func _take_tool(world: WorldData, i: int, t: int) -> void:
	var towns := world.towns
	var wanted: Array[int] = NO_TOOLS
	match job[i]:
		Towns.Job.HUNT:
			wanted = HUNTING_TOOLS
		Towns.Job.FISH:
			wanted = FISHING_TOOLS
		Towns.Job.GATHER, Towns.Job.FORAGE:
			wanted = GATHERING_TOOLS
		Towns.Job.WOOD:
			wanted = WOOD_TOOLS
		Towns.Job.FARM:
			if target[i] >= 0 and world.food[target[i]] >= WorldSimulation.TRACE:
				wanted = REAPING_TOOLS
			else:
				wanted = PLOUGHING_TOOLS if towns.has_free_ox(t) else SOWING_TOOLS
	for kind in wanted:
		var held := towns.lend_tool(t, kind)
		if held != 0:
			tool[i] = held
			return


## A turn of farm work. On a ripe crop: reaping it (faster with a sickle), carrying the
## harvest off once laden or the field is bare (moving on to a ripe field beside it
## first): to a barn, if there's one nearer than the fire (_carry_harvest), else home.
## Otherwise sowing the field, and with a digging stick, a hoe or a plough the fields or new
## ground beside it too.
func _farm(world: WorldData, i: int, t: int, day: int) -> void:
	var here := tile[i]
	var towns := world.towns
	busy[i] += 1
	_set_pose(i, Pose.WORK)
	if Towns.has_ripe_crop(world, here):
		var load := _load(world, i)
		var want := minf(load - carried[i], Humans.REAP_PER_TURN * (Knowledge.SICKLE_REAPS * _metal_bonus(world, i)
				if _has(i, Items.Kind.SICKLE) else 1.0))
		var crop := world.vegetation[here]
		var units := WorldSimulation.reap(world, world.cell_of(here), want / Humans.HARVEST_FOOD_DAYS)
		carried[i] += units * Humans.HARVEST_FOOD_DAYS * (1.0 if crop == WorldData.Vegetation.VEGETABLES
				else towns.grinding(t)) * (Faiths.BLESSED if Faiths.holds(world, t, Faiths.Tenet.HARVEST) else 1.0)
		if carried[i] >= load - 0.5 or busy[i] >= LONGEST_TRIP:
			_carry_harvest(world, i, t)
		elif world.food[here] < WorldSimulation.TRACE:
			for k in range(here * 6, here * 6 + 6):
				var next := world.neighbour_table[k]
				if next >= 0 and Towns.has_ripe_crop(world, next):
					_walk(world, i, next, day)
					return
			_carry_harvest(world, i, t)
		return
	# Sowing.
	var sows := 1
	if _has(i, Items.Kind.PLOUGH):
		sows = roundi(Knowledge.PLOUGH_SOWS * _metal_bonus(world, i))
	elif _has(i, Items.Kind.HOE):
		sows = roundi(Knowledge.HOE_SOWS * _metal_bonus(world, i))
	elif _has(i, Items.Kind.DIGGING_STICK):
		sows = Knowledge.STICK_SOWS
	sows = mini(sows, towns.fields_to_sow(world, t))  # No more than the town wants sown.
	var sown := 1 if towns.sow(world, t, here) else 0
	if sown > 0 and sows > 1:
		var home := towns.home[t]
		for k in range(here * 6, here * 6 + 6):
			var next := world.neighbour_table[k]
			if sown >= sows or next < 0 or PathFinder.distance(world, next, home) < towns.field_near(t):
				continue
			var fallow := world.terrain[next] == WorldData.Terrain.FARMLAND \
					and world.vegetation[next] == WorldData.Vegetation.NONE
			# Fallow fields, or new ground while the town wants more fields.
			if (fallow or (towns.wants_new_fields(t) and Towns.sowable(world, next))) and towns.sow(world, t, next):
				sown += 1
	_head_home(world, i)


## A reaper with a harvest takes it to the nearest barn of their town, if there's one nearer
## than its fire that they can get to (Towns.barn_near), and goes back to reaping from there
## (_store); otherwise they take it home.
func _carry_harvest(world: WorldData, i: int, t: int) -> void:
	var barn := world.towns.barn_near(world, t, tile[i]) if carried[i] > 0.0 else -1
	if barn < 0:
		_head_home(world, i)
		return
	task[i] = Task.STORE
	target[i] = barn


## Someone taking a harvest to a barn (Task.STORE, their `target` the barn) puts it in their
## town's stores there (the oil press taking its share, as at home: Towns.render), and goes
## back to the nearest field with a ripe crop still in it, no more than Humans.BARN_BACK
## tiles from the barn (Towns.ripe_field_near), to reap it, until they've worked
## LONGEST_TRIP turns; then they head home. On their way back (carrying nothing, their
## `target` the field), they take up their work again once they're there, or make for
## another ripe field if theirs has been reaped meanwhile. If the barn is gone, they take the
## harvest home.
func _store(world: WorldData, i: int, t: int, day: int) -> void:
	var towns := world.towns
	var goal := target[i]
	if carried[i] > 0.0:
		if world.structure[goal] != WorldData.Structure.BARN:
			_head_home(world, i)
		elif PathFinder.distance(world, tile[i], goal) > 1:
			if not _step_to(world, i, goal, Roads.walk(world, tile[i]), day):
				_head_home(world, i)
		else:
			towns.food[t] += carried[i]
			towns.render(t, job[i], carried[i])  # As at home: the oil press takes its share.
			carried[i] = 0.0
			_set_pose(i, Pose.WORK)
			var field := towns.ripe_field_near(world, t, goal, Humans.BARN_BACK) if busy[i] < LONGEST_TRIP else -1
			if field < 0:
				_head_home(world, i)
			else:
				target[i] = field
		return
	if not Towns.has_ripe_crop(world, goal):
		goal = towns.ripe_field_near(world, t, tile[i], Humans.BARN_BACK)
		if goal < 0:
			_head_home(world, i)
			return
		target[i] = goal
	if not _step_to(world, i, goal, Roads.walk(world, tile[i]), day):
		_head_home(world, i)
	elif tile[i] == goal:
		task[i] = Task.WORK  # Their trip goes on: `busy` counts on from where it was.


## The tile next to `here` with the most of what the person's job takes, if it has more
## than `here`, or -1.
func _richer_neighbour(world: WorldData, i: int, here: int, day: int) -> int:
	var best := -1
	var best_food := _worth(world, job[i], here, day) + 1.0
	# On foot, wading is for crossing, not working; a fisher in a canoe works the water.
	var access := access_of(world, i) if job[i] == Towns.Job.FISH else Humans.ACCESS & ~(1 << WorldData.Terrain.SHALLOW_WATER)
	for k in range(here * 6, here * 6 + 6):
		var next := world.neighbour_table[k]
		if next < 0 or (access >> world.terrain[next]) & 1 == 0 \
				or (access == Humans.ACCESS and world.terrain[next] == WorldData.Terrain.SHALLOW_WATER):
			continue
		var worth := _worth(world, job[i], next, day)
		if worth > best_food:
			best_food = worth
			best = next
	return best


## What a tile has for a job, in days of food (or logs).
static func _worth(world: WorldData, kind: int, i: int, day: int) -> float:
	match kind:
		Towns.Job.GATHER:
			var plants := world.vegetation[i]
			if Plants.IS_FOOD[plants] == 1 and world.terrain[i] != WorldData.Terrain.FARMLAND \
					and Plants.is_ripe_month(plants, world.month()):
				return world.food[i] * Humans.WILD_FOOD_DAYS
		Towns.Job.FORAGE:
			return forage_at(world, i, day)
		Towns.Job.FISH:
			return fish_at(world, i, day)
		Towns.Job.WOOD:
			return deadwood(world, i)
	return 0.0


## The logs of firewood and poles a tile's trees can spare (see Humans.STANDING_WOOD).
static func deadwood(world: WorldData, i: int) -> float:
	if Plants.IS_TREE[world.vegetation[i]] == 0:
		return 0.0
	var standing := Humans.STANDING_WOOD * WorldSimulation.wood_capacity(world, i, world.plant_age[i])
	return maxf(world.wood[i] - standing, 0.0)


# --- Food the land holds -----------------------------------------------------------------------

## Days of food people could forage on a tile: the part of its forage they can eat
## (Humans.FORAGE), as much of it as has grown back.
static func forage_at(world: WorldData, i: int, day: int) -> float:
	return forage_at_grown(world, i, Wildlife.growing_days(day))


## forage_at, by the growing days to date (Wildlife.growing_days), for looking at many
## tiles on one day.
static func forage_at_grown(world: WorldData, i: int, grown: float) -> float:
	var share := Humans.FORAGE[world.vegetation[i]]
	if share <= 0.0:
		return 0.0
	return maxf(Wildlife._forage_left(world, i, grown), 0.0) * Wildlife.forage_capacity(world, i) * share * Humans.FORAGE_DAYS


## Days of fish in a tile of water, as much as has come back since it was last fished
## (fish come back on the same clock as forage). Land holds none.
static func fish_in(world: WorldData, i: int, day: int) -> float:
	return _fish_in_grown(world, i, Wildlife.growing_days(day))


static func _fish_in_grown(world: WorldData, i: int, grown: float) -> float:
	var capacity := fish_capacity(world, i)
	if capacity <= 0.0:
		return 0.0
	return maxf(Wildlife._forage_left(world, i, grown), 0.0) * capacity * Humans.FISH_DAYS


## The fish a tile of water holds when they've all come back: fewer in the shallows in a
## drought (see Weather). Land holds none.
static func fish_capacity(world: WorldData, i: int) -> float:
	var ground := world.terrain[i]
	if ground == WorldData.Terrain.SHALLOW_WATER:
		return Humans.SHALLOW_FISH * (1.0 - Weather.DROUGHT_FISH * world.weather.dry_at(world, i))
	return Humans.DEEP_FISH if ground == WorldData.Terrain.DEEP_WATER else 0.0


## Days of fish to be caught from a tile: in the richest water next to a shore tile, or
## for someone out on the water in a canoe, there or next to it.
static func fish_at(world: WorldData, i: int, day: int) -> float:
	return fish_at_grown(world, i, Wildlife.growing_days(day))


## fish_at, by the growing days to date (Wildlife.growing_days), for looking at many tiles
## on one day. It only works out the fish in tiles of water: land holds none.
static func fish_at_grown(world: WorldData, i: int, grown: float) -> float:
	var terrain := world.terrain
	var ground := terrain[i]
	var best := _fish_in_grown(world, i, grown) \
			if ground == WorldData.Terrain.SHALLOW_WATER or ground == WorldData.Terrain.DEEP_WATER else 0.0
	for k in range(i * 6, i * 6 + 6):
		var next := world.neighbour_table[k]
		if next < 0:
			continue
		ground = terrain[next]
		if ground == WorldData.Terrain.SHALLOW_WATER or ground == WorldData.Terrain.DEEP_WATER:
			best = maxf(best, _fish_in_grown(world, next, grown))
	return best


## Forages up to `want` days of food from a tile and returns how much. What people take is
## gone from the tile's forage for the grazing animals too.
static func _take_forage(world: WorldData, i: int, want: float, day: int) -> float:
	var available := forage_at(world, i, day)
	var taken := minf(want, available)
	if taken <= 0.0:
		return 0.0
	var capacity := Wildlife.forage_capacity(world, i)
	world.forage[i] = maxf(Wildlife.forage_left(world, i, day) - taken / Humans.FORAGE_DAYS / capacity, 0.0)
	world.forage_grown[i] = Wildlife.growing_days(day)
	return taken


## Fishes up to `want` days of food from the richest water at or next to a tile.
static func _take_fish(world: WorldData, i: int, want: float, day: int) -> float:
	var best_fish := fish_in(world, i, day)
	var best := i if best_fish > 0.0 else -1
	for k in range(i * 6, i * 6 + 6):
		var next := world.neighbour_table[k]
		if next >= 0 and fish_in(world, next, day) > best_fish:
			best_fish = fish_in(world, next, day)
			best = next
	if best < 0:
		return 0.0
	var taken := minf(want, best_fish)
	var capacity := fish_capacity(world, best)
	world.forage[best] = maxf(Wildlife.forage_left(world, best, day) - taken / Humans.FISH_DAYS / capacity, 0.0)
	world.forage_grown[best] = Wildlife.growing_days(day)
	return taken


# --- Months ------------------------------------------------------------------------------------

## Each person's monthly check, on their own day of the month: old age, illness and hunger
## can take them, children grow up, and mothers whose band is fed have children.
func _monthly_checks(world: WorldData, day: int) -> void:
	var towns := world.towns
	var winter := world.month() >= 9
	var count_now := town.size()  # Not the children born today.
	var year := WorldData.DAYS_PER_YEAR
	for i in range(day % WorldData.DAYS_PER_MONTH, count_now, WorldData.DAYS_PER_MONTH):
		var t := town[i]
		if t < 0:
			continue
		var age := day - born[i]
		var grown_at := Humans.CHILD_YEARS * year
		if age >= grown_at and age < grown_at + WorldData.DAYS_PER_MONTH:
			changed.append(i)  # Grown up: drawn grown from now on, and eats a grown-up's meal.
			towns.children[t] -= 1
			towns.men[t] += male[i]
		elif male[i] and age >= Humans.ELDER_YEARS * year and age < Humans.ELDER_YEARS * year + WorldData.DAYS_PER_MONTH:
			towns.men[t] -= 1  # An elder now: he stays home.
		# Old age (worse every year past OLD_YEARS), illness (worse for the very young) and
		# hunger, each a chance this month.
		var old_age := maxf(age - Humans.OLD_YEARS * year, 0.0) / year * 0.004
		var illness := Humans.MONTHLY_RISK * (4.0 if age < Humans.BABY_YEARS * year else (2.0 if age < grown_at else 1.0))
		if winter:
			# Huts keep the winter's chill off those who sleep in them.
			illness *= 1.0 - (1.0 - Humans.HUT_WARMTH) * towns.housed_share(t)
			if towns.out_of_fuel(t):
				illness *= towns.cold_illness(t)  # No firewood, nor charcoal.
			illness *= 1.0 + Weather.WINTER_ILLNESS * world.weather.cold_at(world, towns.home[t])  # A hard winter.
		if towns.shaman[t] >= 0:
			illness *= Humans.SHAMAN_HEALS
		if towns.knows(t, Knowledge.Tech.HERBS):
			illness *= Knowledge.HERBS_ILLNESS
		var clean := towns.settled[t] == 2 and towns.knows(t, Knowledge.Tech.SANITATION)
		if clean:
			illness *= Knowledge.CLEAN_ILLNESS
		if towns.size[t] > Humans.CROWDED:
			illness *= Humans.crowding(towns.size[t], clean)
		var hunger := Humans.HUNGER_RISK * clampf((0.8 - towns.ration[t]) / 0.8, 0.0, 1.0)
		var thirst := 0.0 if towns.has_water(world, t) else Humans.THIRST_RISK
		if thirst == 0.0 and towns.water_short(world, t):
			thirst = Humans.DROUGHT_THIRST
		var roll := Towns._roll(world, i, day, _Roll.DEATH)
		if roll < old_age + illness + hunger + thirst:
			var cause := Death.OLD_AGE if roll < old_age else (Death.ILLNESS if roll < old_age + illness
					else (Death.HUNGER if roll < old_age + illness + hunger else Death.THIRST))
			remove(world, i, cause)
			continue
		if not male[i] and age >= Humans.MOTHER_YEARS * year and age <= Humans.LAST_CHILD_YEARS * year \
				and day - last_child[i] >= (Humans.VILLAGE_NURSING_MONTHS if towns.settled[t] == 2 else Humans.NURSING_MONTHS) \
				* WorldData.DAYS_PER_MONTH \
				and towns.is_fed(t) and Towns._roll(world, i, day, _Roll.BIRTH) < Humans.BIRTH_CHANCE:
			var child := add(world, t, towns.home[t], day, Towns._roll(world, i, day, _Roll.SEX) < Humans.MALE_SHARE,
					hash([world.world_seed, i, day]))
			house[child] = house[i]  # Children are of their mother's house.
			home[child] = home[i]  # And live where their household lives.
			last_child[i] = day
			if Towns._roll(world, i, day, _Roll.CHILDBIRTH) < Humans.CHILDBIRTH_RISK:
				remove(world, i, Death.CHILDBIRTH)


# --- Walking -----------------------------------------------------------------------------------

## Walks up to `steps` tiles towards `goal`: along their way by the roads, if they have one
## (follow); else straight there while nothing is in the way, or along a short path round
## it. Returns whether they got anywhere (or were there already).
func _step_to(world: WorldData, i: int, goal: int, steps: int, day: int, budget := PATH_BUDGET) -> bool:
	var here := tile[i]
	if here == goal:
		_paths.erase(i)
		_routes.erase(i)
		return true
	if not _routes.is_empty() and _routes.has(i):
		# A way along the roads: on along it while it takes them nearer, or to where it starts.
		var way: PackedInt32Array = _routes[i]
		var on := way.find(here)
		if on >= 0:
			way = way.slice(on + 1)
		if way.is_empty() or PathFinder.distance(world, way[way.size() - 1], goal) \
				>= PathFinder.distance(world, here, goal):
			_routes.erase(i)
		elif on >= 0:
			var taken := mini(steps, way.size())
			_walk(world, i, way[taken - 1], day)
			if taken < way.size():
				_routes[i] = way.slice(taken - 1)  # From where they stand, on.
			else:
				_routes.erase(i)
			return true
		else:
			_routes[i] = way
			goal = way[0]  # Not on it yet: make for where it starts.
	var access := access_of(world, i)
	if not _paths.is_empty() and _paths.has(i):
		# On the way round something, found earlier.
		var way: PackedInt32Array = _paths[i]
		if way[way.size() - 1] == goal and PathFinder.distance(world, here, way[0]) <= 1:
			var taken := mini(steps, way.size())
			if taken < way.size():
				_paths[i] = way.slice(taken)
			else:
				_paths.erase(i)
			_walk(world, i, way[taken - 1], day)
			return true
		_paths.erase(i)
	var at := here
	for step in steps:
		var closer := _closer(world, at, goal, access)
		if closer < 0:
			break
		at = closer
		if at == goal:
			break
	if at == here:
		var path := PathFinder.find(world, world.neighbour_table, here, goal, access, budget)
		if path.is_empty() and budget < PARTY_PATH_BUDGET:
			# A long way round: look further, once (the way is remembered).
			path = PathFinder.find(world, world.neighbour_table, here, goal, access, PARTY_PATH_BUDGET)
		if path.is_empty():
			return false
		at = path[mini(steps, path.size()) - 1]
		if path.size() > steps:
			_paths[i] = path.slice(steps)
	_walk(world, i, at, day)
	return true


## The neighbour of `here` nearest `goal` that someone who can go on `access` (bits of
## WorldData.Terrain) can step onto on the way there (not into a solid building that isn't
## the goal: WorldData.SOLID), if it's nearer than `here`, or -1. It works in axial
## coordinates (see HexGrid.distance), where a step in each of the six directions changes
## them by STEPS, so it needn't measure each neighbour.
@warning_ignore("integer_division")
static func _closer(world: WorldData, here: int, goal: int, access := Humans.ACCESS) -> int:
	var w := world.size.x
	var hy := here / w
	var gy := goal / w
	var dq := (goal - gy * w - (gy - (gy & 1)) / 2) - (here - hy * w - (hy - (hy & 1)) / 2)
	var dr := gy - hy
	var best := -1
	var best_distance := (absi(dq) + absi(dr) + absi(dq + dr)) / 2
	for direction in 6:
		var sq := dq - STEPS_Q[direction]
		var sr := dr - STEPS_R[direction]
		var distance := (absi(sq) + absi(sr) + absi(sq + sr)) / 2
		if distance >= best_distance:
			continue
		var next := world.neighbour_table[here * 6 + direction]
		if next >= 0 and ((access >> world.terrain[next]) & 1 == 1 or (world.bridges[next] & Bridges.KIND != 0 \
				and (access >> WorldData.Terrain.SHALLOW_WATER) & 1 == 1)) \
				and (next == goal or WorldData.SOLID[world.structure[next]] == 0):
			best_distance = distance
			best = next
	return best


@warning_ignore("integer_division")
func _walk(world: WorldData, i: int, next: int, day: int) -> void:
	var here := tile[i]
	_unlink(i, here)
	_link(i, next)
	last_tile[i] = here
	tile[i] = next
	step_day[i] = day + 1
	pose[i] = Pose.WALK
	var w := world.size.x
	var dx := ((next % w) * 2 + ((next / w) & 1)) - ((here % w) * 2 + ((here / w) & 1))
	if dx != 0:
		facing_left[i] = 1 if dx < 0 else 0
	changed.append(i)


## Puts someone at a tile without a walk there (for people who can't find the way).
func _place(world: WorldData, i: int, at: int) -> void:
	_unlink(i, tile[i])
	_link(i, at)
	tile[i] = at
	last_tile[i] = at
	_paths.erase(i)
	changed.append(i)


func _set_pose(i: int, new_pose: Pose) -> void:
	if pose[i] != new_pose:
		pose[i] = new_pose
		changed.append(i)


func _link(i: int, at: int) -> void:
	_tile_next[i] = _tile_first[at]
	_tile_first[at] = i


func _unlink(i: int, at: int) -> void:
	var previous := -1
	var current := _tile_first[at]
	while current >= 0:
		if current == i:
			if previous < 0:
				_tile_first[at] = _tile_next[i]
			else:
				_tile_next[previous] = _tile_next[i]
			_tile_next[i] = -1
			return
		previous = current
		current = _tile_next[current]
