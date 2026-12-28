class_name World
extends Node2D
## A world being played: runs its clock, draws its terrain, lets the player look around,
## and opens the pause menu with Esc or the Menu button. Making a new world, or getting a
## loaded one ready, takes a few seconds on a big map, so it happens in the background
## while the scene shows how far it has got. So does fast forwarding (Skip ahead, or F):
## the world runs on some years as fast as it will, without being drawn as it goes, and is
## drawn afresh at the end.
##
## As it plays, the world's simulation runs on a worker thread, a step at a time, while the
## frame is drawn: the screen catches up with the world between steps (its changed tiles,
## animals and people, the panels), and only then is the next step begun. So a world that
## costs more than a frame to simulate slows its clock rather than the window. Anything that
## reads the world at another time (a click, a menu, saving, Skip ahead) first waits for the
## step under way (settle).

## Emitted once the world is ready to play.
signal loaded

const SCENE_PATH := "res://scenes/world/world.tscn"
## In-game days that pass each real second at each speed: paused, 1×, 4× and 16×.
## At 1× a year takes three minutes. The world moves on a little every frame, so a day's
## work is spread over the frames it takes (see WorldSimulation.advance).
const DAYS_PER_SECOND: Array[float] = [0.0, 2.0, 8.0, 32.0]
## The most days simulated in one step, so one slow step can't snowball: the clock runs
## slow instead. Days owed beyond MOST_OWED_DAYS are let go.
const MAX_DAYS_PER_FRAME := 2.0
const MOST_OWED_DAYS := 2.0
## Seconds between sending the map's texture to the graphics card, with the tiles that
## changed. It takes a moment on a big map, and grass grazed short or a tree grown taller
## needn't show the instant it happens.
const TERRAIN_UPLOAD_SECONDS := 0.25
## The years Skip ahead offers.
const SKIP_YEARS: Array[int] = [1, 10, 50, 100]
## The most annals the chronicle panel's Annals tab lists, the newest.
const SHOWN_ANNALS := 1500
## How far above the bottom of the screen the band panel ends, at its longest: above the
## time controls, with the panel's own margin.
const BAND_PANEL_BOTTOM := 94.0
const TERRAIN_NAMES := {
	WorldData.Terrain.GRASS: "Grassland",
	WorldData.Terrain.HILLS: "Hills",
	WorldData.Terrain.MOUNTAIN: "Mountain",
	WorldData.Terrain.IMPASSABLE_MOUNTAIN: "Impassable mountain",
	WorldData.Terrain.SHALLOW_WATER: "Shallow water",
	WorldData.Terrain.DEEP_WATER: "Deep water",
	WorldData.Terrain.SAND: "Sand",
	WorldData.Terrain.DIRT: "Dirt",
	WorldData.Terrain.GRAVEL: "Gravel",
	WorldData.Terrain.FARMLAND: "Farmland",
}
## Short grass is the norm on grassland, so it goes unmentioned. Food plants are named
## from Plants.FOOD.
const VEGETATION_NAMES := {
	WorldData.Vegetation.TALL_GRASS: "tall grass",
	WorldData.Vegetation.FLOWERS: "flowers",
	WorldData.Vegetation.TREES: "trees",
	WorldData.Vegetation.PINES: "pines",
}

## The world to show. Set it, or `settings` for a new world, before the scene enters the
## tree. If both are left empty (for example when running this scene on its own), a world
## with default settings and a random seed is made.
var data: WorldData
## The settings to make a new world from.
var settings: WorldSettings

var _speed := 1
## The speed Space goes back to after pausing.
var _resume_speed := 1
var _upload_in := 0.0
## The background job making or loading the world, until it's ready.
var _loading: _Loading
var _loading_task := -1
## The town whose panel is open, or -1, and when its panel is next refreshed.
var _selected_town := -1
var _band_refresh_in := 0.0
## How many chronicle entries (or annals) the chronicle panel shows, and how many yearly
## samples the History panel.
var _chronicle_shown := -1
var _history_shown := -1
## The fast forward under way (see fast_forward), and its job on the worker thread.
var _fast: FastForward
var _fast_task := -1
## The simulation step running on a worker thread (-1 for none), the days of simulation owed
## since the last began, and the time the animals and people are drawn at: the world's
## time when the screen last caught up, run on with the clock while a step runs.
var _sim_task := -1
var _owed_days := 0.0
var _drawn_now := 0.0
## How far the step under way takes the world, and the day the screen last caught up on.
var _stepping_to := 0.0
var _shown_day := -1

@onready var _terrain: TerrainLayer = %Terrain
@onready var _animals: AnimalLayer = %Animals
@onready var _people: PeopleLayer = %People
@onready var _ships: ShipLayer = %Ships
@onready var _people_count: Label = %PeopleCount
@onready var _band_panel: Control = %BandPanel
@onready var _band_title: Label = %BandTitle
@onready var _band_details: Label = %BandDetails
@onready var _band_relations: Label = %BandRelations
@onready var _band_scroll: ScrollContainer = %BandScroll
@onready var _band_text: Control = %BandText
@onready var _chronicle_button: Button = %ChronicleButton
@onready var _chronicle_panel: Control = %ChroniclePanel
@onready var _chronicle_text: Label = %ChronicleText
@onready var _chronicle_tabs: TabBar = %ChronicleTabs
@onready var _history_button: Button = %HistoryButton
@onready var _history_panel: Control = %HistoryPanel
@onready var _history_summary: Label = %HistorySummary
@onready var _history_chart: HistoryChart = %HistoryChart
@onready var _wildlife: Label = %Wildlife
@onready var _camera: WorldCamera = %Camera
@onready var _info: Label = %Info
@onready var _hover: Label = %Hover
@onready var _date: Label = %Date
@onready var _pause_menu: PauseMenu = %PauseMenu
@onready var _speed_buttons: Array[Button] = [%PauseButton, %NormalButton, %FastButton, %FastestButton]
@onready var _hud: CanvasLayer = %HUD
@onready var _loading_screen: CanvasLayer = %Loading
@onready var _loading_title: Label = %LoadingTitle
@onready var _loading_step: Label = %LoadingStep
@onready var _loading_bar: ProgressBar = %LoadingBar
@onready var _loading_background: Control = $Loading/Background
@onready var _shade: Control = %Shade
@onready var _loading_news: Label = %LoadingNews
@onready var _loading_stop: Button = %LoadingStop
@onready var _menu_button: Button = %MenuButton
@onready var _skip_button: MenuButton = %SkipButton


## Replaces the current scene with a world scene showing `world_data`, a loaded world.
static func open(tree: SceneTree, world_data: WorldData) -> void:
	var world: World = load(SCENE_PATH).instantiate()
	world.data = world_data
	tree.change_scene_to_node(world)


## Replaces the current scene with a world scene that makes a new world from
## `world_settings`.
static func create(tree: SceneTree, world_settings: WorldSettings) -> void:
	var world: World = load(SCENE_PATH).instantiate()
	world.settings = world_settings
	tree.change_scene_to_node(world)


## Whether the world is ready to play (see `loaded`).
func is_loaded() -> bool:
	return _loading == null


func _ready() -> void:
	if data == null and settings == null:
		settings = WorldSettings.new()
		settings.world_seed = randi()
	%MenuButton.pressed.connect(func() -> void:
		settle()
		_pause_menu.open())
	_chronicle_button.toggled.connect(_show_chronicle)
	_chronicle_tabs.tab_changed.connect(func(_tab: int) -> void: _show_chronicle(true))
	_history_button.toggled.connect(_show_history)
	for speed in _speed_buttons.size():
		_speed_buttons[speed].pressed.connect(set_speed.bind(speed))
	var skips := _skip_button.get_popup()
	for years in SKIP_YEARS:
		skips.add_item("%d %s" % [years, "year" if years == 1 else "years"])
	skips.id_pressed.connect(func(id: int) -> void: fast_forward(SKIP_YEARS[id]))
	_loading_stop.pressed.connect(_stop_fast_forward)
	set_speed(1)
	_hud.hide()
	_loading_title.text = ("Loading “%s”" % data.name) if data != null else ("Making “%s”" % settings.world_name)
	_loading = _Loading.new(data, settings)
	_loading_task = WorkerThreadPool.add_task(_loading.run, false, "Making or loading a world")
	_show_loading()


func _exit_tree() -> void:
	# Never leave a job running on a world nobody will see.
	settle()
	if _loading != null:
		WorkerThreadPool.wait_for_task_completion(_loading_task)
		_loading = null
	if _fast != null:
		_fast.stop()
		WorkerThreadPool.wait_for_task_completion(_fast_task)
		_fast = null


func _show_loading() -> void:
	var progress := _loading.progress
	_loading_step.text = Progress.STEP_NAMES[progress.step] + "…"
	_loading_bar.value = progress.done


## The world is ready: shows it and starts the clock.
func _finish_loading() -> void:
	WorkerThreadPool.wait_for_task_completion(_loading_task)
	data = _loading.world
	_terrain.show_drawing(data, _loading.drawing)
	_loading = null
	_animals.show_animals(data)
	_ships.show_ships(data)
	_people.show_people(data)
	_people.see_buildings(_terrain.structure_texture())
	_show_wildlife_counts()
	_show_people_count()
	_camera.frame(Rect2(Vector2.ZERO, HexGrid.map_size(data.size)))
	_info.text = "%s · %d × %d tiles · seed %d" % [data.name, data.size.x, data.size.y, data.world_seed]
	_pause_menu.world = data
	_loading_screen.hide()
	_hud.show()
	loaded.emit()


## 0 stops the clock; 1, 2 and 3 run it at 1×, 4× and 16×.
func set_speed(speed: int) -> void:
	_speed = speed
	if speed > 0:
		_resume_speed = speed
	for button in _speed_buttons.size():
		_speed_buttons[button].set_pressed_no_signal(button == speed)


func _process(delta: float) -> void:
	if _loading != null:
		if WorkerThreadPool.is_task_completed(_loading_task):
			_finish_loading()
		else:
			_show_loading()
		return
	if _fast != null:
		_show_fast_forward()  # The world is the worker's until it's done: nothing here reads it.
		return
	var running := DAYS_PER_SECOND[_speed] * delta
	_owed_days = minf(_owed_days + running, MOST_OWED_DAYS)
	if _sim_task >= 0 and not WorkerThreadPool.is_task_completed(_sim_task):
		# A step still running: the world isn't to be read. The animals and people move on
		# with the clock, as far as the step will take the world.
		_drawn_now = minf(_drawn_now + running, _stepping_to)
		_animals.show_time(_drawn_now, HexGrid.WIDTH * _camera.zoom.x)
		_ships.show_time(_drawn_now, HexGrid.WIDTH * _camera.zoom.x)
		_people.show_time(_drawn_now, HexGrid.WIDTH * _camera.zoom.x)
		return
	settle()
	_catch_up(delta)
	# The next step, while the frame is drawn.
	if _owed_days > 0.0:
		var days := minf(_owed_days, MAX_DAYS_PER_FRAME)
		_owed_days -= days
		_stepping_to = data.day + data.day_progress + days
		_sim_task = WorkerThreadPool.add_task(WorldSimulation.advance.bind(data, days), false, "Simulating the world")


## Waits for the simulation step running on a worker thread, if any: after it, the world
## can be read.
func settle() -> void:
	if _sim_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_sim_task)
		_sim_task = -1


## The screen catches up with the world, between steps: the tiles, animals and people that
## changed, the clock, the panels and what the mouse is pointing at.
func _catch_up(delta: float) -> void:
	var day := _shown_day
	_shown_day = data.day
	_terrain.redraw_changed_tiles()
	_upload_in -= delta
	if _upload_in <= 0.0:
		_terrain.upload()
		_upload_in = TERRAIN_UPLOAD_SECONDS
	_animals.sync()
	_ships.sync()
	_people.sync()
	var now := data.day + data.day_progress
	_drawn_now = now
	_terrain.show_month(fmod(now, WorldData.DAYS_PER_YEAR) / WorldData.DAYS_PER_MONTH)
	_terrain.show_weather(data)
	_terrain.show_borders(data)
	_animals.show_time(now, HexGrid.WIDTH * _camera.zoom.x)
	_ships.show_time(now, HexGrid.WIDTH * _camera.zoom.x)
	_people.show_time(now, HexGrid.WIDTH * _camera.zoom.x)
	_date.text = data.date_text()
	if data.day != day:
		_show_wildlife_counts()
		_show_people_count()
	_band_refresh_in -= delta
	if _band_panel.visible and _band_refresh_in <= 0.0:
		_show_band()
		_band_refresh_in = 0.25
	if _chronicle_panel.visible and _chronicle_shown != _chronicle_count():
		_show_chronicle(true)
	if _history_panel.visible and _history_shown != data.history.samples():
		_show_history(true)
	var mouse := get_global_mouse_position()
	var cell := HexGrid.cell_at(mouse)
	var person := person_at(mouse, now)
	var animal := animal_at(mouse, now) if person < 0 else -1
	if person >= 0:
		_hover.text = data.people.describe(data, person, data.day)
	elif animal >= 0:
		var keeper := data.wildlife.owner_of(animal)
		_hover.text = data.wildlife.describe(animal, data.day,
				data.towns.town_name[keeper] if keeper >= 0 and keeper < data.towns.town_name.size() else "")
	else:
		_hover.text = describe_tile(cell) if data.has_cell(cell) else "Point at the map to inspect a tile"


## The animal drawn at a point on the map, or -1. Animals only count once they're big
## enough on screen to see.
func animal_at(point: Vector2, now: float) -> int:
	if HexGrid.WIDTH * _camera.zoom.x < AnimalLayer.FULLY_SHOWN:
		return -1
	var cell := HexGrid.cell_at(point)
	if not data.has_cell(cell):
		return -1
	var best := -1
	var best_distance := 7.0  # Pixels from the middle of its body.
	for i in data.wildlife.animals_near(data, cell, 1):
		var body := _animals.animal_position(i, now) - Vector2(0.0, 4.0)
		var distance := body.distance_to(point)
		if distance < best_distance:
			best_distance = distance
			best = i
	return best


## The person drawn at a point on the map, or -1, once people are big enough on screen to
## see.
func person_at(point: Vector2, now: float) -> int:
	if HexGrid.WIDTH * _camera.zoom.x < AnimalLayer.FULLY_SHOWN:
		return -1
	var cell := HexGrid.cell_at(point)
	if not data.has_cell(cell):
		return -1
	var best := -1
	var best_distance := 6.0  # Pixels from the middle of them.
	for i in data.people.near(data, data.index_of(cell), 1):
		var body := _people.person_position(i, now) - Vector2(0.0, 6.0)
		var distance := body.distance_to(point)
		if distance < best_distance:
			best_distance = distance
			best = i
	return best


## The town whose camp is on or next to a tile, or -1.
func town_at(cell: Vector2i) -> int:
	if not data.has_cell(cell):
		return -1
	var i := data.index_of(cell)
	var towns := data.towns
	for t in towns.culture.size():
		if towns.culture[t] >= 0 and PathFinder.distance(data, towns.home[t], i) <= 1:
			return t
	return -1


## Opens the panel for a town, or closes it when `t` is -1.
func select_town(t: int) -> void:
	settle()
	_selected_town = t
	_band_panel.visible = t >= 0
	if t >= 0:
		_chronicle_button.button_pressed = false
		_history_button.button_pressed = false
		_show_band()


func _show_people_count() -> void:
	var towns := data.towns.count()
	var peoples := {}
	for t in data.towns.culture.size():
		if data.towns.culture[t] >= 0:
			peoples[data.towns.culture[t]] = true
	var wars := data.relations.war_a.size()
	var faiths := 0
	for followers in data.faiths.following(data):
		if followers > 0:
			faiths += 1
	var sick_bands := 0
	var kingdoms := 0
	for t in data.towns.culture.size():
		if data.towns.culture[t] >= 0 and data.towns.disease[t] >= 0:
			sick_bands += 1
		if data.towns.culture[t] >= 0 and data.towns.kingdom_since[t] >= 0:
			kingdoms += 1
	var armies := data.armies.count()
	var sieges := 0
	for k in armies:
		sieges += 1 if data.armies.phase[k] == Armies.Phase.SIEGE else 0
	_people_count.text = "People: %d in %d %s of %d %s · the %s%s%s%s%s%s" % [data.people.count, towns,
			"band" if towns == 1 else "bands", peoples.size(), "people" if peoples.size() == 1 else "peoples",
			Eras.describe(Eras.world_score(data)),
			"" if faiths == 0 else " · %d %s" % [faiths, "faith" if faiths == 1 else "faiths"],
			"" if kingdoms == 0 else " · %d %s" % [kingdoms, "kingdom" if kingdoms == 1 else "kingdoms"],
			"" if wars == 0 else " · %d %s" % [wars, "war" if wars == 1 else "wars"],
			"" if armies == 0 else " · %d %s in the field%s" % [armies, "army" if armies == 1 else "armies",
					"" if sieges == 0 else " (%d %s)" % [sieges, "siege" if sieges == 1 else "sieges"]],
			"" if sick_bands == 0 else " · sickness in %d %s" % [sick_bands, "band" if sick_bands == 1 else "bands"]]


## Fills in the band panel for the selected town: who they are, their stores, what they're
## doing, and what they think of the bands they know.
@warning_ignore("integer_division")
func _show_band() -> void:
	var t := _selected_town
	var towns := data.towns
	if t < 0 or t >= towns.culture.size() or towns.culture[t] < 0:
		select_town(-1)
		return
	var people := data.people
	var day := data.day
	var grown := 0
	var children := 0
	var elders := 0
	var eldest := -1
	var at_camp := 0
	var jobs := PackedInt32Array()
	jobs.resize(Towns.Job.size())
	for i in people.members(t):
		if people.is_child(i, day):
			children += 1
		elif people.is_elder(i, day):
			elders += 1
		else:
			grown += 1
		if not people.is_child(i, day) and (eldest < 0 or people.born[i] < people.born[eldest]):
			eldest = i
		if people.task[i] == People.Task.REST:
			at_camp += 1
		else:
			jobs[people.job[i]] += 1
	var lines := PackedStringArray()
	lines.append("%s · %s %s at %s" % [towns.title(data, t).trim_prefix(towns.town_name[t] + ", "),
			"settled" if towns.settled[t] else "camped", Towns.describe_place(data, towns.home[t]),
			data.cell_of(towns.home[t])])
	var parent := towns.parent[t]
	var origin := "since the world began" if towns.founded[t] == 0 else "since " + Chronicle.when(towns.founded[t])
	if parent >= 0 and parent < towns.culture.size() and towns.culture[parent] >= 0:
		origin += ", when it split from " + towns.town_name[parent]
	if towns.founded_for[t] != Towns.Founding.LAND:
		origin += " · founded " + Towns.FOUNDING_TEXT[towns.founded_for[t]]
	lines.append("Here " + origin)
	var partners := towns.regular_partners(data, t, day)
	if not partners.is_empty():
		var names := PackedStringArray()
		for o in partners:
			names.append(towns.town_name[o])
		lines.append("%s with %s" % ["A trading hub, trading" if towns.is_hub(t) else "Trades regularly", Towns._list(names)])
	lines.append("%d grown, %d children, %d elders%s" % [grown, children, elders,
			" · eldest: %s, %d" % [people.names[eldest], (day - people.born[eldest]) / WorldData.DAYS_PER_YEAR]
			if eldest >= 0 else ""])
	var fed := "eating well" if towns.ration[t] >= 0.9 else ("going hungry" if towns.ration[t] >= 0.6 else "in famine")
	var stores := PackedStringArray(["%d days of food (%d each)" % [roundi(towns.food[t]),
			roundi(towns.food[t] / maxi(towns.size[t], 1))], "%d logs" % roundi(towns.wood[t])])
	if roundi(towns.stone[t]) > 0:
		stores.append("%d stones" % roundi(towns.stone[t]))
	if roundi(towns.clay[t]) > 0:
		stores.append("%d loads of clay" % roundi(towns.clay[t]))
	if roundi(towns.charcoal[t]) > 0:
		stores.append("%d loads of charcoal" % roundi(towns.charcoal[t]))
	lines.append("Stores: %s · %s" % [Towns._list(stores), fed])
	lines.append("Fuel: " + towns.fuel_text(t))
	var light := towns.light_text(t)
	if not light.is_empty():
		lines.append("Light: " + light)
	lines.append(Unrest.describe(data, t))
	var metals := towns.metals_text(t)
	if not metals.is_empty():
		lines.append("Metals: " + metals)
	var treasure := towns.treasure_text_of(data, t)
	if not treasure.is_empty():
		lines.append("Treasure: " + treasure)
	var ships := data.ships.text(t)
	if not ships.is_empty():
		lines.append("Ships: " + ships)
	var weather := data.weather.describe_at(data, towns.home[t])
	var sickness := Diseases.describe(data, t)
	if not weather.is_empty() or not sickness.is_empty():
		var hardship := PackedStringArray()
		if not weather.is_empty():
			hardship.append("Weather: " + weather)
		if not sickness.is_empty():
			hardship.append("Sickness: " + sickness)
		lines.append(" · ".join(hardship))
	var leader := Leaders.describe(data, t)
	if not leader.is_empty():
		lines.append("Led by %s · legitimacy %d%%" % [leader, roundi(towns.legitimacy[t])])
	var ways := Leanings.describe(data, t)
	if not ways.is_empty():
		lines.append(ways)
	lines.append(Names.describe(data, towns.culture[t]))
	var realm := Realms.describe(data, t)
	if not realm.is_empty():
		lines.append(realm)
	var r := History.realm_of(data, t)
	if r >= 0:
		lines.append_array(data.history.describe(data, r))
		lines.append(Realms.cohesion_text(data, t, day))
	var war := data.armies.town_text(data, t)
	if not war.is_empty():
		lines.append(war)
	var f := towns.faith[t]
	if f >= 0:
		var following := data.faiths.following(data)[f]
		var faith := "Faith: %s (%s; %d %s) · holds to %s" % [data.faiths.name_of(f), data.cultures.people_name(
				data.faiths.people[f]), following, "town" if following == 1 else "towns", data.faiths.tenets_text(f)]
		var shaman := Leaders.describe_shaman(data, t)
		if not shaman.is_empty():
			faith += " · %s %s" % ["priest" if towns.knows(t, Knowledge.Tech.PRIESTS) else "shaman", shaman]
		lines.append(faith)
	var building := towns.building(t)
	var buildings := "Has %s" % towns.buildings_text(data, t)
	if towns.settled[t] > 0:
		buildings += " · builds %s" % BuildingStyles.describe(
				BuildingStyles.region_at(data, towns.home[t]) * Cultures.STYLES + data.cultures.style(towns.culture[t]))
		var plan := TownPlans.plan_text(data, t)
		if not plan.is_empty():
			buildings += " · " + plan
	if building[0] >= 0:
		buildings += "; building %s (%d%%)" % [BuildingStyles._a(Towns.BUILDING_NAMES[building[0]][0]),
				roundi(building[1] * 100.0)]
	elif towns.planned(t) != WorldData.Structure.NONE and Towns.BUILDING_NAMES.has(towns.planned(t)):
		buildings += "; gathering materials for %s" % BuildingStyles._a(Towns.BUILDING_NAMES[towns.planned(t)][0])
	lines.append(buildings)
	var tools := towns.tools_text(t)
	if not tools.is_empty():
		lines.append("Tools: " + tools)
	var fields := towns.fields_text(data, t)
	if not fields.is_empty():
		lines.append("Fields: " + fields)
	var woods := towns.woods_text(t)
	if not woods.is_empty():
		lines.append("Woods: " + woods)
	var herds := towns.herds_text(data, t)
	if not herds.is_empty():
		lines.append("Herds: " + herds)
	var trades := Artisans.describe(towns, t)
	if not trades.is_empty():
		lines.append("Trades: " + trades)
	var industry := Industry.describe(towns, t)
	if not industry.is_empty():
		lines.append("Industry: " + industry)
	if not towns.has_water(data, t):
		lines.append("No water at camp: going thirsty")
	var techs := towns.known_names(t)
	lines.append("%s · %s · %s" % [Eras.describe(Eras.of_town(towns, t)), Knowledge.age(towns.known[t]),
			"knows " + Towns._list(techs) if not techs.is_empty()
			else "knows only the old ways"])
	var learning := PackedStringArray()
	for entry: Array in towns.learning(t).slice(0, 3):
		learning.append("%s (%d%%)" % [Knowledge.NAMES[entry[0]], roundi(entry[1] * 100.0)])
	if not learning.is_empty():
		lines.append("Learning " + Towns._list(learning))
	var lost := towns.forgotten_names(t)
	if not lost.is_empty():
		lines.append("Has forgotten %s: too few to keep %s" % [Towns._list(lost), "it" if lost.size() == 1 else "them"])
	var standing := _standing(t)
	if not standing.is_empty():
		lines.append(standing)
	var work := PackedStringArray()
	for job in range(1, Towns.Job.size()):
		if jobs[job] > 0:
			work.append("%d %s" % [jobs[job], Towns.JOB_NAMES[job]])
	work.append("%d at camp" % at_camp)
	lines.append(", ".join(work))
	_band_title.text = towns.town_name[t]
	_band_details.text = "\n".join(lines)
	# What they think of the bands they know, the strongest feelings first.
	var known := []
	for o in data.relations.acquaintances(t):
		if o < towns.culture.size() and towns.culture[o] >= 0:
			known.append([o, data.relations.affinity(data, t, o, day)])
	known.sort_custom(func(a: Array, b: Array) -> bool: return absf(a[1]) > absf(b[1]))
	var relations := PackedStringArray()
	for entry: Array in known.slice(0, 6):
		var parts := PackedStringArray()
		for part: Array in data.relations.breakdown(data, t, entry[0], day):
			parts.append("%s %+d" % [part[0], roundi(part[1])])
		relations.append("%s (%s): %+d%s" % [towns.town_name[entry[0]], data.cultures.people_name(towns.culture[entry[0]]),
				roundi(entry[1]), " · " + ", ".join(parts) if not parts.is_empty() else ""])
	_band_relations.text = ("Knows:\n" + "\n".join(relations)) if not relations.is_empty() else "Knows no other bands yet."
	_fit_band_panel.call_deferred()  # Once the labels have wrapped their new text.


## The band panel grows with its text, down to the time controls (BAND_PANEL_BOTTOM above
## the bottom of the screen), and scrolls beyond that.
func _fit_band_panel() -> void:
	if not _band_panel.visible:
		return
	var room := get_viewport().get_visible_rect().size.y - BAND_PANEL_BOTTOM - _band_scroll.get_global_rect().position.y
	_band_scroll.custom_minimum_size.y = minf(_band_text.get_combined_minimum_size().y, maxf(room, 120.0))


## Where a band stands with the others: "At war with Tamu · allied with Kesh · vassal of
## Ostra · trades with Lusa and Pell", or empty if it has no dealings.
func _standing(t: int) -> String:
	var towns := data.towns
	var relations := data.relations
	var day := data.day
	var names := func(list: PackedInt32Array) -> String:
		var found := PackedStringArray()
		for o in list:
			found.append(towns.town_name[o])
		return Towns._list(found)
	var parts := PackedStringArray()
	var enemies := relations.enemies(t)
	if not enemies.is_empty():
		parts.append("at war with " + names.call(enemies))
	var allies := PackedInt32Array()
	var partners := PackedInt32Array()
	for o in relations.acquaintances(t):
		if o >= towns.culture.size() or towns.culture[o] < 0:
			continue
		if relations.are_allies(t, o):
			allies.append(o)
		if relations.value(t, o, Relations.Reason.TRADED, day) >= 1.0:
			partners.append(o)
	if not allies.is_empty():
		parts.append("allied with " + names.call(allies))
	if towns.overlord[t] >= 0:
		parts.append("vassal of " + towns.town_name[towns.overlord[t]])
	var vassals := PackedInt32Array()
	for o in towns.culture.size():
		if towns.culture[o] >= 0 and towns.overlord[o] == t:
			vassals.append(o)
	if not vassals.is_empty():
		parts.append("overlord of " + names.call(vassals))
	if not partners.is_empty():
		parts.append("trades with " + names.call(partners))
	if parts.is_empty():
		return ""
	var text := " · ".join(parts)
	return text[0].to_upper() + text.substr(1)


## Shows or hides the chronicle, the newest entries first: its recent entries, or (in the
## Annals tab) the great events, the newest SHOWN_ANNALS of them.
func _show_chronicle(shown: bool) -> void:
	settle()
	_chronicle_panel.visible = shown
	if not shown:
		return
	_band_panel.hide()
	_history_button.button_pressed = false
	var lines := PackedStringArray()
	if _chronicle_tabs.current_tab == 1:
		var annals := data.annals
		for k in range(annals.size() - 1, maxi(annals.size() - SHOWN_ANNALS, 0) - 1, -1):
			lines.append("%s: %s" % [Chronicle.when(annals.days[k]), annals.texts[k]])
		if annals.size() > SHOWN_ANNALS:
			lines.append("… and %d older" % (annals.size() - SHOWN_ANNALS))
		_chronicle_text.text = "\n".join(lines) if not lines.is_empty() else "No great events yet."
	else:
		var chronicle := data.chronicle
		for k in range(chronicle.size() - 1, maxi(chronicle.size() - 200, 0) - 1, -1):
			lines.append("%s: %s" % [Chronicle.when(chronicle.days[k]), chronicle.texts[k]])
		_chronicle_text.text = "\n".join(lines) if not lines.is_empty() else "Nothing has happened yet."
	_chronicle_shown = _chronicle_count()


## How many entries the chronicle panel's tab has had: all the chronicle's (those dropped
## since too), or the annals'.
func _chronicle_count() -> int:
	return data.annals.size() if _chronicle_tabs.current_tab == 1 else data.chronicle.added


## Shows or hides the History panel: the realms' shares of the world's people over the
## years (HistoryChart), and how many realms stand and have fallen.
func _show_history(shown: bool) -> void:
	settle()
	_history_panel.visible = shown
	if not shown:
		return
	select_town(-1)
	_chronicle_button.button_pressed = false
	var history := data.history
	_history_chart.refresh(data)
	_history_shown = history.samples()
	var standing := 0
	var kingdoms := 0
	for r in history.count():
		if history.realm_fell[r] < 0:
			standing += 1
			kingdoms += 1 if data.towns.kingdom_since[history.realm_capital[r]] >= 0 else 0
	var fallen := history.count() - standing
	_history_summary.text = "%s · %s.\nEach realm's share of the world's people, year by year, in its colour on the map; grey for the towns of no realm. Dots mark risings, kingdoms proclaimed and fallen, and capitals taken; on the line of people, the eras, great plagues and peoples dying out. Point at the chart to see a year's realms, or an event." % [
			"No realm has risen yet" if history.count() == 0 else "%d %s %s, %d of them %s" % [standing,
					"realm" if standing == 1 else "realms", "stands" if standing == 1 else "stand", kingdoms,
					"a kingdom" if kingdoms == 1 else "kingdoms"],
			"none has fallen" if fallen == 0 else "%d %s fallen" % [fallen, "has" if fallen == 1 else "have"]]


## "Wildlife: 300 deer · … · 40 wolves", and the animals the towns keep, if any.
func _show_wildlife_counts() -> void:
	var wildlife := data.wildlife
	var parts := PackedStringArray()
	var kept := PackedStringArray()
	for kind: int in Species.Kind.values():
		parts.append("%d %s" % [wildlife.counts[kind] - wildlife.tame_counts[kind], Species.PLURALS[kind]])
		if wildlife.tame_counts[kind] > 0:
			kept.append("%d %s" % [wildlife.tame_counts[kind], Species.PLURALS[kind]])
	_wildlife.text = "Wildlife: " + " · ".join(parts)
	if not kept.is_empty():
		_wildlife.text += "  ·  Livestock: " + " · ".join(kept)


## A one-line description of a tile, shown when the mouse points at it.
func describe_tile(cell: Vector2i) -> String:
	var i := data.index_of(cell)
	var plants := data.vegetation[i]
	var farmed := data.terrain[i] == WorldData.Terrain.FARMLAND
	var text: String = TERRAIN_NAMES[data.terrain[i]]
	if plants in VEGETATION_NAMES:
		text += " with " + VEGETATION_NAMES[plants]
	elif Plants.is_food_plant(plants):
		var plant_name: String = Plants.FOOD[plants].name
		text += " with " + (plant_name if farmed or plants == WorldData.Vegetation.BERRIES else "wild " + plant_name)
	if Plants.is_tree(plants):
		var age := data.plant_age[i]
		if age < WorldSimulation.SAPLING_YEARS:
			text += " · saplings, no lumber yet"
		else:
			text += " · %d logs, %d years old" % [floori(data.wood[i]), age]
	elif Plants.is_food_plant(plants):
		text += " · " + _food_status(i, farmed)
	var built := BuildingStyles.describe_tile(data, i)  # "a burned longhouse (turf and tar)"
	if not built.is_empty():
		text += " · " + built
	match data.terrain[i]:
		WorldData.Terrain.SHALLOW_WATER:
			text += " · slow to wade through"
		WorldData.Terrain.DEEP_WATER:
			text += " · needs a boat or swimming"
		WorldData.Terrain.IMPASSABLE_MOUNTAIN:
			pass
		_:
			text += " · fertility %d%%" % roundi(data.fertility[i] * 100.0)
			if absf(data.natural_fertility[i] - data.fertility[i]) > 0.02:
				text += " (naturally %d%%)" % roundi(data.natural_fertility[i] * 100.0)
	if data.ore[i] != WorldData.Ore.NONE:
		text += " · %s ore (%d loads left)" % [WorldData.ORE_NAMES[data.ore[i]], data.ore_left[i]]
	var walls := data.walls[i]
	if walls & Walls.EDGES:
		text += " · %s%s" % ["stone walls" if walls & Walls.STONE else "a palisade",
				", broken down" if walls & Walls.BREACHED else ""]
	var weather := data.weather.describe_at(data, i)
	if not weather.is_empty():
		text += " · " + weather
	return "%s  (%d, %d)" % [text, cell.x, cell.y]


## "3.5 grain to gather", "ripens in late summer" or "nothing left this year".
func _food_status(i: int, farmed: bool) -> String:
	var info: Dictionary = Plants.FOOD[data.vegetation[i]]
	if data.food[i] >= WorldSimulation.TRACE:
		return "%.1f %s to %s" % [data.food[i], info.food, "harvest" if farmed else "gather"]
	var ripe: Array = info.ripe
	var month := data.month()
	var stage := data.plant_age[i]
	if stage == WorldSimulation.FoodStage.RIPE or (month > ripe[1] and not farmed):
		return "nothing left this year"
	if stage == WorldSimulation.FoodStage.SOWN_LATE or month > ripe[1]:
		return "ripens next year"
	if month < ripe[0]:
		return "ripens in " + WorldData.time_of_year(ripe[0])
	return "ripening"


func _unhandled_input(event: InputEvent) -> void:
	if _loading != null:
		return
	if _fast != null or _loading_stop.visible:
		# Fast forwarding, or showing what it found: Esc stops it, or closes the report.
		if event.is_action_pressed(&"ui_cancel"):
			_stop_fast_forward()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		# Clicking a person or a camp opens their band's panel; clicking elsewhere closes it.
		settle()
		var point := get_global_mouse_position()
		var person := person_at(point, data.day + data.day_progress)
		select_town(data.people.town[person] if person >= 0 else town_at(HexGrid.cell_at(point)))
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"ui_cancel") and (_band_panel.visible or _chronicle_panel.visible
			or _history_panel.visible):
		select_town(-1)
		_chronicle_button.button_pressed = false
		_history_button.button_pressed = false
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"ui_cancel"):
		settle()  # The menu saves and quits.
		_pause_menu.open()
	elif event.is_action_pressed(&"time_pause"):
		set_speed(0 if _speed > 0 else _resume_speed)
	elif event.is_action_pressed(&"time_normal"):
		set_speed(1)
	elif event.is_action_pressed(&"time_fast"):
		set_speed(2)
	elif event.is_action_pressed(&"time_fastest"):
		set_speed(3)
	elif event.is_action_pressed(&"time_skip"):
		_skip_button.show_popup()
	elif event.is_action_pressed(&"toggle_borders"):
		settle()
		_terrain.set_borders_shown(not _terrain.borders_shown)
	elif event.is_action_pressed(&"toggle_history"):
		_history_button.button_pressed = not _history_button.button_pressed
	else:
		return
	get_viewport().set_input_as_handled()


## Runs the world on `years` years as fast as it will go, on a worker thread, without
## drawing it as it goes. The screen shows how far it has got and the newest news, and Stop
## or Esc ends it early. Then the world is drawn afresh and the clock stopped, to look
## around. Each year the world's bookkeeping is checked (WorldChecks); anything wrong is
## written to the log and shown at the end.
@warning_ignore("integer_division")
func fast_forward(years: int) -> void:
	if _loading != null or _fast != null or years <= 0:
		return
	settle()  # The world is the fast forward's from here.
	select_town(-1)
	_chronicle_button.button_pressed = false
	_history_button.button_pressed = false
	set_speed(0)
	_fast = FastForward.new(data, years * WorldData.DAYS_PER_YEAR)
	_fast.draw_at_end = true
	_fast_task = WorkerThreadPool.add_task(_fast.run, false, "Fast forward")
	_loading_title.text = "Fast forwarding to year %d" % (_fast.until_day / WorldData.DAYS_PER_YEAR + 1)
	_loading_background.hide()
	_shade.show()
	_loading_news.show()
	_loading_stop.text = "Stop"
	_loading_stop.show()
	for button: Button in [_menu_button, _chronicle_button, _history_button, _skip_button]:
		button.disabled = true
	_loading_screen.show()
	_show_fast_forward()


## Whether a fast forward is under way.
func is_fast_forwarding() -> bool:
	return _fast != null


func _show_fast_forward() -> void:
	if WorkerThreadPool.is_task_completed(_fast_task):
		_finish_fast_forward()
		return
	var progress := _fast.progress()
	_loading_step.text = "%s · %d people in %d bands · %d days a second" % [Chronicle.when(progress.day), progress.people,
			progress.towns, roundi(progress.days_per_second)]
	_loading_bar.value = _fast.share_done(progress.day)
	_loading_news.text = progress.news


## The fast forward is done: draws the world afresh and stops the clock. If its checks
## found problems, they're written to the log and the screen says so until closed.
func _finish_fast_forward() -> void:
	WorkerThreadPool.wait_for_task_completion(_fast_task)
	var fast := _fast
	_fast = null
	_fast_task = -1
	_terrain.show_drawing(data, fast.drawing)
	_animals.show_animals(data)
	_ships.show_ships(data)
	_people.show_people(data)
	_people.see_buildings(_terrain.structure_texture())
	_show_wildlife_counts()
	_show_people_count()
	_date.text = data.date_text()
	for button: Button in [_menu_button, _chronicle_button, _history_button, _skip_button]:
		button.disabled = false
	for problem in fast.problems:
		push_warning("Fast forward found a problem: " + problem)
	if fast.problems.is_empty():
		_close_fast_forward_screen()
		return
	_loading_title.text = "Found %d %s in the world's bookkeeping" % [fast.problems.size(),
			"problem" if fast.problems.size() == 1 else "problems"]
	_loading_step.text = "Each is written to the log, with the day it was found. The first:"
	_loading_news.text = fast.problems[0]
	_loading_bar.value = 1.0
	_loading_stop.text = "Close"


## Stop: ends a fast forward under way (at the end of the day it's on), or closes the report
## of what one found.
func _stop_fast_forward() -> void:
	if _fast != null:
		_fast.stop()
	else:
		_close_fast_forward_screen()


func _close_fast_forward_screen() -> void:
	_loading_screen.hide()
	_shade.hide()
	_loading_background.show()
	_loading_news.hide()
	_loading_stop.hide()


## Makes or loads a world and gets it ready to show, on a worker thread. It touches no
## nodes: only the world, and the drawing of its terrain it prepares.
class _Loading extends RefCounted:
	var world: WorldData
	var settings: WorldSettings
	var progress := Progress.new()
	var drawing: Dictionary

	func _init(world_data: WorldData, world_settings: WorldSettings) -> void:
		world = world_data
		settings = world_settings

	func run() -> void:
		if world == null:
			world = WorldGenerator.generate(settings, progress)
		progress.report(Progress.Step.GETTING_READY)
		WorldSimulation.prepare(world)
		progress.report(Progress.Step.DRAWING)
		drawing = TerrainLayer.prepare_drawing(world)
