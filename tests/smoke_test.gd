extends Node
## Headless smoke test of the menus, world creation, the living land, pausing and saving.
## CI runs it before exporting builds:
##   tools/run-checked.sh tools/godot.sh --headless --quit-after 9000 res://tests/smoke_test.tscn
## Exits with code 0 when every check passes, 1 otherwise. The player's own settings and
## saves are never touched: the test uses its own files and removes them afterwards.

const MAIN_MENU := "res://scenes/main_menu/main_menu.tscn"
const WORLD := "res://scenes/world/world.tscn"
const TEST_SETTINGS := "user://smoke_test_settings.cfg"
const TEST_SAVES := "user://smoke_test_saves"
const TIMEOUT_SECONDS := 60.0

var _failures := PackedStringArray()
var _finished := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # Keep testing while the game is paused.
	get_tree().create_timer(TIMEOUT_SECONDS).timeout.connect(_finish.bind("timed out"))
	Settings.file_path = TEST_SETTINGS
	WorldSaves.directory = TEST_SAVES
	_remove_test_files()
	# Free the current-scene slot so the game's own scene changes can't free this runner.
	get_tree().current_scene = null
	await _run()
	_finish()


func _run() -> void:
	get_tree().change_scene_to_file(MAIN_MENU)
	var menu: Node = await _wait_for_scene(MAIN_MENU)
	if not _check(menu != null, "main menu loads"):
		return
	var content: Control = menu.get_node("%Content")
	var new_button: Button = menu.get_node("%NewButton")
	var load_button: Button = menu.get_node("%LoadButton")
	var settings_button: Button = menu.get_node("%SettingsButton")
	var quit_button: Button = menu.get_node("%QuitButton")
	var new_world_menu: NewWorldMenu = menu.get_node("%NewWorldMenu")
	var settings_menu: Control = menu.get_node("%SettingsMenu")
	_check(new_button.has_focus(), "New World starts with keyboard focus")
	_check(load_button.disabled, "Load World is disabled while there are no saves")
	_check(not quit_button.pressed.get_connections().is_empty(), "Quit is connected")
	_check_fullscreen_default()

	await _check_submenu(settings_button, settings_menu, content, "Settings")
	await _check_submenu(new_button, new_world_menu, content, "New World")
	_check_settings_round_trip()
	_check_hex_grid()
	_check_world_generation()
	_check_simulation()
	_check_wildlife()
	_check_people()
	_check_knowledge()
	_check_farming()
	_check_herding()
	_check_boats()
	_check_faith_and_rule()
	_check_hardship()
	_check_metals()
	_check_conflict()
	_check_states()
	_check_roads()
	_check_bridges()
	_check_caravans()
	_check_leisure()
	_check_forestry()
	_check_eras()
	_check_arms()
	_check_fuel()
	_check_light()
	_check_seas()
	_check_farm_buildings()
	_check_solid_buildings()
	_check_building_styles()
	_check_dwelling_materials()
	_check_building_choice()
	_check_artisans()
	_check_manufacturing()
	_check_temples()
	_check_tombs()
	_check_decorations()
	_check_growth()
	_check_ships()
	_check_history()
	_check_population()
	_check_cohesion()
	_check_throne()
	_check_collapse()
	_check_frontier()
	_check_two_sieges()
	_check_plagues()
	_check_great_plague()
	_check_gold_and_silver()
	_check_want_and_riches()
	_check_leanings()
	_check_names()
	_check_native()
	_check_saves()

	new_button.pressed.emit()
	await get_tree().process_frame
	_create_world_from_menu(new_world_menu)
	var world: World = await _wait_for_scene(WORLD)
	if not _check(world != null, "Create World generates a world and shows it"):
		return
	var data := world.data
	var terrain: Sprite2D = world.get_node("%Terrain")
	_check(data.name == "Smoke Test" and data.world_seed == 1234
			and data.size == WorldSettings.MAP_SIZES[WorldSettings.Size.SMALL],
			"the world has the chosen name, size and seed")
	_check(terrain.texture != null and Vector2i(terrain.texture.get_size()) == data.size
			and (terrain.texture.get_size() * terrain.scale).is_equal_approx(HexGrid.map_size(data.size)),
			"the terrain is drawn from one pixel per tile, stretched over the hexagons")
	var sprites: Texture2D = (terrain.material as ShaderMaterial).get_shader_parameter("sprites")
	var sprite_rows: Array = load("res://tools/draw_tiles.gd").ROWS
	_check(sprites != null and Vector2i(sprites.get_size()) == Vector2i(16 * 8, 24 * sprite_rows.size()),
			"the map's sprite sheet is in place, with a row for each kind of sprite")
	var peak := data.cell_of(data.terrain.find(WorldData.Terrain.IMPASSABLE_MOUNTAIN))
	var deep := data.cell_of(data.terrain.find(WorldData.Terrain.DEEP_WATER))
	var shallow := data.cell_of(data.terrain.find(WorldData.Terrain.SHALLOW_WATER))
	_check(world.describe_tile(peak).begins_with("Impassable mountain")
			and world.describe_tile(deep).begins_with("Deep water · needs a boat or swimming")
			and world.describe_tile(shallow).begins_with("Shallow water · slow to wade through"),
			"pointing at a tile describes it")
	var tree_cell := Vector2i(-1, -1)
	var wheat_cell := Vector2i(-1, -1)
	for i in data.vegetation.size():
		if Plants.is_tree(data.vegetation[i]) and data.plant_age[i] >= WorldSimulation.SAPLING_YEARS:
			tree_cell = data.cell_of(i)
		elif data.vegetation[i] == WorldData.Vegetation.WHEAT and data.terrain[i] == WorldData.Terrain.GRASS:
			wheat_cell = data.cell_of(i)
	_check(data.has_cell(tree_cell) and data.has_cell(wheat_cell) and " logs, " in world.describe_tile(tree_cell)
			and "with wild wheat · ripens in late summer" in world.describe_tile(wheat_cell),
			"pointing at trees shows their lumber, and at wild food when it ripens")
	_check_animals_shown(world)
	_check_people_shown(world)
	await _check_time_controls(world)
	await _check_fast_forward(world)
	await _check_history_shown(world)

	var main_menu: Node = await _check_pause_menu(world)
	if main_menu != null:
		await _check_main_menu_load(main_menu)


## The animals are drawn, counted in the HUD, and described when pointed at.
func _check_animals_shown(world: World) -> void:
	var data := world.data
	var animals: AnimalLayer = world.get_node("%Animals")
	_check(animals.multimesh != null and animals.multimesh.instance_count >= data.wildlife.slot_count()
			and (world.get_node("%Wildlife") as Label).text.begins_with("Wildlife: "),
			"the animals are drawn, and counted at the top of the screen")
	var camera: Camera2D = world.get_node("%Camera")
	camera.zoom = Vector2.ONE * 4.0
	var animal := data.wildlife.species.find(Species.Kind.COW)
	var now := float(data.day)
	var body := animals.animal_position(animal, now) - Vector2(0.0, 4.0)
	var pointed := world.animal_at(body, now)
	_check(pointed >= 0 and data.wildlife.species[pointed] == Species.Kind.COW
			and data.wildlife.describe(pointed, data.day).begins_with("Cow: "),
			"pointing at an animal describes it (%s)" % data.wildlife.describe(maxi(pointed, 0), data.day))


## Skip ahead runs the world on a year on a worker thread, then draws it afresh with the
## clock stopped; Stop ends a long one early; and its yearly checks of the world's
## bookkeeping find nothing wrong, though they would find a miscount.
func _check_fast_forward(world: World) -> void:
	var data := world.data
	var day := data.day
	var loading: CanvasLayer = world.get_node("%Loading")
	world.fast_forward(1)
	var shown := world.is_fast_forwarding() and loading.visible and (world.get_node("%LoadingStop") as Button).visible
	var started := Time.get_ticks_msec()
	while world.is_fast_forwarding() and Time.get_ticks_msec() - started < 60000:
		await get_tree().process_frame
	var buttons: Array[Button] = [world.get_node("%PauseButton")]
	_check(shown and not world.is_fast_forwarding() and not loading.visible and data.day >= day + WorldData.DAYS_PER_YEAR
			and buttons[0].button_pressed and (world.get_node("%Date") as Label).text == data.date_text()
			and WorldChecks.problems(data).is_empty(),
			"Skip ahead runs the world on a year, then draws it afresh with the clock stopped (%s)" % data.date_text())
	day = data.day
	world.fast_forward(100)
	await get_tree().create_timer(0.3).timeout
	(world.get_node("%LoadingStop") as Button).pressed.emit()
	started = Time.get_ticks_msec()
	while world.is_fast_forwarding() and Time.get_ticks_msec() - started < 60000:
		await get_tree().process_frame
	_check(not world.is_fast_forwarding() and not loading.visible and data.day > day
			and data.day < day + 100 * WorldData.DAYS_PER_YEAR,
			"Stop ends a long fast forward early (%d days in)" % (data.day - day))
	var t := _live_bands(data)[0]
	data.towns.size[t] += 1
	var miscount := WorldChecks.problems(data)
	data.towns.size[t] -= 1
	_check(miscount.size() == 1 and miscount[0].contains("counts") and WorldChecks.problems(data).is_empty(),
			"the world's bookkeeping checks find a miscount (%s)" % (miscount[0] if not miscount.is_empty() else "none"))


## H opens the History panel, its chart showing the years sampled so far, and Esc closes it;
## the chronicle's Annals tab lists the great events.
func _check_history_shown(world: World) -> void:
	var data := world.data
	var panel: Control = world.get_node("%HistoryPanel")
	var chart: HistoryChart = world.get_node("%HistoryChart")
	await _press(&"toggle_history")
	await get_tree().process_frame
	var shown := panel.visible and chart.years() == data.history.samples() and data.history.samples() >= 2 \
			and not (world.get_node("%HistorySummary") as Label).text.is_empty()
	await _press(&"ui_cancel")
	_check(shown and not panel.visible, "H opens the History panel, its chart showing %d years sampled, and Esc closes it" % [
			data.history.samples()])
	var tabs: TabBar = world.get_node("%ChronicleTabs")
	(world.get_node("%ChronicleButton") as Button).button_pressed = true
	tabs.current_tab = 1
	await get_tree().process_frame
	var text := (world.get_node("%ChronicleText") as Label).text
	var listed := text == "No great events yet." if data.annals.size() == 0 \
			else text.contains(data.annals.texts[data.annals.size() - 1])
	tabs.current_tab = 0
	(world.get_node("%ChronicleButton") as Button).button_pressed = false
	_check(listed, "the chronicle's Annals tab lists the great events (%d)" % data.annals.size())


## The clock runs at normal speed from the start. Space stops and restarts it, 1, 2 and 3
## pick the speed, and the buttons show which is chosen.
func _check_time_controls(world: World) -> void:
	var buttons: Array[Button] = [world.get_node("%PauseButton"), world.get_node("%NormalButton"),
			world.get_node("%FastButton"), world.get_node("%FastestButton")]
	var chosen := func() -> int: return buttons.filter(func(b: Button) -> bool: return b.button_pressed).size()
	_check(buttons[1].button_pressed and chosen.call() == 1, "the clock starts at normal speed")
	await _press(&"time_pause")
	var stopped_on := world.data.day
	await get_tree().create_timer(0.3).timeout
	_check(buttons[0].button_pressed and chosen.call() == 1 and world.data.day == stopped_on, "Space stops the clock")
	await _press(&"time_pause")
	_check(buttons[1].button_pressed and chosen.call() == 1, "Space again restarts it at the same speed")
	buttons[2].pressed.emit()
	_check(buttons[2].button_pressed and chosen.call() == 1, "clicking a speed button picks that speed")
	await _press(&"time_fastest")
	var started_on := world.data.day
	await get_tree().create_timer(0.3).timeout
	_check(buttons[3].button_pressed and world.data.day > started_on,
			"3 runs the clock fastest, and the days go by (%d days in 0.3 s)" % (world.data.day - started_on))
	var date: Label = world.get_node("%Date")
	_check(date.text == world.data.date_text() and date.text.begins_with("Year 1 · Spring, day "),
			"the date is shown (%s)" % date.text)
	await _press(&"time_normal")
	_check(buttons[1].button_pressed and chosen.call() == 1, "1 goes back to normal speed")


func _check_fullscreen_default() -> void:
	var fresh: Node = load("res://autoload/settings.gd").new()
	_check(fresh.fullscreen and ProjectSettings.get_setting("display/window/size/mode") == Window.MODE_EXCLUSIVE_FULLSCREEN,
			"the game starts fullscreen by default")
	fresh.free()


## Opens a submenu with its button, then closes it with Esc.
func _check_submenu(button: Button, submenu: Control, content: Control, label: String) -> void:
	button.pressed.emit()
	await get_tree().process_frame
	_check(submenu.visible and not content.visible, "%s opens in place of the menu" % label)
	await _press(&"ui_cancel")
	_check(not submenu.visible and content.visible, "Esc closes %s" % label)
	_check(button.has_focus(), "focus returns to the %s button" % label)


## Checks the New World defaults and Randomize, then creates a small, mountainous world
## named "Smoke Test" with seed 1234.
func _create_world_from_menu(new_world_menu: NewWorldMenu) -> void:
	var defaults := new_world_menu.current_settings()
	var normal := WorldSettings.Amount.NORMAL
	_check(defaults.world_name == "New World" and defaults.landscape == NewWorldMenu.FIRST_LANDSCAPE
			and defaults.landscape == WorldSettings.Landscape.CONTINENTS
			and defaults.size == WorldSettings.Size.MEDIUM and defaults.mountains == normal
			and defaults.hills == normal and defaults.forests == normal and defaults.water == normal
			and defaults.wildlife == normal,
			"New World starts with medium continents named New World, normal terrain and wildlife")
	var seed_edit: LineEdit = new_world_menu.get_node("%SeedEdit")
	_check(seed_edit.text.is_valid_int(), "New World starts with a random seed")

	var old_seed := seed_edit.text
	var randomize_button: Button = new_world_menu.get_node("%RandomizeButton")
	randomize_button.pressed.emit()
	var randomized := new_world_menu.current_settings()
	var none := WorldSettings.Amount.NONE
	_check(seed_edit.text != old_seed and randomized.mountains != none and randomized.hills != none
			and randomized.forests != none and randomized.water != none and randomized.wildlife != none,
			"Randomize picks a new seed and some of every terrain and wildlife")

	var name_edit: LineEdit = new_world_menu.get_node("%NameEdit")
	var size_option: OptionButton = new_world_menu.get_node("%SizeOption")
	var mountains_option: OptionButton = new_world_menu.get_node("%MountainsOption")
	var wildlife_option: OptionButton = new_world_menu.get_node("%WildlifeOption")
	var create_button: Button = new_world_menu.get_node("%CreateButton")
	var landscape_option: OptionButton = new_world_menu.get_node("%LandscapeOption")
	landscape_option.select(landscape_option.get_item_index(WorldSettings.Landscape.GRASSLAND))
	name_edit.text = "Smoke Test"
	seed_edit.text = "1234"
	size_option.select(WorldSettings.Size.SMALL)
	mountains_option.select(WorldSettings.Amount.MANY)
	wildlife_option.select(WorldSettings.Amount.NORMAL)
	create_button.pressed.emit()


## People are drawn and counted, clicking a camp opens its band's panel, and the chronicle
## opens and closes.
func _check_people_shown(world: World) -> void:
	var data := world.data
	var layer: PeopleLayer = world.get_node("%People")
	_check(layer.multimesh != null and layer.multimesh.instance_count >= data.people.slot_count()
			and (world.get_node("%PeopleCount") as Label).text.begins_with("People: %d in " % data.people.count),
			"the people are drawn, and counted at the top of the screen")
	var t := data.towns.culture.find(0)
	world.select_town(world.town_at(data.cell_of(data.towns.home[t])))
	var panel: Control = world.get_node("%BandPanel")
	_check(panel.visible and (world.get_node("%BandTitle") as Label).text == data.towns.town_name[t]
			and "days of food" in (world.get_node("%BandDetails") as Label).text
			and "Old Stone Age · knows only the old ways" in (world.get_node("%BandDetails") as Label).text,
			"clicking a camp opens its band's panel, with its people, stores, work and what it knows")
	var someone := data.people.town.find(t)
	_check(data.people.describe(data, someone, data.day).begins_with(data.people.names[someone] + ", a "),
			"pointing at a person tells who they are and what they're doing")
	world.select_town(-1)
	var chronicle_button: Button = world.get_node("%ChronicleButton")
	chronicle_button.button_pressed = true
	var shown := (world.get_node("%ChroniclePanel") as Control).visible \
			and (world.get_node("%ChronicleText") as Label).text.begins_with("Year 1, early spring: The ")
	chronicle_button.button_pressed = false
	_check(shown and not (world.get_node("%ChroniclePanel") as Control).visible and not panel.visible,
			"the Chronicle button opens the world's history, and closes it again")


## Pauses and resumes, saves, opens Settings, loads the save and quits to the main menu.
## Returns the main menu, or null if the test could not get that far.
func _check_pause_menu(world: World) -> Node:
	var pause_menu: PauseMenu = world.get_node("%PauseMenu")
	await _press(&"ui_cancel")
	_check(pause_menu.visible and get_tree().paused, "Esc in the world pauses it and opens the pause menu")
	await _press(&"ui_cancel")
	_check(not pause_menu.visible and not get_tree().paused, "Esc again resumes")
	var menu_button: Button = world.get_node("%MenuButton")
	menu_button.pressed.emit()
	_check(pause_menu.visible and get_tree().paused, "the Menu button opens the pause menu too")

	var quit_button: ConfirmButton = pause_menu.get_node("%QuitButton")
	quit_button.pressed.emit()
	await get_tree().process_frame
	_check(get_tree().current_scene == world, "quitting an unsaved world asks for confirmation first")

	var save_button: Button = pause_menu.get_node("%SaveButton")
	save_button.pressed.emit()
	var saves := WorldSaves.list()
	_check(saves.size() == 1 and saves[0].name == "Smoke Test", "Save writes the world to a save file")

	var panel: Control = pause_menu.get_node("%Panel")
	var settings_button: Button = pause_menu.get_node("%SettingsButton")
	await _check_submenu(settings_button, pause_menu.get_node("%SettingsMenu"), panel, "pause menu Settings")
	_check(get_tree().paused, "the world stays paused after closing Settings")

	var load_button: Button = pause_menu.get_node("%LoadButton")
	load_button.pressed.emit()
	await get_tree().process_frame
	var save_list: Control = pause_menu.get_node("%LoadMenu").get_node("%SaveList")
	if not _check(save_list.get_child_count() == 1, "Load lists the saved world"):
		return null
	var details: Label = save_list.get_child(0).get_child(0).get_child(1)
	_check(details.text.begins_with("Year %d · " % world.data.year()), "the save list shows the world's year (%s)" % details.text)
	var terrain := world.data.terrain
	var load_save_button: Button = save_list.get_child(0).get_node("Load")
	load_save_button.pressed.emit()
	var reloaded: World = await _wait_for_scene(WORLD, world)
	if not _check(reloaded != null and not get_tree().paused and reloaded.data.name == "Smoke Test"
			and reloaded.data.terrain == terrain, "loading the save brings the world back, unpaused"):
		return null

	await _press(&"ui_cancel")
	var reloaded_quit: ConfirmButton = reloaded.get_node("%PauseMenu").get_node("%QuitButton")
	reloaded_quit.pressed.emit()
	var main_menu: Node = await _wait_for_scene(MAIN_MENU)
	_check(main_menu != null and not get_tree().paused, "Quit to Main Menu leaves a saved world straight away")
	return main_menu


## Load World on the main menu: enabled with a save, Delete needs two presses, and the
## button disables again once the last save is gone.
func _check_main_menu_load(main_menu: Node) -> void:
	var load_button: Button = main_menu.get_node("%LoadButton")
	_check(not load_button.disabled, "Load World is enabled once a save exists")
	load_button.pressed.emit()
	await get_tree().process_frame
	var save_list: Control = main_menu.get_node("%LoadMenu").get_node("%SaveList")
	var delete_button: ConfirmButton = save_list.get_child(0).get_child(2)
	delete_button.pressed.emit()
	_check(WorldSaves.list().size() == 1, "Delete asks for confirmation first")
	delete_button.pressed.emit()
	_check(WorldSaves.list().is_empty(), "pressing Delete again deletes the save")
	await _press(&"ui_cancel")
	await get_tree().process_frame
	_check(load_button.disabled, "Load World is disabled again once the last save is gone")


## People: bands camped by water, a year of their lives, splitting, moving camp, meeting.
func _check_people() -> void:
	var year := WorldData.DAYS_PER_YEAR
	var world := WorldGenerator.generate(_settings(1234))
	var people := world.people
	var towns := world.towns
	var start := people.count
	var camps := true
	var named := true
	for t in towns.culture.size():
		if towns.culture[t] < 0:
			continue
		var home := towns.home[t]
		camps = camps and world.structure[home] == WorldData.Structure.CAMPFIRE \
				and world.wildlife.water_distance[home] <= 2 and towns.size[t] >= Humans.BAND_MIN
		named = named and not towns.town_name[t].is_empty()
	for i in people.slot_count():
		if people.town[i] >= 0:
			named = named and not people.names[i].is_empty()
			camps = camps and PathFinder.distance(world, people.tile[i], towns.home[people.town[i]]) <= 1
	_check(towns.count() > 0 and start > 0 and camps and world.structure.count(WorldData.Structure.TENT) >= towns.count(),
			"a new world has bands of people camped by water, with a fire and tents (%d people in %d bands)" % [
			start, towns.count()])
	_check(named and world.cultures.count() > 0 and not world.cultures.people_name(0).is_empty()
			and world.chronicle.size() == world.cultures.count(),
			"its peoples, bands and people have names in their own languages, and the chronicle tells of them")

	# A year of their lives.
	WorldSimulation.advance_days(world, year)
	world.changed_tiles.clear()
	var hunted := 0
	for kind: int in Species.Kind.values():
		hunted += world.wildlife.deaths[kind * Wildlife.Death.size() + Wildlife.Death.HUNTED]
	var babies := 0
	for i in people.slot_count():
		if people.town[i] >= 0 and people.born[i] > 0:
			babies += 1
	_check(people.count >= start * 0.7 and hunted > 0,
			"after a year the bands live on, by gathering, foraging, fishing and hunting (%d of %d people, %d animals hunted)" % [
			people.count, start, hunted])
	_check(babies > 0, "mothers in bands that eat well have children (%d born and living)" % babies)

	# A band too big for its land splits, and the two stay kin.
	var big := towns.culture.find(0)
	var seed_value := 1
	while towns.size[big] <= Humans.SPLIT_SIZE:
		people.add(world, big, towns.home[big], world.day - 20 * year, towns.size[big] % 2 == 0, seed_value)
		seed_value += 1
	var bands := towns.count()
	towns._split(world, big, world.day)
	var split_off := -1
	for t in towns.culture.size():
		if towns.culture[t] >= 0 and towns.parent[t] == big and towns.founded[t] == world.day:
			split_off = t
	_check(towns.count() == bands + 1 and split_off >= 0 and towns.culture[split_off] == towns.culture[big]
			and world.relations.affinity(world, big, split_off, world.day) >= Relations.KIN
			and world.chronicle.kinds[world.chronicle.size() - 1] == Chronicle.Kind.SPLIT
			and towns.size[big] <= Humans.SPLIT_SIZE and towns.size[split_off] >= 4,
			"a band too big for its land splits, the two stay kin, and the chronicle tells of it")

	# A hungry band whose land has been stripped moves camp.
	var mover := big
	towns.food[mover] = 0.0
	towns.ration[mover] = 0.5
	for tile in Towns._tiles_within(world, towns.home[mover], Humans.FORAGE_RANGE):
		world.forage[tile] = 0.0
		world.forage_grown[tile] = Wildlife.growing_days(world.day)
		world.food[tile] = 0.0
	var old_home := towns.home[mover]
	towns._consider_moving(world, mover, world.day)
	var someone := people.members(mover)[0]
	_check(towns.home[mover] != old_home and world.structure[towns.home[mover]] == WorldData.Structure.CAMPFIRE
			and world.structure[old_home] == WorldData.Structure.NONE and people.task[someone] == People.Task.MOVE,
			"a hungry band whose land is stripped moves camp, and its people set off for the new one")

	# Bands of different peoples that come near each other meet.
	var a := towns.culture.find(0)
	var b := towns.culture.find(1)
	var met_before := world.relations.knows(a, b)
	var near_a := Towns._tiles_within(world, towns.home[a], 3)
	towns.home[b] = near_a[near_a.size() - 1]
	towns._meet_neighbours(world, a, world.day)
	_check(world.relations.knows(a, b) and (met_before or world.chronicle.kinds[world.chronicle.size() - 1] == Chronicle.Kind.CONTACT),
			"bands of different peoples that come near each other meet, and the chronicle tells of it")

	# The band on the move has a canoe to ferry its people over the water; the other, far
	# from its people now, has them walk the long way to its new camp.
	towns.items[mover * Items.Kind.size() + Items.Kind.CANOE] += 1
	_check_walks_alike(world, 30, "bands moving camp, by canoe and on foot,")


## Knowledge and building: bands learn by doing and from the bands they know, what they
## know helps them, and bands that can store food and build huts settle down and build.
func _check_knowledge() -> void:
	var world := WorldGenerator.generate(_settings(1234))
	WorldSimulation.prepare(world)
	var towns := world.towns
	var day := world.day
	var techs := Knowledge.Tech.size()
	var a := towns.culture.find(0)
	var b := towns.culture.find(1)
	_check(towns.known[a] == 0 and Knowledge.age(towns.known[a]) == "Old Stone Age"
			and Knowledge.can_learn(0, 0, Knowledge.Tech.SPEARS) and not Knowledge.can_learn(0, 0, Knowledge.Tech.BOWS),
			"bands start out knowing only the old ways, and some things must be learned before others")

	# Hunting teaches fire-hardened spears, and only then bows. A spear is a tool: once they
	# know how, they make one, and the chronicle tells of their first.
	for trip in int(Knowledge.LESSONS[Knowledge.Tech.SPEARS]) - 1:
		towns.learn_by_doing(world, a, Towns.Job.HUNT, day)
	var not_yet := not towns.knows(a, Knowledge.Tech.SPEARS) and towns.lessons[a * techs + Knowledge.Tech.BOWS] == 0.0
	towns.wood[a] = 50.0
	towns.learn_by_doing(world, a, Towns.Job.HUNT, day)
	var making := towns.craft_kind[a] == Items.Kind.SPEAR
	while towns.craft(world, a, Humans.TURN_DAYS, day):
		pass
	var last := world.chronicle.size() - 1
	_check(not_yet and towns.knows(a, Knowledge.Tech.SPEARS) and making and towns.tool_count(a, Items.Kind.SPEAR) == 1
			and world.chronicle.kinds[last] == Chronicle.Kind.MADE and "made their first spear." in world.chronicle.texts[last],
			"hunting teaches a band to harden spears in the fire, before it can learn bows, and it makes its first spear")

	# What a band knows spreads to the bands it knows: in about a year to its own people,
	# more slowly to strangers.
	towns._learn(world, a, Knowledge.Tech.DRYING, day, -1)
	var kin := towns._new_town(world, towns.culture[a], towns.home[a], day, a, 7)
	world.relations.meet(a, kin, day)
	world.relations.meet(a, b, day)
	for month in 13:
		towns._learn_from_neighbours(world, kin, day)
		towns._learn_from_neighbours(world, b, day)
	last = world.chronicle.size() - 1
	_check(towns.knows(kin, Knowledge.Tech.DRYING) and not towns.knows(b, Knowledge.Tech.DRYING)
			and towns.lessons[b * techs + Knowledge.Tech.DRYING] > 0.0
			and world.chronicle.texts[last].ends_with(" from %s." % towns.town_name[a]),
			"what a band knows spreads to the bands it knows, faster to its own people than to strangers")
	towns._end(world, kin, day, false)

	# What they know helps them: a basket carries more and an axe cuts more firewood (for
	# whoever takes one), dried food keeps longer, and storage pits and pots longer still.
	var worker := world.people.members(b)[0]
	world.people.job[worker] = Towns.Job.GATHER
	var bare_hands := world.people._load(world, worker)
	world.people.tool[worker] = Items.Kind.BASKET + 1
	var with_basket := world.people._load(world, worker)
	world.people.job[worker] = Towns.Job.WOOD
	world.people.tool[worker] = 0
	var no_axe := world.people._load(world, worker)
	world.people.tool[worker] = Items.Kind.AXE + 1
	var with_axe := world.people._load(world, worker)
	world.people.tool[worker] = 0
	world.people.job[worker] = Towns.Job.NONE
	var fresh := towns.spoiling(b)
	towns.known[b] |= 1 << Knowledge.Tech.BASKETS | 1 << Knowledge.Tech.AXES | 1 << Knowledge.Tech.DRYING
	var dried := towns.spoiling(b)
	var pits := ceili(towns.size[b] / float(Knowledge.PIT_HOLDS))
	for tile in Towns._tiles_within(world, towns.home[b], 2):
		if pits > 0 and world.structure[tile] == WorldData.Structure.NONE:
			world.structure[tile] = WorldData.Structure.STORAGE_PIT
			pits -= 1
	towns._count_buildings(world, b)
	var pitted := towns.spoiling(b)
	towns.items[b * Items.Kind.size() + Items.Kind.POT] = ceili(towns.food[b] / Items.POT_HOLDS)
	_check(is_equal_approx(with_basket, bare_hands * Knowledge.BASKET_LOAD) and is_equal_approx(with_axe, no_axe * Knowledge.AXE_CUT)
			and is_equal_approx(dried, fresh * Knowledge.DRIED_SPOILING) and is_equal_approx(pitted, dried * 0.5)
			and is_equal_approx(towns.spoiling(b), pitted * 0.5),
			"a basket carries more and an axe cuts more, dried food keeps longer, and storage pits and pots longer still")
	var old_ways := Knowledge.age(towns.known[b])
	towns.known[b] |= 1 << Knowledge.Tech.NETS
	_check(old_ways == "Old Stone Age" and Knowledge.age(towns.known[b]) == "Middle Stone Age",
			"a band that comes to know baskets, drying and nets is in the Middle Stone Age")

	# A band that knows huts and how to keep food settles down as a homestead, where there's
	# wood around to build with. (Fed, so it doesn't split or move instead.)
	var c := -1
	var bare := -1
	for t in towns.culture.size():
		if towns.culture[t] < 0 or t == b or towns.size[t] < Humans.BAND_MIN:
			continue
		if towns._wood_around(world, t) >= Humans.SETTLE_WOOD * towns.size[t]:
			c = t if c < 0 else c
		elif bare < 0:
			bare = t
	for t: int in [c, bare]:
		if t >= 0:
			towns.known[t] |= 1 << Knowledge.Tech.AXES | 1 << Knowledge.Tech.HUTS | 1 << Knowledge.Tech.DRYING
			towns.food[t] = 30.0 * towns.size[t]
			towns.ration[t] = 1.0
			towns._monthly(world, t, day)
	_check(c >= 0 and bare >= 0 and towns.settled[c] == 1 and towns.settled[bare] == 0
			and _chronicled(world, Chronicle.Kind.SETTLED, c) and towns.title(world, c).contains(", a homestead of "),
			"a band that knows huts and how to keep food settles down where there's wood to build with, and the chronicle tells of it")
	if c < 0:
		return

	# With the wood and clay to hand, the homestead starts a hut by the fire, and its people
	# build it.
	towns.wood[c] = 100.0
	towns.clay[c] = 20.0
	towns.stone[c] = 20.0
	towns._monthly(world, c, day + WorldData.DAYS_PER_MONTH)
	var going_up: Array = towns.building(c)
	var site := towns.site_tile[towns.site_town.find(c)] if towns.site_town.has(c) else -1
	_check(going_up[0] == WorldData.Structure.HUT and site >= 0 and world.structure[site] == WorldData.Structure.SITE
			and PathFinder.distance(world, site, towns.home[c]) == 1,
			"with wood and clay to hand, a homestead starts building a hut by the fire")
	WorldSimulation.advance_days(world, WorldData.DAYS_PER_MONTH)
	_check(world.structure[site] == WorldData.Structure.HUT and towns._count(world, c, WorldData.Structure.HUT) >= 1
			and _chronicled(world, Chronicle.Kind.BUILT, c) and towns.buildings_text(world, c).contains("hut"),
			"its people build the hut within a month, and the chronicle tells of it")


## Tools, farming and water: bands make the tools they know and lend them out, sow gardens
## in spring that yield less than plots (and more beside a ditch), reap and bring the
## harvest home, lay out plots and become villages, need water at camp (or a well), and
## animals cut off from water die of thirst. Raids burn buildings, which are repaired, and
## abandoned camps fall into ruin. Tools survive a save, and older saves get them.
func _check_farming() -> void:
	var world := WorldGenerator.generate(_settings(1234))
	WorldSimulation.prepare(world)
	var towns := world.towns
	var people := world.people
	var day := world.day
	var t := towns.culture.find(0)
	var kinds := Items.Kind.size()

	# Tools: a band that knows baskets makes them, and lends one to a gatherer for a trip.
	towns.known[t] |= 1 << Knowledge.Tech.BASKETS
	towns._choose_tool(t)
	var making := towns.craft_kind[t] == Items.Kind.BASKET
	while towns.craft(world, t, Humans.TURN_DAYS, day):
		pass
	var gatherer := people.members(t)[0]
	people.job[gatherer] = Towns.Job.GATHER
	people._take_tool(world, gatherer, t)
	var lent := people.tool[gatherer] == Items.Kind.BASKET + 1 and towns.in_use[t * kinds + Items.Kind.BASKET] == 1
	people._place(world, gatherer, towns.home[t])
	people.task[gatherer] = People.Task.RETURN
	people._return(world, gatherer, t, day)
	_check(making and towns.tool_count(t, Items.Kind.BASKET) >= 1 and lent and people.tool[gatherer] == 0
			and towns.in_use[t * kinds + Items.Kind.BASKET] == 0 and _told(world, Chronicle.Kind.MADE, t, "first basket"),
			"a band that knows baskets makes them, lends one to a gatherer for a trip, and gets it back")

	# Gardens: in spring a band that knows them sows one beside its camp, from wild seed.
	towns.known[t] |= 1 << Knowledge.Tech.GARDENS
	towns._find_places(world, t)
	var garden := towns._farm_work(world, t, day, towns.home[t])
	var sowed := garden >= 0 and towns.sow(world, t, garden)
	_check(sowed and world.terrain[garden] == WorldData.Terrain.FARMLAND and world.structure[garden] == WorldData.Structure.GARDEN
			and world.vegetation[garden] in Plants.CROPS and _told(world, Chronicle.Kind.FARMED, t, "first garden"),
			"in spring a band that knows gardens sows one beside its camp")

	# A garden yields half what a plot does, and a ditch beside a field half as much again.
	var plots := _plot(WorldData.Vegetation.GRASS, 0.8, Vector2i(8, 6))
	plots.ensure_neighbour_table()
	for cell: Vector2i in [Vector2i(1, 1), Vector2i(4, 1), Vector2i(4, 4)]:
		WorldSimulation.sow_crop(plots, cell, WorldData.Vegetation.WHEAT)
	plots.structure[plots.index_of(Vector2i(1, 1))] = WorldData.Structure.GARDEN
	plots.structure[plots.index_of(Vector2i(5, 4))] = WorldData.Structure.DITCH
	_advance_to(plots, 6 * WorldData.DAYS_PER_MONTH + 1)  # Through the first month wheat is ripe.
	var plot_crop := plots.food[plots.index_of(Vector2i(4, 1))]
	_check(plot_crop > 0.0 and is_equal_approx(plots.food[plots.index_of(Vector2i(1, 1))], plot_crop * WorldSimulation.GARDEN_YIELD)
			and is_equal_approx(plots.food[plots.index_of(Vector2i(4, 4))], plot_crop * WorldSimulation.IRRIGATED_YIELD),
			"a garden yields half what a plot does, and a field beside a ditch half as much again (%.2f, %.2f, %.2f)" % [
			plots.food[plots.index_of(Vector2i(1, 1))], plot_crop, plots.food[plots.index_of(Vector2i(4, 4))]])

	# A farmer reaps a ripe field and brings the harvest home.
	world.food[garden] = 3.0
	world.plant_age[garden] = WorldSimulation.FoodStage.RIPE
	var farmer := people.members(t)[1]
	people.job[farmer] = Towns.Job.FARM
	people.target[farmer] = garden
	people.task[farmer] = People.Task.WORK
	people._place(world, farmer, garden)
	people._farm(world, farmer, t, day)
	var reaped := people.carried[farmer]
	var stores := towns.food[t]
	people._place(world, farmer, towns.home[t])
	people.task[farmer] = People.Task.RETURN
	people._return(world, farmer, t, day)
	_check(reaped > 0.0 and is_equal_approx(towns.food[t], stores + reaped) and world.food[garden] < 3.0,
			"a farmer reaps a ripe field and brings the harvest home (%.0f days of food)" % reaped)

	# A homestead that knows plots lays them out, and its gardens become plots as they're sown
	# again; with four fields it becomes a village.
	towns.settled[t] = 1
	towns.known[t] |= 1 << Knowledge.Tech.DIGGING_STICKS | 1 << Knowledge.Tech.FIELDS | 1 << Knowledge.Tech.HUTS
	WorldSimulation.harvest_crop(world, world.cell_of(garden))
	towns.sow(world, t, garden)
	var laid_out := 0
	for site in towns._field_sites[t]:
		if laid_out < 4 and Towns.sowable(world, site) and towns.sow(world, t, site):
			laid_out += 1
	towns.food[t] = 60.0 * towns.size[t]
	towns.ration[t] = 1.0
	towns._monthly(world, t, day)
	_check(world.structure[garden] == WorldData.Structure.NONE and laid_out == 4 and towns.settled[t] == 2
			and towns.title(world, t).contains(", a village of ") and _told(world, Chronicle.Kind.VILLAGE, t, "became a village")
			and _told(world, Chronicle.Kind.FARMED, t, "first plots"),
			"a homestead that knows plots lays them out, its gardens become plots, and with four fields it's a village")
	_check(Knowledge.age(1 << Knowledge.Tech.FIELDS | 1 << Knowledge.Tech.HOES | 1 << Knowledge.Tech.SICKLES) == "New Stone Age",
			"a town that knows plots, hoes and sickles is in the New Stone Age")

	# Water: a camp needs it within reach, or a well (which comes first); without it, people
	# die of thirst and the band moves.
	var w := towns.culture.find(1)
	var dry := -1
	var parched := -1
	for i in Towns._tiles_within(world, towns.home[w], 16):
		var away := world.wildlife.water_distance[i]
		if dry < 0 and away > Humans.WATER_RANGE + 1 and away <= Humans.WELL_RANGE and Towns._open(world, i):
			dry = i
		if parched < 0 and away > Humans.WELL_RANGE + 2 and Towns._open(world, i):
			parched = i
	var wet_home := towns.home[w]
	towns._strike_camp(world, w)
	towns.home[w] = dry
	towns._count_buildings(world, w)
	var no_water := not towns.has_water(world, w)
	towns.known[w] |= 1 << Knowledge.Tech.WELLS
	var fetching := towns.has_water(world, w)
	towns.wood[w] = 100.0
	towns.stone[w] = 20.0
	towns.settled[w] = 1
	towns._plan_building(world, w, day)
	_check(dry >= 0 and no_water and fetching and towns.building(w)[0] == WorldData.Structure.WELL,
			"a band needs water near its camp, or (knowing wells) fetches it while it digs a well, first of all")
	for k in range(towns.site_tile.size() - 1, -1, -1):
		if towns.site_town[k] == w:
			world.structure[towns.site_tile[k]] = WorldData.Structure.NONE
			towns._remove_site(k)
	if parched >= 0:
		towns.known[w] &= ~(1 << Knowledge.Tech.WELLS)
		towns.settled[w] = 0
		towns.home[w] = parched
		var thirsty_before: int = people.deaths[People.Death.THIRST]
		_run_while(world, func() -> bool: return true, WorldData.DAYS_PER_MONTH + 1)
		_check(people.deaths[People.Death.THIRST] > thirsty_before and towns.has_water(world, w),
				"a band with no water at its camp loses people to thirst, and moves to water")
	towns.home[w] = wet_home

	# Animals cut off from water for months weaken, and die of thirst.
	var wildlife := world.wildlife
	var deer := wildlife.species.find(Species.Kind.DEER)
	wildlife.thirst[deer] = 255
	wildlife.energy[deer] = 0.01
	var thirst_deaths: int = wildlife.deaths[Species.Kind.DEER * Wildlife.Death.size() + Wildlife.Death.THIRST]
	_check(wildlife._parched(deer, Species.Kind.DEER) and wildlife.species[deer] == Species.NONE
			and wildlife.deaths[Species.Kind.DEER * Wildlife.Death.size() + Wildlife.Death.THIRST] == thirst_deaths + 1,
			"an animal cut off from water for months weakens and dies of thirst")

	# Raids burn buildings, which the band repairs first; an abandoned camp falls into ruin.
	var h := towns.culture.find(0, t + 1)
	var hut := Towns._around(world, towns.home[h])[0]
	world.structure[hut] = WorldData.Structure.HUT
	towns._count_buildings(world, h)
	towns.settled[h] = 1
	towns.known[h] |= 1 << Knowledge.Tech.HUTS
	towns.wood[h] = 100.0
	towns.clay[h] = 20.0
	var burned := towns.damage_camp(world, h, day)
	var damaged := world.structure[hut] == WorldData.Structure.DAMAGED_HUT
	var remembered := BuildingStyles.former(world, hut) == WorldData.Structure.HUT and not BuildingStyles.flooded(world, hut) \
			and BuildingStyles.describe_tile(world, hut).begins_with("a burned ") \
			and is_equal_approx(Towns.repair_share(world, hut, WorldData.Structure.HUT), Humans.REPAIR_SHARES[WorldData.Structure.HUT])
	towns._plan_building(world, h, day)
	var repairing := world.structure[hut] == WorldData.Structure.SITE and not world.remains.has(hut)
	towns.build(world, h, hut, Humans.BUILD_DAYS[WorldData.Structure.HUT], day)
	var repaired := world.structure[hut] == WorldData.Structure.HUT
	towns._strike_camp(world, h)
	_check(burned == "a hut" and damaged and remembered and repairing and repaired
			and world.structure[hut] == WorldData.Structure.RUIN and BuildingStyles.former(world, hut) == WorldData.Structure.HUT
			and BuildingStyles.describe_tile(world, hut).begins_with("the ruin of a"),
			"raiders' fires leave buildings damaged until they're repaired, and an abandoned camp falls into ruin, each remembering what stood there (%s)"
			% BuildingStyles.describe_tile(world, hut))

	# Tools, and the tool being made, survive a save; older saves get the tools they know.
	towns._choose_tool(t)
	people.tool[gatherer] = Items.Kind.BASKET + 1
	towns.in_use[t * kinds + Items.Kind.BASKET] += 1
	world.name = "Farming"
	var saved := WorldSaves.save(world) == OK
	var back := WorldSaves.load_world(world.save_id) if saved else null
	_check(back != null and back.towns.items == towns.items and back.towns.made == towns.made
			and back.towns.craft_kind == towns.craft_kind and back.towns.craft_work == towns.craft_work
			and back.people.tool == people.tool and back.towns.settled == towns.settled,
			"tools, and the tools being made and carried, load back exactly")
	_check(back != null and not world.remains.is_empty() and back.remains == world.remains,
			"what stood on burned and ruined tiles loads back exactly (%d remembered)" % world.remains.size())
	if saved:
		var reader := FileAccess.open_compressed(WorldSaves._path(world.save_id), FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
		var parts := [reader.get_var(), reader.get_var(), reader.get_var(), reader.get_var()]
		reader.close()
		parts[0].version = 9
		for layer: String in WorldSaves.TOWN_LAYERS_10.keys() + ["items"]:
			parts[3].towns.erase(layer)
		for layer: String in WorldSaves.PEOPLE_LAYERS_10:
			parts[3].people.erase(layer)
		var writer := FileAccess.open_compressed(WorldSaves._path("version-9"), FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
		for part: Variant in parts:
			writer.store_var(part)
		writer.close()
		var ninth := WorldSaves.load_world("version-9")
		if ninth != null:
			WorldSimulation.prepare(ninth)
		_check(ninth != null and ninth.towns.tool_count(t, Items.Kind.BASKET) == ninth.towns.tools_wanted(t, Items.Kind.BASKET)
				and ninth.towns.tool_count(t, Items.Kind.BASKET) > 0 and ninth.people.tool.count(0) == ninth.people.tool.size(),
				"saves from before tools still load, and each band gets the tools its knowledge allows")
		WorldSaves.delete("version-9")
		WorldSaves.delete(world.save_id)


## Herding and the plough, on a Small world: a band that knows how to keep cattle but has
## none sends people to catch some, and they bring one home alive; tame animals are nobody's
## prey, graze around their camp, are watered and kept off the crops; each month their town
## takes their milk and slaughters what it doesn't want, and it builds them a pen; kin give a
## pair, a splitting band takes a share, raiders drive cattle off and riders fight harder; a
## sower with a plough and an ox sows six fields; herds go wild when their town is no more,
## and survive a save, while older saves load with every animal wild.
func _check_herding() -> void:
	var world := WorldGenerator.generate(_settings(1234))
	WorldSimulation.prepare(world)
	var towns := world.towns
	var people := world.people
	var wildlife := world.wildlife
	var day := world.day
	var cow := Species.Kind.COW
	var bands := _live_bands(world)
	var t := bands[0]
	var home := towns.home[t]
	towns.known[t] |= 1 << Knowledge.Tech.CATTLE

	# A wild herd a few tiles from camp.
	var pasture := -1
	for i in Towns._tiles_within(world, home, 12):
		if PathFinder.distance(world, home, i) >= 6 and world.terrain[i] == WorldData.Terrain.GRASS \
				and world.structure[i] == WorldData.Structure.NONE:
			pasture = i
			break
	wildlife.add_group(world, cow, pasture, 6)
	var wild_herd := -1
	for i in wildlife.animals_near(world, world.cell_of(pasture), 1):
		if wildlife.species[i] == cow and wildlife.herd_size[wildlife.herd[i]] == 6:
			wild_herd = wildlife.herd[i]
	towns._tend_herds(world, t, day, [])
	var sent := Vector2i(Towns.Job.NONE, -1)
	for person in people.members(t):
		for d in 30:
			var work := towns.find_work(world, t, person, day + d)
			if work.x == Towns.Job.TAME:
				sent = work
				break
		if sent.x == Towns.Job.TAME:
			break
	_check(wild_herd >= 0 and towns.taming(t) == cow and towns.taming_sex(t) == 2 and sent.x == Towns.Job.TAME
			and wildlife.herd_species[-1 - sent.y] == cow and wildlife.herd_owner[-1 - sent.y] < 0,
			"a band that knows how to herd cattle, but has none, sends people to catch some")

	# A catcher closes in, picks out an animal, and with luck brings it home alive.
	var catcher := people.members(t)[0]
	people.job[catcher] = Towns.Job.TAME
	people.task[catcher] = People.Task.HUNT
	people.target[catcher] = -1 - wild_herd
	var called := people.describe(world, catcher, day).contains("taming cattle")
	for d in 120:
		if people.task[catcher] != People.Task.HUNT:
			break
		people.busy[catcher] = 0
		people._hunt(world, catcher, t, day + d)
	var cattle := towns.herd_animals(world, t)
	_check(called and cattle.size() == 1 and wildlife.owner_of(cattle[0]) == t and wildlife.tame_counts[cow] == 1
			and towns.taming_sex(t) == 1 - wildlife.male[cattle[0]] and _told(world, Chronicle.Kind.TAMED, t, "began to herd cattle"),
			"a catcher brings a wild cow home alive, and the band wants one of the other sex next (%d caught)" % cattle.size())

	# The rest of the herd, and they're nobody's prey.
	for i in wildlife._members(wild_herd):
		towns.tamed(world, t, i, day)
	cattle = towns.herd_animals(world, t)
	var tame_herd := wildlife.herd[cattle[0]]
	wildlife._prey_indexed = -1000
	var prey := wildlife._find_prey(world, wildlife.tile[cattle[0]], day)
	_check(cattle.size() == 6 and not wildlife.groups_near(world, wildlife.group_position(tame_herd), 4).has(tame_herd)
			and not wildlife._is_prey(cattle[0]) and (prey < 0 or wildlife.owner_of(prey) < 0) and wildlife.tame_counts[cow] == 6
			and wildlife.describe(cattle[0], day, towns.town_name[t]).contains("%s's herd of 6" % towns.town_name[t]),
			"tame cattle are nobody's prey: neither wolves nor hunters go after them")

	# Their keepers keep them off the crops, water them, and keep them round the camp.
	var field := pasture
	world.terrain[field] = WorldData.Terrain.FARMLAND
	world.vegetation[field] = WorldData.Vegetation.WHEAT
	world.food[field] = 2.0
	wildlife._eat(world, cattle[0], cow, field, day, Wildlife.growing_days(day), true)
	var spared := world.food[field] == 2.0
	wildlife._eat(world, cattle[0], cow, field, day, Wildlife.growing_days(day), false)
	var eaten := world.food[field] < 2.0
	world.terrain[field] = WorldData.Terrain.GRASS
	world.vegetation[field] = WorldData.Vegetation.GRASS
	world.food[field] = 0.0
	for d in 90:
		wildlife.advance_day(world)
		world.day += 1
	day = world.day
	var near := true
	var watered := true
	for i in towns.herd_animals(world, t):
		near = near and PathFinder.distance(world, wildlife.tile[i], home) <= Humans.TAME_RANGE + Species.RANGE[cow] + 3
		watered = watered and wildlife.thirst[i] == 0
	_check(spared and eaten and near and watered and towns.herd_animals(world, t).size() >= 5,
			"tame cattle are kept off the crops, watered, and graze round their camp")

	# Each month the town takes their milk and slaughters those it doesn't want, keeping a
	# breeding pair.
	wildlife.add_group(world, cow, pasture, 6)
	for i in wildlife.animals_near(world, world.cell_of(pasture), 1):
		if wildlife.species[i] == cow and wildlife.owner_of(i) < 0:
			towns.tamed(world, t, i, day)
	var herd_before := towns.herd_animals(world, t).size()
	var wanted := maxi(mini(ceili(Humans.KEPT_PER_HEAD[cow] * towns.size[t]), Species.GROUP_MAX[cow]), 2)
	var slaughtered: int = wildlife.deaths[cow * Wildlife.Death.size() + Wildlife.Death.SLAUGHTERED]
	var stores := towns.food[t]
	towns._tend_herds(world, t, day, towns.herd_animals(world, t))
	var sexes := [0, 0]
	for i in towns.herd_animals(world, t):
		sexes[wildlife.male[i]] += 1
	_check(herd_before > wanted and towns.herd_animals(world, t).size() == wanted and sexes[0] > 0 and sexes[1] > 0
			and wildlife.deaths[cow * Wildlife.Death.size() + Wildlife.Death.SLAUGHTERED] == slaughtered + herd_before - wanted
			and towns.food[t] > stores + Humans.MEAT_DAYS[cow] * 0.5 * (herd_before - wanted) and towns.livestock(t) == wanted,
			"each month a town milks its cows and slaughters the cattle it doesn't want, keeping a breeding pair (%d of %d)" % [
			towns.herd_animals(world, t).size(), herd_before])

	# A homestead with animals builds them a pen, which becomes their home.
	towns.settled[t] = 1
	towns.wood[t] = 100.0
	towns._plan_building(world, t, day)
	var pen := -1
	if towns.building(t)[0] == WorldData.Structure.PEN:
		for k in towns.site_tile.size():
			if towns.site_town[k] == t:
				pen = towns.site_tile[k]
		towns.build(world, t, pen, Humans.BUILD_DAYS[WorldData.Structure.PEN], day)
	_check(pen >= 0 and world.structure[pen] == WorldData.Structure.PEN and towns.herd_home(t) == pen
			and wildlife.herd_home[wildlife.herd[towns.herd_animals(world, t)[0]]] == pen
			and towns.buildings_text(world, t).contains("a pen") and towns.herds_text(world, t).contains("(kept in a pen)")
			and _told(world, Chronicle.Kind.BUILT, t, "first pen"),
			"a homestead with animals builds them a pen, and they make it their home")

	# A sower with a plough and an ox to pull it sows six fields a turn, and a town with
	# ploughs lays out more fields.
	towns.known[t] |= 1 << Knowledge.Tech.FIELDS | 1 << Knowledge.Tech.HOES | 1 << Knowledge.Tech.PLOUGH \
			| 1 << Knowledge.Tech.GARDENS
	towns._find_places(world, t)
	var plots := towns.fields_wanted(t)
	towns.items[t * Items.Kind.size() + Items.Kind.PLOUGH] = 1
	var more_plots := towns.fields_wanted(t)
	var site := -1
	for candidate in towns._field_sites[t]:
		var open := 0
		for next in Towns._around(world, candidate):
			if Towns.sowable(world, next) and PathFinder.distance(world, next, home) >= Humans.FIELD_NEAR:
				open += 1
		if open >= Knowledge.PLOUGH_SOWS and Towns.sowable(world, candidate):
			site = candidate
			break
	var sower := people.members(t)[1]
	people.job[sower] = Towns.Job.FARM
	people.target[sower] = site
	people.task[sower] = People.Task.WORK
	people._take_tool(world, sower, t)
	var ploughing := people.tool[sower] == Items.Kind.PLOUGH + 1
	people._place(world, sower, site)
	var farmland := 0
	for i in Towns._tiles_within(world, site, 1):
		farmland -= 1 if world.terrain[i] == WorldData.Terrain.FARMLAND else 0
	people._farm(world, sower, t, day)
	for i in Towns._tiles_within(world, site, 1):
		farmland += 1 if world.terrain[i] == WorldData.Terrain.FARMLAND else 0
	_check(site >= 0 and ploughing and farmland == Knowledge.PLOUGH_SOWS and more_plots > plots,
			"a sower with a plough and an ox sows %d fields a turn, and ploughs mean more fields (%d sown, %d to %d plots)" % [
			Knowledge.PLOUGH_SOWS, farmland, plots, more_plots])

	# Kin who keep cattle give a pair to a band of their people that knows how but has none.
	var u := -1
	for o in bands:
		if o != t and towns.culture[o] == towns.culture[t] \
				and PathFinder.distance(world, home, towns.home[o]) <= Humans.SHARING_RANGE:
			u = o
			break
	towns.known[u] |= 1 << Knowledge.Tech.CATTLE
	towns._tend_herds(world, u, day, [])
	_check(u >= 0 and towns.herd_animals(world, u).size() >= 1 and _told(world, Chronicle.Kind.TAMED, u, "from " + towns.town_name[t]),
			"kin who keep cattle give some to a band of their people that knows how but has none")

	# A band that splits takes a share of the herd, never the last of a sex.
	var ours := towns.herd_animals(world, t).size()
	var theirs := towns.herd_animals(world, u).size()
	towns._share_herds(world, t, u, 0.4)
	var given := ours - towns.herd_animals(world, t).size()
	sexes = [0, 0]
	for i in towns.herd_animals(world, t):
		sexes[wildlife.male[i]] += 1
	_check(given > 0 and given <= int(ours * 0.4) and towns.herd_animals(world, u).size() == theirs + given
			and sexes[0] > 0 and sexes[1] > 0, "a band that splits takes a share of the herd, never the last bull or cow")

	# Raiders who win drive off cattle, and riders fight harder.
	var r := -1
	for o in bands:
		if o != t and o != u and towns.herd_animals(world, o).is_empty():
			r = o
			break
	var before := towns.herd_animals(world, t).size()
	var driven := towns.drive_off(world, t, r)
	var taken := mini(before, Humans.DRIVEN_OFF)
	towns._horses[r] = 4
	_check(driven == Towns.animals_text(cow, taken) and towns.herd_animals(world, t).size() == before - taken
			and towns.herd_animals(world, r).size() == taken
			and is_equal_approx(Diplomacy._horseback(towns, r, 4), Diplomacy.HORSEBACK)
			and is_equal_approx(Diplomacy._horseback(towns, r, 8), 1.0 + (Diplomacy.HORSEBACK - 1.0) * 0.5),
			"raiders who win drive off cattle (%s), and riders fight harder" % driven)

	# A town's herds go wild when it is no more.
	var gone := towns.herd_animals(world, r)
	var tame := wildlife.tame_counts[cow]
	for i in people.members(r):
		people.remove(world, i, People.Death.ILLNESS)
	towns._end(world, r, day, true)
	_check(not gone.is_empty() and wildlife.owner_of(gone[0]) < 0 and wildlife.tame_counts[cow] == tame - gone.size(),
			"when a town is no more, its herds go wild")

	# Herds survive a save; older saves load with every animal wild.
	world.name = "Herding"
	var saved := WorldSaves.save(world) == OK
	var back := WorldSaves.load_world(world.save_id) if saved else null
	if back != null:
		WorldSimulation.prepare(back)
	_check(back != null and back.wildlife.herd_owner == wildlife.herd_owner and back.wildlife.tame_counts == wildlife.tame_counts
			and back.towns.herd_home(t) == pen and back.towns.livestock(t) == towns.herd_animals(world, t).size(),
			"tame herds, and whose they are, load back exactly")
	if saved:
		var reader := FileAccess.open_compressed(WorldSaves._path(world.save_id), FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
		var parts := [reader.get_var(), reader.get_var(), reader.get_var(), reader.get_var()]
		reader.close()
		parts[0].version = 10
		parts[2].erase("herd_owner")
		var writer := FileAccess.open_compressed(WorldSaves._path("version-10"), FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
		for part: Variant in parts:
			writer.store_var(part)
		writer.close()
		var tenth := WorldSaves.load_world("version-10")
		if tenth != null:
			WorldSimulation.prepare(tenth)
		_check(tenth != null and tenth.wildlife.herd_owner.count(-1) == tenth.wildlife.herd_owner.size()
				and tenth.wildlife.tame_counts.count(0) == Species.Kind.size() and tenth.towns.livestock(t) == 0,
				"saves from before herding still load, with every animal wild")
		WorldSaves.delete("version-10")
		WorldSaves.delete(world.save_id)


## Boats: the land is split into regions people can walk around, and a boat crosses the
## water between them; towns work only their own region, but with boats settle across the
## water, and send parties over it; a fisher with a canoe fishes out on the water; people in
## boats, and the gear people carry, are drawn; and saves from before techs or tools were
## added load with them spread out.
func _check_boats() -> void:
	# A strait of deep water, five tiles wide, between two shores.
	var strait := WorldData.new(Vector2i(48, 24), 7)
	strait.terrain.fill(WorldData.Terrain.GRASS)
	strait.vegetation.fill(WorldData.Vegetation.GRASS)
	strait.fertility.fill(0.6)
	strait.natural_fertility.fill(0.6)
	for y in 24:
		for x in range(21, 28):
			var deep := x >= 22 and x <= 26
			strait.terrain[strait.index_of(Vector2i(x, y))] = WorldData.Terrain.DEEP_WATER if deep \
					else WorldData.Terrain.SHALLOW_WATER
		for x: int in [8, 9, 30]:  # Woods on both shores, within reach of a camp on the west one.
			strait.vegetation[strait.index_of(Vector2i(x, y))] = WorldData.Vegetation.TREES
	strait.ensure_neighbour_table()
	strait.wildlife.prepare(strait)
	var regions := strait.ensure_regions()
	var west := strait.index_of(Vector2i(14, 12))
	var east := strait.index_of(Vector2i(34, 12))
	var on_foot := PathFinder.find(strait, strait.neighbour_table, west, east, Humans.ACCESS, 2000)
	var by_boat := PathFinder.find(strait, strait.neighbour_table, west, east, Humans.BOAT_ACCESS, 2000)
	_check(regions[west] >= 0 and regions[east] >= 0 and regions[west] != regions[east]
			and regions[strait.index_of(Vector2i(24, 12))] == -1 and regions[strait.index_of(Vector2i(21, 12))] == regions[west]
			and (on_foot.is_empty() or on_foot[-1] != east) and not by_boat.is_empty() and by_boat[-1] == east,
			"deep water splits the land into regions; on foot there's no way across, and in a boat there is")
	# A town on the west shore works its own shore, not the far one, and fishes the water.
	var people := strait.cultures.add(11)
	var t := strait.towns._new_town(strait, people, strait.index_of(Vector2i(18, 12)), 0, -1, 5)
	var far_trees := 0
	for i: int in strait.towns._trees[t]:
		if regions[i] != regions[west]:
			far_trees += 1
	var water := 0
	for i: int in strait.towns._waters[t]:
		if strait.terrain[i] == WorldData.Terrain.DEEP_WATER:
			water += 1
	_check(not strait.towns._trees[t].is_empty() and far_trees == 0 and water > 0,
			"a town works only the land it can walk to, and lists the water its canoes can fish")
	# Without boats a new camp stays on this shore; with them it may be across the water.
	var rng := RandomNumberGenerator.new()
	var same_shore := true
	var crossed := false
	for attempt in 40:
		rng.seed = attempt
		var walked := strait.towns._find_site(strait, rng, west, 5, 30, PackedInt32Array(), 0, 0)
		same_shore = same_shore and (walked < 0 or regions[walked] == regions[west])
		rng.seed = attempt
		var sailed := strait.towns._find_site(strait, rng, west, 5, 30, PackedInt32Array(), 0, 0, Humans.WATER_RANGE, true)
		crossed = crossed or (sailed >= 0 and regions[sailed] == regions[east])
	_check(same_shore and crossed, "without boats a band makes camp on its own shore; with them, across the water too")

	# On a real world: rafts, then canoes, and fishing out on the water.
	var world := WorldGenerator.generate(_settings(1234))
	WorldSimulation.prepare(world)
	var towns := world.towns
	var folk := world.people
	var day := world.day
	var bands := _live_bands(world)
	var b := bands[0]
	towns.known[b] |= 1 << Knowledge.Tech.AXES | 1 << Knowledge.Tech.BASKETS | 1 << Knowledge.Tech.RAFTS
	towns.wood[b] = 50.0
	towns.craft_kind[b] = Towns.NO_TOOL
	towns._choose_tool(b)
	var making_raft := towns.craft_kind[b] == Items.Kind.RAFT or towns.tools_wanted(b, Items.Kind.RAFT) > 0
	towns.items[b * Items.Kind.size() + Items.Kind.RAFT] = 2
	towns.known[b] |= 1 << Knowledge.Tech.NETS | 1 << Knowledge.Tech.FISHING_RODS | 1 << Knowledge.Tech.CANOES
	towns.items[b * Items.Kind.size() + Items.Kind.CANOE] = 2
	towns.items[b * Items.Kind.size() + Items.Kind.BASKET] = 2
	_check(making_raft and towns.tools_wanted(b, Items.Kind.RAFT) == 0 and towns.tools_wanted(b, Items.Kind.CANOE) > 0
			and towns.best_boat(b) == Items.Kind.CANOE and towns.free_boats(b) == 4,
			"a band by the water makes rafts to cross it, and canoes once it knows them")
	var fisher := -1
	var spot := -1
	for person in folk.members(b):
		for d in 40:
			if folk.is_child(person, day):
				continue
			var work := towns.find_work(world, b, person, day + d)
			if work.x == Towns.Job.FISH and world.terrain[work.y] == WorldData.Terrain.DEEP_WATER:
				fisher = person
				spot = work.y
				break
		if fisher >= 0:
			break
	var paddled := false
	var caught := 0.0
	if fisher >= 0:
		folk.job[fisher] = Towns.Job.FISH
		folk.target[fisher] = spot
		folk._take_tool(world, fisher, b)
		folk.task[fisher] = People.Task.GO
		for d in 60:
			if folk.tile[fisher] == spot:
				break
			folk._turn(world, fisher, b, day + d)
		paddled = folk.tile[fisher] == spot and folk.boat_of(world, fisher) == Items.Kind.CANOE
		var before := People.fish_in(world, spot, day)
		folk.task[fisher] = People.Task.WORK
		folk._work(world, fisher, b, day)
		caught = folk.carried[fisher]
		paddled = paddled and People.fish_in(world, spot, day) < before
	_check(fisher >= 0 and paddled and caught > 0.0 and folk.describe(world, fisher, day).contains("in a canoe"),
			"a fisher with a canoe paddles out and fishes the deep water (%.0f days of fish)" % caught)
	# Drawn in the canoe out there, with nothing in hand; on land, with what they carry.
	var on_water := PeopleLayer.look_code(world, fisher) if fisher >= 0 else 0
	var gatherer := -1
	for person in folk.members(b):
		if person != fisher and not folk.is_child(person, day):
			gatherer = person
			break
	folk.job[gatherer] = Towns.Job.GATHER
	folk._take_tool(world, gatherer, b)
	var carrying := PeopleLayer.look_code(world, gatherer)
	_check(fisher >= 0 and (on_water & 15) < PeopleLayer.WARRIOR_ROW and (on_water & PeopleLayer.SEATED) != 0
			and ((on_water >> 16) & 31) == PeopleLayer.afloat_row(Items.Kind.CANOE) + 1 and folk.tool[gatherer] == Items.Kind.BASKET + 1
			and ((carrying >> 16) & 31) == Items.Kind.BASKET + 1 and (carrying & PeopleLayer.SEATED) == 0
			and (carrying & 15) < PeopleLayer.WARRIOR_ROW,
			"people out in a canoe are drawn sitting with the canoe laid over them, and on land with the tool they carry")

	# A party to a town across the water takes boats, as far as they go round.
	var o := _nearest_band(world, b, PackedInt32Array([b]))
	var saved_regions := world.regions.duplicate()
	world.regions[towns.home[o]] = 100000  # Put the other camp on an island, for the test.
	var raiders := Diplomacy._raiders(world, b, o)
	var party := Diplomacy._free_people(world, b, true, raiders)
	world.parties.launch(world, b, o, Parties.Kind.RAID, party, Diplomacy.Goods.FOOD, 0.0, day)
	var boats := 0
	for i in party:
		if folk.tool[i] - 1 in Items.BOATS:
			boats += 1
	_check(Towns.across_water(world, b, o) and raiders <= 4 and boats == party.size() and not party.is_empty(),
			"raiders bound across the water take a boat each, and only as many go as there are boats (%d of %d)" % [
			boats, party.size()])
	world.regions = saved_regions

	# Saves from before some techs and tools were added load with them spread out.
	world.name = "Boats"
	var saved := WorldSaves.save(world) == OK
	if saved:
		var reader := FileAccess.open_compressed(WorldSaves._path(world.save_id), FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
		var parts := [reader.get_var(), reader.get_var(), reader.get_var(), reader.get_var()]
		reader.close()
		var techs := Knowledge.Tech.size()
		var kinds := Items.Kind.size()
		var town_slots: int = parts[3].towns.culture.size()
		var fewer_techs := PackedFloat32Array()
		var fewer_items := PackedInt32Array()
		for slot in town_slots:
			for k in techs - 5:
				fewer_techs.append(towns.lessons[slot * techs + k])
			for k in kinds - 2:
				fewer_items.append(towns.items[slot * kinds + k])
		parts[0].version = 10
		parts[2].erase("herd_owner")
		parts[3].towns.lessons = fewer_techs
		parts[3].towns.items = fewer_items
		var writer := FileAccess.open_compressed(WorldSaves._path("older-tools"), FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
		for part: Variant in parts:
			writer.store_var(part)
		writer.close()
		var older := WorldSaves.load_world("older-tools")
		var kept := older != null
		if older != null:
			for slot in town_slots:
				for k in techs:
					var want := towns.lessons[slot * techs + k] if k < techs - 5 else 0.0
					kept = kept and is_equal_approx(older.towns.lessons[slot * techs + k], want)
				for k in kinds:
					var want_items := towns.items[slot * kinds + k] if k < kinds - 2 else 0
					kept = kept and older.towns.items[slot * kinds + k] == want_items
		_check(kept, "saves from before some techs and tools were added load, with what each town had kept in place")
		WorldSaves.delete("older-tools")
		WorldSaves.delete(world.save_id)


## Rule and faith, on a Small world: every town has a leader (the eldest; a council's; a
## chief, whose heir is of their house, or failing that a new house), whose legitimacy
## follows the town's fortunes; a faith begins where a town learns of the spirits, is taken
## up by kin and pupils, spreads to towns it pulls on, and breaks away in quarrels; towns of
## one faith like each other; shamans, shrines, standing stones and temples; festivals; the
## insignia and buildings are drawn; and it all survives a save, while older saves start
## afresh.
func _check_faith_and_rule() -> void:
	var world := WorldGenerator.generate(_settings(1234))
	WorldSimulation.prepare(world)
	var towns := world.towns
	var people := world.people
	var day := world.day
	var bands := _live_bands(world)
	var t := bands[0]

	# Elders: the eldest grown-up leads, and the next eldest when they die.
	Leaders.monthly(world, t, day)
	var eldest := Leaders._eldest(world, people.members(t), day, -2, false)
	var first := towns.leader[t]
	var first_name := people.names[first]
	people.remove(world, first, People.Death.OLD_AGE)
	var noted := towns.late_leader[t] == first_name
	Leaders.monthly(world, t, day)
	_check(first >= 0 and first == eldest and noted and towns.leader[t] >= 0 and towns.leader[t] != first
			and towns.leader[t] == Leaders._eldest(world, people.members(t), day, -2, false)
			and not Leaders.describe(world, t).is_empty(),
			"every band is led by its eldest, and by the next eldest when they die (%s)" % Leaders.describe(world, t))
	# Living together teaches councils, and a council's eldest speaks for it.
	towns.known[t] |= 1 << Knowledge.Tech.HUTS
	var before := towns.lessons[t * Knowledge.Tech.size() + Knowledge.Tech.COUNCILS]
	towns.learn_by_doing(world, t, Towns.Job.NONE, day, towns.size[t] / Humans.PEOPLE_PER_LESSON)
	var taught := towns.lessons[t * Knowledge.Tech.size() + Knowledge.Tech.COUNCILS] - before
	towns.known[t] |= 1 << Knowledge.Tech.COUNCILS
	_check(taught > 0.0 and Leaders.rule(towns, t) == Leaders.Rule.COUNCIL
			and Leaders.describe(world, t).contains("for the council"),
			"living together teaches a town councils (%.1f lessons a month), and its eldest speaks for the council" % taught)

	# Chiefs: the first founds a house, and one who's a man takes a wife into it (a house
	# passes through its women); an heir of the house follows; with none, a new house.
	towns.known[t] |= 1 << Knowledge.Tech.FIELDS | 1 << Knowledge.Tech.CHIEFDOMS
	Leaders.monthly(world, t, day)
	var chief := towns.leader[t]
	var house := towns.ruling_house[t]
	var wife := -1
	for i in people.members(t):
		if i != chief and people.house[i] == house:
			wife = i
	var wife_years := (day - people.born[wife]) / float(WorldData.DAYS_PER_YEAR) if wife >= 0 else 0.0
	var married := wife >= 0 and not people.male[wife] and wife_years >= Humans.MOTHER_YEARS \
			and wife_years <= Humans.LAST_CHILD_YEARS if people.male[chief] else wife < 0
	_check(chief >= 0 and not people.is_elder(chief, day) and house >= 0 and people.house[chief] == house
			and towns.is_dignitary(t, chief) and people.describe(world, chief, day).contains("chief of")
			and _told(world, Chronicle.Kind.LEADER, t, "first chief") and married,
			"a town that comes to follow chiefs chooses one in their prime, who founds a house (%s), taking a wife into it if a man"
			% Leaders.describe(world, t))
	var heir := wife
	if heir < 0:
		for i in people.members(t):
			if i != chief and not people.male[i] and not people.is_child(i, day):
				heir = i
				break
		people.house[heir] = house
	people.remove(world, chief, People.Death.KILLED)
	Leaders.monthly(world, t, day)
	_check(towns.leader[t] == heir and towns.ruling_house[t] == house and _told(world, Chronicle.Kind.LEADER, t, "died, "),
			"a dead chief's heir is the eldest of their house, through the women of the line")
	towns.legitimacy[t] = 80.0
	people.remove(world, heir, People.Death.ILLNESS)
	Leaders.monthly(world, t, day)
	_check(towns.leader[t] >= 0 and towns.ruling_house[t] != house and world.houses.size() == 2
			and _told(world, Chronicle.Kind.LEADER, t, "With no heir of"),
			"with no heir, a new chief founds a new house")
	# Legitimacy falls with hunger, and rises with a shaman.
	towns.known[t] |= 1 << Knowledge.Tech.SHAMANS
	Leaders.monthly(world, t, day)
	var shaman := towns.shaman[t]
	towns.legitimacy[t] = 50.0
	towns.ration[t] = 0.3
	Leaders._drift(world, t, day)
	var hungry := towns.legitimacy[t]
	towns.ration[t] = 1.0
	for k in 20:
		Leaders._drift(world, t, day)
	_check(shaman >= 0 and shaman != towns.leader[t] and towns.is_dignitary(t, shaman)
			and people.describe(world, shaman, day).contains("shaman") and hungry < 50.0 and towns.legitimacy[t] > 55.0,
			"a town that knows shamans has one; hunger lowers legitimacy and a shaman raises it (%.0f, then %.0f)" % [
			hungry, towns.legitimacy[t]])

	# Faiths: begun where a town learns of the spirits, taken up by kin and by pupils.
	towns._learn(world, t, Knowledge.Tech.SPIRITS, day, -1)
	var faiths := world.faiths
	var f := towns.faith[t]
	var tenets := 0
	for tenet in Faiths.Tenet.size():
		tenets += 1 if faiths.tenets[f] & (1 << tenet) else 0
	_check(f == 0 and faiths.count() == 1 and tenets == 2 and faiths.name_of(f).contains(Faiths.SPIRIT_NAMES[faiths.spirit[f]])
			and _told(world, Chronicle.Kind.FAITH, t, "began to honour"),
			"a town that learns of the spirits begins a faith, with two tenets (%s: %s)" % [faiths.name_of(f), faiths.tenets_text(f)])
	var kin := -1
	var stranger := -1
	for o in world.relations.acquaintances(t):
		if towns.culture[o] == towns.culture[t] and kin < 0:
			kin = o
	for o in bands:
		if towns.culture[o] != towns.culture[t] and stranger < 0:
			stranger = o
	towns._learn(world, kin, Knowledge.Tech.SPIRITS, day, -1)
	towns._learn(world, stranger, Knowledge.Tech.SPIRITS, day, t)
	_check(kin >= 0 and stranger >= 0 and towns.faith[kin] == f and towns.faith[stranger] == f and faiths.count() == 1,
			"kin take up their kin's faith, and a town learns its teacher's")
	# Towns of a faith like each other; a zealous faith dislikes the rest.
	var shared: Array = world.relations.breakdown(world, t, kin, day)
	var liked := false
	for part: Array in shared:
		liked = liked or (part[0] == "same faith" and is_equal_approx(part[1], Faiths.SAME_FAITH))
	# A spirit from what the town lives with: farmers far from water and woods honour the earth.
	var field := WorldData.new(Vector2i(30, 20), 3)
	field.terrain.fill(WorldData.Terrain.GRASS)
	field.vegetation.fill(WorldData.Vegetation.GRASS)
	field.fertility.fill(0.7)
	field.ensure_neighbour_table()
	field.wildlife.prepare(field)
	var farmers := field.towns._new_town(field, field.cultures.add(5), field.index_of(Vector2i(15, 10)), 0, -1, 1)
	field.towns.known[farmers] |= 1 << Knowledge.Tech.FIELDS
	_check(liked and Faiths._spirit_of(field, farmers) == Faiths.Spirit.EARTH,
			"towns of one faith like each other more, and farmers come to honour the earth mother")
	# The faith that pulls hardest wins a town over: here a zealous one all around it.
	var other := faiths.found(world, stranger, day)
	faiths.tenets[other] |= 1 << Faiths.Tenet.ZEAL
	var zealous := Faiths.between(world, stranger, t)
	for o in world.relations.acquaintances(kin):
		towns.faith[o] = other
	var month := 0
	while towns.faith[kin] != other and month < 240:
		month += 1
		Faiths.monthly(world, kin, day + month * WorldData.DAYS_PER_MONTH)
	towns.faith[t] = f
	_check(towns.faith[kin] == other and _told(world, Chronicle.Kind.FAITH, kin, "turned from") and zealous == Faiths.UNBELIEVERS,
			"a town turns to the faith that pulls on it hardest (in %d months), and the zealous dislike other faiths" % month)
	# A band that splits in a quarrel may break away into a faith of its own.
	var split := kin
	towns.faith[split] = f
	var tries := 0
	while towns.faith[split] == f and tries < 60:
		tries += 1
		Faiths.quarrelled(world, t, split, day + tries)
	var broke := towns.faith[split]
	_check(broke != f and faiths.parent[broke] == f and faiths.spirit[broke] == faiths.spirit[f]
			and _told(world, Chronicle.Kind.FAITH, split, "broke away"),
			"a band that splits in a quarrel may break away into a faith of its own")

	# Shrines, standing stones and temples, drawn from the structure texture, at a village
	# with a neighbour near enough to come to its festivals.
	var v := -1
	var guest := -1
	for b in bands:
		for o in world.relations.acquaintances(b):
			if v < 0 and b != t and towns.culture[o] >= 0 \
					and PathFinder.distance(world, towns.home[o], towns.home[b]) <= Faiths.FESTIVAL_RANGE:
				v = b
				guest = o
	towns.settled[v] = 2
	towns.faith[v] = f
	towns.known[v] |= 1 << Knowledge.Tech.SHRINES | 1 << Knowledge.Tech.SACRED_PLACES | 1 << Knowledge.Tech.PRIESTS \
			| 1 << Knowledge.Tech.FESTIVALS
	towns.wood[v] = 300.0
	towns.stone[v] = 100.0
	towns.clay[v] = 100.0
	towns.food[v] = 100.0 * towns.size[v]
	var built := []
	for k in 3:
		towns._plan_building(world, v, day)
		var at := -1
		for s_k in towns.site_tile.size():
			if towns.site_town[s_k] == v:
				at = towns.site_tile[s_k]
				built.append(towns.site_kind[s_k])
		if at >= 0:
			towns.build(world, v, at, Humans.BUILD_DAYS[built[-1]], day)
	towns._count_buildings(world, v)
	var image := TerrainLayer.build_structures(world)
	var drawn := 0
	for i in world.structure.size():
		var kind := world.structure[i]
		if kind == WorldData.Structure.SHRINE or kind == WorldData.Structure.TEMPLE or kind == WorldData.Structure.STONES:
			drawn += 1 if roundi(image.get_pixelv(world.cell_of(i)).r * 255.0) == kind else 0
	_check(built == [WorldData.Structure.SHRINE, WorldData.Structure.STONES, WorldData.Structure.TEMPLE]
			and towns.has_shrine(v) and towns.has_stones(v) and towns.has_temple(v) and drawn == 3
			and towns.buildings_text(world, v).contains("a ring of standing stones"),
			"a village builds a shrine, standing stones at its sacred place and a temple, each drawn (%s)" % towns.buildings_text(world, v))
	# Festivals: towns of the faith come at midsummer, feast, and like their hosts the more.
	towns.faith[guest] = f
	world.day = Faiths.FESTIVAL_MONTHS[0] * WorldData.DAYS_PER_MONTH + 2
	Faiths.festival(world, v, world.day)
	var invited := world.parties.is_out(guest, Parties.Kind.FESTIVAL)
	_run_while(world, func() -> bool: return not _told(world, Chronicle.Kind.FESTIVAL, v, "gathered at"), 90)
	_check(guest >= 0 and invited and _told(world, Chronicle.Kind.FESTIVAL, v, "midsummer festival")
			and world.relations.has(guest, v, Relations.Reason.FEASTED),
			"towns of the faith come to a village's midsummer festival, and like their hosts the more")

	# Chiefs and shamans are drawn with their insignia.
	var leader := towns.leader[t]
	var shaman_now := towns.shaman[t]
	var chief_code := PeopleLayer.look_code(world, leader) if leader >= 0 else 0
	var shaman_code := PeopleLayer.look_code(world, shaman_now) if shaman_now >= 0 else 0
	_check(towns.is_dignitary(t, leader) and ((chief_code >> 16) & 31) == PeopleLayer.insignia_row(false) + 1
			and shaman_now >= 0 and ((shaman_code >> 16) & 31) == PeopleLayer.insignia_row(true) + 1,
			"chiefs and shamans are drawn with their insignia")

	# Rule and faith survive a save; older saves start afresh.
	world.name = "Faith"
	var saved := WorldSaves.save(world) == OK
	var back := WorldSaves.load_world(world.save_id) if saved else null
	_check(back != null and back.towns.leader == towns.leader and back.towns.legitimacy == towns.legitimacy
			and back.towns.faith == towns.faith and back.towns.shaman == towns.shaman
			and back.towns.ruling_house == towns.ruling_house and back.people.house == people.house
			and back.faiths.deity == faiths.deity and back.faiths.tenets == faiths.tenets and back.faiths.parent == faiths.parent
			and back.houses == world.houses, "leaders, houses, shamans and faiths load back exactly")
	if saved:
		var reader := FileAccess.open_compressed(WorldSaves._path(world.save_id), FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
		var parts := [reader.get_var(), reader.get_var(), reader.get_var(), reader.get_var()]
		reader.close()
		parts[0].version = 11
		for layer: String in WorldSaves.TOWN_LAYERS_12:
			parts[3].towns.erase(layer)
		for layer: String in WorldSaves.PEOPLE_LAYERS_12:
			parts[3].people.erase(layer)
		parts[3].erase("faiths")
		parts[3].erase("houses")
		var writer := FileAccess.open_compressed(WorldSaves._path("version-11"), FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
		for part: Variant in parts:
			writer.store_var(part)
		writer.close()
		var eleventh := WorldSaves.load_world("version-11")
		if eleventh != null:
			WorldSimulation.prepare(eleventh)
		_check(eleventh != null and eleventh.towns.faith.count(-1) == eleventh.towns.faith.size()
				and eleventh.faiths.count() == 0 and eleventh.houses.is_empty()
				and eleventh.towns.leader.count(-1) == eleventh.towns.leader.size(),
				"saves from before rule and faith still load, with leaders chosen afresh and no faiths yet")
		WorldSaves.delete("version-11")
		WorldSaves.delete(world.save_id)


## Hardship (Phase 6): weather systems come from the seed and the year; a drought withers
## crops, forage and fish and shrinks the water near camps; floods ruin crops, damage
## buildings and spoil stores, and leave silt; a hard winter burns more firewood; famine is
## told with its cause, and allies share; sickness breaks out, keeps the sick at camp, kills
## some and leaves survivors immune, spreads along parties, teaches herbal remedies and
## weakens a town; and it all survives a save.
@warning_ignore("integer_division")
func _check_hardship() -> void:
	# Weather: the first year is calm, the systems are the same however often they're worked
	# out, and a few come each year.
	var world := WorldGenerator.generate(_settings(1234))
	WorldSimulation.prepare(world)
	var weather := world.weather
	var calm := weather.kinds.is_empty()
	var systems := 0
	var same := true
	for year in range(1, 21):
		world.day = year * WorldData.DAYS_PER_YEAR
		weather.ensure(world)
		var made := [weather.kinds.duplicate(), weather.centers.duplicate(), weather.strengths.duplicate()]
		weather.year = -1
		weather.ensure(world)
		same = same and made == [weather.kinds, weather.centers, weather.strengths]
		systems += weather.kinds.size()
	world.day = 0
	weather.prepare(world)
	_check(calm and same and systems >= 20 and systems <= 90 and weather.for_drawing(world).is_empty(),
			"the weather comes from the seed and the year: a calm first year, then about 2.5 systems a year (%d in 20)" % systems)

	# A valley with a river down the middle, and a band camped two tiles from it.
	var valley := _river_valley()
	var towns := valley.towns
	var band := towns._new_town(valley, valley.cultures.add(3), valley.index_of(Vector2i(18, 12)), 0, -1, 1)
	var middle := valley.index_of(Vector2i(20, 12))
	var field := valley.index_of(Vector2i(10, 12))
	var shallows := valley.index_of(Vector2i(20, 5))
	var forage := Wildlife.forage_capacity(valley, field)
	var fish := People.fish_capacity(valley, shallows)
	valley.day = 4 * WorldData.DAYS_PER_MONTH  # Summer, when water shrinks back in a drought.
	var short_before := towns.water_short(valley, band)
	_set_weather(valley, Weather.Kind.DROUGHT, middle, 1.0)
	var withered := is_equal_approx(Wildlife.forage_capacity(valley, field), forage * (1.0 - Weather.DROUGHT_GROWTH))
	var ripe: int = Plants.FOOD[WorldData.Vegetation.WHEAT].ripe[0]
	WorldSimulation.sow_crop(valley, valley.cell_of(field), WorldData.Vegetation.WHEAT)
	valley.plant_age[field] = WorldSimulation.FoodStage.GROWING
	WorldSimulation._grow_food(valley, field, ripe, true)
	var full := Plants.food_yield(WorldData.Vegetation.WHEAT, valley.fertility[field], true)
	_check(is_equal_approx(valley.weather.growth_at(valley, field), 1.0 - Weather.DROUGHT_GROWTH)
			and is_equal_approx(valley.food[field], full * (1.0 - Weather.DROUGHT_GROWTH))
			and valley.weather.growth_at(valley, field, true) > valley.weather.growth_at(valley, field) and withered
			and is_equal_approx(People.fish_capacity(valley, shallows), fish * (1.0 - Weather.DROUGHT_FISH))
			and not short_before and towns.water_short(valley, band) and towns.has_water(valley, band)
			and valley.weather.describe_at(valley, field).contains("drought"),
			"a drought withers crops (less beside a ditch), forage and fish, and shrinks the water by a camp")

	# A wet year: the river floods its banks in spring, then goes down and leaves silt.
	var bank := valley.index_of(Vector2i(19, 6))
	var hut := valley.index_of(Vector2i(19, 13))
	var meadow := valley.index_of(Vector2i(19, 18))
	var sowable_before := Towns.sowable(valley, meadow)
	var wet_band := towns._new_town(valley, towns.culture[band], valley.index_of(Vector2i(19, 12)), 0, -1, 2)
	towns.food[wet_band] = 90.0
	valley.structure[hut] = WorldData.Structure.HUT
	valley.terrain[field] = WorldData.Terrain.GRASS
	valley.vegetation[field] = WorldData.Vegetation.GRASS
	WorldSimulation.sow_crop(valley, valley.cell_of(bank), WorldData.Vegetation.BEANS)
	valley.day = Weather.FLOOD_DAY
	_set_weather(valley, Weather.Kind.WET, middle, 1.0)
	for rise in Weather.FLOOD_RISE:
		valley.weather.start_day(valley, Weather.FLOOD_DAY + rise)
	var image := TerrainLayer.build_structures(valley)
	var drawn := roundi(image.get_pixelv(valley.cell_of(bank)).r * 255.0) >= TerrainLayer.FLOODED
	var flooded := valley.weather.is_flooded(bank) and valley.weather.is_flooded(hut) \
			and not valley.weather.is_flooded(field) and valley.vegetation[bank] == WorldData.Vegetation.NONE \
			and valley.structure[hut] == WorldData.Structure.DAMAGED_HUT \
			and is_equal_approx(towns.food[wet_band], 90.0 * (1.0 - Weather.FLOOD_STORES)) \
			and sowable_before and not Towns.sowable(valley, meadow) \
			and _told(valley, Chronicle.Kind.WEATHER, wet_band, "The floods damaged")
	var flood_drawn := BuildingStyles.flooded(valley, hut) and BuildingStyles.drawn_as(valley, hut).y \
			== WorldData.Structure.HUT + BuildingStyles.FLOODED and BuildingStyles.describe_tile(valley, hut).begins_with("a flood-damaged ")
	valley.weather.start_day(valley, Weather.FLOOD_DAY + Weather.FLOOD_DAYS)
	_check(flooded and drawn and flood_drawn and not valley.weather.is_flooded(bank)
			and is_equal_approx(valley.fertility[bank], 0.6 + Weather.FLOOD_SILT),
			"spring floods ruin the crops on the bank, damage a hut and spoil a camp's stores, and leave silt")

	# A hard winter: towns burn more firewood.
	var t := _live_bands(world)[0]
	var winter_day := 9 * WorldData.DAYS_PER_MONTH + (t + 1) % WorldData.DAYS_PER_MONTH  # Not the town's monthly day.
	world.day = winter_day
	_set_weather(world, -1, 0, 0.0)
	world.towns.wood[t] = 100.0
	world.towns.start_day(world, winter_day)
	var ordinary := 100.0 - world.towns.wood[t]
	_set_weather(world, Weather.Kind.HARD_WINTER, world.towns.home[t], 1.0)
	world.towns.wood[t] = 100.0
	world.towns.start_day(world, winter_day)
	var hard := 100.0 - world.towns.wood[t]
	_check(ordinary > 0.0 and absf(hard - ordinary * (1.0 + Weather.WINTER_WOOD)) < 0.01,
			"a hard winter burns more firewood (%.1f logs a day, not %.1f)" % [hard, ordinary])

	# Famine: told with its cause, and allies share.
	var ally := _nearest_band(world, t, PackedInt32Array([t]))
	world.relations.hold(t, ally, Relations.Reason.ALLIES, Diplomacy.ALLIES, world.day)
	world.towns.food[ally] = 5000.0
	world.towns.food[t] = 0.0
	world.towns.ration[t] = 0.3
	_set_weather(world, Weather.Kind.DROUGHT, world.towns.home[t], 1.0)
	world.towns._famine(world, t, world.day)
	_check(world.towns.in_famine(t) and _told(world, Chronicle.Kind.FAMINE, t, "after the drought")
			and world.towns.food[t] > 0.0 and world.towns.food[ally] < 5000.0,
			"a town in famine is told of, with what brought it on, and its allies share food")
	world.towns.ration[t] = 1.0
	world.towns.food[t] = 100.0 * world.towns.size[t]
	_set_weather(world, -1, 0, 0.0)

	# Sickness: it breaks out, the sick stay at camp and are drawn pale, it weakens the town,
	# and it passes, leaving survivors of the coughing sickness immune.
	var people := world.people
	var strength := Diplomacy.strength(world, t)
	Diseases._break_out(world, t, Diseases.Kind.COUGH, world.day)
	var sick := -1
	for i in people.members(t):
		if people.sick[i] != 0:
			sick = i
	var pale := sick >= 0 and PeopleLayer.look_code(world, sick) & PeopleLayer.SICK != 0
	var described := sick >= 0 and people.describe(world, sick, world.day).contains("sick with the coughing sickness")
	for i in people.members(t):
		if people.sick[i] == 0 and people.immune[i] == 0 and world.towns.sick_count[t] < world.towns.size[t] / 2:
			Diseases.infect(world, i, t, Diseases.Kind.COUGH, world.day)
	var weaker := Diplomacy.strength(world, t) < strength * 0.8
	_run_while(world, func() -> bool: return people.town[sick] == t and people.sick[sick] != 0, 8)
	var task := people.task[sick]
	var resting := people.town[sick] != t or people.sick[sick] == 0 \
			or (task != People.Task.GO and task != People.Task.WORK and task != People.Task.HUNT)
	_check(world.towns.disease[t] == Diseases.Kind.COUGH and pale and described and weaker and resting
			and _told(world, Chronicle.Kind.SICKNESS, t, "The coughing sickness broke out in")
			and Diseases.describe(world, t).contains("sick"),
			"sickness breaks out: the sick stay at camp, drawn pale, and the town is weaker for it")
	_run_while(world, func() -> bool: return world.towns.disease[t] >= 0, 120)
	var immune := 0
	for i in people.members(t):
		immune += 1 if people.immune[i] & (1 << Diseases.Kind.COUGH) else 0
	_check(world.towns.disease[t] < 0 and world.towns.sick_count[t] == 0 and immune > 0,
			"an outbreak passes once nobody is sick, and survivors of the coughing sickness are immune (%d)" % immune)

	# The flux leaves no lasting immunity: once it has passed, they can catch it again.
	var u := -1
	var host := -1
	for b in _live_bands(world):
		if b != t and world.towns.disease[b] < 0 and world.towns.size[b] > 0:
			if u < 0:
				u = b
			elif host < 0:
				host = b
	Diseases._break_out(world, u, Diseases.Kind.FLUX, world.day)
	var had := PackedInt32Array()
	for i in people.members(u):
		if people.sick[i] != 0:
			people.sick_until[i] = world.day
			Diseases.turn(world, i, u, world.day)
			had.append(i)
	var recovered := not had.is_empty() and people.immune[had[0]] & (1 << Diseases.Kind.FLUX) != 0
	world.towns.known[u] |= 1 << Knowledge.Tech.SHAMANS
	Diseases.monthly(world, u, world.day)
	_check(recovered and world.towns.disease[u] < 0 and people.immune[had[0]] & (1 << Diseases.Kind.FLUX) == 0,
			"the flux leaves no lasting immunity: once it has passed, its survivors can catch it again")

	# It spreads along a party: sick traders pass it to the town they visit.
	Diseases._break_out(world, u, Diseases.Kind.POX, world.day)
	var carrier := -1
	for i in people.members(u):
		if people.sick[i] != 0:
			carrier = i
	var tries := 0
	while world.towns.disease[host] < 0 and tries < 40:
		tries += 1
		Diseases.met(world, u, host, PackedInt32Array([carrier]), "traders", world.day + tries)
	_check(world.towns.disease[host] == Diseases.Kind.POX
			and _told(world, Chronicle.Kind.SICKNESS, host, "The spotted fever came to %s with traders from %s" % [
			world.towns.town_name[host], world.towns.town_name[u]]),
			"sickness spreads along a party: sick traders bring it to the town they visit")

	# Nursing the sick teaches herbal remedies, which save lives; hard times bring prophets.
	var lessons := world.towns.lessons[u * Knowledge.Tech.size() + Knowledge.Tech.HERBS]
	Diseases.monthly(world, u, world.day)
	var nursed := world.towns.lessons[u * Knowledge.Tech.size() + Knowledge.Tech.HERBS] - lessons
	var deadly := Diseases._deadliness(world, carrier, u, Diseases.Kind.POX, world.day)
	world.towns.known[u] |= 1 << Knowledge.Tech.HERBS
	var healed := Diseases._deadliness(world, carrier, u, Diseases.Kind.POX, world.day)
	if world.towns.faith[u] < 0:
		world.faiths.found(world, u, world.day)
	world.faiths.found(world, u, world.day, world.towns.faith[u], "As the spotted fever went round")
	_check(nursed > 0.0 and healed < deadly
			and _told(world, Chronicle.Kind.FAITH, u, "a prophet arose among"),
			"nursing the sick teaches herbal remedies, which save lives, and hard times bring prophets")

	# Sickness survives a save; older saves load with everyone well.
	world.name = "Hardship"
	var saved := WorldSaves.save(world) == OK
	var back := WorldSaves.load_world(world.save_id) if saved else null
	_check(back != null and back.people.sick == people.sick and back.people.sick_until == people.sick_until
			and back.people.immune == people.immune and back.towns.disease == world.towns.disease
			and back.towns.outbreak_began == world.towns.outbreak_began and back.towns.outbreak_dead == world.towns.outbreak_dead,
			"who is sick, until when, who is immune and each town's outbreak load back exactly")
	if saved:
		var reader := FileAccess.open_compressed(WorldSaves._path(world.save_id), FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
		var parts := [reader.get_var(), reader.get_var(), reader.get_var(), reader.get_var()]
		reader.close()
		parts[0].version = 12
		for layer: String in WorldSaves.TOWN_LAYERS_13:
			parts[3].towns.erase(layer)
		for layer: String in WorldSaves.PEOPLE_LAYERS_13:
			parts[3].people.erase(layer)
		var writer := FileAccess.open_compressed(WorldSaves._path("version-12"), FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
		for part: Variant in parts:
			writer.store_var(part)
		writer.close()
		var twelfth := WorldSaves.load_world("version-12")
		if twelfth != null:
			WorldSimulation.prepare(twelfth)
		_check(twelfth != null and twelfth.people.sick.count(0) == twelfth.people.sick.size()
				and twelfth.towns.disease.count(-1) == twelfth.towns.disease.size()
				and twelfth.towns.sick_count.count(0) == twelfth.towns.sick_count.size(),
				"saves from before sickness still load, with everyone well")
		WorldSaves.delete("version-12")
		WorldSaves.delete(world.save_id)


## Sets this year's weather to one system of `kind` (none for -1), at full strength
## `strength` over a tile, `radius` tiles across.
@warning_ignore("integer_division")
## A valley of grass with a river down the middle (columns 20 and 21), 40 × 24 tiles.
func _river_valley() -> WorldData:
	var valley := WorldData.new(Vector2i(40, 24), 3)
	valley.terrain.fill(WorldData.Terrain.GRASS)
	valley.vegetation.fill(WorldData.Vegetation.GRASS)
	valley.fertility.fill(0.6)
	valley.natural_fertility.fill(0.6)
	for y in 24:
		for x in [20, 21]:
			valley.terrain[valley.index_of(Vector2i(x, y))] = WorldData.Terrain.SHALLOW_WATER
	valley.ensure_neighbour_table()
	valley.wildlife.prepare(valley)
	valley.ensure_regions()
	valley.people.prepare(valley)
	return valley


func _set_weather(world: WorldData, kind: int, at: int, strength: float, radius := 200.0) -> void:
	var weather := world.weather
	weather.year = world.day / WorldData.DAYS_PER_YEAR
	weather.kinds = PackedByteArray([kind] if kind >= 0 else [])
	weather.centers = PackedInt32Array([at] if kind >= 0 else [])
	weather.radii = PackedFloat32Array([radius] if kind >= 0 else [])
	weather.strengths = PackedFloat32Array([strength] if kind >= 0 else [])
	weather._lay_grid(world)


## Metals (Phase 7): ore lies where it should and comes from the seed; a town that works a
## metal mines its ore and smelts it into bars, and makes metal tools that work better, of
## bronze once it has copper and tin; raiders take swords, shields and armour from the stock,
## fight better and die less for them, and lose them when they fall; metal gear and dyed
## cloth are drawn; and it all survives a save.
func _check_metals() -> void:
	var world := WorldGenerator.generate(_settings(1234))
	var found := [0, 0, 0, 0, 0, 0]
	var misplaced := 0
	var full := true
	for i in world.ore.size():
		var ore := world.ore[i]
		if ore == WorldData.Ore.NONE:
			continue
		found[ore] += 1
		full = full and world.ore_left[i] == WorldGenerator.ORE_LOADS
		var ground := world.terrain[i]
		match ore:
			WorldData.Ore.COPPER:
				misplaced += 0 if ground == WorldData.Terrain.HILLS or ground == WorldData.Terrain.MOUNTAIN else 1
			WorldData.Ore.TIN:
				misplaced += 0 if ground == WorldData.Terrain.MOUNTAIN else 1
			WorldData.Ore.IRON:
				misplaced += 0 if ground == WorldData.Terrain.HILLS or ground == WorldData.Terrain.GRASS \
						or ground == WorldData.Terrain.DIRT else 1
			WorldData.Ore.GOLD, WorldData.Ore.SILVER:
				misplaced += 0 if ground == WorldData.Terrain.HILLS or ground == WorldData.Terrain.MOUNTAIN else 1
	var again := WorldGenerator.generate(_settings(1234))
	_check(found[WorldData.Ore.COPPER] > 0 and found[WorldData.Ore.IRON] > 0 and misplaced == 0 and full
			and again.ore == world.ore,
			"ore lies in deposits where it should, the same for the same seed (copper %d, tin %d, iron %d, gold %d, silver %d tiles)" % [
			found[1], found[2], found[3], found[4], found[5]])

	# A world saved before gold and silver gets them where a new world of its seed has them,
	# on tiles with no ore, and keeps the rest of its ore as it was (WorldGenerator.lay_ore).
	var old_ore := world.ore.duplicate()
	var old_left := world.ore_left.duplicate()
	var dug_out := -1
	for i in old_ore.size():
		if old_ore[i] >= WorldData.Ore.GOLD:
			old_ore[i] = WorldData.Ore.NONE
			old_left[i] = 0
		elif dug_out < 0 and old_ore[i] == WorldData.Ore.COPPER:
			dug_out = i
	old_left[dug_out] = 7  # Some of it dug, which stays as it is.
	again.ore = old_ore
	again.ore_left = old_left
	WorldGenerator.lay_ore(again, true)
	_check(again.ore == world.ore and again.ore_left[dug_out] == 7 and again.ore.count(WorldData.Ore.GOLD) == found[4],
			"a world saved before gold and silver gets them from its seed as it loads, and keeps its other ore as it was")

	# A town that works copper, with ore a few steps from camp and a smelter there, wants its
	# tools in metal: it sends miners for copper, and smelts what they bring home.
	WorldSimulation.prepare(world)
	var towns := world.towns
	var people := world.people
	var day := world.day
	var t := _live_bands(world)[0]
	var home := towns.home[t]
	var regions := world.ensure_regions()
	var vein := -1
	var furnace := -1
	for i in Towns._tiles_within(world, home, 6):
		var walkable := Humans.can_walk(world.terrain[i]) and world.terrain[i] != WorldData.Terrain.SHALLOW_WATER \
				and regions[i] == regions[home]
		var steps := PathFinder.distance(world, home, i)
		if vein < 0 and walkable and steps >= 3:
			vein = i
		if furnace < 0 and walkable and steps == 2 and world.structure[i] == WorldData.Structure.NONE:
			furnace = i
	world.ore[vein] = WorldData.Ore.COPPER
	world.ore_left[vein] = 2
	world.ore_tiles = PackedInt32Array()  # Listed afresh, with the new vein.
	world.structure[furnace] = WorldData.Structure.SMELTER
	towns.known[t] |= 1 << Knowledge.Tech.POTTERY | 1 << Knowledge.Tech.AXES | 1 << Knowledge.Tech.COPPER
	towns._count_buildings(world, t)
	towns._find_places(world, t)
	var kinds := Items.Kind.size()
	for kind in kinds:
		towns.items[t * kinds + kind] = towns.tools_wanted(t, kind)  # All the stone tools it wants.
	towns.wood[t] = 50.0
	towns.charcoal[t] = 2.0 * Humans.SMELT_CHARCOAL  # (_check_fuel smelts without it.)
	towns.craft_kind[t] = Towns.NO_TOOL
	towns._choose_tool(t)
	var mining := towns._tool_short_of(world, t) == Towns.Job.MINE and towns._mine_for[t] == WorldData.Ore.COPPER
	var miner := people.members(t)[0]
	var dug := people._dig_ore(world, miner, vein, 2.0)
	var spent := world.ore[vein] == WorldData.Ore.NONE and world.ore_left[vein] == 0
	towns.smelt(t, (people.kit[miner] >> People.KIT_ORE_SHIFT) & People.KIT_ORE_BITS, dug)
	_check(mining and is_equal_approx(dug, 2.0) and spent and is_equal_approx(towns.metals[t * 3], 2.0)
			and towns.wood[t] == 50.0 and towns.charcoal[t] == 0.0 and towns.smelters(t) == furnace,
			"a town that works copper mines its ore (the tile is bare once dug out) and smelts it into bars")

	# With bars, it makes its tools of copper, which it lends first, and which work better.
	towns._choose_tool(t)
	var kind: int = towns.craft_kind[t]
	var forged := towns.craft_metal[t] == 1 and Items.can_be_metal(kind) and is_equal_approx(towns.metals[t * 3], 1.0)
	towns.craft(world, t, 100.0, day)
	var held := towns.lend_tool(t, kind)
	towns.put_back(t, held)
	var woodcutter := people.members(t)[1]
	people.job[woodcutter] = Towns.Job.WOOD
	towns.metal_items[t * kinds + Items.Kind.AXE] = 1
	people.tool[woodcutter] = towns.lend_tool(t, Items.Kind.AXE)
	var metal_load := people._load(world, woodcutter)
	towns.put_back(t, people.tool[woodcutter])
	people.tool[woodcutter] = Items.Kind.AXE + 1
	var stone_load := people._load(world, woodcutter)
	people.tool[woodcutter] = 0
	people.job[woodcutter] = Towns.Job.NONE
	_check(forged and towns.metal_count(t, kind) == 1 and Items.is_metal(held) and Items.kind_of(held) == kind
			and is_equal_approx(metal_load, stone_load * Items.METAL_BONUS[1])
			and _told(world, Chronicle.Kind.MADE, t, "made their first copper")
			and towns.tools_text(t).contains("of copper"),
			"with bars it forges copper tools, lends them first, and they work better (%s)" % towns.tools_text(t))
	# Bronze takes copper and tin: three parts to one; without tin, it's copper again.
	towns.known[t] |= 1 << Knowledge.Tech.BRONZE
	towns.metals[t * 3] = 1.0
	towns.metals[t * 3 + 1] = 0.0
	var without_tin := towns.castable(t)
	towns.metals[t * 3 + 1] = 0.25
	var with_tin := towns.castable(t)
	towns._spend_bars(t, with_tin)
	var age := Knowledge.age(towns.known[t])
	_check(without_tin == 1 and with_tin == 2 and is_equal_approx(towns.metals[t * 3], 0.25)
			and is_equal_approx(towns.metals[t * 3 + 1], 0.0) and age == "Bronze Age"
			and Knowledge.age(towns.known[t] | 1 << Knowledge.Tech.IRON) == "Iron Age",
			"bronze is cast from three parts copper to one of tin, and the ages follow the metals")

	# War gear: raiders take a sword, shield and armour, fight better and die less for them,
	# and lose them when they fall.
	towns.known[t] |= 1 << Knowledge.Tech.SHIELDS | 1 << Knowledge.Tech.ARMOUR | 1 << Knowledge.Tech.SWORDS
	var plain_arms := Diplomacy._arms(towns, t)
	for gear: int in [Items.Kind.SWORD, Items.Kind.SHIELD, Items.Kind.ARMOUR]:
		towns.items[t * kinds + gear] = 2
	towns.metal_items[t * kinds + Items.Kind.SWORD] = 2
	towns.metal_items[t * kinds + Items.Kind.ARMOUR] = 1
	var raider := -1
	for i in people.members(t):
		if raider < 0 and people.is_man(i, day) and people.tool[i] == 0:
			raider = i
	var bare := Diplomacy._fighter(world, raider)
	people.arm(world, raider, t)
	var armed := Items.kind_of(people.tool[raider]) == Items.Kind.SWORD and Items.is_metal(people.tool[raider]) \
			and people.kit[raider] & People.KIT_SHIELD and people.kit[raider] & People.KIT_METAL_ARMOUR
	var fights := Diplomacy._fighter(world, raider)
	var guard := Diplomacy._guard(world, raider)
	var code := PeopleLayer.extra_code(world, raider)
	var shield_row := (code >> 5) & 31
	var armour_row := code & 31
	people.remove(world, raider, People.Death.KILLED)
	var lost := towns.tool_count(t, Items.Kind.SWORD) == 1 and towns.metal_count(t, Items.Kind.SWORD) == 1 \
			and towns.tool_count(t, Items.Kind.SHIELD) == 1 and towns.metal_count(t, Items.Kind.ARMOUR) == 0
	_check(armed and is_equal_approx(fights, bare * Diplomacy.SWORD * Items.METAL_BONUS[2] * Diplomacy.SHIELD
			* Diplomacy.METAL_ARMOUR) and is_equal_approx(guard, Diplomacy.SHIELD_GUARD * Diplomacy.METAL_ARMOUR_GUARD)
			and Diplomacy._arms(towns, t) > plain_arms and lost and WorldChecks.problems(world).is_empty(),
			"raiders take a sword, shield and armour, fight better and die less for them, and lose them when they fall")
	# Drawn: metal tools and gear from their own rows, and the cloth of a people that dyes it.
	var smith := people.members(t)[2]
	people.tool[smith] = Items.Kind.AXE + 1 + Items.METAL_BIT
	var bronze_axe := PeopleLayer.tool_row(world, smith)
	people.tool[smith] = 0
	towns.known[t] |= 1 << Knowledge.Tech.WEAVING
	var woven := PeopleLayer.clothing(world, smith)
	towns.known[t] |= 1 << Knowledge.Tech.DYEING
	var dyed := PeopleLayer.clothing(world, smith)
	var gear_sheet := load("res://art/gear.png") as Texture2D
	var tile_rows: Array = load("res://tools/draw_tiles.gd").ROWS
	_check(shield_row == Items.Kind.SHIELD + 1 and armour_row == PeopleLayer.insignia_row(false) + 1
			+ PeopleLayer.METAL_ARMOUR + 1 and bronze_axe == PeopleLayer.insignia_row(false) + 1 + 1 and woven == 1
			and dyed >= 2 and gear_sheet.get_height() == 16 * (PeopleLayer.insignia_row(false) + 1 + PeopleLayer.METAL_ARMOUR + 1)
			and tile_rows.has("copper_ore") and tile_rows.has("smelter"),
			"metal gear, shields and armour are drawn from their own rows, and a people that dyes its cloth wears its colours")

	# It all survives a save; older saves get their ore from the seed.
	people.kit[smith] = People.KIT_SHIELD
	towns.items[t * kinds + Items.Kind.SHIELD] += 1
	towns.in_use[t * kinds + Items.Kind.SHIELD] += 1
	world.name = "Metals"
	var saved := WorldSaves.save(world) == OK
	var back := WorldSaves.load_world(world.save_id) if saved else null
	_check(back != null and back.ore == world.ore and back.ore_left == world.ore_left and back.towns.metals == towns.metals
			and back.towns.metal_items == towns.metal_items and back.towns.craft_metal == towns.craft_metal
			and back.people.kit == people.kit,
			"ore, bars, metal tools and kit load back exactly")
	if saved:
		var reader := FileAccess.open_compressed(WorldSaves._path(world.save_id), FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
		var parts := [reader.get_var(), reader.get_var(), reader.get_var(), reader.get_var()]
		reader.close()
		parts[0].version = 13
		parts[1].erase("ore")
		parts[1].erase("ore_left")
		for layer: String in WorldSaves.TOWN_LAYERS_14:
			parts[3].towns.erase(layer)
		for layer: String in WorldSaves.PEOPLE_LAYERS_14:
			parts[3].people.erase(layer)
		parts[3].towns.erase("metals")
		parts[3].towns.erase("metal_items")
		var writer := FileAccess.open_compressed(WorldSaves._path("version-13"), FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
		for part: Variant in parts:
			writer.store_var(part)
		writer.close()
		var thirteenth := WorldSaves.load_world("version-13")
		if thirteenth != null:
			WorldSimulation.prepare(thirteenth)
		_check(thirteenth != null and thirteenth.ore == again.ore and thirteenth.towns.metals.count(0.0) == thirteenth.towns.metals.size()
				and thirteenth.people.kit.count(0) == thirteenth.people.kit.size(),
				"saves from before metals load, with ore laid from their seed and no bars or kit yet")
		WorldSaves.delete("version-13")
		WorldSaves.delete(world.save_id)


## Relations and conflict, on a Medium world: feelings go one way, raiders walk to another
## camp and fight, a feud becomes a war that ends with the beaten band taken in, vassals pay
## tribute and rise up, friends ally against a shared enemy, neighbours trade, hungry bands
## split in a quarrel, and wars, vassals, truces and parties on their way survive a save.
func _check_conflict() -> void:
	var settings := _settings(1234)
	settings.size = WorldSettings.Size.MEDIUM
	var world := WorldGenerator.generate(settings)
	WorldSimulation.prepare(world)
	var towns := world.towns
	var relations := world.relations
	var people := world.people
	var parties := world.parties
	var used := PackedInt32Array()

	# A raid: the raiders walk to the nearest camp and fall on it.
	var a := _live_bands(world)[0]
	var d := _nearest_band(world, a, used + PackedInt32Array([a]))
	var raiders := Diplomacy._free_people(world, a, true, 4)
	parties.launch(world, a, d, Parties.Kind.RAID, raiders, Diplomacy.Goods.FOOD, 0.0, world.day)
	var described := people.describe(world, raiders[0], world.day).contains("raiding " + towns.town_name[d])
	_run_while(world, func() -> bool: return parties.is_out(a, Parties.Kind.RAID), 80)
	_check(described and _told(world, Chronicle.Kind.RAID, d, towns.town_name[a])
			and relations.value(d, a, Relations.Reason.RAIDED, world.day) < 0.0
			and relations.value(a, d, Relations.Reason.RAIDED, world.day) == 0.0
			and relations.affinity(world, d, a, world.day) < relations.affinity(world, a, d, world.day),
			"raiders walk to another band's camp and fall on it, and the raided hold it against them, not the other way round")
	used.append_array([a, d])

	# A feud becomes a war, and the beaten band is taken in by the victor.
	var victor := -1
	for t in _live_bands(world):
		if not used.has(t) and (victor < 0 or Diplomacy.strength(world, t) > Diplomacy.strength(world, victor)):
			victor = t
	var beaten := _nearest_band(world, victor, used + PackedInt32Array([victor]))
	relations.adjust(victor, beaten, Relations.Reason.RAIDED, -25.0, -60.0, 0.0, world.day)
	relations.adjust(victor, beaten, Relations.Reason.KILLED, -20.0, -20.0, 0.0, world.day)
	relations.adjust(victor, beaten, Relations.Reason.RIVALS, -30.0, -30.0, 0.0, world.day)
	Diplomacy._declare_war(world, victor, world.day)
	var declared := relations.at_war(victor, beaten) and _told(world, Chronicle.Kind.WAR, victor, towns.town_name[beaten])
	var survivors := people.members(beaten)
	for k in range(5, survivors.size()):
		people.remove(world, survivors[k], People.Death.KILLED)
	relations.count_losses(beaten, victor, 3, world.day)
	var size_before := towns.size[victor]
	Diplomacy._wars(world, victor, world.day)
	_check(declared and towns.culture[beaten] < 0 and towns.size[victor] == size_before + 5
			and not relations.at_war(victor, beaten) and _told(world, Chronicle.Kind.ABSORBED, victor, towns.town_name[beaten]),
			"a band that hates one that wronged it goes to war, and a beaten band is taken in by the victor")
	used.append(victor)

	# A vassal pays tribute each season, and rises up once it hates its overlord and is strong enough.
	var vassal := -1
	var overlord := -1
	for t in _live_bands(world):
		var o := _nearest_band(world, t, used + PackedInt32Array([t]))
		if not used.has(t) and o >= 0 and Diplomacy.strength(world, t) >= 0.8 * Diplomacy.strength(world, o):
			vassal = t
			overlord = o
			break
	relations.meet(vassal, overlord, world.day)
	Diplomacy._become_vassal(world, vassal, overlord, world.day, "A test vassal.")
	towns.food[vassal] = 100.0 * towns.size[vassal]
	var unpaid := func() -> bool:
		return relations.value(vassal, overlord, Relations.Reason.TRIBUTE, world.day) > Diplomacy.TRIBUTE - 1.0
	_run_while(world, unpaid, 120)
	var paid := relations.value(vassal, overlord, Relations.Reason.TRIBUTE, world.day) <= Diplomacy.TRIBUTE - 1.0
	relations.adjust(vassal, overlord, Relations.Reason.RAIDED, -25.0, -60.0, 0.0, world.day)
	relations.adjust(vassal, overlord, Relations.Reason.KILLED, -20.0, -20.0, 0.0, world.day)
	Diplomacy._serve_overlord(world, vassal, world.day)
	_check(paid and towns.overlord[vassal] == -1 and relations.at_war(vassal, overlord)
			and _told(world, Chronicle.Kind.REBELLION, vassal, towns.town_name[overlord]),
			"a vassal pays its overlord tribute each season, and rises against it once it hates it and feels strong enough")
	used.append_array([vassal, overlord])

	# Friends ally against an enemy they share, and the new ally joins the war.
	var friend_a := -1
	var friend_b := -1
	var foe := -1
	for t in _live_bands(world):
		if used.has(t):
			continue
		if friend_a < 0:
			friend_a = t
		elif friend_b < 0:
			friend_b = t
		elif foe < 0:
			foe = t
	relations.adjust(friend_a, friend_b, Relations.Reason.KIN, Relations.KIN, 0.0, Relations.KIN, world.day)
	relations.adjust(friend_a, friend_b, Relations.Reason.TRADED, 20.0, 0.0, 20.0, world.day)
	relations.start_war(friend_a, foe, world.day)
	relations.adjust(friend_b, foe, Relations.Reason.RAIDED, -25.0, -60.0, 0.0, world.day)
	relations.adjust(friend_b, foe, Relations.Reason.KILLED, -20.0, -20.0, 0.0, world.day)
	Diplomacy._alliances(world, friend_a, world.day)
	_check(relations.are_allies(friend_a, friend_b) and relations.at_war(friend_b, foe)
			and _told(world, Chronicle.Kind.ALLIANCE, friend_a, towns.town_name[friend_b]),
			"friends ally against an enemy they share, and the new ally joins the war")
	used.append_array([friend_a, friend_b, foe])

	# A band with food to spare trades with a friendly neighbour that lacks it.
	var trader := -1
	for t in _live_bands(world):
		if not used.has(t) and Diplomacy._chance(world, t, world.day, Diplomacy._Roll.TRADE) < Diplomacy.TRADE_CHANCE \
				* Leanings.ready(world, t, Leanings.Choice.TRADE) and _nearest_band(world, t, used + PackedInt32Array([t])) >= 0:
			trader = t
			break
	var partner := _nearest_band(world, trader, used + PackedInt32Array([trader]))
	relations.adjust(trader, partner, Relations.Reason.KIN, Relations.KIN, 0.0, Relations.KIN, world.day)
	towns.food[trader] = 200.0 * towns.size[trader]
	towns.food[partner] = 5.0 * towns.size[partner]
	towns.wood[partner] = 300.0
	var wood_before := towns.wood[trader]
	Diplomacy._trade(world, trader, world.day)
	var sent := parties.is_out(trader, Parties.Kind.TRADE)
	var went_to := parties.to[parties.from.find(trader)] if sent else -1
	_run_while(world, func() -> bool: return parties.is_out(trader, Parties.Kind.TRADE), 80)
	_check(sent and went_to >= 0 and relations.value(trader, went_to, Relations.Reason.TRADED, world.day) > 0.0
			and relations.value(went_to, trader, Relations.Reason.TRADED, world.day) > 0.0
			and _told(world, Chronicle.Kind.TRADE, trader, towns.town_name[went_to])
			and (went_to != partner or towns.wood[trader] > wood_before),
			"a band with food to spare sends traders to a friendly neighbour, and they bring back what it lacks (%s)" % [
			"traders %s to band %d, %.0f logs before and %.0f after" % ["went" if sent else "didn't go", went_to,
			wood_before, towns.wood[trader]]])
	used.append_array([trader, partner])

	# A hungry band splits in a quarrel, which the two remember.
	var quarreller := -1
	for t in _live_bands(world):
		if not used.has(t):
			quarreller = t
			break
	var seed_value := 7
	while towns.size[quarreller] < Humans.HUNGRY_SPLIT + 4:
		people.add(world, quarreller, towns.home[quarreller], world.day - 20 * WorldData.DAYS_PER_YEAR, seed_value % 2 == 0,
				seed_value)
		seed_value += 1
	towns.food[quarreller] = 0.0
	towns.ration[quarreller] = 0.5
	towns._split(world, quarreller, world.day)
	var split_off := -1
	for t in towns.culture.size():
		if towns.culture[t] >= 0 and towns.parent[t] == quarreller and towns.founded[t] == world.day:
			split_off = t
	_check(split_off >= 0 and relations.value(quarreller, split_off, Relations.Reason.QUARREL, world.day) < 0.0
			and world.chronicle.texts[world.chronicle.size() - 1].begins_with("Quarrelling over food, "),
			"a hungry band splits in a quarrel, and the two remember it")

	# Wars, vassals, truces and parties on their way survive a save.
	Diplomacy._become_vassal(world, split_off, quarreller, world.day, "A test vassal.")
	relations.start_war(a, d, world.day)
	relations.end_war(relations.war_between(a, d), world.day, 5 * WorldData.DAYS_PER_YEAR)
	parties.launch(world, partner, trader, Parties.Kind.TRADE, Diplomacy._free_people(world, partner, false, 2),
			Diplomacy.Goods.WOOD, 20.0, world.day)
	world.name = "Conflict"
	var saved := WorldSaves.save(world) == OK
	var back := WorldSaves.load_world(world.save_id) if saved else null
	_check(back != null and back.towns.overlord == towns.overlord and back.relations.war_a == relations.war_a
			and back.relations.war_b == relations.war_b and back.relations.war_losses_a == relations.war_losses_a
			and back.relations.truces == relations.truces and back.relations.mod_reason == relations.mod_reason
			and back.relations.mod_value == relations.mod_value and back.parties.from == parties.from
			and back.parties.to == parties.to and back.parties.kind == parties.kind and back.parties.amount == parties.amount
			and back.parties.members == parties.members and not relations.war_a.is_empty() and parties.count() > 0
			and towns.overlord.count(-1) < towns.overlord.size() and not relations.truces.is_empty(),
			"wars, vassals, truces and parties on their way load back exactly")
	if saved:
		WorldSaves.delete(world.save_id)


## Phase 9: realms numbered from their first vassal to their fall, their rulers' reigns, the
## annals of their great events, the yearly samples of them, the History panel's chart, and
## all of it saved; and a save from before it numbering its realms afresh.
func _check_history() -> void:
	var settings := _settings(1234)
	settings.size = WorldSettings.Size.MEDIUM
	var world := WorldGenerator.generate(settings)
	WorldSimulation.prepare(world)
	var towns := world.towns
	var history := world.history
	var annals := world.annals
	var bands := _live_bands(world)
	var day := world.day
	var capital := bands[0]
	towns.known[capital] |= 1 << Knowledge.Tech.CHIEFDOMS | 1 << Knowledge.Tech.KINGSHIP
	Leaders.monthly(world, capital, day)
	Leaders.monthly(world, capital, day)

	# A town takes its first vassal: a realm begins, numbered, under its chief, and the annals
	# tell of it.
	world.relations.meet(bands[1], capital, day)
	Diplomacy._become_vassal(world, bands[1], capital, day, "A test of tribute.")
	var r := towns.realm_id[capital]
	var ruler := towns.leader[capital]
	_check(r == 0 and history.count() == 1 and history.realm_capital[r] == capital and History.realm_of(world, bands[1]) == r
			and ruler >= 0 and history.realm_founder[r] == world.people.names[ruler] and history.reign_realm.size() == 1
			and history.reign_ended[0] == -1 and history.reign_ruler[0] == world.people.names[ruler]
			and history.reign_house[0] == towns.ruling_house[capital] and history.reign_title[0] == "chief"
			and annals.size() == 1 and _annal(world, Chronicle.Kind.VASSAL, r, "A test of tribute.")
			and _told(world, Chronicle.Kind.VASSAL, bands[1], "A test of tribute."),
			"a town takes its first vassal: a realm begins, under its chief, and the annals tell of it")

	# Its ruler dies: their reign ends, and the next ruler's begins, told in the annals too.
	world.people.remove(world, ruler, People.Death.OLD_AGE)
	var ended := history.reign_ended[0] == day and history.reign_end[0] == "died of old age"
	day += WorldData.DAYS_PER_MONTH
	Leaders.monthly(world, capital, day)
	var heir := towns.leader[capital]
	_check(ended and heir >= 0 and history.reign_realm.size() == 2 and history.reign_began[1] == day
			and history.reign_ruler[1] == world.people.names[heir] and history.reign_house[1] == towns.ruling_house[capital]
			and _annal(world, Chronicle.Kind.LEADER, r, world.people.names[heir])
			and history.describe(world, r)[1].contains("died of old age"),
			"a realm's ruler dies: their reign ends, and the next's begins (%s)" % " / ".join(history.describe(world, r)))

	# With three vassals it's proclaimed a kingdom: the realm and its ruler's reign say so.
	for v: int in [bands[2], bands[3]]:
		world.relations.meet(v, capital, day)
		Diplomacy._become_vassal(world, v, capital, day, "")
	Realms.count_vassals(world)
	Realms.monthly(world, capital, day)
	var tongue := world.cultures.language(towns.culture[capital])
	_check(towns.kingdom_since[capital] == day and history.realm_kingdom[r] == day and history.count() == 1
			and history.reign_title[1] == Realms.ruler_title(world, capital)
			and history.realm_name[r] in [tongue.people_land(), tongue.town_land(towns.town_name[capital])]
			and history.name_of(r) == "the Kingdom of " + history.realm_name[r]
			and Realms.realm_name(world, capital) == history.name_of(r)
			and _annal(world, Chronicle.Kind.KINGDOM, r, "the Kingdom of %s." % history.realm_name[r]),
			"a realm proclaimed a kingdom says so, taking a land name in its people's tongue (%s), and its ruler is crowned %s"
			% [history.name_of(r), history.reign_title[1]])

	# A yearly sample counts each realm's towns and people, and notes its height; a year on,
	# the History panel's chart draws its band, and the world's people.
	var people := 0
	for t: int in Realms.towns_of(world, capital):
		people += towns.size[t]
	history.sample(world, day)
	var span := history.sampled(history.samples() - 1)
	var counted := span.y - span.x == 1 and history.sampled_realm[span.x] == r and history.sampled_towns[span.x] == 4 \
			and history.sampled_people[span.x] == people and history.peak_people[r] == people \
			and history.peak_towns[r] == 4 and history.world_people[history.samples() - 1] == world.people.count
	history.sample(world, day + WorldData.DAYS_PER_YEAR)
	var chart := HistoryChart.new()
	add_child(chart)
	chart.size = Vector2(900.0, 520.0)
	chart.refresh(world)
	var drawn := chart.years() == 2 and chart._indices.size() >= 18 and chart._line.size() == 2 \
			and chart._marks.size() == 1
	chart.queue_free()
	_check(counted and drawn, "a yearly sample counts a realm's towns and people (%d), and the History panel's chart draws it" % [
			people])

	# Its capital submits to another town: the kingdom and the realm fall, with its ruler's
	# reign, and the other's realm begins.
	var lord := bands[4]
	world.relations.meet(capital, lord, day)
	Diplomacy._become_vassal(world, capital, lord, day, "A test of submission.")
	_check(towns.realm_id[capital] == -1 and history.realm_fell[r] == day and history.realm_capital[r] == -1
			and history.realm_fate[r] == "fell to " + towns.town_name[lord] and history.reign_ended[1] == day
			and history.reign_end[1] == "saw the realm fall" and towns.realm_id[lord] == 1 and history.realm_capital[1] == lord
			and towns.kingdom_since[capital] == -1 and _annal(world, Chronicle.Kind.KINGDOM, r, "fell to")
			and _annal(world, Chronicle.Kind.VASSAL, 1, "A test of submission.") and WorldChecks.problems(world).is_empty(),
			"a capital submits: its kingdom and realm fall, with its ruler's reign, and another realm begins (%s)" % [
			"; ".join(WorldChecks.problems(world))])

	# That realm's capital is taken in by another town: the realm ends, and the bookkeeping
	# holds.
	Diplomacy.absorb(world, lord, bands[5], day)
	_check(history.realm_fell[1] == day and history.realm_fate[1] == "was taken in by " + towns.town_name[bands[5]]
			and towns.realm_id[lord] == -1 and _annal(world, Chronicle.Kind.ABSORBED, 1, towns.town_name[bands[5]])
			and WorldChecks.problems(world).is_empty(),
			"a realm's capital taken in by another town ends the realm (%s)" % "; ".join(WorldChecks.problems(world)))

	# All of it loads back exactly; a save from before it numbers its realms afresh as it
	# loads, with no annals or samples.
	Diplomacy._become_vassal(world, bands[6], bands[7], day, "")
	towns.forgotten[bands[5]] = 1 << Knowledge.Tech.SAILS
	world.name = "History"
	var saved := WorldSaves.save(world) == OK
	var back := WorldSaves.load_world(world.save_id) if saved else null
	if back != null:
		WorldSimulation.prepare(back)
	var same := back != null and back.towns.realm_id == towns.realm_id and back.annals.texts == annals.texts \
			and back.annals.realms == annals.realms and back.history.realm_fate == history.realm_fate \
			and back.history.reign_end == history.reign_end and back.history.reign_house == history.reign_house \
			and back.history.sampled_people == history.sampled_people and back.history.world_era == history.world_era \
			and back.history.cohesion == history.cohesion and back.history.dynasty == history.dynasty \
			and back.history.dynasty_rulers == history.dynasty_rulers and back.history.foreign_war == history.foreign_war \
			and back.history.count() == 3 and back.towns.forgotten == towns.forgotten
	var older_ok := false
	if saved:
		var reader := FileAccess.open_compressed(WorldSaves._path(world.save_id), FileAccess.READ,
				FileAccess.COMPRESSION_ZSTD)
		var parts := [reader.get_var(), reader.get_var(), reader.get_var(), reader.get_var()]
		reader.close()
		parts[0].version = 20
		for layer: String in WorldSaves.TOWN_LAYERS_21:
			parts[3].towns.erase(layer)
		for layer: String in WorldSaves.PEOPLE_LAYERS_21:
			parts[3].people.erase(layer)
		parts[3].erase("annals")
		parts[3].erase("history")
		var writer := FileAccess.open_compressed(WorldSaves._path("version-20"), FileAccess.WRITE,
				FileAccess.COMPRESSION_ZSTD)
		for part: Variant in parts:
			writer.store_var(part)
		writer.close()
		var twentieth := WorldSaves.load_world("version-20")
		if twentieth != null:
			WorldSimulation.prepare(twentieth)
		older_ok = twentieth != null and twentieth.history.count() == 1 and twentieth.towns.realm_id[bands[7]] == 0 \
				and twentieth.people.last_child.count(People.NO_CHILD) == twentieth.people.slot_count() \
				and twentieth.history.realm_began[0] == world.day and twentieth.annals.size() == 0 \
				and twentieth.history.samples() == 0 and WorldChecks.problems(twentieth).is_empty() \
				and twentieth.towns.forgotten.count(0) == twentieth.towns.forgotten.size() \
				and is_equal_approx(twentieth.history.cohesion[0], Realms.cohesion_level(twentieth, bands[7], twentieth.day))
		WorldSaves.delete("version-20")
		WorldSaves.delete(world.save_id)
	_check(saved and same and older_ok, "realms, reigns, annals, samples and forgotten techs load back exactly; a save from before them numbers its realms afresh")


## Phase 9: a mother nurses a child for two years before she has another (one in a
## village); and everyday illness rises in a crowded town, less with clean camps.
@warning_ignore("integer_division")
func _check_population() -> void:
	_check(is_equal_approx(Humans.crowding(100, false), 1.0) and is_equal_approx(Humans.crowding(200, false), 1.5)
			and is_equal_approx(Humans.crowding(1000, false), Humans.MOST_CROWDED)
			and is_equal_approx(Humans.crowding(200, true), 1.25),
			"everyday illness rises in a crowded town, to at most %.1f times, and half as much with clean camps" % [
			Humans.MOST_CROWDED])
	var world := WorldGenerator.generate(_settings(77))
	WorldSimulation.prepare(world)
	var people := world.people
	var towns := world.towns
	var year := WorldData.DAYS_PER_YEAR
	var t := -1
	var mother := -1
	for i in people.slot_count():
		if people.town[i] >= 0 and not people.male[i] and world.day - people.born[i] >= Humans.MOTHER_YEARS * year:
			mother = i
			t = people.town[i]
			people.born[i] = world.day - 20 * year  # A woman of twenty.
			break
	# Her monthly checks for fifteen years, in a band and then in a village, where she weans
	# her children sooner.
	for village: bool in [false, true]:
		var nursing := WorldData.DAYS_PER_MONTH * (Humans.VILLAGE_NURSING_MONTHS if village else Humans.NURSING_MONTHS)
		var births := PackedInt32Array()
		var began := world.day
		var months := 0
		if mother >= 0 and people.town[mother] == t:
			towns.settled[t] = 2 if village else 0
			people.born[mother] = began - 20 * year
			people.last_child[mother] = began - nursing + 2 * WorldData.DAYS_PER_MONTH
			var day := began + posmod(mother - began, WorldData.DAYS_PER_MONTH)
			for month in 180:
				towns.food[t] = 100.0 * towns.size[t]
				towns.ration[t] = 1.0
				var last := people.last_child[mother]
				people._monthly_checks(world, day)
				if people.town[mother] != t:
					break  # She died.
				months += 1
				if people.last_child[mother] != last:
					births.append(day)
				day += WorldData.DAYS_PER_MONTH
			world.day = day
		var spaced := births.size() >= 2
		for k in range(1, births.size()):
			spaced = spaced and births[k] - births[k - 1] >= nursing
		_check(mother >= 0 and spaced and births[0] - began >= 2 * WorldData.DAYS_PER_MONTH,
				"a mother %s nurses each child for %d months before she has another (%d children in %d years)" % [
				"in a village" if village else "in a band", nursing / WorldData.DAYS_PER_MONTH, births.size(), months / 12])


## Phase 9: a realm's cohesion, and what it changes (when its vassals rise, and the men and
## tribute they send); the house on its throne; its glory; and its reach along the roads.
@warning_ignore("integer_division")
func _check_cohesion() -> void:
	_check(is_equal_approx(Realms.rebel_affinity(50.0), Diplomacy.REBEL_AFFINITY)
			and is_equal_approx(Realms.rebel_affinity(100.0), -70.0) and is_equal_approx(Realms.rebel_affinity(0.0), -10.0)
			and is_equal_approx(Realms.rebel_strength(50.0), Diplomacy.REBEL_STRENGTH)
			and is_equal_approx(Realms.rebel_strength(100.0), 1.4)
			and is_equal_approx(Realms.rebel_strength(0.0), 0.2)
			and is_equal_approx(Realms.rebel_strength(50.0, 0.5), 0.35),
			"vassals rise sooner the less their realm holds together: at -10, -40 and -70, with 0.2, 0.7 and 1.4 of "
			+ "their overlord's strength, at cohesion 0, 50 and 100")
	var settings := _settings(1234)
	settings.size = WorldSettings.Size.MEDIUM
	var world := WorldGenerator.generate(settings)
	WorldSimulation.prepare(world)
	var towns := world.towns
	var relations := world.relations
	var history := world.history
	var people := world.people
	var bands := _live_bands(world)
	var day := world.day
	var capital := bands[0]
	towns.known[capital] |= 1 << Knowledge.Tech.CHIEFDOMS
	Leaders.monthly(world, capital, day)
	Leaders.monthly(world, capital, day)
	var by_distance := []
	for t in bands:
		if t != capital:
			by_distance.append([PathFinder.distance(world, towns.home[capital], towns.home[t]), t])
	by_distance.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var v: int = by_distance[0][1]
	var w: int = by_distance[1][1]
	var far: int = by_distance[by_distance.size() - 1][1]

	# A chief takes a first vassal: a new realm, holding together the better for it, under a
	# house that has ruled it once.
	relations.meet(v, capital, day)
	Diplomacy._become_vassal(world, v, capital, day, "")
	var r := towns.realm_id[capital]
	var house := towns.ruling_house[capital]
	var reasons := Realms.cohesion_reasons(world, capital, day)
	_check(r >= 0 and house >= 0 and reasons.size() > 0 and reasons[0] == ["a new realm", Realms.NEW_HOUSE]
			and is_equal_approx(history.cohesion[r], Realms.cohesion_level(world, capital, day))
			and history.cohesion[r] > Realms.COHESION_LEVEL and history.dynasty[r] == house and history.dynasty_rulers[r] == 1
			and Realms.cohesion_text(world, v, day).begins_with("Cohesion %d · a new realm +25" % roundi(history.cohesion[r])),
			"a new realm holds together the better for it (%s)" % Realms.cohesion_text(world, v, day))

	# Its throne passes twice within the house: the third of the house to rule it holds the
	# realm together less. Then the throne's taken by someone of another house: a new house.
	var heirs := 0
	for i in people.members(capital):
		if heirs < 2 and i != towns.leader[capital] and not people.is_child(i, day) and people.house[i] != house:
			people.house[i] = house
			heirs += 1
	for k in 2:
		people.remove(world, towns.leader[capital], People.Death.OLD_AGE)
		day += WorldData.DAYS_PER_MONTH
		Leaders.monthly(world, capital, day)
	var third := history.dynasty[r] == house and history.dynasty_rulers[r] == 3 \
			and ["an old house", Realms.OLD_HOUSE] in Realms.cohesion_reasons(world, capital, day)
	for i in people.members(capital):
		if people.house[i] == house and i != towns.leader[capital]:
			people.house[i] = -1
	var usurper := Leaders.overthrow(world, capital, day)
	_check(heirs == 2 and third and usurper >= 0 and history.dynasty[r] == people.house[usurper]
			and history.dynasty[r] != house and history.dynasty_rulers[r] == 1 and history.dynasty_since[r] == day
			and ["a new house", Realms.NEW_HOUSE] in Realms.cohesion_reasons(world, capital, day),
			"the third ruler of a house holds its realm together less, and a new house more (%s)" % [
			Realms.cohesion_text(world, capital, day)])

	# A battle won: glory, fading; and each month cohesion moves a little towards its level.
	Realms.fought(world, v, true)
	var glorious := is_equal_approx(history.glory[r], Realms.GLORY)
	var before := history.cohesion[r]
	Realms._cohere(world, capital, day)
	_check(glorious and is_equal_approx(history.glory[r], Realms.GLORY * pow(0.5, 1.0 / (12.0 * Realms.GLORY_HALF_LIFE)))
			and is_equal_approx(history.cohesion[r], before + (Realms.cohesion_level(world, capital, day) - before)
			* Realms.COHESION_DRIFT) and ["victories", history.glory[r]] in Realms.cohesion_reasons(world, capital, day),
			"a battle won brings a realm glory, fading, and its cohesion moves towards its level each month")

	# Its vassals send their men, and their strength counts, as its cohesion holds them: none
	# at 0, half at 50, and three quarters at most.
	Realms.count_vassals(world)
	var shares := PackedFloat32Array()
	for c: float in [0.0, 50.0, 100.0]:
		history.cohesion[r] = c
		shares.append(Realms.levy_share(world, capital))
	var full := is_equal_approx(Realms.strength(world, capital), Diplomacy.strength(world, capital)
			+ 0.75 * Diplomacy.strength(world, v))
	_check(shares == PackedFloat32Array([0.0, Realms.LEVY_SHARE, 0.75]) and full,
			"a realm's levies go with its cohesion: %s of each vassal's men at cohesion 0, 50 and 100" % str(shares))

	# A vassal sends tribute as its realm's cohesion holds it too: half as much again at 100.
	while (world.month() + v) % 3 != 1:
		world.day += WorldData.DAYS_PER_MONTH
	day = world.day
	towns.food[v] = 100.0 * towns.size[v]
	var spare := towns.food[v] - Diplomacy.TRIBUTE_KEEPS * towns.size[v]
	Diplomacy._serve_overlord(world, v, day)
	_check(towns.overlord[v] == capital and is_equal_approx(100.0 * towns.size[v] - towns.food[v],
			Diplomacy.TRIBUTE_SHARE * Realms.MOST_HOLD * spare),
			"a vassal sends half as much tribute again to a realm at cohesion 100")

	# Far from its throne, a vassal comes to resent its overlord, each month the more the
	# further it is beyond the realm's reach.
	relations.meet(w, capital, day)
	Diplomacy._become_vassal(world, w, capital, day, "")
	relations.meet(far, capital, day)
	Diplomacy._become_vassal(world, far, capital, day, "")
	var beyond := Realms.reach_distance(world, towns.home[far], towns.home[capital]) - Realms.REACH
	Realms.reach(world, far, capital, day)
	Realms.reach(world, w, capital, day)
	_check(beyond > 0.0 and is_equal_approx(relations.value(far, capital, Relations.Reason.FAR_FROM_THRONE, day),
			maxf(Realms.FAR * beyond / Realms.REACH_STEP, Realms.MOST_FAR))
			and (PathFinder.distance(world, towns.home[w], towns.home[capital]) > Realms.REACH
			or not relations.has(w, capital, Relations.Reason.FAR_FROM_THRONE)),
			"a vassal %d tiles beyond its realm's reach resents being far from the throne" % roundi(beyond))

	# Reach counts the roads as walking does: 60 steps along a row count 60, 40 along a dirt
	# road and 30 along a stone one; and a slanting line as many steps as it has.
	var width := world.size.x
	var y := world.size.y / 2
	var a := y * width + 20
	var b := a + 60
	var roads := world.roads.duplicate()
	var counted := PackedFloat32Array([Realms.reach_distance(world, a, b)])
	for kind: int in [Roads.Kind.DIRT, Roads.Kind.STONE]:
		for x in range(21, 81):
			world.roads[y * width + x] = kind | (Roads.CONDITION_MAX << Roads.CONDITION_SHIFT)
		counted.append(Realms.reach_distance(world, a, b))
	world.roads = roads.duplicate()
	var slant := (y + 37) * width + 55
	var plain_slant := Realms.reach_distance(world, a, slant)
	for row in range(y, y + 38):
		for x in range(15, 90):
			world.roads[row * width + x] = Roads.Kind.STONE | (Roads.CONDITION_MAX << Roads.CONDITION_SHIFT)
	var paved_slant := Realms.reach_distance(world, a, slant)
	world.roads = roads
	_check(counted == PackedFloat32Array([60.0, 40.0, 30.0])
			and is_equal_approx(plain_slant, PathFinder.distance(world, a, slant))
			and is_equal_approx(paved_slant, PathFinder.distance(world, a, slant) * 0.5),
			"reach counts a step along a dirt road as 2/3 of one, and along a stone road as half (%s; %.1f and %.1f)" % [
			str(counted), plain_slant, paved_slant])

	# A vassal that hates its overlord, and is strong enough, rises in a realm of middling
	# cohesion but not in one that holds together: and the realm's other vassals resent it.
	_add_men(world, v, 60, 7)
	relations.adjust(v, capital, Relations.Reason.RAIDED, -55.0 - relations.affinity(world, v, capital, day), -100.0,
			0.0, day)
	history.cohesion[r] = 100.0
	Diplomacy._serve_overlord(world, v, day + 1)
	var held := towns.overlord[v] == capital
	history.cohesion[r] = 50.0
	Diplomacy._serve_overlord(world, v, day + 1)
	_check(held and towns.overlord[v] == -1 and relations.at_war(v, capital)
			and is_equal_approx(relations.value(w, capital, Relations.Reason.OTHERS_ROSE, day + 1), Realms.OTHERS_ROSE)
			and WorldChecks.problems(world).is_empty(),
			"a vassal that hates its overlord rises in a realm at cohesion 50, not 100, and the others resent it (%s)" % [
			"; ".join(WorldChecks.problems(world))])


## Phase 9: wars for the throne. A ruler's death is contested, and a claimant rises with the
## vassals that take their side; should their army take the capital, they take the throne,
## and should the capital's take theirs, they're put to death. A realm left with no vassals
## breaks apart, and its kingdom with it.
func _check_throne() -> void:
	var settings := _settings(1234)
	settings.size = WorldSettings.Size.MEDIUM
	var world := WorldGenerator.generate(settings)
	WorldSimulation.prepare(world)
	var towns := world.towns
	var relations := world.relations
	var history := world.history
	var people := world.people
	var bands := _live_bands(world)
	var day := world.day
	var capital := bands[0]
	var by_distance := []
	for t in bands:
		if t != capital:
			by_distance.append([PathFinder.distance(world, towns.home[capital], towns.home[t]), t])
	by_distance.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var vassals := PackedInt32Array()
	for k in 4:
		vassals.append(by_distance[k][1])
	for t: int in [capital] + Array(vassals):
		towns.known[t] |= 1 << Knowledge.Tech.CHIEFDOMS
		Leaders.monthly(world, t, day)
		Leaders.monthly(world, t, day)
	for v in vassals:
		relations.meet(v, capital, day)
		Diplomacy._become_vassal(world, v, capital, day, "")
	Realms.count_vassals(world)
	var r := towns.realm_id[capital]
	var house := towns.ruling_house[capital]
	var ruler := towns.leader[capital]
	var v1 := vassals[0]
	var v2 := vassals[1]
	var v3 := vassals[2]

	# The chief dies with no heir: of the late chief's house, one who lives in a vassal, bold
	# or proud, claims the throne; a vassal that hates the capital takes their side, and one
	# that hates theirs stays loyal; and their side breaks away, at war with the capital.
	day += WorldData.DAYS_PER_MONTH
	_add_men(world, v1, 30, 11)
	var claimant := -1
	for i in people.members(v1):
		if i != towns.leader[v1] and not people.is_child(i, day) and Realms.press(world, i) >= Realms.CLAIMANT_READY \
				and Towns._roll(world, i, day, Realms._Roll.CLAIM) < Realms.press(world, i):
			claimant = i
			break
	if claimant >= 0:
		people.house[claimant] = house
	for i in people.members(capital):
		if i != ruler and people.house[i] == house:
			people.house[i] = -1
	relations.adjust(v2, capital, Relations.Reason.RAIDED, -60.0, -100.0, 0.0, day)
	relations.adjust(v3, v1, Relations.Reason.RAIDED, -60.0, -100.0, 0.0, day)
	towns.legitimacy[capital] = 60.0
	var late := people.names[ruler]
	people.remove(world, ruler, People.Death.OLD_AGE)
	Leaders.monthly(world, capital, day)
	var theirs := towns.realm_id[v1]
	_check(claimant >= 0 and towns.overlord[v1] == -1 and theirs >= 0 and theirs != r and history.claim[theirs] == r
			and relations.at_war(v1, capital) and towns.leader[v1] == claimant and towns.ruling_house[v1] == house
			and towns.overlord[v2] == v1 and towns.overlord[v3] == capital
			and _annal(world, Chronicle.Kind.THRONE, r, "On the death of %s, chief of %s, %s of %s claimed the throne" % [
			late, towns.town_name[capital], people.names[claimant], Leaders.house_name(world, house)]),
			"a chief dies with no heir: one of their house claims the throne, and a vassal that hates the capital rises with them")

	# Their army takes the capital: they take the throne, their house rules it, and their
	# towns pay tribute to it again; their realm is no more.
	var deposed := towns.leader[capital]
	var soldiers := Diplomacy._free_people(world, v1, true, 10)
	world.armies.launch(world, v1, capital, Armies.Kind.CONQUEST, -1, soldiers, day)
	world.armies._take(world, world.armies.count() - 1, "A test of taking the throne.", day)
	var lost := false
	for k in history.reign_realm.size():
		if history.reign_realm[k] == r and history.reign_ruler[k] == people.names[deposed]:
			lost = history.reign_end[k] == "lost the throne"
	var k_now := history._reign(r)
	_check(claimant >= 0 and people.town[claimant] == capital and towns.leader[capital] == claimant
			and towns.ruling_house[capital] == house and towns.realm_id[capital] == r and towns.realm_id[v1] == -1
			and history.realm_fell[theirs] == day and history.realm_fate[theirs].begins_with("won the throne of")
			and towns.overlord[v1] == capital and towns.overlord[v2] == capital and lost and k_now >= 0
			and history.reign_ruler[k_now] == people.names[claimant] and history.dynasty[r] == house
			and history.dynasty_since[r] == day and _annal(world, Chronicle.Kind.THRONE, r, "took the throne of")
			and _told(world, Chronicle.Kind.CONQUEST, capital, "A test of taking the throne.")
			and WorldChecks.problems(world).is_empty(),
			"a claimant whose army takes the capital takes the throne, and their house rules the realm (%s)" % [
			"; ".join(WorldChecks.problems(world))])

	# Another claims the throne, and their town alone rises: at war for it, their realm stands
	# with no vassals. The capital's army takes their town, and they're put to death.
	var pretender := towns.leader[v3]
	for o in vassals:
		if o != v3:
			relations.adjust(o, v3, Relations.Reason.RAIDED, -60.0, -100.0, 0.0, day)
	Realms._claim_throne(world, capital, v3, pretender, "", day)
	var third := towns.realm_id[v3]
	Realms.monthly(world, v3, day)
	var stands := third >= 0 and towns.realm_id[v3] == third and history.claim[third] == r \
			and Realms.towns_of(world, v3).size() == 1
	var loyal := Diplomacy._free_people(world, capital, true, 10)
	world.armies.launch(world, capital, v3, Armies.Kind.CONQUEST, -1, loyal, day)
	world.armies._take(world, world.armies.count() - 1, "A test of putting down a claim.", day)
	_check(stands and people.town[pretender] == -1 and history.realm_fell[third] == day
			and (towns.overlord[v3] == capital or towns.culture[v3] < 0)
			and _annal(world, Chronicle.Kind.THRONE, r, people.names[pretender] + ", who had claimed the throne")
			and WorldChecks.problems(world).is_empty(),
			"a claimant's realm stands at war with no vassals, and they're put to death when the capital takes their town")

	# A kingdom whose vassals have all left it breaks apart at its capital's next turn.
	towns.kingdom_since[capital] = day
	history.proclaimed(world, capital, day)
	for o in Realms.towns_of(world, capital):
		if o != capital:
			towns.overlord[o] = -1
	Realms.count_vassals(world)
	Realms.monthly(world, capital, day)
	_check(towns.realm_id[capital] == -1 and history.realm_fell[r] == day and history.realm_fate[r] == "broke apart"
			and towns.kingdom_since[capital] == -1 and _annal(world, Chronicle.Kind.KINGDOM, r, "broke apart")
			and WorldChecks.problems(world).is_empty(),
			"a kingdom whose vassals have all left it breaks apart (%s)" % "; ".join(WorldChecks.problems(world)))


## Phase 9: collapse and dark ages. A realm whose cohesion has fallen under 20 falls apart,
## its vassals that feel badly of it breaking away; roads far from any town go to ruin; a
## town cut off from those who share its fragile techs forgets them, what needs them first,
## and learns them again only from towns it's in touch with; and when most of the world's
## people no longer live in towns of an era, the annals tell of a dark age.
func _check_collapse() -> void:
	var settings := _settings(1234)
	settings.size = WorldSettings.Size.MEDIUM
	var world := WorldGenerator.generate(settings)
	WorldSimulation.prepare(world)
	var towns := world.towns
	var relations := world.relations
	var history := world.history
	var bands := _live_bands(world)
	var day := world.day
	var capital := bands[0]
	var by_distance := []
	for t in bands:
		if t != capital:
			by_distance.append([PathFinder.distance(world, towns.home[capital], towns.home[t]), t])
	by_distance.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var vassals := PackedInt32Array()
	for k in 3:
		vassals.append(by_distance[k][1])
		relations.meet(vassals[k], capital, day)
		Diplomacy._become_vassal(world, vassals[k], capital, day, "")
	var r := towns.realm_id[capital]

	# Its cohesion fallen under 20, a vassal that feels badly of it breaks away, with no war,
	# in a month its chance comes up, and the others resent it; at cohesion 50 it doesn't.
	var v := vassals[0]
	var month := day
	while Towns._roll(world, 4000037 + v, month, Realms._Roll.BREAK_AWAY) >= Realms.BREAK_AWAY:
		month += WorldData.DAYS_PER_MONTH
	relations.adjust(v, capital, Relations.Reason.RAIDED, -20.0 - relations.affinity(world, v, capital, month), -100.0,
			0.0, month)
	history.cohesion[r] = 50.0
	Diplomacy._serve_overlord(world, v, month)
	var held := towns.overlord[v] == capital
	history.cohesion[r] = 10.0
	Diplomacy._serve_overlord(world, v, month)
	_check(held and towns.overlord[v] == -1 and not relations.at_war(v, capital)
			and _annal(world, Chronicle.Kind.REBELLION, r, "could hold its towns together no longer")
			and is_equal_approx(relations.value(vassals[1], capital, Relations.Reason.OTHERS_ROSE, month), Realms.OTHERS_ROSE)
			and WorldChecks.problems(world).is_empty(),
			"a realm under cohesion 20 falls apart: a vassal that feels badly of it breaks away, and the others resent it")

	# A vassal that hates its overlord and is a match for its capital doesn't rise while the rest
	# of the realm would be too much for it, as it would give in at once; it does once it isn't.
	var rebel := vassals[1]
	var loyal := vassals[2]
	history.cohesion[r] = Realms.COHESION_LEVEL
	Realms.count_vassals(world)
	relations.adjust(rebel, capital, Relations.Reason.RAIDED, -60.0 - relations.affinity(world, rebel, capital, month),
			-100.0, 0.0, month)
	for k in 40:
		if Diplomacy.strength(world, rebel) >= Diplomacy.strength(world, capital):
			break
		_add_men(world, rebel, 5, 7100 + 5 * k)
	var rest := func() -> float:
		return Realms.strength(world, capital) - Realms.levy_share(world, capital) * Diplomacy.strength(world, rebel)
	for k in 40:
		if Diplomacy.strength(world, rebel) < Diplomacy.SURRENDER * rest.call():
			break
		_add_men(world, loyal, 10, 7400 + 10 * k)
	var outmatched: bool = Diplomacy.strength(world, rebel) < Diplomacy.SURRENDER * rest.call()
	Diplomacy._serve_overlord(world, rebel, month)
	var stayed := towns.overlord[rebel] == capital
	towns.overlord[loyal] = -1  # Its strong vassal gone.
	Realms.count_vassals(world)
	Diplomacy._serve_overlord(world, rebel, month)
	_check(outmatched and stayed and towns.overlord[rebel] == -1 and relations.at_war(rebel, capital),
			"a vassal that hates its overlord doesn't rise while it couldn't hold out against the realm, and does once it could")

	# A road far from any town wears: its condition goes down a point in the years its chance
	# comes up, and a road worn out drops a kind, stone to dirt and dirt to nothing. A road
	# near a town is kept. A road worn below WEAR_LEVEL walks as one kind worse than it is.
	var far := -1
	for i in range(0, world.terrain.size(), 997):
		if not Roads.kept(world, i):
			far = i
			break
	var near := towns.home[capital] + 3
	var full: int = Roads.CONDITION_MAX << Roads.CONDITION_SHIFT
	world.roads[far] = Roads.Kind.STONE | full
	world.roads[near] = Roads.Kind.STONE | full
	var fresh_walks := Roads.walk(world, far) == 4
	var wore := Roads.wear(world, far, 0.4) and world.roads[far] == Roads.Kind.STONE | (14 << Roads.CONDITION_SHIFT)
	var spared := not Roads.wear(world, far, 0.5) and world.roads[far] == Roads.Kind.STONE | (14 << Roads.CONDITION_SHIFT)
	for k in 14:
		Roads.wear(world, far, 0.4)
	var to_dirt := Roads.wear(world, far, 0.4) and world.roads[far] == Roads.Kind.DIRT | full
	var dirt_walks := Roads.walk(world, far) == 3
	world.roads[far] = Roads.Kind.DIRT | (7 << Roads.CONDITION_SHIFT)
	var track_walks := Roads.walk(world, far) == 2
	world.roads[far] = Roads.Kind.DIRT
	var to_nothing := Roads.wear(world, far, 0.0) and world.roads[far] == 0
	var kept := not Roads.wear(world, near, 0.0) and world.roads[near] == Roads.Kind.STONE | full
	world.roads[near] = Roads.Kind.NONE
	_check(far >= 0 and fresh_walks and wore and spared and to_dirt and dirt_walks and track_walks and to_nothing
			and kept,
			"a road far from any town wears, stone to dirt and dirt to nothing, and walks as one kind worse
			 once worn; one near a town is kept up")

	# Cut off, a town of fewer than 400 people forgets town planning, which needs masonry, in a
	# year masonry's chance comes up, keeping half its lessons; and masonry itself in another.
	var lone: int = by_distance[by_distance.size() - 1][1]
	_teach(towns, lone, Knowledge.Tech.TOWN_PLANNING)
	var planning := Knowledge.Tech.TOWN_PLANNING
	var masonry := Knowledge.Tech.MASONRY
	var year := day
	while Towns._roll(world, 2000003 + lone, year, 100 + masonry) >= Knowledge.FORGET_CHANCE \
			or Towns._roll(world, 2000003 + lone, year, 100 + planning) < Knowledge.FORGET_CHANCE:
		year += WorldData.DAYS_PER_YEAR
	towns._forget(world, lone, year)
	var first := (not towns.knows(lone, planning) and towns.knows(lone, masonry)
			and is_equal_approx(towns.lessons[lone * Knowledge.Tech.size() + planning],
			Knowledge.LESSONS[planning] * Knowledge.KEPT_LESSONS)
			and _told(world, Chronicle.Kind.LEARNED, lone, "forgot how to " + Knowledge.LEARNED[planning]))
	year += WorldData.DAYS_PER_YEAR
	while Towns._roll(world, 2000003 + lone, year, 100 + masonry) >= Knowledge.FORGET_CHANCE:
		year += WorldData.DAYS_PER_YEAR
	towns._forget(world, lone, year)
	_check(towns.size[lone] < Knowledge.KEPT_BY and first and not towns.knows(lone, masonry)
			and towns.knows(lone, Knowledge.Tech.PALISADES)
			and is_equal_approx(towns.lessons[lone * Knowledge.Tech.size() + masonry],
			Knowledge.LESSONS[masonry] * Knowledge.KEPT_LESSONS) and WorldChecks.problems(world).is_empty(),
			"a town cut off forgets its fragile techs, what needs them first, keeping half their lessons (%s)" % [
			"; ".join(WorldChecks.problems(world))])

	# A town it knows that knows masonry doesn't teach it, until they trade.
	var teacher: int = by_distance[by_distance.size() - 2][1]
	var pupil: int = by_distance[by_distance.size() - 3][1]
	_teach(towns, teacher, masonry)
	for other in Knowledge.Tech.size():
		if Knowledge.needs(masonry, other):
			_teach(towns, pupil, other)
	relations.meet(pupil, teacher, year)
	var k := pupil * Knowledge.Tech.size() + masonry
	var before := towns.lessons[k]
	towns._learn_from_neighbours(world, pupil, year)
	var untaught := is_equal_approx(towns.lessons[k], before)
	relations.adjust(pupil, teacher, Relations.Reason.TRADED, Diplomacy.TRADED, 0.0, Diplomacy.MOST_TRADED, year)
	towns._learn_from_neighbours(world, pupil, year)
	_check(untaught and towns.lessons[k] > before,
			"a fragile tech is taught only by towns in touch: a trading partner, not a town merely known")

	# Having forgotten masonry, the town cut off isn't taught it again, even by a trading
	# partner, while the two of them have fewer than 400 people, in a year nobody works it out
	# again; once they'd have 400, it may learn it again (from its next first turn of the
	# year), and is taught it. And in a year someone works out town planning again, it may
	# learn that again too, however few they are.
	relations.meet(lone, teacher, year)
	relations.adjust(lone, teacher, Relations.Reason.TRADED, Diplomacy.TRADED, 0.0, Diplomacy.MOST_TRADED, year)
	k = lone * Knowledge.Tech.size() + masonry
	before = towns.lessons[k]
	var marked := towns.forgotten[lone] & (1 << masonry) != 0 and towns.forgotten[lone] & (1 << planning) != 0
	towns._learn_from_neighbours(world, lone, year)
	var unlearned := is_equal_approx(towns.lessons[k], before)
	var shown := Knowledge.NAMES[masonry] in towns.forgotten_names(lone) \
			and towns.learning(lone).all(func(entry: Array) -> bool: return entry[0] != masonry)
	var quiet := year
	while Towns._roll(world, 2000003 + lone, quiet, 200 + masonry) < Knowledge.RELEARN_CHANCE \
			or Towns._roll(world, 2000003 + lone, quiet, 200 + planning) < Knowledge.RELEARN_CHANCE:
		quiet += WorldData.DAYS_PER_YEAR
	relations.meet(lone, teacher, quiet)
	relations.adjust(lone, teacher, Relations.Reason.TRADED, Diplomacy.TRADED, 0.0, Diplomacy.MOST_TRADED, quiet)
	towns._forget(world, lone, quiet)
	var still := towns.forgotten[lone] & (1 << masonry) != 0 and towns.forgotten[lone] & (1 << planning) != 0
	var teacher_size := towns.size[teacher]
	towns.size[teacher] = Knowledge.KEPT_BY
	towns._forget(world, lone, quiet)
	var again := towns.forgotten[lone] & (1 << masonry) == 0 and towns.forgotten[lone] & (1 << planning) != 0
	towns._learn_from_neighbours(world, lone, quiet)
	towns.size[teacher] = teacher_size
	var lucky := quiet + WorldData.DAYS_PER_YEAR
	while Towns._roll(world, 2000003 + lone, lucky, 200 + planning) >= Knowledge.RELEARN_CHANCE:
		lucky += WorldData.DAYS_PER_YEAR
	towns._forget(world, lone, lucky)
	_check(towns.size[lone] + teacher_size < Knowledge.KEPT_BY and marked and unlearned and shown and still and again
			and towns.lessons[k] > before and towns.forgotten[lone] & (1 << planning) == 0
			and WorldChecks.problems(world).is_empty(),
			"a forgotten tech isn't learned again until the town could keep it, or someone works it out again, and the panel says so (%s)" % [
			"; ".join(WorldChecks.problems(world))])

	# When most of the world's people no longer live in towns of the Medieval era, the annals
	# tell of a dark age; and when most do again, of the era come again.
	var hallmarks: Array = Eras.HALLMARKS[Eras.Era.MEDIEVAL]
	for t in bands:
		if towns.culture[t] >= 0:
			for tech: int in Eras.HALLMARKS[Eras.Era.CLASSICAL] + hallmarks:
				_teach(towns, t, tech)
	Eras.monthly(world, year)
	var medieval := _annal(world, Chronicle.Kind.ERA, -1, "The Medieval era: most of the world's people now live in towns of it.")
	for t in bands:
		for tech: int in hallmarks:
			_unteach(towns, t, tech)
	Eras.monthly(world, year)
	var dark := _annal(world, Chronicle.Kind.ERA, -1, "A dark age: most of the world's people no longer live in towns of the Medieval era.")
	for t in bands:
		if towns.culture[t] >= 0:
			for tech: int in hallmarks:
				_teach(towns, t, tech)
	Eras.monthly(world, year)
	_check(medieval and dark and _annal(world, Chronicle.Kind.ERA, -1, "now live in towns of it again.")
			and WorldChecks.problems(world).is_empty(),
			"the annals tell of a dark age when most of the world's people no longer live in towns of an era, and of its return (%s)" % [
			"; ".join(WorldChecks.problems(world))])


## Phase 9: frontier peoples. A town raided by a town of another people's realm draws
## together with the towns of its own people near it that it knows, and its realm has a
## foreign foe; a raid by a town of no realm, or of a realm of its own people, doesn't, nor
## does it reach towns far off. A demand for tribute by another people's chief, realm or
## not, does. And a bold chief falls on a weakened realm of another people the readier, and
## from further.
func _check_frontier() -> void:
	var settings := _settings(1234)
	settings.size = WorldSettings.Size.MEDIUM
	var world := WorldGenerator.generate(settings)
	WorldSimulation.prepare(world)
	var towns := world.towns
	var relations := world.relations
	var history := world.history
	var bands := _live_bands(world)
	var day := world.day
	var t := bands[0]
	var ours := towns.culture[t]
	var theirs := (ours + 1) % world.cultures.count()
	var used := PackedInt32Array([t])
	var near := _nearest_band(world, t, used)
	used.append(near)
	var far := -1
	for o in bands:
		if PathFinder.distance(world, towns.home[t], towns.home[o]) > Realms.COMMON_FOE_RANGE:
			far = o
			break
	used.append(far)
	# Town t rules a vassal; f, of another people, rules one; g, of that people, rules none;
	# and s, of t's people, rules one.
	var tv := _nearest_band(world, t, used)
	used.append(tv)
	var firsts := PackedInt32Array()
	var vassals := PackedInt32Array()
	for k in 3:
		var o := -1
		for b in bands:
			if not used.has(b):
				o = b
				break
		used.append(o)
		firsts.append(o)
		if k < 2:
			vassals.append(_nearest_band(world, o, used))  # A vassal near its overlord.
			used.append(vassals[k])
	var f := firsts[0]
	var s := firsts[1]
	var g := firsts[2]
	var sv := vassals[1]
	for o: int in [near, far, tv, s, sv]:
		towns.culture[o] = ours
	for o: int in [f, vassals[0], g]:
		towns.culture[o] = theirs
	for pair: Array in [[tv, t], [vassals[0], f], [sv, s]]:
		relations.meet(pair[0], pair[1], day)
		Diplomacy._become_vassal(world, pair[0], pair[1], day, "")
	Realms.count_vassals(world)
	for o: int in [near, far, f, g, s]:
		relations.meet(t, o, day)
	var r := towns.realm_id[t]

	Realms.common_foe(world, t, g, false, day)
	Realms.common_foe(world, t, s, false, day)
	var unmoved := not relations.has(t, near, Relations.Reason.COMMON_FOE) and history.foreign_war[r] == History.NEVER
	Diplomacy.fight(world, f, t, Diplomacy._free_people(world, f, true, 4), day)
	_check(unmoved and is_equal_approx(relations.value(t, near, Relations.Reason.COMMON_FOE, day), Realms.COMMON_FOE)
			and is_equal_approx(relations.value(near, t, Relations.Reason.COMMON_FOE, day), Realms.COMMON_FOE)
			and not relations.has(t, far, Relations.Reason.COMMON_FOE) and history.foreign_war[r] == day
			and Realms.cohesion_text(world, t, day).contains("a foreign foe +15") and WorldChecks.problems(world).is_empty(),
			"raided by another people's realm, a town draws together with its people's towns near it, and its realm has a foreign foe; not by a town of no realm, nor its own people (%s)" % [
			Realms.cohesion_text(world, t, day)])
	var rs := towns.realm_id[s]
	Realms.common_foe(world, sv, g, true, day)
	_check(PathFinder.distance(world, towns.home[sv], towns.home[s]) <= Realms.COMMON_FOE_RANGE
			and is_equal_approx(relations.value(sv, s, Relations.Reason.COMMON_FOE, day), Realms.COMMON_FOE)
			and history.foreign_war[rs] == day,
			"pressed for tribute by another people's chief, of a realm or not, a town draws together with its people too")

	# A bold chief falls on a weakened realm, even of their own people, 41 to 60 tiles off, in
	# a month their chance comes up only twice over; not on one that holds together.
	world = WorldGenerator.generate(_settings(1234))
	WorldSimulation.prepare(world)
	towns = world.towns
	relations = world.relations
	history = world.history
	bands = _live_bands(world)
	day = world.day
	var bold := -1
	var weak := -1
	for a in bands:
		for o in bands:
			var distance := PathFinder.distance(world, towns.home[a], towns.home[o])
			if distance > Diplomacy.AMBITION_RANGE and distance <= Realms.FRONTIER_RANGE and not Towns.across_water(world, a, o):
				bold = a
				weak = o
				break
		if bold >= 0:
			break
	var weak_vassal := _nearest_band(world, weak, PackedInt32Array([bold, weak]))
	towns.culture[weak] = towns.culture[bold]
	towns.culture[weak_vassal] = towns.culture[weak]
	relations.meet(weak_vassal, weak, day)
	Diplomacy._become_vassal(world, weak_vassal, weak, day, "")
	Realms.count_vassals(world)
	towns.known[bold] |= 1 << Knowledge.Tech.COUNCILS | 1 << Knowledge.Tech.CHIEFDOMS
	towns.faith[bold] = -1
	_plain_ways(world, bold)
	_add_men(world, bold, 30, 4100)
	relations.meet(bold, weak, day)
	for i in world.people.members(bold):
		if not world.people.is_child(i, day) and Leaders.temper(world, i) == Leaders.Temper.BOLD:
			Leaders._set_leader(world, bold, i, day)
			break
	var chance := Diplomacy.AMBITION_CHANCE * Leaders.ambition(world, bold).x
	var month := day
	var roll := Diplomacy._chance(world, bold, month, Diplomacy._Roll.BORDER)
	while roll < chance or roll >= chance * Realms.FRONTIER_WAR:
		month += WorldData.DAYS_PER_MONTH
		roll = Diplomacy._chance(world, bold, month, Diplomacy._Roll.BORDER)
	var rw := towns.realm_id[weak]
	history.cohesion[rw] = Realms.COHESION_LEVEL
	Diplomacy._border_war(world, bold, month)
	var spared := relations.enemies(bold).is_empty()
	history.cohesion[rw] = Realms.FRONTIER_COHESION - 5.0
	Diplomacy._border_war(world, bold, month)
	_check(Leaders.led_by(world, bold, Leaders.Temper.BOLD) and spared and relations.at_war(bold, weak)
			and _told(world, Chronicle.Kind.WAR, bold, "weakened"),
			"a bold chief falls on a weakened realm, even of their own people, the readier, and from further (%d tiles off); not on one that holds together" % [
			PathFinder.distance(world, towns.home[bold], towns.home[weak])])

	# And on a town of a weakened realm whose capital is out of reach; the realm comes to its
	# defence.
	world = WorldGenerator.generate(_settings(1234))
	WorldSimulation.prepare(world)
	towns = world.towns
	relations = world.relations
	history = world.history
	bands = _live_bands(world)
	day = world.day
	bold = -1
	var town := -1
	var seat := -1
	for a in bands:
		for o in bands:
			var distance := PathFinder.distance(world, towns.home[a], towns.home[o])
			if distance <= Diplomacy.AMBITION_RANGE or distance > Realms.FRONTIER_RANGE or Towns.across_water(world, a, o):
				continue
			for c in bands:
				if c != o and PathFinder.distance(world, towns.home[a], towns.home[c]) > Realms.FRONTIER_RANGE:
					bold = a
					town = o
					seat = c
					break
			if bold >= 0:
				break
		if bold >= 0:
			break
	relations.meet(town, seat, day)
	Diplomacy._become_vassal(world, town, seat, day, "")
	Realms.count_vassals(world)
	towns.known[bold] |= 1 << Knowledge.Tech.COUNCILS | 1 << Knowledge.Tech.CHIEFDOMS
	towns.faith[bold] = -1
	_plain_ways(world, bold)
	_add_men(world, bold, 30, 4100)
	relations.meet(bold, town, day)
	relations.meet(bold, seat, day)
	for i in world.people.members(bold):
		if not world.people.is_child(i, day) and Leaders.temper(world, i) == Leaders.Temper.BOLD:
			Leaders._set_leader(world, bold, i, day)
			break
	chance = Diplomacy.AMBITION_CHANCE * Leaders.ambition(world, bold).x
	month = day
	roll = Diplomacy._chance(world, bold, month, Diplomacy._Roll.BORDER)
	while roll < chance or roll >= chance * Realms.FRONTIER_WAR:
		month += WorldData.DAYS_PER_MONTH
		roll = Diplomacy._chance(world, bold, month, Diplomacy._Roll.BORDER)
	rw = towns.realm_id[seat]
	history.cohesion[rw] = Realms.COHESION_LEVEL
	Diplomacy._border_war(world, bold, month)
	spared = relations.enemies(bold).is_empty()
	history.cohesion[rw] = Realms.FRONTIER_COHESION - 5.0
	Diplomacy._border_war(world, bold, month)
	_check(bold >= 0 and Leaders.led_by(world, bold, Leaders.Temper.BOLD) and spared and relations.at_war(bold, town)
			and relations.at_war(bold, seat)
			and _told(world, Chronicle.Kind.WAR, bold, "seeing %s weakened" % Realms.realm_name(world, seat)),
			"a bold chief falls on a town of a weakened realm whose capital is out of reach, and the realm defends it")


## Phase 9b: the swelling sickness, a great plague. It breaks out only in a big town that
## trades with others (never in a small one, nor one that trades with none); it kills about a
## third of those it takes, children as readily as grown-ups, and neither shamans nor herbs
## help; its survivors are immune for life; and the soldiers of an army that takes a town
## where it's going round carry it home; and traders, tribute bearers and those fleeing it
## carry it on to the towns it deals with and those near it.
func _check_great_plague() -> void:
	var settings := _settings(1234)
	settings.size = WorldSettings.Size.MEDIUM  # For enough bands.
	var world := WorldGenerator.generate(settings)
	WorldSimulation.prepare(world)
	var towns := world.towns
	var people := world.people
	var relations := world.relations
	var bands := _live_bands(world)
	var day := world.day
	var plague := Diseases.Kind.PLAGUE
	var t := bands[0]
	var small := Diseases._outbreak_chance(world, t, plague)
	_add_men(world, t, Diseases.PLAGUE_TOWN, 7100)
	var lonely := Diseases._outbreak_chance(world, t, plague)
	for o: int in [bands[1], bands[2]]:
		relations.adjust(t, o, Relations.Reason.TRADED, Diplomacy.TRADED, 0.0, Diplomacy.MOST_TRADED, day)
	var trading := Diseases._outbreak_chance(world, t, plague)
	_check(small == 0.0 and lonely == 0.0 and Diseases.trading_partners(world, t, day) == 2
			and is_equal_approx(trading, Diseases.BREAKS_OUT[plague] * towns.size[t] / Diseases.TOWN_SIZE * 2.0),
			"the swelling sickness breaks out only in a big town that trades with others, the likelier the more it trades with")

	# It kills about a third of those it takes, children as readily as grown-ups, and herbs
	# don't help.
	towns.known[t] |= 1 << Knowledge.Tech.HERBS
	towns.ration[t] = 1.0
	var adult := -1
	var child := -1
	for i in people.members(t):
		if people.is_child(i, day) and day - people.born[i] >= Humans.BABY_YEARS * WorldData.DAYS_PER_YEAR:
			child = i
		elif adult < 0 and not people.is_child(i, day) and not people.is_elder(i, day):
			adult = i
	var deadly := Diseases._deadliness(world, adult, t, plague, day)
	var alike := child < 0 or is_equal_approx(Diseases._deadliness(world, child, t, plague, day), deadly)
	var dead_before := people.deaths[People.Death.PLAGUE]
	var cases := PackedInt32Array()
	for i in people.members(t):
		if not people.is_child(i, day) and not people.is_elder(i, day) and cases.size() < 150 \
				and Diseases.infect(world, i, t, plague, day):
			cases.append(i)
	for d in range(Humans.TURN_DAYS, Diseases.DAYS_ILL[plague] * 2, Humans.TURN_DAYS):  # (The first day, they fell sick.)
		for i in cases:
			if people.town[i] == t and people.sick[i] != 0:
				Diseases.turn(world, i, t, day + d)
	var survivors := PackedInt32Array()
	for i in cases:
		if people.town[i] == t:
			survivors.append(i)
	var died := cases.size() - survivors.size()
	var over := towns.sick_count[t] == 0
	Diseases.monthly(world, t, day + Diseases.DAYS_ILL[plague] * 2)
	var immune := 0
	for i in survivors:
		immune += 1 if people.immune[i] & (1 << plague) else 0
	var share := died / float(maxi(cases.size(), 1))
	_check(is_equal_approx(deadly, Diseases.DEADLY[plague]) and alike and cases.size() >= 100 and share > 0.2 and share < 0.45
			and people.deaths[People.Death.PLAGUE] - dead_before == died and over and towns.disease[t] < 0
			and survivors.size() > 0 and immune == survivors.size(),
			"it kills about a third of those it takes (%d of %d), children as readily as grown-ups, herbs or none, and its survivors are immune for life" % [
			died, cases.size()])

	# An army that takes a town where it's going round carries it home.
	var o := bands[1]
	var h := bands[2]
	_add_men(world, h, 12, 7300)
	Diseases._break_out(world, o, plague, day)
	for i in people.members(o):
		if towns.sick_count[o] * 2 < towns.size[o]:
			Diseases.infect(world, i, o, plague, day)
	var soldiers := Diplomacy._free_people(world, h, true, 10)
	var tries := 0
	while towns.disease[h] < 0 and tries < 20:
		Diseases.mingle(world, o, soldiers, "the army of " + towns.town_name[h], day + tries)
		tries += 1
	_check(not soldiers.is_empty() and towns.disease[h] == plague
			and _told(world, Chronicle.Kind.SICKNESS, o, "The soldiers of the army of %s brought the swelling sickness home from %s to %s." % [
			towns.town_name[h], towns.town_name[o], towns.town_name[h]]),
			"soldiers who take a town where the swelling sickness is going round carry it home")

	# Each month it's going round a town, it's carried on to the towns it deals with: those it
	# trades with, by traders, and its vassals, by tribute bearers; and by those fleeing it to
	# the towns it knows near it, but not to those it knows further off.
	var c := -1  # A town where it's going round, with another near it.
	var near := -1
	var used := [t, o, h]
	for a in bands:
		for b in bands:
			if a != b and not used.has(a) and not used.has(b) \
					and PathFinder.distance(world, towns.home[a], towns.home[b]) <= Ties.NEAR:
				c = a
				near = b
				break
		if c >= 0:
			break
	var others := PackedInt32Array()
	var stranger := -1
	for b in bands:
		if used.has(b) or b == c or b == near:
			continue
		if stranger < 0 and PathFinder.distance(world, towns.home[c], towns.home[b]) > Ties.NEAR + 5:
			stranger = b
		elif others.size() < 2:
			others.append(b)
	var partner := others[0]
	var vassal := others[1]
	Diseases._break_out(world, c, plague, day)
	for i in people.members(c):
		if towns.sick_count[c] * 2 < towns.size[c]:
			Diseases.infect(world, i, c, plague, day)
	relations.adjust(c, partner, Relations.Reason.TRADED, Diplomacy.TRADED, 0.0, Diplomacy.MOST_TRADED, day)
	relations.meet(vassal, c, day)
	Diplomacy._become_vassal(world, vassal, c, day, "")
	relations.meet(c, near, day)
	relations.meet(c, stranger, day)
	var months := 0
	while (towns.disease[partner] < 0 or towns.disease[vassal] < 0 or towns.disease[near] < 0) and months < 36:
		months += 1
		Diseases.monthly(world, c, day + months * WorldData.DAYS_PER_MONTH)
	var from := towns.town_name[c]
	_check(towns.disease[c] == plague and towns.disease[partner] == plague and towns.disease[vassal] == plague
			and towns.disease[near] == plague and towns.disease[stranger] < 0
			and _told(world, Chronicle.Kind.SICKNESS, partner, "Traders brought the swelling sickness to %s from %s." % [
			towns.town_name[partner], from])
			and _told(world, Chronicle.Kind.SICKNESS, vassal, "Tribute bearers brought the swelling sickness to %s from %s." % [
			towns.town_name[vassal], from])
			and _told(world, Chronicle.Kind.SICKNESS, near, "Those fleeing the swelling sickness in %s brought it to %s." % [
			from, towns.town_name[near]]),
			"traders, tribute bearers and those fleeing carry the swelling sickness on to the towns its town deals with and those near it, not to those it only knows further off (in %d months)" % months)


## Phase 9b: gold and silver. A town that works metal finds the gold within its miners'
## reach, and the annals tell of it; with its stores full, some of its people dig it, and
## it's worked into treasure, which raises its ruler's standing; tribute carries a share of
## it to the overlord, raiders carry off half; and it all survives a save, while a world
## saved before gold and silver loads with them laid from its seed.
func _check_gold_and_silver() -> void:
	var world := WorldGenerator.generate(_settings(1234))
	WorldSimulation.prepare(world)
	var towns := world.towns
	var people := world.people
	var bands := _live_bands(world)
	var day := world.day
	var t := bands[0]
	var home := towns.home[t]
	var regions := world.ensure_regions()
	var vein := PackedInt32Array()
	for i in Towns._tiles_within(world, home, 6):
		if vein.size() < 2 and Humans.can_walk(world.terrain[i]) and world.terrain[i] != WorldData.Terrain.SHALLOW_WATER \
				and regions[i] == regions[home] and PathFinder.distance(world, home, i) >= 3 \
				and world.structure[i] == WorldData.Structure.NONE and world.ore[i] == WorldData.Ore.NONE:
			vein.append(i)
	var ground := PackedByteArray()  # What the vein's tiles were before it was put there.
	for i in vein:
		ground.append(world.terrain[i])
		world.terrain[i] = WorldData.Terrain.HILLS
		world.ore[i] = WorldData.Ore.GOLD
		world.ore_left[i] = WorldGenerator.ORE_LOADS
	world.ore_tiles = PackedInt32Array()  # Listed afresh, with the new vein.
	var unfound := towns.found[t] == 0 and towns.riches_near(world, t) == 0
	towns._find_places(world, t)
	towns._prospect(world, t, day)  # Not yet: it doesn't work metal.
	var not_yet := towns.found[t] == 0
	towns.known[t] |= 1 << Knowledge.Tech.POTTERY | 1 << Knowledge.Tech.AXES | 1 << Knowledge.Tech.COPPER
	towns._find_places(world, t)
	var month := day
	while towns.found[t] == 0 and month < day + 200 * WorldData.DAYS_PER_MONTH:
		towns._prospect(world, t, month)
		month += WorldData.DAYS_PER_MONTH
	var said := "Gold was found in the hills near %s." % towns.town_name[t]
	_check(vein.size() == 2 and unfound and not_yet and towns.found[t] == Towns.FOUND_GOLD
			and towns.riches_near(world, t) == Towns.FOUND_GOLD and _told(world, Chronicle.Kind.RICHES, t, said)
			and _annal(world, Chronicle.Kind.RICHES, History.realm_of(world, t), said)
			and towns.treasure_text_of(world, t) == "gold found nearby",
			"a town that works metal finds the gold within its miners' reach, and the annals tell of it")

	# With its stores full, some of those at their leisure go to dig it; a load is worked into
	# a quarter of a bar of gold, its treasure, without a smelter or charcoal.
	_add_men(world, t, 20, 7200)
	towns.food[t] = Humans.FULL_STORES * towns.size[t] + 100.0
	towns.wood[t] = 1000.0
	towns.charcoal[t] = 1000.0
	var dig := Vector2i(Towns.Job.NONE, -1)
	for i in people.members(t):
		if people.is_child(i, day):
			continue
		var work := towns.find_work(world, t, i, day)
		if work.x == Towns.Job.MINE and vein.has(work.y):
			dig = work
			break
	var miner := people.members(t)[0]
	var dug := people._dig_ore(world, miner, vein[0], Humans.ORE_LOAD)
	towns.smelt(t, (people.kit[miner] >> People.KIT_ORE_SHIFT) & People.KIT_ORE_BITS, dug)
	_check(dig.x == Towns.Job.MINE and dug == Humans.ORE_LOAD and is_equal_approx(towns.gold[t], dug * Humans.PRECIOUS_YIELD)
			and towns.metals[t * 3] == 0.0 and towns.charcoal[t] == 1000.0,
			"its people at leisure dig the gold, and each load is worked into treasure (%s)" % [
			Towns.treasure_text(Vector2(towns.gold[t], towns.silver[t]))])

	# Treasure raises its ruler's standing, by up to Leaders.TREASURE_LEGITIMACY.
	var before := towns.legitimacy[t]
	towns.gold[t] = 0.0
	Leaders._drift(world, t, day)
	var poor := towns.legitimacy[t]
	towns.legitimacy[t] = before
	towns.gold[t] = Leaders.RICH_TREASURE / Humans.GOLD_WORTH
	Leaders._drift(world, t, day)
	_check(is_equal_approx(towns.legitimacy[t] - poor, Leaders.DRIFT * Leaders.TREASURE_LEGITIMACY),
			"treasure raises a ruler's standing")

	# Tribute carries a share of it to the overlord; raiders carry off half of what's left.
	var lord := bands[1]
	world.relations.meet(t, lord, day)
	Diplomacy._become_vassal(world, t, lord, day, "")
	Realms.count_vassals(world)
	var had := towns.gold[t]
	var owed := had * Diplomacy.TRIBUTE_SHARE * Realms.hold(world, lord)
	Diplomacy.deliver_tribute(world, t, lord, 10.0, day)
	var paid := had - towns.gold[t]
	var raider := bands[2]
	_add_men(world, raider, 10, 7500)
	for i in people.members(t):
		if not people.is_child(i, day):
			people.immune[i] &= ~(1 << Diseases.Kind.FLUX)
			Diseases.infect(world, i, t, Diseases.Kind.FLUX, day)  # Too sick to defend it.
	had = towns.gold[t]
	Diplomacy.fight(world, raider, t, Diplomacy._free_people(world, raider, true, 6), day)
	_check(owed > 0.0 and is_equal_approx(paid, owed) and is_equal_approx(towns.gold[lord], paid)
			and is_equal_approx(towns.gold[raider], had * Diplomacy.PLUNDER) and _told(world, Chronicle.Kind.RAID, t, "bars of gold"),
			"tribute carries a share of a town's treasure to its overlord, and raiders carry off half")

	# It all survives a save; a world saved before gold and silver loads with them laid from
	# its seed, and no treasure.
	towns.silver[t] = 3.5
	towns.found[t] |= Towns.FOUND_SILVER
	world.name = "Gold"
	var saved := WorldSaves.save(world) == OK
	var back := WorldSaves.load_world(world.save_id) if saved else null
	_check(back != null and back.towns.gold == towns.gold and back.towns.silver == towns.silver
			and back.towns.found == towns.found and back.ore == world.ore and back.ore_left == world.ore_left,
			"treasure, and the gold and silver towns have found, load back exactly")
	if saved:
		var reader := FileAccess.open_compressed(WorldSaves._path(world.save_id), FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
		var parts := [reader.get_var(), reader.get_var(), reader.get_var(), reader.get_var()]
		reader.close()
		parts[0].version = 21
		var ore: PackedByteArray = parts[1].ore
		var ore_left: PackedByteArray = parts[1].ore_left
		for i in ore.size():
			if ore[i] >= WorldData.Ore.GOLD:
				ore[i] = WorldData.Ore.NONE
				ore_left[i] = 0
		parts[1].ore = ore
		parts[1].ore_left = ore_left
		var terrain: PackedByteArray = parts[1].terrain  # As the seed made it, to lay the same gold and silver.
		for k in vein.size():
			terrain[vein[k]] = ground[k]
		parts[1].terrain = terrain
		for layer: String in WorldSaves.TOWN_LAYERS_22:
			parts[3].towns.erase(layer)
		var writer := FileAccess.open_compressed(WorldSaves._path("version-21"), FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
		for part: Variant in parts:
			writer.store_var(part)
		writer.close()
		var older := WorldSaves.load_world("version-21")
		var fresh := WorldGenerator.generate(_settings(1234))
		_check(older != null and older.towns.gold.count(0.0) == older.towns.gold.size()
				and older.towns.silver.count(0.0) == older.towns.silver.size() and older.towns.found.count(0) == older.towns.found.size()
				and older.ore.count(WorldData.Ore.GOLD) == fresh.ore.count(WorldData.Ore.GOLD)
				and older.ore.count(WorldData.Ore.SILVER) == fresh.ore.count(WorldData.Ore.SILVER)
				and older.ore.count(WorldData.Ore.COPPER) == world.ore.count(WorldData.Ore.COPPER),
				"a world saved before gold and silver loads with them laid from its seed, its other ore as it was, and no treasure")
		WorldSaves.delete("version-21")
		WorldSaves.delete(world.save_id)


## Phase 9b: want and riches. A bold chief goes to war of their own will the more readily
## with a town that has found gold, when their people go hungry, and with a town that has
## the ore theirs lacks, even beyond the reach of plain ambition; and the chronicle says why.
func _check_want_and_riches() -> void:
	for motive: String in ["gold", "land", "tin"]:
		var world := WorldGenerator.generate(_settings(1234))
		WorldSimulation.prepare(world)
		var towns := world.towns
		var relations := world.relations
		var bands := _live_bands(world)
		var day := world.day
		var t := bands[0]
		var o := _nearest_band(world, t, PackedInt32Array([t]))
		if motive == "tin":
			# A neighbour beyond the reach of its miners, but not of a war for what it lacks.
			t = -1
			for a in bands:
				for b in bands:
					var distance := PathFinder.distance(world, towns.home[a], towns.home[b])
					if a != b and distance > Humans.MINE_RANGE + 6 and distance <= Realms.FRONTIER_RANGE \
							and not Towns.across_water(world, a, b):
						t = a
						o = b
						break
				if t >= 0:
					break
			if t < 0:
				_check(false, "a test world has two bands 47 to 60 tiles apart")
				continue
		towns.known[t] |= 1 << Knowledge.Tech.COUNCILS | 1 << Knowledge.Tech.CHIEFDOMS
		towns.faith[t] = -1
		_plain_ways(world, t)
		_add_men(world, t, 30, 7700)
		relations.meet(t, o, day)
		for i in world.people.members(t):
			if not world.people.is_child(i, day) and Leaders.temper(world, i) == Leaders.Temper.BOLD:
				Leaders._set_leader(world, t, i, day)
				break
		var regions := world.ensure_regions()
		var near := PackedInt32Array()  # Tiles by the neighbour's camp, for its ore.
		for i in Towns._tiles_within(world, towns.home[o], 4):
			if world.ore[i] == WorldData.Ore.NONE and Humans.can_walk(world.terrain[i]) and regions[i] == regions[towns.home[o]] \
					and world.terrain[i] != WorldData.Terrain.SHALLOW_WATER and PathFinder.distance(world, towns.home[o], i) >= 2 \
					and (motive != "tin" or PathFinder.distance(world, towns.home[t], i) > Humans.MINE_RANGE + 2):
				near.append(i)
		var tempt := 1.0
		match motive:
			"gold":
				# Gold found near its neighbour.
				world.ore[near[0]] = WorldData.Ore.GOLD
				world.ore_left[near[0]] = WorldGenerator.ORE_LOADS
				world.ore_tiles = PackedInt32Array()
				towns.known[o] |= 1 << Knowledge.Tech.COPPER
				towns._find_places(world, o)
				towns.found[o] = Towns.FOUND_GOLD
				tempt = 1.0 + Diplomacy.RICHES
			"land":
				towns.ration[t] = Drives.WANT_RATION - 0.3  # Hungry: any land will do.
				tempt = 1.0 + Diplomacy.WANT
			"tin":
				# It works bronze, with copper to spare but no tin within reach; its neighbour has some.
				for i in world.ore.size():
					if world.ore[i] == WorldData.Ore.TIN:
						world.ore[i] = WorldData.Ore.NONE
						world.ore_left[i] = 0
				world.ore[near[0]] = WorldData.Ore.TIN
				world.ore_left[near[0]] = WorldGenerator.ORE_LOADS
				world.ore_tiles = PackedInt32Array()
				towns.known[t] |= 1 << Knowledge.Tech.COPPER | 1 << Knowledge.Tech.BRONZE
				towns.metals[t * 3] = 10.0
				towns._find_places(world, t)
				tempt = 1.0 + Diplomacy.WANT
		# A month whose roll comes up between the usual chance and that times what tempts them.
		var chance := Diplomacy.AMBITION_CHANCE * Leaders.ambition(world, t).x
		var month := day
		var roll := Diplomacy._chance(world, t, month, Diplomacy._Roll.BORDER)
		while (roll < chance or roll >= chance * tempt) and month < day + 100000 * WorldData.DAYS_PER_MONTH:
			month += WorldData.DAYS_PER_MONTH
			roll = Diplomacy._chance(world, t, month, Diplomacy._Roll.BORDER)
		var lacked := towns.ore_lacked(world, t)
		var distance := PathFinder.distance(world, towns.home[t], towns.home[o])
		Diplomacy._border_war(world, t, month)
		var said: String = {"gold": "for its gold.", "land": "Hungry for land, %s, went to war with" % Leaders.ruler_of(world, t),
				"tin": "Short of tin, %s, went to war with %s of the %s for the tin near it." % [Leaders.ruler_of(world, t),
				towns.town_name[o], world.cultures.people_name(towns.culture[o])]}[motive]
		# (Any land will do: those it knew already tempt them as much as o.)
		_check(Leaders.led_by(world, t, Leaders.Temper.BOLD) and (relations.at_war(t, o) or (motive == "land" and not relations.enemies(t).is_empty()))
				and _told(world, Chronicle.Kind.WAR, t, said)
				and (motive != "tin" or (lacked == WorldData.Ore.TIN and distance > Diplomacy.AMBITION_RANGE)),
				"a bold chief goes to war the more readily %s, and the chronicle says why (%d tiles off)" % [{
				"gold": "with a town that has found gold", "land": "when their people go hungry",
				"tin": "with a town that has the ore theirs lacks, even beyond plain ambition's reach"}[motive], distance])


## Phase 9c: weighted choices. A town's leanings add up its people's ways, its ruler's
## temperament, its faith's tenets and its rule, and each choice weighs them, the old
## temperaments coming out about as they were; the ties between towns, along which faith,
## knowledge and the plague travel, and the pieces of the world they make; what draws a ruler
## to war; and each people's ways, born from its seed, drifting with what befalls it, told
## in the annals and on the panel, and kept by saves.
func _check_leanings() -> void:
	var world := WorldGenerator.generate(_settings(1234))
	WorldSimulation.prepare(world)
	var towns := world.towns
	var relations := world.relations
	var cultures := world.cultures
	var day := world.day
	var bands := _live_bands(world)

	# Each people is born with ways of its own, from its seed: one strong, one lesser, the
	# rest mild; the same every time.
	var born := cultures.count() >= 2
	for p in cultures.count():
		var ways := Leanings.born(cultures.seeds[p])
		var strong := 0
		var lesser := 0
		for k in Leanings.COUNT:
			var v := absf(ways[k])
			if v >= Leanings.BORN_STRONG.x - 0.001:
				strong += 1
			elif v >= Leanings.BORN_LESSER.x - 0.001:
				lesser += 1
			elif v > Leanings.BORN_MILD + 0.001:
				born = false
			born = born and cultures.way(p, k) == ways[k] and v <= Leanings.BORN_STRONG.y + 0.001
		born = born and strong == 1 and lesser == 1 and ways == Leanings.born(cultures.seeds[p])
	_check(born, "each people is born with ways of its own from its seed: one strong, one lesser, the rest mild")

	# A town's leanings add up: its people's ways, its ruler's temperament, its faith and its
	# rule; one leaning alone (of), and each choice (ready, shift), come to the same to the
	# last digit.
	var t := bands[0]
	var p := towns.culture[t]
	towns.known[t] |= 1 << Knowledge.Tech.COUNCILS | 1 << Knowledge.Tech.CHIEFDOMS
	_add_men(world, t, 30, 9100)
	var led := _lead_with(world, t, Leaders.Temper.BOLD)
	var f := world.faiths.found(world, t, day)
	world.faiths.tenets[f] = 1 << Faiths.Tenet.WAR
	towns.faith[t] = f
	var lean := Leanings.vector(world, t)
	var ways := cultures.ways_of(p)
	var exact := true
	for k in Leanings.COUNT:
		exact = exact and Leanings.of(world, t, k) == lean[k]
	for choice in Leanings.Choice.size():
		exact = exact and Leanings.shift(world, t, choice) == Leanings.weigh(lean, choice) \
				and Leanings.ready(world, t, choice) == exp(Leanings.weigh(lean, choice))
	_check(led and exact and is_equal_approx(lean[Leanings.Lean.MARTIAL], ways[Leanings.Lean.MARTIAL] + 0.7 + 0.6)
			and is_equal_approx(lean[Leanings.Lean.HIERARCHY], ways[Leanings.Lean.HIERARCHY] - 0.7)
			and is_equal_approx(lean[Leanings.Lean.PIOUS], ways[Leanings.Lean.PIOUS]),
			"a town's leanings add up its people's ways, its ruler's temperament, its faith and its rule, the same however weighed")

	# With plain ways and no faith, the temperaments lean their towns about as they always
	# did: a bold chief raids half as often again, wars of their own will twice as often,
	# covets towns they like at 70, and would press a claim to a throne; a cautious one raids
	# under half as often, makes peace twice as readily and seldom claims a throne; a proud
	# one never seeks protection, and rises against an overlord with half its strength; a
	# council raids less.
	_plain_ways(world, t)
	towns.faith[t] = -1
	var will := Leaders.ambition(world, t)
	var bold := [Leanings.ready(world, t, Leanings.Choice.RAID), will, Realms.press(world, towns.leader[t])]
	_lead_with(world, t, Leaders.Temper.CAUTIOUS)
	var cautious := [Leanings.ready(world, t, Leanings.Choice.RAID), Leaders.ambition(world, t).x,
			Leanings.ready(world, t, Leanings.Choice.PEACE), Realms.press(world, towns.leader[t])]
	_lead_with(world, t, Leaders.Temper.PROUD)
	var proud := [Leanings.of(world, t, Leanings.Lean.HIERARCHY),
			Realms.rebel_strength(Realms.COHESION_LEVEL, Leanings.ready(world, t, Leanings.Choice.REBEL))]
	towns.known[t] &= ~(1 << Knowledge.Tech.CHIEFDOMS)
	_lead_with(world, t, Leaders.Temper.WISE)
	var council := Leanings.ready(world, t, Leanings.Choice.RAID)
	_check(absf(bold[0] - 1.5) < 0.05 and absf(will.x - 2.0) < 0.05 and will.y >= 1.0 and will.y < 1.15
			and absf(will.z - 70.0) < 1.0 and bold[2] >= Realms.CLAIMANT_READY
			and absf(cautious[0] - 0.45) < 0.05 and absf(cautious[1] - 0.25) < 0.01 and absf(cautious[2] - 2.0) < 0.05
			and cautious[3] < 0.2 and proud[0] <= Diplomacy.TOO_PROUD and absf(proud[1] - 0.5) < 0.01
			and absf(council - 0.75) < 0.05,
			"the temperaments lean a town as they did: bold raids %.2f, wars %.2f; cautious raids %.2f, peace %.2f; proud rises at %.2f; a council raids %.2f" % [
			bold[0], will.x, cautious[0], cautious[2], proud[1], council])

	# And a people's ways lean all its towns: a warlike people's chiefs are readier for war,
	# a mercantile people's towns trade more, and a devout people's faith pulls harder.
	towns.known[t] |= 1 << Knowledge.Tech.CHIEFDOMS
	_lead_with(world, t, Leaders.Temper.WISE)
	var plain := [Leaders.ambition(world, t).x, Leanings.ready(world, t, Leanings.Choice.TRADE),
			Leanings.ready(world, t, Leanings.Choice.PULL)]
	cultures.set_born(p, PackedFloat32Array([0.6, 0.6, 0.6, 0.0, 0.0, 0.0]))
	_check(is_equal_approx(Leaders.ambition(world, t).x, plain[0] * exp(0.6))
			and is_equal_approx(Leanings.ready(world, t, Leanings.Choice.TRADE), plain[1] * exp(0.6))
			and is_equal_approx(Leanings.ready(world, t, Leanings.Choice.PULL), plain[2] * exp(0.6))
			and Leanings.describe(world, t).contains("warlike") and Leanings.describe(world, t).contains("mercantile"),
			"a people's ways lean all its towns, and the panel names them (%s)" % Leanings.describe(world, t))

	# What draws a ruler to war pulls on them, the pulls multiplying; the strongest is the
	# reason the chronicle gives, if any pulls at all, and one told only when it stands out
	# (a mildly loose-knit ruler's war on kin) only then.
	var motives := Motives.new()
	motives.pull(0, 2.0)
	motives.pull(1, 3.0)
	motives.pull(2, 0.5)
	var pulled := [motives.total(), motives.strongest()]
	motives.clear()
	motives.pull(4, 0.9)
	pulled.append(motives.strongest())
	motives.clear()
	motives.pull(1, 1.1)
	motives.pull(5, 1.2, 1.5)
	pulled.append(motives.strongest())
	motives.pull(5, 1.6, 1.5)
	_check(is_equal_approx(pulled[0], 3.0) and pulled[1] == 1 and pulled[2] == -1 and pulled[3] == 1
			and motives.strongest() == 5,
			"what draws a ruler to war multiplies, and the strongest pull the chronicle may tell is the reason given")

	# The ties between two towns, and how what spreads along them adds them up: each tie a
	# route that may carry it (the plague), the best of them (knowledge), or each multiplying
	# it (a faith's pull).
	var ties := PackedFloat32Array([1.0, 0.5, 0.0, 0.0, 0.0, 1.0, 1.0])
	var rates: Array[float] = [0.5, 0.4, 0.4, 0.4, 0.0, 0.0, 0.2]
	var pulls: Array[float] = [2.0, 1.5, 3.0, 1.0, 1.0, 1.5, 1.0]
	_check(is_equal_approx(Ties.conductance(ties, rates, Ties.Combine.ANY), 1.0 - 0.5 * 0.8 * 0.8)
			and is_equal_approx(Ties.conductance(ties, rates, Ties.Combine.MOST), 0.5)
			and is_equal_approx(Ties.conductance(ties, pulls, Ties.Combine.PRODUCT), 2.0 * 1.25 * 1.5)
			and Ties.strongest(ties, rates) == Ties.Tie.KIN and Ties.strongest(ties, [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]) == -1,
			"what spreads along the ties adds them up as routes, by the best, or multiplying")
	var lord := bands[1]
	var vassal := _nearest_band(world, lord, PackedInt32Array([t, lord]))
	var far := -1
	for o in bands:
		if o != t and o != lord and o != vassal and PathFinder.distance(world, towns.home[lord], towns.home[o]) > Ties.NEAR:
			far = o
			break
	relations.meet(lord, vassal, day)
	relations.meet(lord, far, day)
	Diplomacy._become_vassal(world, vassal, lord, day, "")
	relations.adjust(lord, far, Relations.Reason.TRADED, Diplomacy.TRADED, 0.0, Diplomacy.MOST_TRADED, day)
	var up := Ties.of(world, vassal, lord, day)
	var down := Ties.of(world, lord, vassal, day)
	var trade := Ties.of(world, far, lord, day)
	var pieces := Ties.networks(world, [0.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.0], Ties.Combine.MOST, Ties.IN_TOUCH)
	var apart := 0
	for o in bands:
		if pieces[o] == o:
			apart += 1
	_check(up[Ties.Tie.LORD] == 1.0 and up[Ties.Tie.VASSAL] == 0.0 and down[Ties.Tie.VASSAL] == 1.0
			and up[Ties.Tie.KIN] == (1.0 if towns.culture[lord] == towns.culture[vassal] else 0.0)
			and trade[Ties.Tie.TRADE] == 1.0 and trade[Ties.Tie.NEAR] == 0.0 and Ties.in_touch(up) and Ties.in_touch(trade)
			and pieces[lord] == mini(lord, mini(vassal, far)) and pieces[vassal] == pieces[lord] and pieces[far] == pieces[lord]
			and pieces[t] == t and apart == bands.size() - 2,
			"towns are tied by kin, trade, tribute and nearness, and trade and tribute join them into pieces of the world (%d)" % apart)

	# What befalls a people moves its ways: one that wins more than most grows warlike, and
	# the rest less so; each year they drift back towards what they were born with, never
	# further than MOST_DRIFT; the annals tell of it. (The people with fewest towns wins, so
	# it wins more than most: against a world's share, a people of most of its towns can't.)
	var x := -1
	var fewest := 0
	for o in bands:
		var count := 0
		for b in bands:
			count += 1 if towns.culture[b] == towns.culture[o] else 0
		if x < 0 or count < fewest:
			x = o
			fewest = count
	var px := towns.culture[x]
	for o in cultures.count():
		cultures.set_born(o, PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0]))
	cultures.set_born(px, PackedFloat32Array([0.3, 0.0, 0.0, 0.0, 0.0, 0.0]))
	var year := day
	for n in 30:
		year += WorldData.DAYS_PER_YEAR
		Leanings.feel(world, x, Leanings.Felt.WON, 5.0)
		Leanings.yearly(world, year)
	var other := -1
	for o in bands:
		if towns.culture[o] != px:
			other = towns.culture[o]
			break
	var won := cultures.drift[px * Leanings.COUNT + Leanings.Lean.MARTIAL]
	var lost := cultures.drift[other * Leanings.COUNT + Leanings.Lean.MARTIAL] if other >= 0 else 0.0
	var told := _told(world, Chronicle.Kind.WAYS, -1, "The %s grew warlike." % cultures.people_name(px))
	year += WorldData.DAYS_PER_YEAR
	Leanings.yearly(world, year)
	var relaxed := cultures.drift[px * Leanings.COUNT + Leanings.Lean.MARTIAL]
	var bounded := true
	for v in cultures.drift:
		bounded = bounded and absf(v) <= Leanings.MOST_DRIFT
	_check(won > 0.1 and won <= Leanings.MOST_DRIFT and lost < -0.1 and told and bounded
			and is_equal_approx(relaxed, won * (1.0 - Leanings.RELAX)) and WorldChecks.problems(world).is_empty(),
			"a people that wins more than most grows warlike (%.2f), the rest less so (%.2f); the annals tell of it, and it fades" % [
			won, lost])

	# It all survives a save; the peoples of a world saved before ways have those they were
	# born with, and nothing more.
	Leanings.feel(world, x, Leanings.Felt.TRADED, 2.0)
	world.name = "Ways"
	var saved := WorldSaves.save(world) == OK
	var back := WorldSaves.load_world(world.save_id) if saved else null
	_check(back != null and back.cultures.drift == cultures.drift and back.cultures.felt == cultures.felt
			and back.cultures.noted == cultures.noted,
			"peoples' ways, and what befell them this year, load back exactly")
	if saved:
		var reader := FileAccess.open_compressed(WorldSaves._path(world.save_id), FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
		var parts := [reader.get_var(), reader.get_var(), reader.get_var(), reader.get_var()]
		reader.close()
		parts[0].version = 22
		parts[3].erase("ways")
		var writer := FileAccess.open_compressed(WorldSaves._path("version-22"), FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
		for part: Variant in parts:
			writer.store_var(part)
		writer.close()
		var older := WorldSaves.load_world("version-22")
		if older != null:
			WorldSimulation.prepare(older)
		var unmoved := older != null and older.cultures.drift.count(0.0) == older.cultures.drift.size() \
				and older.cultures.felt.count(0.0) == older.cultures.felt.size() and older.cultures.count() == cultures.count()
		if older != null:
			for o in older.cultures.count():
				var ways_born := Leanings.born(older.cultures.seeds[o])
				for k in Leanings.COUNT:
					unmoved = unmoved and older.cultures.way(o, k) == ways_born[k]
				unmoved = unmoved and older.cultures.noted[o] == Leanings.noted_ways(older.cultures, o, 0)
		_check(unmoved and WorldChecks.problems(older).is_empty() if older != null else false,
				"a world saved before peoples' ways loads with the ways each was born with, unmoved")
		WorldSaves.delete("version-22")
		WorldSaves.delete(world.save_id)


## A town two armies besiege stays shut in until both have gone (a Phase 8 slip, found in
## Phase 9's long runs, when the second army to go opened its gates while the first still
## sat outside).
func _check_two_sieges() -> void:
	var world := WorldGenerator.generate(_settings(1234))
	WorldSimulation.prepare(world)
	var towns := world.towns
	var armies := world.armies
	var bands := _live_bands(world)
	var day := world.day
	var o := bands[0]
	for t: int in [bands[1], bands[2]]:
		_add_men(world, t, 10, 600 + 20 * t)
		world.relations.start_war(t, o, day)
		armies.launch(world, t, o, Armies.Kind.CONQUEST, -1, Diplomacy._free_people(world, t, true, 5), day)
	for k in armies.count():
		armies.phase[k] = Armies.Phase.SIEGE
	towns.besieged[o] = 1
	var both := armies.count() == 2 and WorldChecks.problems(world).is_empty()
	armies.disband(world, 0)
	var one := towns.besieged[o] == 1 and WorldChecks.problems(world).is_empty()
	armies.disband(world, 0)
	_check(both and one and towns.besieged[o] == 0 and WorldChecks.problems(world).is_empty(),
			"a town two armies besiege stays shut in until both have gone (%s)" % ["; ".join(WorldChecks.problems(world))])


## Phase 9: a sickness going round five towns at once is a great plague in the annals only
## once it has killed a hundredth of the world's people lately: a mild fever going round
## many towns in a wet summer isn't.
func _check_plagues() -> void:
	var settings := _settings(1234)
	settings.size = WorldSettings.Size.MEDIUM
	var world := WorldGenerator.generate(settings)
	WorldSimulation.prepare(world)
	var towns := world.towns
	var bands := _live_bands(world)
	var people := 0
	for t in bands:
		people += towns.size[t]
	for k in History.PLAGUE_TOWNS:
		towns.disease[bands[k]] = Diseases.Kind.FEVER
	var day := world.day + 1  # Not the first of a year, when History takes its sample.
	world.history.plague_dead[Diseases.Kind.FEVER] = History.PLAGUE_DEATHS * people * 0.5
	world.history.monthly(world, day)
	var mild := world.annals.size() == 0
	world.history.plague_dead[Diseases.Kind.FEVER] = History.PLAGUE_DEATHS * people + 1.0
	world.history.monthly(world, day + 1)
	_check(mild and _annal(world, Chronicle.Kind.SICKNESS, -1, "A great plague: the marsh fever went round 5 towns"),
			"a sickness going round five towns is a great plague only once it has killed a hundredth of the world's people")


## Teaches town `t` a tech and everything it needs, so what it knows holds together.
func _teach(towns: Towns, t: int, tech: int) -> void:
	if tech < Knowledge.WORD:
		towns.known[t] |= 1 << tech
		towns.forgotten[t] &= ~(1 << tech)
	else:
		towns.known_more[t] |= Knowledge.bit(tech)
		towns.forgotten_more[t] &= ~Knowledge.bit(tech)
	for other in Knowledge.Tech.size():
		if Knowledge.needs(tech, other) and not towns.knows(t, other):
			_teach(towns, t, other)


## Town `t` no longer knows `tech` (as if it had never learned it, not as a town forgets).
func _unteach(towns: Towns, t: int, tech: int) -> void:
	if tech < Knowledge.WORD:
		towns.known[t] &= ~(1 << tech)
	else:
		towns.known_more[t] &= ~Knowledge.bit(tech)


## Phase 8: walls and keeps, kingdoms, tribute demanded, and armies that march, fight,
## besiege and take towns, or come to relieve them.
func _check_states() -> void:
	var settings := _settings(1234)
	settings.size = WorldSettings.Size.MEDIUM
	var world := WorldGenerator.generate(settings)
	WorldSimulation.prepare(world)
	var towns := world.towns
	var relations := world.relations
	var people := world.people
	var armies := world.armies
	var bands := _live_bands(world)
	var day := world.day

	# A village at war raises a palisade round its camp, along the outer edges of the ring two
	# steps from its fire.
	var w := bands[0]
	towns.settled[w] = 2
	_add_men(world, w, 40 - towns.size[w], 1)
	towns.known[w] |= 1 << Knowledge.Tech.PALISADES
	towns.at_war[w] = 1
	towns.wood[w] = 1000.0
	towns.food[w] = 2000.0
	towns._plan_building(world, w, day)
	var site := towns.site_town.find(w)
	var planned := site >= 0 and towns.site_kind[site] == WorldData.Structure.PALISADE
	if planned:
		towns.build(world, w, towns.site_tile[site], Humans.BUILD_DAYS[WorldData.Structure.PALISADE], day)
	var home := towns.home[w]
	var ring_walls := 0
	for i in Walls.ring(world, home, Walls.RING):
		if world.walls[i] & Walls.EDGES:
			ring_walls += 1
	var walled_tiles := world.walls.size() - world.walls.count(0)
	_check(planned and towns.wall_level(w) == Walls.Level.PALISADE and ring_walls >= 6 and walled_tiles == ring_walls
			and is_equal_approx(Walls.defence(world, w, -1), Walls.DEFENCE[Walls.Level.PALISADE])
			and _told(world, Chronicle.Kind.BUILT, w, "palisade") and towns.buildings_text(world, w).begins_with("a palisade"),
			"a village at war raises a palisade round its camp, on the edges of the ring round its fire (%d tiles walled)" % [
			walled_tiles])

	# Raiders' odds are worse against it; stone walls and a keep are stronger again, though
	# less so against those who know siege craft.
	var raider := bands[1]
	_add_men(world, raider, 8, 100)
	var odds_walled := Diplomacy.raid_odds(world, raider, w)
	towns._wall_level[w] = Walls.Level.NONE
	var odds_open := Diplomacy.raid_odds(world, raider, w)
	towns._count_buildings(world, w)
	Walls.raise(world, w, true)
	var keep := towns._building_spot(world, w, WorldData.Structure.KEEP)
	world.structure[keep] = WorldData.Structure.KEEP
	towns._count_buildings(world, w)
	towns.known[raider] |= 1 << Knowledge.Tech.SIEGECRAFT
	var strongest := Walls.DEFENCE[Walls.Level.STONE] * Walls.KEEP_DEFENCE
	_check(odds_walled < odds_open and towns.wall_level(w) == Walls.Level.STONE and towns.has_keep(w)
			and is_equal_approx(Walls.defence(world, w, -1), strongest)
			and is_equal_approx(Walls.defence(world, w, raider), 1.0 + (strongest - 1.0) * Walls.SIEGECRAFT_SHARE)
			and towns.buildings_text(world, w).begins_with("stone walls") and towns.buildings_text(world, w).contains("keep"),
			"walls worsen raiders' odds (%.2f, against %.2f in the open); stone walls and a keep are stronger, less so against siege craft" % [
			odds_walled, odds_open])

	# Breached walls count for nothing, until mended at half the work; stone walls only by
	# a town that knows masonry.
	Walls.breach(world, w, Walls.STORM_BREACH, day)
	towns._count_buildings(world, w)
	var breached := towns.wall_level(w) == Walls.Level.NONE
	var wood := towns.wood[w]
	towns.wood[w] = 0.0  # So it only plans.
	towns.known[w] &= ~(1 << Knowledge.Tech.MASONRY)
	towns._plan_building(world, w, day)
	var unmended := towns._planned[w] != WorldData.Structure.STONE_WALLS and towns.site_town.find(w) < 0
	towns.known[w] |= 1 << Knowledge.Tech.MASONRY
	towns.wood[w] = wood
	towns.stone[w] = 500.0
	towns.clay[w] = 100.0
	towns._plan_building(world, w, day)
	var mending := towns.site_town.find(w)
	var mends := mending >= 0 and towns.site_kind[mending] == WorldData.Structure.STONE_WALLS and is_equal_approx(
			towns.site_work[mending], Humans.BUILD_DAYS[WorldData.Structure.STONE_WALLS] * (1.0 - Humans.REPAIR_SHARE))
	if mends:
		towns.build(world, w, towns.site_tile[mending], Humans.BUILD_DAYS[WorldData.Structure.STONE_WALLS], day)
	_check(breached and unmended and mends and towns.wall_level(w) == Walls.Level.STONE and not Walls.needs_mending(world, w),
			"breached walls count for nothing until they're mended, at half the work; stone ones by a town that knows masonry")
	# A walled town keeps a watch on its walls.
	var watch := Vector2i(Towns.Job.NONE, -1)
	for d in 400:
		for i in people.members(w):
			if people.is_man(i, day):
				var work := towns.find_work(world, w, i, day + d)
				if work.x == Towns.Job.GUARD:
					watch = work
					break
		if watch.x == Towns.Job.GUARD:
			break
	_check(watch.x == Towns.Job.GUARD and Walls.posts(world, w).has(watch.y),
			"a walled town keeps a watch of its men on its walls")

	# A chief who knows kingship and rules three vassals is crowned: a kingdom. One of its
	# vassals is a town nearby, split off from it.
	var capital := bands[2]
	towns.known[capital] |= 1 << Knowledge.Tech.CHIEFDOMS | 1 << Knowledge.Tech.KINGSHIP
	Leaders.monthly(world, capital, day)
	Leaders.monthly(world, capital, day)
	_add_men(world, capital, 20, 50)
	var near_vassal := _split_off(world, capital)
	var vassals := PackedInt32Array([near_vassal, bands[3], bands[4]])
	for v in vassals:
		relations.meet(v, capital, day)
		Diplomacy._become_vassal(world, v, capital, day, "")
	Leaders.monthly(world, capital, day)  # A new chief, if theirs left with those who split off.
	Realms.count_vassals(world)
	Realms.monthly(world, capital, day)
	var title := Realms.ruler_title(world, capital)
	var land := Realms.land(world, capital)
	_check(near_vassal >= 0 and towns.kingdom_since[capital] == day and title in ["king", "queen"]
			and land != towns.town_name[capital]
			and _told(world, Chronicle.Kind.KINGDOM, capital, "the Kingdom of %s." % land)
			and Realms.describe(world, capital).begins_with("Kingdom of " + land)
			and Realms.describe(world, vassals[1]).contains("the Kingdom of " + land)
			and Leaders.describe(world, capital).contains(title)
			and Realms.strength(world, capital) > Diplomacy.strength(world, capital),
			"a chief who knows kingship and rules three vassals is crowned %s, and the realm is a kingdom" % title)

	# A strong chief demands tribute of a weak neighbour, which submits or refuses and is
	# made war on.
	var chief := bands[5]
	towns.known[chief] |= 1 << Knowledge.Tech.CHIEFDOMS
	Leaders.monthly(world, chief, day)
	Leaders.monthly(world, chief, day)
	_add_men(world, chief, 10, 200)
	var weak := _split_off(world, chief)
	_add_men(world, chief, 30, 250)
	for i in people.members(weak).slice(6):
		people.remove(world, i, People.Death.ILLNESS)
	var answered := false
	for d in 400:
		Diplomacy._demand_tribute(world, chief, day + d)
		answered = towns.overlord[weak] == chief or relations.at_war(chief, weak)
		if answered:
			break
	_check(weak >= 0 and answered and (_told(world, Chronicle.Kind.VASSAL, weak, "demanded tribute of "
			+ towns.town_name[weak]) or _told(world, Chronicle.Kind.WAR, chief, "refused to pay tribute to "
			+ towns.town_name[chief])),
			"a strong chief demands tribute of a weak neighbour, which submits or refuses and is made war on")

	# An army marches on an unwalled enemy town, and fights its people in the field.
	var realm := bands[6]
	towns.known[realm] |= 1 << Knowledge.Tech.CHIEFDOMS
	Leaders.monthly(world, realm, day)
	Leaders.monthly(world, realm, day)
	_add_men(world, realm, 10, 300)
	var target := _split_off(world, realm)
	_add_men(world, realm, 30, 350)
	relations.start_war(realm, target, day)
	var marched := Armies._raise(world, realm, target, Armies.Kind.CONQUEST, -1, day)
	var soldier: int = armies.members[armies.realm.find(realm)][0] if marched else -1
	var marching := marched and people.job[soldier] == Towns.Job.WAR \
			and people.describe(world, soldier, day).contains("marching on " + towns.town_name[target]) \
			and _told(world, Chronicle.Kind.ARMY, realm, "marched on " + towns.town_name[target])
	_run_while(world, func() -> bool: return armies.has_army(realm), 150)
	var taken := towns.culture[target] < 0 or towns.overlord[target] == realm
	_check(marching and not armies.has_army(realm) and (people.town[soldier] < 0 or people.job[soldier] != Towns.Job.WAR
			or people.task[soldier] == People.Task.RETURN), "an army's soldiers go home once it's done")
	_check(marching and not armies.has_army(realm) and ((taken and _told(world, Chronicle.Kind.CONQUEST, target,
			"took the town")) or (not taken and _told(world, Chronicle.Kind.BATTLE, target, "beat off the army"))),
			"an army marches on an unwalled enemy town and fights its people in the field (%s)" % [
			"the town was taken" if taken else "the army was beaten off"])

	# Against a walled town, it lays siege: the town shuts its gates, and starving, surrenders.
	var besieger := bands[7]
	towns.known[besieger] |= 1 << Knowledge.Tech.CHIEFDOMS
	Leaders.monthly(world, besieger, day)
	Leaders.monthly(world, besieger, day)
	_add_men(world, besieger, 10, 400)
	var walled := _split_off(world, besieger)
	_add_men(world, besieger, 30, 450)
	_add_men(world, walled, 12, 500)
	towns.settled[walled] = 2
	Walls.raise(world, walled, true)
	towns._count_buildings(world, walled)
	relations.start_war(besieger, walled, world.day)
	Armies._raise(world, besieger, walled, Armies.Kind.CONQUEST, -1, world.day)
	_run_while(world, func() -> bool:
			var army := armies.realm.find(besieger)
			return army >= 0 and armies.phase[army] == Armies.Phase.MARCH, 150)
	var k := armies.realm.find(besieger)
	var sieged := k >= 0 and armies.phase[k] == Armies.Phase.SIEGE and towns.besieged[walled] == 1 \
			and _told(world, Chronicle.Kind.SIEGE, walled, "laid siege to " + towns.town_name[walled])
	var kept_in := true
	for i in people.members(walled):
		var work := towns.find_work(world, walled, i, world.day)
		kept_in = kept_in and work.x in [Towns.Job.NONE, Towns.Job.BUILD, Towns.Job.CRAFT]
	_check(sieged and kept_in and towns.wall_level(walled) == Walls.Level.STONE
			and towns.buildings_text(world, walled).begins_with("stone walls")
			and armies.town_text(world, walled).begins_with("Besieged by the army of " + towns.town_name[besieger]),
			"an army lays siege to a walled town, whose people keep inside its walls")
	# Its fighters man the walls, and are drawn up on them.
	var posts := Walls.posts(world, walled)
	var guards := PackedInt32Array()
	for i in people.members(walled):
		if people.job[i] == Towns.Job.GUARD and posts.has(people.target[i]):
			guards.append(i)
	_run_while(world, func() -> bool: return not guards.is_empty() and people.task[guards[0]] != People.Task.WORK, 20)
	var on_wall := not guards.is_empty() and people.task[guards[0]] == People.Task.WORK \
			and (PeopleLayer.extra_code(world, guards[0]) >> 14) & 7 == PeopleLayer.wall_edge(world.walls[people.tile[guards[0]]]) + 1
	_check(sieged and guards.size() >= mini(posts.size(), 4) and on_wall
			and people.describe(world, guards[0], world.day).contains("manning the walls"),
			"a besieged town's fighters man its walls, and are drawn up on them (%d guards on %d stretches of wall)" % [
			guards.size(), posts.size()])
	k = armies.realm.find(besieger)
	sieged = sieged and k >= 0
	if sieged:
		# The town's stores are gone; and neither side is strong enough to fight it out.
		towns.food[walled] = 0.0
		towns.ration[walled] = 0.3
		_stalemate(world, k, 600)
		armies._siege(world, k, world.day)
	_check(sieged and not armies.has_army(besieger) and towns.besieged[walled] == 0
			and (towns.overlord[walled] == besieger or towns.culture[walled] < 0)
			and _told(world, Chronicle.Kind.CONQUEST, walled, "starving, surrendered"),
			"a besieged town that has eaten its stores surrenders to the army, and becomes a vassal")

	# The kingdom sends an army to relieve its vassal's town, under siege by a rebel town
	# nearby, which fights the besiegers.
	var rebel := _split_off(world, capital)
	_add_men(world, rebel, 30, 700)
	towns.food[rebel] = 100.0 * towns.size[rebel]
	Walls.raise(world, near_vassal, true)
	towns._count_buildings(world, near_vassal)
	towns.food[near_vassal] = 5000.0
	relations.start_war(rebel, capital, world.day)
	Armies._raise(world, rebel, near_vassal, Armies.Kind.CONQUEST, -1, world.day)
	_run_while(world, func() -> bool: return armies.besieging(near_vassal) < 0 and armies.has_army(rebel), 150)
	var under_siege := armies.besieging(near_vassal) >= 0
	if under_siege:
		_stalemate(world, armies.besieging(near_vassal), 800)
	_add_men(world, capital, 40, 750)
	towns.food[capital] = 100.0 * towns.size[capital]
	var sent := under_siege and Armies._raise(world, capital, near_vassal, Armies.Kind.RELIEF, rebel, world.day)
	_run_while(world, func() -> bool: return armies.has_army(capital), 150)
	var relief_fought := rebel >= 0 and under_siege and sent and not armies.has_army(capital) \
			and (_told(world, Chronicle.Kind.BATTLE, near_vassal, "relieved " + towns.town_name[near_vassal])
			or _told(world, Chronicle.Kind.BATTLE, near_vassal, "come to relieve it"))
	var news := PackedStringArray()
	if not relief_fought:
		for n in range(maxi(world.chronicle.size() - 8, 0), world.chronicle.size()):
			news.append(world.chronicle.texts[n])
	_check(relief_fought, "a realm sends an army to relieve a town of its own under siege, which fights the besiegers%s" % [
			"" if relief_fought else " (rebel %d, under siege %s, sent %s, out %s: %s)" % [rebel, under_siege, sent,
			armies.has_army(capital), " / ".join(news)]])

	# An army that knows siege craft brings up rams after some days of a siege, which batter
	# down the walls; and leaves them when it goes.
	var engineer := bands[9]
	towns.known[engineer] |= 1 << Knowledge.Tech.SIEGECRAFT
	_add_men(world, engineer, 10, 1000)
	var stockade := _split_off(world, engineer)
	_add_men(world, engineer, 40, 1050)
	towns.settled[stockade] = 2
	Walls.raise(world, stockade, false)
	towns._count_buildings(world, stockade)
	relations.start_war(engineer, stockade, world.day)
	var rammers := Diplomacy._free_people(world, engineer, true, 30)
	armies.launch(world, engineer, stockade, Armies.Kind.CONQUEST, -1, rammers, world.day)
	var r := armies.count() - 1
	armies.phase[r] = Armies.Phase.SIEGE
	armies.siege_since[r] = world.day - Armies.ENGINE_DAYS
	towns.besieged[stockade] = 1
	armies._build_engines(world, r, world.day)
	var rams := armies.engines[r]
	var rams_up := rams.size() >= 2 and world.structure[rams[0]] == WorldData.Structure.RAM \
			and PathFinder.distance(world, towns.home[stockade], rams[0]) > Walls.RING \
			and _told(world, Chronicle.Kind.SIEGE, stockade, "brought up rams")
	for n in 100:
		if towns.wall_level(stockade) == Walls.Level.NONE:
			break
		armies._batter(world, r, world.day + n * Armies.CHECK_DAYS)
	var broke := towns.wall_level(stockade) == Walls.Level.NONE \
			and (_told(world, Chronicle.Kind.SIEGE, stockade, "broke through the walls of " + towns.town_name[stockade])
			or _told(world, Chronicle.Kind.SIEGE, stockade, "broke down the gate of " + towns.town_name[stockade]))
	armies.disband(world, r)
	var left := true
	for i in rams:
		left = left and world.structure[i] == WorldData.Structure.NONE
	_check(rams_up and broke and left and towns.besieged[stockade] == 0,
			"an army that knows siege craft brings up rams, which batter down the walls, and leaves them when it goes")

	# Dwellings follow the ages: a town working bronze builds timber houses and rebuilds its
	# huts as them; once it knows masonry, with a little stone near camp, houses of stone below
	# and timber above, and its temple in stone; and with stone enough, stone houses.
	var builder := bands[10]
	towns.settled[builder] = 2
	towns.known[builder] |= 1 << Knowledge.Tech.HUTS | 1 << Knowledge.Tech.COPPER | 1 << Knowledge.Tech.BRONZE
	for store: String in ["wood", "clay", "stone"]:
		towns.get(store)[builder] = 2000.0
	towns.food[builder] = 5000.0
	towns._ores[builder] = PackedInt32Array()
	var hut := towns._building_spot(world, builder, WorldData.Structure.HUT)
	world.structure[hut] = WorldData.Structure.HUT
	towns._count_buildings(world, builder)
	towns._plan_building(world, builder, world.day)
	var house_site := towns.site_town.find(builder)
	var new_house := house_site >= 0 and towns.site_kind[house_site] == WorldData.Structure.HOUSE
	while towns.site_town.find(builder) >= 0 or towns._huts[builder] < towns._shelters_needed(builder):
		var going := towns.site_town.find(builder)
		if going < 0:
			towns._plan_building(world, builder, world.day)
			going = towns.site_town.find(builder)
			if going < 0:
				break
		towns.build(world, builder, towns.site_tile[going], Humans.BUILD_DAYS[towns.site_kind[going]], world.day)
	towns._plan_building(world, builder, world.day)
	var rebuild := towns.site_town.find(builder)
	var rebuilt := rebuild >= 0 and towns.site_tile[rebuild] == hut and towns.site_kind[rebuild] == WorldData.Structure.HOUSE
	_check(new_house and rebuilt and _told(world, Chronicle.Kind.BUILT, builder, "first house"),
			"a town that works bronze builds timber houses, and rebuilds its old huts as them")
	towns.known[builder] |= 1 << Knowledge.Tech.MASONRY
	towns._stones[builder] = PackedInt32Array([towns.home[builder]])
	var temple := towns._building_spot(world, builder, WorldData.Structure.TEMPLE)
	world.structure[temple] = WorldData.Structure.TEMPLE
	var build_all := func() -> void:
		for tries in 20:
			var going := towns.site_town.find(builder)
			if going < 0:
				towns._plan_building(world, builder, world.day)
				going = towns.site_town.find(builder)
				if going < 0:
					break
			towns.build(world, builder, towns.site_tile[going], Humans.BUILD_DAYS[towns.site_kind[going]], world.day)
	build_all.call()
	var half_stone := towns._count(world, builder, WorldData.Structure.STONE_TIMBER_HOUSE)
	var half_text := towns.buildings_text(world, builder)
	_check(world.structure[temple] == WorldData.Structure.STONE_TEMPLE and towns.has_temple(builder)
			and towns._count(world, builder, WorldData.Structure.HUT) == 0 and towns._count(world, builder,
			WorldData.Structure.HOUSE) == 0 and half_stone >= 2 and towns._count(world, builder,
			WorldData.Structure.STONE_HOUSE) == 0 and half_text.contains("stone-and-timber house"),
			"once it knows masonry, with a little stone near camp, it builds houses of stone below and timber above, and a stone temple (%s)" % half_text)
	var quarries := PackedInt32Array()
	quarries.resize(Humans.STONE_PLENTY)
	quarries.fill(towns.home[builder])
	towns._stones[builder] = quarries
	build_all.call()
	_check(towns._count(world, builder, WorldData.Structure.STONE_TIMBER_HOUSE) == 0
			and towns._count(world, builder, WorldData.Structure.STONE_HOUSE) >= half_stone
			and towns.buildings_text(world, builder).contains("stone house"),
			"with stone enough near camp, it builds in stone, and rebuilds its stone-and-timber houses as stone houses (%s)" % towns.buildings_text(world,
			builder))

	# Walls, kingdoms and armies in the field load back exactly, and the bookkeeping holds.
	if armies.count() == 0:
		var foe := _split_off(world, besieger)
		relations.start_war(besieger, foe, world.day)
		if not Armies._raise(world, besieger, foe, Armies.Kind.CONQUEST, -1, world.day):
			_add_men(world, besieger, Armies.MIN_FIGHTERS, 4100)  # Too few free men left after the split.
			Armies._raise(world, besieger, foe, Armies.Kind.CONQUEST, -1, world.day)
	world.name = "States"
	var saved := WorldSaves.save(world) == OK
	var back := WorldSaves.load_world(world.save_id) if saved else null
	if back != null:
		WorldSimulation.prepare(back)
	_check(back != null and back.walls == world.walls and back.towns.kingdom_since == towns.kingdom_since
			and back.armies.realm == armies.realm and back.armies.target == armies.target
			and back.armies.phase == armies.phase and back.armies.members == armies.members
			and back.towns.besieged == towns.besieged and armies.count() > 0,
			"walls, kingdoms and armies in the field load back exactly")
	var problems := WorldChecks.problems(world)
	var calm := bands[8]
	towns.besieged[calm] = 1
	var found := WorldChecks.problems(world)
	towns.besieged[calm] = 0
	_check(problems.is_empty() and found.size() == 1 and found[0].contains("under siege"),
			"the bookkeeping checks hold for walls and armies, and find a town said to be under siege by no army (%s)" % [
			"; ".join(problems + found)])
	if saved:
		WorldSaves.delete(world.save_id)

	# A town that's no more leaves its walls standing, broken down, and its keep a ruin.
	towns._end(world, w, world.day, false)
	var ruined := true
	for i in Walls.ring(world, home, Walls.RING):
		if world.walls[i] & Walls.EDGES:
			ruined = ruined and world.walls[i] & Walls.BREACHED != 0
	_check(ruined and world.structure[keep] == WorldData.Structure.RUIN,
			"a town that's no more leaves its walls standing, broken down, and its keep a ruin")
	_check_walks_alike(world, 30, "people of kingdoms at war, armies on the march,")


## Trade routes: bridges, where a road meets deep water (docs/game.md, Roads).
func _check_bridges() -> void:
	var world := WorldGenerator.generate(_settings(1234))
	WorldSimulation.prepare(world)
	var towns := world.towns
	var v := _live_bands(world)[0]
	_set_ways(world, v, [0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	towns.known[v] |= 1 << Knowledge.Tech.ROADS | 1 << Knowledge.Tech.COPPER

	# A plot cut by a channel of deep water two tiles wide, shore to shore: no way crosses it
	# where no bridge stands, and a road in planning crosses only where its bridge would be.
	var plot := _plot(WorldData.Vegetation.GRASS, 0.5, Vector2i(40, 30))
	plot.ensure_neighbour_table()
	var a := plot.index_of(Vector2i(6, 12))
	var water := PackedInt32Array()
	var at := a
	for n in 2:
		at = plot.neighbour_table[at * 6]
		water.append(at)
	var b := plot.neighbour_table[at * 6]
	for y in 30:
		for x: int in [water[0] % 40, water[1] % 40]:
			plot.terrain[plot.index_of(Vector2i(x, y))] = WorldData.Terrain.DEEP_WATER
	var unbridged := Roads.route(plot, a, b)
	var too_wide := Roads.route(plot, a, b, Roads.ROUTE_BUDGET, 1)
	var way := Roads.route(plot, a, b, Roads.ROUTE_BUDGET, Bridges.span(towns, v))
	var crossed := way.size() == 3 and way[0] == water[0] and way[1] == water[1] and way[2] == b
	var planned_bridge := Bridges.choose(world, v, Roads._unbridged_water(plot, way))
	_check(b >= 0 and unbridged.is_empty() and not too_wide.is_empty() and too_wide[too_wide.size() - 1] != b and crossed,
			"no way crosses deep water without a bridge, nor one wider than a bridge could span, and a road in planning crosses two tiles where a wooden bridge would go")

	# Which bridge a town builds: the cheapest that will cross, of the kinds it knows: wood
	# with copper tools, on stone piers with masonry, stone with engineering; and one to last
	# where its leaning makes the work worth while.
	var wood := Bridges.choose(world, v, 2) == Bridges.Kind.WOOD and Bridges.span(towns, v) == Bridges.SPAN[Bridges.Kind.WOOD] \
			and Bridges.choose(world, v, 4) == Bridges.Kind.NONE
	towns.known[v] |= 1 << Knowledge.Tech.MASONRY
	var cheapest := Bridges.choose(world, v, 2) == Bridges.Kind.WOOD and Bridges.choose(world, v, 4) == Bridges.Kind.HYBRID \
			and Bridges.span(towns, v) == Bridges.SPAN[Bridges.Kind.HYBRID]
	_set_ways(world, v, [0.0, 1.0, 0.0, 0.0, 0.0, 1.0])
	var piers := Bridges.choose(world, v, 2) == Bridges.Kind.HYBRID
	towns.known_more[v] |= Knowledge.bit(Knowledge.Tech.ENGINEERING)
	_set_ways(world, v, [0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	var still_wood := Bridges.choose(world, v, 2) == Bridges.Kind.WOOD
	_set_ways(world, v, [0.0, 0.0, 0.0, 0.0, 0.0, 2.0])
	var stone := Bridges.choose(world, v, 2) == Bridges.Kind.STONE and Bridges.span(towns, v) == Bridges.SPAN[Bridges.Kind.STONE]
	_check(wood and cheapest and piers and still_wood and stone,
			"a town builds a wooden bridge with copper tools, one on stone piers with masonry and a stone one with engineering: the cheapest that will cross, and one to last where it leans to")

	# Its road builders build the bridge with the road over it, from the town's timber, and
	# lay none where it has none to build with.
	_set_ways(world, v, [0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	var works := plot.road_works
	plot.towns.wood.resize(1)
	plot.towns.stone.resize(1)
	plot.towns.wood[0] = 0.0
	works.add(0, water, Roads.Kind.DIRT, false, Bridges.Kind.WOOD)
	_lay_roads(plot, 0)
	var unbuilt := plot.bridges[water[0]] == Bridges.Kind.NONE and plot.roads[water[0]] == 0 and not works.is_building(0, false)
	plot.towns.wood[0] = 10.0
	works.add(0, water, Roads.Kind.DIRT, false, Bridges.Kind.WOOD)
	_lay_roads(plot, 0)
	var built := Bridges.kind(plot, water[0]) == Bridges.Kind.WOOD and Bridges.kind(plot, water[1]) == Bridges.Kind.WOOD \
			and plot.roads[water[0]] & Roads.KIND == Roads.Kind.DIRT and plot.towns.wood[0] < 10.0 \
			and plot.road_looks[water[0]] != 0 and planned_bridge == Bridges.Kind.WOOD
	_check(unbuilt and built,
			"a town's road builders build a wooden bridge where their road meets deep water, from its timber, and lay none without it, the road over it bearing its builders' look")

	# People cross a bridge at the road's speed, on foot as by boat, and the native core finds
	# the same way over it.
	var neighbours := plot.neighbour_table
	var found := PathFinder.find(plot, neighbours, a, b, Humans.ACCESS, 600)
	var over := found.size() == 3 and found[0] == water[0] and found[1] == water[1] and found[2] == b and Roads.walk(plot, water[0]) == 3 \
			and PathFinder.find(plot, neighbours, a, b, Humans.BOAT_ACCESS, 600) == found \
			and PathFinder.find(plot, neighbours, a, b, Humans.ACCESS & ~(1 << WorldData.Terrain.SHALLOW_WATER), 600).is_empty()
	var alike := true
	var core := Native.core()
	if core != null:
		alike = core.call(&"find_path", plot.terrain, plot.structure, neighbours, plot.size.x, a, b, Humans.ACCESS, 600,
				plot.bridges) == found
	_check(over and alike, "people cross a bridge at the speed of its road, on foot as by boat, and the native core finds the same way over it")

	# A bridge wears like a road, and one worn out is lost: a stone bridge leaves its piers, over
	# which it is built again for half the stone.
	var wore := 0
	for n in 30:
		if Bridges.wear(plot, water[0], 0.0):
			wore += 1
	var lost := wore == Roads.CONDITION_MAX + 1 and plot.bridges[water[0]] == Bridges.Kind.NONE and plot.roads[water[0]] == 0
	plot.towns.stone[0] = 100.0
	works.add(0, PackedInt32Array([water[0]]), Roads.Kind.STONE, false, Bridges.Kind.STONE)
	_lay_roads(plot, 0)
	var stone_built := Bridges.kind(plot, water[0]) == Bridges.Kind.STONE
	Bridges.break_off(plot, water[0])
	var piers_left := Bridges.is_ruin(plot, water[0]) and not Bridges.is_bridge(plot, water[0]) \
			and is_equal_approx(Bridges.needs(plot, water[0], Bridges.Kind.STONE).y, Bridges.STONE[Bridges.Kind.STONE] * Bridges.PIERS_SAVE)
	_check(lost and stone_built and piers_left,
			"a bridge wears like a road and is lost worn out, a stone one leaving its piers, over which it costs half the stone to build again")


## Caravans: the band of traders, drovers with pack animals and guards that a prosperous town
## sends to a friendly town and back, in place of a pair of traders (docs/game.md, Caravans).
func _check_caravans() -> void:
	var world := WorldGenerator.generate(_settings(1234))
	WorldSimulation.prepare(world)
	var towns := world.towns
	# Two towns of the world within reach of each other: one big enough to field a caravan,
	# and its neighbour, which is left poor and should still send only traders.
	var rich := -1
	var poor := -1
	for v in towns.culture.size():
		if towns.culture[v] < 0 or towns.size[v] < Caravans.MIN_MEMBERS * 4:
			continue
		for w in towns.culture.size():
			if w == v or towns.culture[w] < 0 or PathFinder.distance(world, towns.home[v], towns.home[w]) \
					> Diplomacy.TRADE_RANGE or Towns.across_water(world, v, w):
				continue
			rich = v
			poor = w
			break
		if rich >= 0:
			break
	if rich < 0:
		_check(false, "two towns within reach of each other to trade between")
		return
	var day := world.day
	world.relations.meet(rich, poor, day)
	world.relations.hold(rich, poor, Relations.Reason.TRADED, 10.0, day)
	world.relations.hold(poor, rich, Relations.Reason.TRADED, 10.0, day)
	# The rich one has food to spare, treasure, and herds to carry it with; the poor one is
	# hungry for that food, so a caravan has somewhere to go and something to bring home.
	towns.food[rich] = 200.0 * towns.size[rich]
	towns.gold[rich] += 200.0
	towns.food[poor] = 5.0 * towns.size[poor]
	var beasts := 0
	for i in world.wildlife.slot_count():
		if beasts >= 4:
			break
		if world.wildlife.owner_of(i) < 0 and (world.wildlife.species[i] == Species.Kind.COW \
				or world.wildlife.species[i] == Species.Kind.HORSE):
			world.wildlife.tame(i, rich, towns.herd_home(rich))
			beasts += 1
	var stock_before := 0.0
	for g in Diplomacy.Goods.size():
		stock_before += Diplomacy._stock(towns, rich, g)
	var sent := -1
	for d in 400:
		if Caravans.maybe_send(world, rich, day + d):
			sent = d
			break
	var caravan := world.caravans
	_check(sent >= 0 and caravan.count() == 1, "a prosperous town with goods, treasure and herds sends a caravan")
	if sent < 0:
		return
	var members: PackedInt32Array = caravan.members[0]
	var drovers := 0
	var traders := 0
	for role in caravan.roles[0]:
		if role == Caravans.Role.DROVER:
			drovers += 1
		elif role == Caravans.Role.TRADER:
			traders += 1
	_check(members.size() >= Caravans.MIN_MEMBERS and drovers >= 1 and traders >= 1 \
			and caravan.carriers[0].size() >= 1, "the caravan is made up of traders and drovers with its pack animals")
	var folk := world.people
	var walking := true
	for i in members:
		walking = walking and folk.town[i] == rich and folk.job[i] == Towns.Job.CARAVAN \
				and folk.task[i] == People.Task.GO
	_check(walking and folk.describe(world, members[0], day).contains("on a caravan to"),
			"its people are away on it, and the HUD says what they are about")
	var offered := caravan.cargo_goods[0][0]
	var amount: float = caravan.cargo_amount[0][0]
	var stock_after := 0.0
	for g in Diplomacy.Goods.size():
		stock_after += Diplomacy._stock(towns, rich, g)
	_check(caravan.cargo_goods[0].size() == 1 and amount >= 1.0 \
			and amount <= Diplomacy.CARRY[offered] * members.size() \
			and stock_before - stock_after >= amount - 0.001,
			"it takes the good it has most worth of to spare, as much as it can carry, out of the town's stock")
	# A poor town sends no caravan, and a town with one out is capped.
	var poor_sent := 0
	for d in 400:
		if Caravans.maybe_send(world, poor, day + d):
			poor_sent += 1
	_check(poor_sent == 0 and caravan.count_out(rich) == Caravans.out_cap(towns.size[rich]),
			"a poor town still sends only traders, and a town with a caravan out is at its cap")
	# A caravan in flight survives a save and a load, as it set out.
	var saved := WorldSaves.save(world) == OK
	var back := WorldSaves.load_world(world.save_id) if saved else null
	_check(saved and back != null and back.caravans.count() == 1 \
			and back.caravans.from == caravan.from and back.caravans.to == caravan.to \
			and back.caravans.launched == caravan.launched and back.caravans.carts == caravan.carts \
			and back.caravans.members == caravan.members and back.caravans.roles == caravan.roles \
			and back.caravans.carriers == caravan.carriers \
			and back.caravans.cargo_goods == caravan.cargo_goods \
			and back.caravans.cargo_amount == caravan.cargo_amount \
			and back.caravans.routes == caravan.routes,
			"a caravan in flight is saved and loaded whole, with its people, cargo and plan")
	WorldSaves.delete(world.save_id)
	if back == null:
		return
	# Arriving, it trades as traders do, at the scale of its cargo, and goes home. Measured
	# from the day it arrives, so what the town eats or makes on the way doesn't count.
	var partner := back.caravans.to[0]
	var partner_before := 0.0
	for d in 200:
		if back.caravans.count() == 0:
			break
		partner_before = Diplomacy._stock(back.towns, partner, offered)
		WorldSimulation.advance_days(back, 1)
		back.changed_tiles.clear()
		back.wildlife.changed.clear()
		back.people.changed.clear()
	_check(back.caravans.count() == 0 and Diplomacy._stock(back.towns, partner, offered) > partner_before,
			"arriving it trades its cargo at the other town and goes home")


## Phase 8b: roads and their speed, the way along them, streets that reshape a town, towns
## that grow, gates, planned towns, and roads between towns.
func _check_roads() -> void:
	# On open grass: roads are quicker to walk, and the way between two places goes along a
	# road where that's quicker, even round about.
	var plot := _plot(WorldData.Vegetation.GRASS, 0.5, Vector2i(40, 30))
	plot.ensure_neighbour_table()
	var a := plot.index_of(Vector2i(5, 10))
	var b := plot.index_of(Vector2i(25, 10))
	var straight := Roads.route(plot, a, b)
	var corners := PackedInt32Array([a, plot.index_of(Vector2i(7, 18)), plot.index_of(Vector2i(23, 18)), b])
	for n in 3:
		for i in Roads.route(plot, corners[n], corners[n + 1]):
			plot.roads[i] = Roads.Kind.STONE | (Roads.CONDITION_MAX << Roads.CONDITION_SHIFT)
	plot.roads[a] = Roads.Kind.STONE | (Roads.CONDITION_MAX << Roads.CONDITION_SHIFT)
	var along := Roads.route(plot, a, b)
	var on_road := 0
	for i in along:
		on_road += 1 if plot.roads[i] & Roads.KIND == Roads.Kind.STONE else 0
	var plain := plot.index_of(Vector2i(30, 25))
	plot.roads[plain - 1] = Roads.Kind.DIRT | (Roads.CONDITION_MAX << Roads.CONDITION_SHIFT)
	_check(straight[straight.size() - 1] == b and along[along.size() - 1] == b and on_road >= along.size() * 0.9
			and along.size() > straight.size() and Roads.walk(plot, plain) == Humans.WALK
			and Roads.walk(plot, plain - 1) == 3 and Roads.walk(plot, a) == 4,
			"walking a dirt road is half as quick again, a stone road twice as quick, and the way goes along the roads (%d of %d tiles)" % [
			on_road, along.size()])

	var settings := _settings(1234)
	settings.size = WorldSettings.Size.MEDIUM
	var world := WorldGenerator.generate(settings)
	WorldSimulation.prepare(world)
	var towns := world.towns
	var people := world.people
	var works := world.road_works
	var bands := _live_bands(world)
	var day := world.day

	# A village that knows roads lays out its street from its fire to its edge, along its lane,
	# and its road builders lay it a tile at a time, pulling down the huts in its way.
	var v := bands[0]
	var home := towns.home[v]
	towns.settled[v] = 2
	towns.known[v] |= 1 << Knowledge.Tech.HUTS | 1 << Knowledge.Tech.CHIEFDOMS | 1 << Knowledge.Tech.COPPER \
			| 1 << Knowledge.Tech.ROADS
	for i in Towns._tiles_within(world, home, 1):
		if i != home and Towns._open(world, i):
			world.structure[i] = WorldData.Structure.HUT
	towns._count_buildings(world, v)
	var huts_before := towns._huts[v]
	Roads._plan_streets(world, v)
	var planned := works.is_building(v, true)
	var expected := {}  # The look each tile bears as it is now, before any road is laid.
	for i in Towns._tiles_within(world, home, towns.radius[v]):
		expected[i] = Roads.look_of(world, v, i)
	_lay_roads(world, v)
	var streets := _roads_within(world, home, towns.radius[v], Roads.Kind.DIRT)
	var huts_on_streets := 0
	for i in Towns._tiles_within(world, home, towns.radius[v]):
		if world.roads[i] & Roads.KIND and world.structure[i] in Towns.DWELLINGS:
			huts_on_streets += 1
	towns._count_buildings(world, v)
	var along_lane := not streets.is_empty()
	for i in streets:
		along_lane = along_lane and towns.lanes_of(world, v).has(i)
	_check(planned and streets.size() >= 4 and along_lane and huts_on_streets == 0 and towns._huts[v] < huts_before
			and not works.is_building(v, true),
			"a village that knows roads lays out its street from its fire along its lane, pulling down huts in its way (%d tiles of street)" % [
			streets.size()])
	# Each road it lays bears its builders' look: their style in the region of the land round
	# the tile as it was when the road was laid, kept as it is when their people change or are
	# gone (Roads.look_of, WorldData.road_looks).
	var looked := not streets.is_empty()
	for i in streets:
		looked = looked and world.road_looks[i] == expected[i] + 1
	var culture_before := towns.culture[v]
	var other := -1
	if culture_before >= 0:
		for p in world.cultures.count():
			if p != culture_before and world.cultures.style(p) != world.cultures.style(culture_before):
				other = p
				break
	if other >= 0:
		towns.culture[v] = other
		for i in streets:
			looked = looked and world.road_looks[i] == expected[i] + 1
	towns.culture[v] = culture_before
	_check(looked, "the roads a town lays bear its builders' look, kept as it is when their people change or are gone")
	_check(towns.find_work(world, v, people.members(v)[0], day).x != Towns.Job.ROAD
			and towns._building_spot(world, v, WorldData.Structure.HUT) not in streets,
			"once its streets are laid, nothing is built on them")

	# Grown to 100 people, it's a town, and it builds in a third ring (TownPlans.grow, once it
	# has no room left: see _check_growth): the fields in the new ring are cleared, and its
	# fields move out.
	_add_men(world, v, 100 - towns.size[v], 2000)
	var ring_three := PackedInt32Array()
	for i in Towns._tiles_within(world, home, 3):
		if PathFinder.distance(world, home, i) == 3 and world.terrain[i] == WorldData.Terrain.GRASS:
			world.terrain[i] = WorldData.Terrain.FARMLAND
			ring_three.append(i)
	TownPlans.widen(world, v, day)
	var cleared := not ring_three.is_empty()
	for i in ring_three:
		cleared = cleared and world.terrain[i] != WorldData.Terrain.FARMLAND
	_check(towns.radius[v] == 3 and cleared and towns.field_near(v) == 4 and towns.title(world, v).contains("a town of")
			and _told(world, Chronicle.Kind.BUILT, v, "built out over their nearest fields"),
			"a village of 100 is a town, and building in a third ring it clears the fields there")
	Roads._plan_streets(world, v)
	_lay_roads(world, v)
	var out_to := 0
	var arms := [0, 0]  # Even ways and odd.
	for direction in 6:
		var one := world.neighbour_table[home * 6 + direction]
		var two := world.neighbour_table[one * 6 + direction] if one >= 0 else -1
		arms[direction % 2] += 1 if two >= 0 and world.roads[two] & Roads.KIND else 0
	for i in _roads_within(world, home, 3, Roads.Kind.DIRT):
		out_to = maxi(out_to, PathFinder.distance(world, home, i))
	_check(out_to == 3 and mini(arms[0], arms[1]) <= 1 and maxi(arms[0], arms[1]) >= 2,
			"its streets reach out to its new edge, every other way round, and along its lane both ways (%s ways out)" % str(arms))

	# Where a street runs out through its walls stands a gate; a ram breaks it, and the walls
	# count for nothing until it's mended.
	Walls.raise(world, v, false)
	towns._count_buildings(world, v)
	var gates := PackedInt32Array()
	for i in Walls.stretches(world, v):
		if world.roads[i] & Roads.GATE:
			gates.append(i)
	var on_streets := not gates.is_empty()
	for gate in gates:
		on_streets = on_streets and world.roads[gate] & Roads.KIND != 0
	var walled := towns.wall_level(v) == Walls.Level.PALISADE and towns._wall_ring[v] == 3
	Walls.breach_one(world, v, day, 0, gates[0] if not gates.is_empty() else -1)
	towns._count_buildings(world, v)
	var broken := towns.wall_level(v) == Walls.Level.NONE and world.roads[gates[0]] & Roads.BROKEN != 0 \
			if not gates.is_empty() else false
	Walls.raise(world, v, false)
	towns._count_buildings(world, v)
	_check(walled and on_streets and gates.size() >= 2 and broken and towns.wall_level(v) == Walls.Level.PALISADE,
			"its walls have a gate where each street runs out, and a broken gate lets attackers in until it's mended (%d gates)" % [
			gates.size()])

	# A town that knows town planning (and masonry) paves its streets and a square round its
	# fire (its people's ways leaning neither way), puts its temple by the square and its
	# smelter at its edge.
	_set_ways(world, v, [0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	towns.known[v] |= 1 << Knowledge.Tech.MASONRY | 1 << Knowledge.Tech.KINGSHIP | 1 << Knowledge.Tech.TOWN_PLANNING
	Roads._plan_streets(world, v)
	_lay_roads(world, v)
	var paved := _roads_within(world, home, 3, Roads.Kind.STONE)
	var square := 0
	for i in paved:
		if PathFinder.distance(world, home, i) == 1:
			square += 1
	var temple := towns._building_spot(world, v, WorldData.Structure.TEMPLE)
	var smelter := towns._building_spot(world, v, WorldData.Structure.SMELTER)
	_check(paved.size() > streets.size() and square >= 5 and _roads_within(world, home, 3, Roads.Kind.DIRT).is_empty()
			and temple >= 0 and smelter >= 0 and PathFinder.distance(world, home, temple) < PathFinder.distance(world, home, smelter),
			"a planned town paves its streets and a square round its fire, its temple by the square and its smelter at its edge (%d paved, temple %d out, smelter %d)" % [
			paved.size(), PathFinder.distance(world, home, temple) if temple >= 0 else -1,
			PathFinder.distance(world, home, smelter) if smelter >= 0 else -1])

	# A capital builds a road to its vassal: each builds the half nearer it.
	var vassal := _split_off(world, v)
	Diplomacy._become_vassal(world, vassal, v, day, "")
	works.drop_town(v)
	Roads._plan_roads(world, v)
	_check(vassal >= 0 and works.is_building(v, false) and works.is_building(vassal, false),
			"a capital builds a road to its vassal, each building the half nearer it")

	# A traveller goes along the road, three tiles a turn on dirt.
	var road := PackedInt32Array()
	for k in works.count():
		if works.town[k] == v and works.street[k] == 0:
			road = works.tiles[k]
	for i in road:
		world.roads[i] = (world.roads[i] & ~Roads.KIND) | Roads.Kind.DIRT | (Roads.CONDITION_MAX << Roads.CONDITION_SHIFT)
	var walker := people.members(v)[0]
	people._place(world, walker, road[0])
	people.follow(walker, road)
	people._step_to(world, walker, road[road.size() - 1], Roads.walk(world, road[0]), day)
	_check(road.size() > 4 and people.tile[walker] == road[3],
			"a traveller goes along the road, three tiles a turn on dirt")

	# A town's road builders mend the worn roads to its vassal: each comes back to full
	# condition, and the mending of a stone road takes stone from its stock; and one the town
	# has no stone to mend is left for another year.
	works.drop_town(v)
	works.drop_town(vassal)
	Roads._plan_roads(world, v)
	var v_half := PackedInt32Array()
	for k in works.count():
		if works.town[k] == v and works.street[k] == 0:
			v_half = works.tiles[k]
	_lay_roads(world, v)
	_lay_roads(world, vassal)
	for i in v_half:
		world.roads[i] = Roads.Kind.STONE | (4 << Roads.CONDITION_SHIFT)
	towns.stone[v] = 100.0
	works.add_maint(v, v_half.duplicate())
	var at := works.next_tile(world, v)
	for n in 2000:
		if at < 0:
			break
		at = works.work_on(world, v, at, 1.0)
	var mended := true
	for i in v_half:
		mended = mended and (world.roads[i] >> Roads.CONDITION_SHIFT) == Roads.CONDITION_MAX
	var stone_used := towns.stone[v] < 100.0
	towns.stone[v] = 0.0
	for i in v_half:
		world.roads[i] = Roads.Kind.STONE | (4 << Roads.CONDITION_SHIFT)
	works.add_maint(v, v_half.duplicate())
	at = works.next_tile(world, v)
	for n in 2000:
		if at < 0:
			break
		at = works.work_on(world, v, at, 1.0)
	var left_worn := true
	for i in v_half:
		left_worn = left_worn and (world.roads[i] >> Roads.CONDITION_SHIFT) == 4
	_check(v_half.size() > 2 and mended and stone_used and left_worn,
			"a town's road builders mend its worn roads to its vassal, a stone road's mending taking stone from
			 its stock, and one it has no stone to mend is left (%d tiles)" % v_half.size())

	# The town's year plans the mending of the worn roads to its vassal, covering them.
	works.drop_town(v)
	for i in v_half:
		world.roads[i] = Roads.Kind.STONE | (4 << Roads.CONDITION_SHIFT)
	Roads._plan_upkeep(world, v)
	var upkeep_planned := PackedInt32Array()
	for k in works.count():
		if works.town[k] == v and works.maint[k] == 1:
			upkeep_planned.append_array(works.tiles[k])
	var covers := true
	for i in v_half:
		covers = covers and upkeep_planned.has(i)
	_check(v_half.size() > 2 and not upkeep_planned.is_empty() and covers,
			"a town plans the mending of the worn roads to its vassal (%d tiles)" % upkeep_planned.size())

	# Roads, the looks they bear, towns' rings and roads being built load back exactly.
	world.name = "Roads"
	var saved := WorldSaves.save(world) == OK
	var back := WorldSaves.load_world(world.save_id) if saved else null
	_check(back != null and back.roads == world.roads and back.road_looks == world.road_looks
			and back.towns.radius == towns.radius
			and back.road_works.town == works.town and back.road_works.tiles == works.tiles
			and back.road_works.next == works.next and back.road_works.maint == works.maint and works.count() > 0,
			"roads, the looks they bear, towns' rings and roads being built load back exactly")

	# So do bridges, and the kind of bridge a road being built makes.
	var deep := world.terrain.find(WorldData.Terrain.DEEP_WATER)
	world.bridges[deep] = Bridges.Kind.STONE
	world.roads[deep] = Roads.Kind.DIRT | (Roads.CONDITION_MAX << Roads.CONDITION_SHIFT)
	works.add(v, PackedInt32Array([deep]), Roads.Kind.DIRT, false, Bridges.Kind.HYBRID)
	saved = WorldSaves.save(world) == OK
	back = WorldSaves.load_world(world.save_id) if saved else null
	var bridges_back := back != null and back.bridges == world.bridges and back.road_works.bridge == works.bridge
	world.bridges[deep] = 0
	world.roads[deep] = 0
	works._remove(works.count() - 1)
	_check(bridges_back and works.bridge.size() == works.town.size(),
			"bridges, and the bridges roads being built make, load back exactly")
	_check(WorldChecks.problems(world).is_empty(), "the bookkeeping holds with roads and grown towns (%s)" % [
			"; ".join(WorldChecks.problems(world))])
	if saved:
		WorldSaves.delete(world.save_id)
	_check_walks_alike(world, 30, "people about towns with streets and roads, and travellers,")


## Names (Names, Language): a tongue's sound changes come from its seed, never repeat or undo
## one another, and leave words that can be said; and a word made at a stage is the word made
## in the first sounds put through each change since. A kingdom takes a land name in its
## people's tongue, one no other realm has had; a house is named after its founder, as its
## people name houses. At a change, the people's names for itself and its tongue, its towns
## (unless another town has the new name), its standing realms and its houses change with it,
## and the annals tell of it; nothing of other peoples' changes, nor fallen realms, nor a
## town's favoured trade; and those born after are named as the tongue is now. A people's
## tongue changes sooner the more its ways move. The tongues, the houses' peoples and the
## names load back exactly; and a save from before names has tongues as they first were, and
## houses of the old kind.
func _check_names() -> void:
	var a := Language.new(4242)
	var b := Language.new(4242)
	var same := true
	var fresh := true
	var changes: Array = []
	for k in 30:
		var sound := a.change(k)
		same = same and sound == b.change(k)
		if sound[1] != sound[2]:  # Not a change that changes nothing (when none is left to make).
			for done: Array in changes:
				fresh = fresh and done != sound and not (not String(sound[1]).is_empty() and not String(sound[2]).is_empty()
						and done[1] == sound[2] and done[2] == sound[1])
			changes.append(sound)
	var lasting := PackedStringArray()
	for k in 20:
		lasting.append(a.place_name(k * 13 + 5))
	var first_words := lasting.duplicate()
	var stages_agree := true
	var sayable := true
	for stage in 30:
		for k in lasting.size():
			lasting[k] = Language.changed(lasting[k], a.change(stage))
		a.set_stage(stage + 1)
		for k in lasting.size():
			var word := lasting[k]
			stages_agree = stages_agree and a.place_name(k * 13 + 5) == word
			sayable = sayable and word.length() >= Language.MIN_LETTERS and word[0] == word[0].to_upper() \
					and Language._syllables(Language._sounds(word)) > 0
	b.set_stage(30)
	_check(same and fresh and changes.size() >= 2 and stages_agree and sayable and a.people_name == b.people_name
			and a.tongue_name == b.tongue_name and a.person_name(77) == b.person_name(77)
			and a.person_name(77) == Language.new(4242).evolve(Language.new(4242).person_name(77), 0, 30),
			"a tongue's sound changes come from its seed, never repeat or undo one another, and leave words that can be said; a word made now is the first word put through each change (%s, then %s: %s became %s)"
			% [Language.describe(changes[0]), Language.describe(changes[1]), first_words[0], lasting[0]])

	var world := WorldGenerator.generate(_settings(1234))
	WorldSimulation.prepare(world)
	var towns := world.towns
	var cultures := world.cultures
	var history := world.history
	var people := world.people
	var day := world.day
	var bands := _live_bands(world)
	var t := bands[0]
	var p := towns.culture[t]
	var kin := -1  # Another town of the same people, and one of another people.
	var other := -1
	for o in bands:
		if o != t and towns.culture[o] == p and kin < 0:
			kin = o
		elif towns.culture[o] != p and other < 0:
			other = o
	var language := cultures.language(p)

	# A kingdom takes a land name in its people's tongue; another of the same people, one no
	# realm has had.
	towns.kingdom_since[t] = day
	var r := history.begin(world, t, day)
	history.proclaimed(world, t, day)
	var land := history.realm_name[r]
	towns.kingdom_since[kin] = day
	var r2 := history.begin(world, kin, day)
	history.proclaimed(world, kin, day)
	_check(kin >= 0 and other >= 0 and land in [language.people_land(), language.town_land(towns.town_name[t])]
			and history.realm_name[r2] != land and history.realm_name[r2] != towns.town_name[kin]
			and history.name_of(r) == "the Kingdom of " + land and Realms.realm_name(world, t) == history.name_of(r),
			"a kingdom takes a land name in its people's tongue (%s), and another kingdom of theirs one no realm has had (%s)"
			% [history.name_of(r), history.name_of(r2)])
	towns.kingdom_since[kin] = -1
	history.fall(world, kin, day, "broke apart")

	# A house is named after its founder, as its people name houses.
	var founder := -1
	for i in people.members(t):
		if not people.is_child(i, day) and people.house[i] < 0:
			founder = i
			break
	var h := Leaders._found_house(world, t, founder) if founder >= 0 else -1
	var word := language.house_word(people.names[founder]) if founder >= 0 else ""
	var called := ("the house of " + word) if language.houses_of() else ("the " + Names.plural(word))
	_check(h >= 0 and world.houses[h] == word and world.house_culture.size() == world.houses.size()
			and world.house_culture[h] == p and Leaders.house_name(world, h) == called
			and (word == people.names[founder]) == language.houses_of(),
			"a house is named after its founder, %s, as their people name houses: %s" % [people.names[founder], called])

	# At each change, the people's names, its towns, its standing realm and its houses change
	# with its tongue, and the annals tell of it; nothing else does.
	var favoured := Artisans.favoured(towns, t)
	var renamed := 0
	var shifted := true
	var told := true
	var example := ""
	for n in 8:
		var stage := cultures.stages[p]
		var sound := cultures.language(p).change(stage)
		var was_towns := towns.town_name.duplicate()
		var was_houses := world.houses.duplicate()
		var was_realms := history.realm_name.duplicate()
		var was_people := cultures.people_name(p)
		var was_tongue := cultures.tongue_name(p)
		var was_other := cultures.people_name(towns.culture[other])
		var entries := world.annals.size()
		Names.shift(world, p, day)
		var any := false
		for o in towns.culture.size():
			if towns.culture[o] < 0:
				continue
			var now := Language.changed(was_towns[o], sound)
			if towns.culture[o] != p:
				shifted = shifted and towns.town_name[o] == was_towns[o]
			elif towns.town_name[o] == now and now != was_towns[o]:
				any = true
				renamed += 1
				if example.is_empty():
					example = "%s became %s" % [was_towns[o], now]
			else:
				shifted = shifted and towns.town_name[o] == was_towns[o] and (now == was_towns[o] or now in was_towns
						or now in towns.town_name)
		for k in world.houses.size():
			shifted = shifted and world.houses[k] == (Language.changed(was_houses[k], sound) if world.house_culture[k] == p
					else was_houses[k])
		shifted = shifted and history.realm_name[r] == Language.changed(was_realms[r], sound)
		shifted = shifted and history.realm_name[r2] == was_realms[r2]
		shifted = shifted and cultures.stages[p] == stage + 1
		shifted = shifted and cultures.people_name(p) == Language.changed(was_people, sound)
		shifted = shifted and cultures.tongue_name(p) == Language.changed(was_tongue, sound)
		shifted = shifted and cultures.people_name(towns.culture[other]) == was_other
		any = any or cultures.people_name(p) != was_people or cultures.tongue_name(p) != was_tongue \
				or history.realm_name[r] != was_realms[r] or world.houses[h] != was_houses[h]  # It rules a town.
		var tells := world.annals.size() > entries
		told = told and tells == any and (not tells or (world.annals.size() == entries + 1
				and world.annals.kinds[entries] == Chronicle.Kind.TONGUE
				and world.annals.texts[entries].begins_with("The tongue of the %s changed, as %s: " % [was_people,
						Language.describe(sound)])))
	var stage_now := cultures.stages[p]
	var first := Language.new(cultures.seeds[p])
	var newborn := people.names[people.add(world, t, towns.home[t], day, true, 9400)]
	_check(shifted and told and renamed > 0 and stage_now == 8 and Artisans.favoured(towns, t) == favoured
			and newborn == first.evolve(first.person_name(9400), 0, stage_now)
			and Names.describe(world, p) == "Tongue: %s (8 sound changes since the world began)" % cultures.tongue_name(p),
			"at a change, the people's names, their towns, standing realms and houses change with their tongue, and the annals tell of it; other peoples' names, fallen realms and favoured trades don't; the newborn are named as the tongue is now (%d towns renamed: %s; the %s speak %s)"
			% [renamed, example, cultures.people_name(p), cultures.tongue_name(p)])

	# A people whose ways moved changes its tongue sooner than one whose ways stood still.
	var q := towns.culture[other]
	var moved := PackedFloat32Array()
	moved.resize(cultures.count())
	moved.fill(0.0)
	moved[p] = 0.1
	var counts := PackedInt32Array()
	counts.resize(cultures.count())
	counts.fill(0)
	counts[p] = 1
	counts[q] = 1
	cultures.change[p] = 0.99 - Names.CHANGE_BASE
	cultures.change[q] = 0.99 - Names.CHANGE_BASE
	var stage_q := cultures.stages[q]
	Names.yearly(world, moved, counts, day)
	_check(cultures.stages[p] == stage_now + 1 and cultures.stages[q] == stage_q
			and is_equal_approx(cultures.change[q], 0.99) and cultures.change[p] < 0.1,
			"a people whose ways moved changes its tongue sooner than one whose ways stood still")

	world.name = "Names"
	var saved := WorldSaves.save(world) == OK
	var back := WorldSaves.load_world(world.save_id) if saved else null
	var older_ok := false
	if saved:
		var reader := FileAccess.open_compressed(WorldSaves._path(world.save_id), FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
		var parts := [reader.get_var(), reader.get_var(), reader.get_var(), reader.get_var()]
		reader.close()
		parts[0].version = 25
		parts[3].erase("tongues")
		parts[3].erase("house_culture")
		var writer := FileAccess.open_compressed(WorldSaves._path("version-25"), FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
		for part: Variant in parts:
			writer.store_var(part)
		writer.close()
		var older := WorldSaves.load_world("version-25")
		if older != null:
			older_ok = older.house_culture.size() == older.houses.size() and older.cultures.stages.size() == cultures.count()
			for k in older.houses.size():
				older_ok = older_ok and older.house_culture[k] == -1 \
						and Names.house_name(older, k) == "the house of " + older.houses[k]
			for k in cultures.count():
				older_ok = older_ok and older.cultures.stages[k] == 0 \
						and older.cultures.people_name(k) == Language.new(cultures.seeds[k]).people_name
		WorldSaves.delete("version-25")
		WorldSaves.delete(world.save_id)
	_check(back != null and back.cultures.stages == cultures.stages and back.cultures.change == cultures.change
			and back.house_culture == world.house_culture and back.houses == world.houses
			and back.towns.town_name == towns.town_name and back.history.realm_name == history.realm_name
			and back.cultures.people_name(p) == cultures.people_name(p) and older_ok,
			"tongues, houses' peoples and names load back exactly; a save from before names has tongues as they first were, and houses named the old way")


## The native core (Native), where it's built, does what the GDScript does: the same rolls,
## the same paths.
func _check_native() -> void:
	var core := Native.core()
	if core == null:
		print("  (the native core isn't built here, or is turned off: the GDScript does all the work)")
		return
	var world := WorldGenerator.generate(_settings(1234))
	var rolls_alike := true
	for n in 2000:
		var person := (n * 7919) % 30011
		var day := n * 37
		var what := n % 7
		for seed_value: int in [world.world_seed, -1, 9_000_000_000_000_000_000, -(n * 1_000_003)]:
			world.world_seed = seed_value
			rolls_alike = rolls_alike and core.call(&"roll", person, day, what, seed_value) == Towns._roll(world, person, day, what)
	_check(rolls_alike, "the native core rolls as Towns._roll does, from %s" % core.call(&"version"))
	var paths_alike := 0
	var tiles := world.terrain.size()
	# A block of huts across open ground, to be gone round, or into.
	var block := PackedInt32Array()
	var middle := world.towns.home[_live_bands(world)[0]]
	for i in Towns._tiles_within(world, middle, 6):
		if PathFinder.distance(world, middle, i) >= 3 and world.structure[i] == WorldData.Structure.NONE \
				and (i * 7) % 3 != 0:
			world.structure[i] = WorldData.Structure.HUT
			block.append(i)
	for n in 400:
		var from := (n * 104729) % tiles
		var to := (from + (n * 7907) % 600 - 300 + tiles) % tiles
		if n >= 300:
			from = middle
			to = block[(n * 13) % block.size()] if n % 2 == 0 else (middle + (n * 7907) % 40 * world.size.x + n % 20) % tiles
		var access := Humans.BOAT_ACCESS if n % 3 == 0 else Humans.ACCESS
		var budget := People.PARTY_PATH_BUDGET if n % 2 == 0 else People.PATH_BUDGET
		var by_script := PathFinder.find(world, world.neighbour_table, from, to, access, budget)
		var by_core: PackedInt32Array = core.call(&"find_path", world.terrain, world.structure, world.neighbour_table,
				world.size.x, from, to, access, budget, world.bridges)
		paths_alike += 1 if by_script == by_core else 0
	for i in block:
		world.structure[i] = WorldData.Structure.NONE
	_check(paths_alike == 400, "the native core finds the same paths as PathFinder.find, going round buildings (%d of 400 alike)" % paths_alike)

	# Where a town sends someone for food, from a few places looked at: on many days, for
	# every town, many people, with a canoe or without, against better places found already.
	var towns := world.towns
	WorldSimulation.advance_days(world, 40)
	var looks := 0
	var found := 0
	var looks_alike := 0
	for d in 10:
		for t in towns.culture.size():
			if towns.culture[t] < 0:
				continue
			for n in 20:
				var person := n * 37 + t * 5
				var best_score: float = [1.0, 3.0, 10.0, 0.0][n % 4]
				towns._core = null
				var by_script := towns._look_for_food(world, t, person, world.day, towns.home[t], best_score, n % 2 == 0)
				towns._core = core
				var by_core: Vector2i = towns._look_for_food(world, t, person, world.day, towns.home[t], best_score, n % 2 == 0)
				looks += 1
				found += 1 if by_script.x >= 0 else 0
				looks_alike += 1 if by_script == by_core else 0
		WorldSimulation.advance_day(world)
	_check(looks > 0 and found > 0 and looks_alike == looks,
			"the native core looks for food for those asking for work as the GDScript does (%d of %d alike, %d finding some)" % [
			looks_alike, looks, found])


## Checks the native core (where it's built) walks people just as the GDScript does (see
## People._walk_all), for `days` days: each day it takes the first pass both ways, from the
## same start, then the day itself.
func _check_walks_alike(world: WorldData, days: int, who: String) -> void:
	var people := world.people
	var core: Object = people._core
	if core == null:
		if Native.available():
			_check(false, "the people of a world walk by the native core, where it's built")
		return
	var different := PackedStringArray()
	var walked := 0
	for d in days:
		var day := world.day
		var first := day % Humans.TURN_DAYS
		var turns := maxi(ceili(float(people.town.size() - first) / Humans.TURN_DAYS), 0)
		var start := _walk_state(people)
		people._core = null
		var by_script := people._walk_all(world, day, first, 0, turns)
		var after_script := _walk_state(people)
		_set_walk_state(people, start)
		people._core = core
		var by_core := people._walk_all(world, day, first, 0, turns)
		var after_core := _walk_state(people)
		_set_walk_state(people, start)
		walked += turns - by_script.size()
		if by_script != by_core:
			different.append("day %d: who decides" % day)
		for key: String in after_script:
			if not _alike(after_script[key], after_core[key]):
				different.append("day %d: %s" % [day, key])
		WorldSimulation.advance_day(world)
	_check(different.is_empty() and walked > 0, "the native core walks %s just as the GDScript does (%d turns in %d days%s)" % [
			who, walked, days, "" if different.is_empty() else ": " + ", ".join(different.slice(0, 4))])


const _WALK_ARRAYS: Array[String] = ["task", "target", "tile", "last_tile", "step_day", "pose", "facing_left", "busy",
		"_tile_first", "_tile_next", "changed"]


func _walk_state(people: People) -> Dictionary:
	var state := {}
	for key in _WALK_ARRAYS:
		state[key] = people.get(key).duplicate()
	state["_paths"] = people._paths.duplicate(true)
	state["_routes"] = people._routes.duplicate(true)
	return state


func _set_walk_state(people: People, state: Dictionary) -> void:
	for key in _WALK_ARRAYS:
		people.set(key, state[key].duplicate())
	people._paths = state["_paths"].duplicate(true)
	people._routes = state["_routes"].duplicate(true)


## Whether two values are alike, dictionaries by their keys and values whatever their order.
func _alike(a: Variant, b: Variant) -> bool:
	if a is Dictionary and b is Dictionary:
		if a.size() != b.size():
			return false
		for key: Variant in a:
			if not b.has(key) or a[key] != b[key]:
				return false
		return true
	return a == b


## Phase 8c: work, leisure and unrest, on a Small world. Grown-ups who find no work while
## their town's stores aren't full are out of work; with full stores they're at leisure.
## Want of work stirs unrest, which an inn's cheer (and a festival's, and ale's) eases, and
## which wears down legitimacy; a restless town loses its out-of-work to a town with work,
## and one past the edge riots, and may overthrow its leader. A village that knows inns
## builds one by a street, takes people on to work it, and lodges travellers there; and it
## all loads back.
func _check_leisure() -> void:
	_check(Knowledge.NEEDS[Knowledge.Tech.BREWING] == (1 << Knowledge.Tech.FIELDS | 1 << Knowledge.Tech.POTTERY)
			and Knowledge.NEEDS[Knowledge.Tech.INNS] == (1 << Knowledge.Tech.BREWING | 1 << Knowledge.Tech.ROADS
			| 1 << Knowledge.Tech.KINGSHIP), "brewing ale comes with plots and pottery, and inns with brewing, roads and kings")
	var world := WorldGenerator.generate(_settings(1234))
	WorldSimulation.prepare(world)
	var towns := world.towns
	var people := world.people
	var day := world.day
	var v := _live_bands(world)[0]
	var home := towns.home[v]
	# A village of 80, with 15 days of food each: not hungry, but its stores far from full,
	# and too little to build with. The land round it is stripped bare.
	towns.settled[v] = 2
	towns.known[v] |= 1 << Knowledge.Tech.HUTS
	_add_men(world, v, 80 - towns.size[v], 3000)
	towns.food[v] = 15.0 * towns.size[v]
	towns.wood[v] = 1000.0
	_strip(world, v)
	var grown := PackedInt32Array()
	for i in people.members(v):
		if not people.is_child(i, day):
			grown.append(i)
	var idle := 0
	for i in grown:
		idle += 1 if towns.find_work(world, v, i, day).x == Towns.Job.NONE else 0
	var asked := towns.asks[v]
	Unrest.monthly(world, v, day)
	_check(asked == grown.size() and idle > grown.size() / 2 and towns.out_of_work[v] > 0.5 and towns.unrest[v] > 15.0
			and towns.asks[v] == 0,
			"with the land bare and its stores not full, a town's grown-ups find no work, and grow restless (%d of %d out of work, unrest %d%%)" % [
			idle, grown.size(), roundi(towns.unrest[v])])
	towns.food[v] = Humans.FULL_STORES * towns.size[v] + 100.0
	for i in grown:
		towns.find_work(world, v, i, day)
	Unrest.monthly(world, v, day)
	_check(towns.out_of_work[v] == 0.0, "with its stores full, those with nothing to do are at their leisure, not out of work")

	# An inn by its street (and ale, and lately a festival) cheers a town, so the same want of
	# work stirs less unrest; it takes people on each day, brewing their ale from the stores.
	towns.food[v] = 15.0 * towns.size[v]
	towns.known[v] |= 1 << Knowledge.Tech.FIELDS | 1 << Knowledge.Tech.POTTERY | 1 << Knowledge.Tech.BREWING \
			| 1 << Knowledge.Tech.ROADS | 1 << Knowledge.Tech.INNS
	var street := home
	for k in towns.radius[v] + 1:
		world.roads[street] = Roads.Kind.DIRT | (Roads.CONDITION_MAX << Roads.CONDITION_SHIFT)
		street = world.neighbour_table[street * 6]
	var spot := towns._building_spot(world, v, WorldData.Structure.INN)
	var by_street := false
	for next in Towns._around(world, spot):
		by_street = by_street or world.roads[next] & Roads.KIND != 0
	var k := towns.site_tile.size()
	towns.site_tile.append(spot)
	towns.site_town.append(v)
	towns.site_kind.append(WorldData.Structure.INN)
	towns.site_work.append(0.0)
	towns.site_repair.append(0)
	towns._finish_building(world, k, day)
	_check(towns.inns_wanted(v) == 1 and by_street and world.structure[spot] == WorldData.Structure.INN
			and towns.inn_count(v) == 1 and towns.lodging(v, false) == spot and towns.lodging(v, true) == home
			and _told(world, Chronicle.Kind.BUILT, v, "first inn"),
			"a village of 60 or more that knows inns wants one, and builds it by a street")
	var food_before := towns.food[v]
	var at_inn := 0
	for i in grown:
		at_inn += 1 if towns.find_work(world, v, i, day + 1) == Vector2i(Towns.Job.INN, spot) else 0
	_check(at_inn == ceili(towns.size[v] / Humans.INN_STAFF) and is_equal_approx(food_before - towns.food[v], at_inn * Humans.INN_ALE),
			"the inn takes on one of its people to work there for every %d a day, brewing their ale from the stores (%d)" % [
			roundi(Humans.INN_STAFF), at_inn])
	var outcomes := []
	for open: bool in [false, true]:
		towns.unrest[v] = 40.0
		towns.asks[v] = 100
		towns.idle_asks[v] = 50
		towns.inn_shifts[v] = 30 if open else 0
		Unrest.monthly(world, v, day)
		outcomes.append(Vector2(towns.cheer[v], towns.unrest[v]))
	towns.feasted[v] = day
	var feasting := Unrest.cheer_of(world, v, day)
	_check(outcomes[1].x >= outcomes[0].x + 30.0 and outcomes[1].y < outcomes[0].y and outcomes[0].x > Unrest.FIRESIDE_CHEER
			and feasting >= outcomes[0].x + Unrest.FESTIVAL_CHEER,
			"an open inn cheers a town, as do ale and a festival, so the same want of work stirs less unrest (cheer %d against %d, unrest %d%% against %d%%)" % [
			roundi(outcomes[1].x), roundi(outcomes[0].x), roundi(outcomes[1].y), roundi(outcomes[0].y)])

	# Unrest wears down legitimacy.
	Leaders.monthly(world, v, day)
	towns.unrest[v] = 0.0
	towns.legitimacy[v] = 60.0
	Leaders._drift(world, v, day)
	var calm := towns.legitimacy[v]
	towns.unrest[v] = 100.0
	towns.legitimacy[v] = 60.0
	Leaders._drift(world, v, day)
	_check(towns.legitimacy[v] < calm - 5.0, "unrest wears down legitimacy (%d against %d)" % [roundi(towns.legitimacy[v]),
			roundi(calm)])

	# A restless town's out-of-work leave for the nearest town of their people with work,
	# and travellers there lodge at its inn.
	var o := _nearest_band(world, v, PackedInt32Array([v]))
	towns.culture[o] = towns.culture[v]
	towns.settled[o] = 1
	towns.out_of_work[o] = 0.0
	towns.unrest[o] = 0.0
	towns.unrest[v] = 70.0
	towns.asks[v] = 100
	towns.idle_asks[v] = 60
	var sizes := Vector2i(towns.size[v], towns.size[o])
	Unrest.monthly(world, v, day)
	var moving := 0
	for i in people.members(o):
		moving += 1 if people.task[i] == People.Task.MOVE and people.target[i] == towns.home[o] else 0
	_check(towns.size[v] < sizes.x and towns.size[o] - sizes.y == moving and moving > 0
			and _told(world, Chronicle.Kind.UNREST, v, "For want of work"),
			"a restless town's out-of-work leave for the nearest town of their people with work (%d left, %d away)" % [
			moving, PathFinder.distance(world, home, towns.home[o])])
	var trader := people.members(o)[0]
	world.parties.launch(world, o, v, Parties.Kind.TRADE, PackedInt32Array([trader]), Diplomacy.Goods.FOOD, 1.0, day)
	_check(people.target[trader] == spot, "traders from another town lodge at its inn")

	# Past the edge, riots: the stores looted, a hut burned, some killed, and a leader whose
	# rule is weak overthrown; another takes over.
	for i in Towns._tiles_within(world, home, 1):
		if i != home and Towns._open(world, i) and world.structure[i] == WorldData.Structure.NONE:
			world.structure[i] = WorldData.Structure.HUT
	towns._count_buildings(world, v)
	var leader := towns.leader[v]
	var before := Vector2(towns.food[v], towns.size[v])
	towns.legitimacy[v] = 20.0
	towns.unrest[v] = 90.0
	Unrest._riot(world, v, day)
	Leaders.monthly(world, v, day)
	_check(towns.food[v] < before.x and towns.size[v] < before.y and towns.unrest[v] <= 60.0 and towns.leader[v] >= 0
			and towns.leader[v] != leader and people.town[leader] == v and _told(world, Chronicle.Kind.RIOT, v, "was burned")
			and _told(world, Chronicle.Kind.RIOT, v, "was overthrown"),
			"a town past the edge riots: its stores looted, a hut burned, some killed, and its leader overthrown for another")
	var riots := 0
	for month in 24:
		towns.unrest[v] = 95.0
		towns.asks[v] = 100
		towns.idle_asks[v] = 70
		var told := world.chronicle.size()
		Unrest.monthly(world, v, day + 30 * (month + 1))
		for entry in range(told, world.chronicle.size()):
			riots += 1 if world.chronicle.kinds[entry] == Chronicle.Kind.RIOT else 0
	_check(riots > 0 and riots < 20, "and riots come of themselves, now and then, while it stays so restless (%d in 24 months)" % riots)

	# It all loads back, and the bookkeeping holds.
	world.name = "Leisure"
	var saved := WorldSaves.save(world) == OK
	var back := WorldSaves.load_world(world.save_id) if saved else null
	_check(back != null and back.towns.unrest == towns.unrest and back.towns.cheer == towns.cheer
			and back.towns.out_of_work == towns.out_of_work and back.towns.feasted == towns.feasted
			and back.towns.asks == towns.asks and back.towns.inn_shifts == towns.inn_shifts
			and back.structure[spot] == WorldData.Structure.INN, "unrest, cheer, work and inns load back exactly")
	_check(WorldChecks.problems(world).is_empty(), "the bookkeeping holds with work, leisure and unrest (%s)" % [
			"; ".join(WorldChecks.problems(world))])
	if saved:
		WorldSaves.delete(world.save_id)


## Phase 8d: forestry and the living land. Soil under woods grows richer over the years,
## and under meadows less so; fields resting beside woods recover sooner; meadows bloom
## more beside woods and flowers; the wildlife the land supports grows with its woods; and a
## village that knows forestry plants woods beyond its fields where it has too few.
func _check_forestry() -> void:
	_check(Knowledge.NEEDS[Knowledge.Tech.FORESTRY] == (1 << Knowledge.Tech.AXES | 1 << Knowledge.Tech.FIELDS
			| 1 << Knowledge.Tech.IRON), "forestry comes with axes, plots and iron")

	# Twenty years on worn soil (0.3, where it was 0.5): the left half woods, the right half
	# meadow.
	var plot := _plot(WorldData.Vegetation.GRASS, 0.5, Vector2i(24, 8))
	plot.fertility.fill(0.3)
	for y in 8:
		for x in 12:
			var i := plot.index_of(Vector2i(x, y))
			plot.vegetation[i] = WorldData.Vegetation.TREES
			plot.plant_age[i] = 30
	WorldSimulation.prepare(plot)
	WorldSimulation.advance_days(plot, 20 * WorldData.DAYS_PER_YEAR)
	var soil := Vector2()
	for y in 8:
		for x in 4:
			soil += Vector2(plot.fertility[plot.index_of(Vector2i(x, y))], plot.fertility[plot.index_of(Vector2i(23 - x, y))]) / 32.0
	_check(soil.x > 0.42 and soil.x <= 0.7 and soil.y > 0.33 and soil.y < soil.x,
			"worn soil grows richer under woods over twenty years, and under meadows less so (%.2f and %.2f, from 0.30)" % [
			soil.x, soil.y])

	# A field resting beside woods recovers sooner than one among fields.
	var fields := _plot(WorldData.Vegetation.NONE, 0.5, Vector2i(12, 6))
	fields.terrain.fill(WorldData.Terrain.FARMLAND)
	fields.ensure_neighbour_table()
	var wooded := fields.index_of(Vector2i(3, 3))
	var open := fields.index_of(Vector2i(9, 3))
	for next in fields.neighbours(wooded):
		fields.terrain[next] = WorldData.Terrain.GRASS
		fields.vegetation[next] = WorldData.Vegetation.TREES
		fields.plant_age[next] = 30
	for i: int in [wooded, open]:
		fields.fertility[i] = 0.2
	for month in 12:
		for i: int in [wooded, open]:
			WorldSimulation._visit_seasonal_tile(fields, i, month)
	_check(fields.fertility[wooded] > fields.fertility[open] + 0.02 and fields.fertility[open] > 0.2,
			"a field resting beside woods recovers sooner than one among fields (%.2f against %.2f in a year, from 0.20)" % [
			fields.fertility[wooded], fields.fertility[open]])

	# Tall grass blooms more readily beside woods, and beside flowers.
	var meadow := _plot(WorldData.Vegetation.TALL_GRASS, 0.8, Vector2i(12, 6))
	var edge := meadow.index_of(Vector2i(3, 3))
	var blooming := meadow.index_of(Vector2i(8, 3))
	for next in meadow.neighbours(edge):
		meadow.vegetation[next] = WorldData.Vegetation.TREES
	for next in meadow.neighbours(blooming):
		meadow.vegetation[next] = WorldData.Vegetation.FLOWERS
	var factors := Vector3(WorldSimulation._bloom_factor(meadow, edge), WorldSimulation._bloom_factor(meadow, blooming),
			WorldSimulation._bloom_factor(meadow, meadow.index_of(Vector2i(10, 0))))
	_check(factors.x == 1.0 + WorldSimulation.FOREST_BLOOM and factors.y == 1.0 + WorldSimulation.MEADOW_BLOOM
			and factors.z == 1.0, "tall grass blooms %dx as often beside woods, %dx beside flowers" % [
			roundi(factors.x), roundi(factors.y)])

	# The wildlife the land supports grows with its woods, less with meadows, and falls as
	# they're cleared for fields.
	var world := WorldGenerator.generate(_settings(1234))
	var wildlife := world.wildlife
	var deer := [wildlife.supported[Species.Kind.DEER]]
	var changed := 0
	for i in world.terrain.size():
		if changed < 5000 and world.vegetation[i] == WorldData.Vegetation.GRASS:
			world.vegetation[i] = WorldData.Vegetation.TREES
			changed += 1
	wildlife.count_support(world)
	deer.append(wildlife.supported[Species.Kind.DEER])
	changed = 0
	for i in world.terrain.size():
		if changed < 10000 and world.vegetation[i] == WorldData.Vegetation.TREES:
			world.vegetation[i] = WorldData.Vegetation.NONE
			changed += 1
	wildlife.count_support(world)
	deer.append(wildlife.supported[Species.Kind.DEER])
	_check(deer[1] > deer[0] and deer[2] < deer[0], "the deer the land supports grow with its woods, and fall as they're cleared (%d, %d, %d)" % deer)

	# A village that knows forestry, with no woods within reach, plants them in winter beyond
	# where its fields will ever reach; the saplings take; and the panel says so.
	world = WorldGenerator.generate(_settings(1234))
	WorldSimulation.prepare(world)
	WorldSimulation.advance_days(world, Humans.PLANTING_MONTHS[0] * WorldData.DAYS_PER_MONTH)
	var towns := world.towns
	var people := world.people
	var v := _live_bands(world)[0]
	towns.settled[v] = 2
	towns.known[v] |= 1 << Knowledge.Tech.HUTS | 1 << Knowledge.Tech.AXES | 1 << Knowledge.Tech.FIELDS \
			| 1 << Knowledge.Tech.ROADS | 1 << Knowledge.Tech.FORESTRY
	for i in Towns._tiles_within(world, towns.home[v], Humans.WOOD_RANGE):
		if Plants.IS_TREE[world.vegetation[i]] == 1:
			world.vegetation[i] = WorldData.Vegetation.GRASS
			world.wood[i] = 0.0
	towns._find_places(world, v)
	var spots_ok := not towns._plant_spots[v].is_empty()
	for spot in towns._plant_spots[v]:
		spots_ok = spots_ok and PathFinder.distance(world, towns.home[v], spot) > Towns.FIELD_LINE \
				and WorldSimulation.can_plant(world, spot)
		for o in _live_bands(world):
			spots_ok = spots_ok and (o == v or PathFinder.distance(world, towns.home[o], spot) > Towns.FIELD_LINE)
	var text := towns.woods_text(v)
	var planted := 0
	var started := world.day
	for d in 40:
		WorldSimulation.advance_days(world, 1)
		world.changed_tiles.clear()
	for i in Towns._tiles_within(world, towns.home[v], Humans.WOOD_RANGE):
		if Plants.IS_TREE[world.vegetation[i]] == 1 and world.plant_age[i] < 2:
			planted += 1
	_check(towns.woods_wanted(v) == ceili(towns.size[v] * Humans.WOODS_PER_PERSON) and spots_ok and planted > 0
			and text.contains("planting more"),
			"a village that knows forestry and has too few woods plants them in winter, beyond any town's fields (%d tiles in %d days; %s)" % [
			planted, world.day - started, text])
	var sapling := towns._plant_spots[v][towns._plant_spots[v].size() - 1]
	var took := WorldSimulation.plant_trees(world, sapling) and Plants.IS_TREE[world.vegetation[sapling]] == 1 \
			and world.plant_age[sapling] == 0 and not WorldSimulation.can_plant(world, sapling)
	_check(took, "saplings take where they're planted, and grow into woods as wild ones do")


## Phase 8e: the eras. A town moves from the Ancient era to the Classical and the Medieval as
## it learns each one's hallmarks, a share of the way with each, turning from one to the next
## between them; the world's era is its people's on the whole; the chronicle tells of the
## first town into an era, and of most of the world's people living in it; and wars of
## ambition are their rulers' to make, by temperament, from the first chiefs.
func _check_eras() -> void:
	var classical := 0  # The Classical era's hallmarks, all below Knowledge.WORD;
	for tech: int in Eras.HALLMARKS[Eras.Era.CLASSICAL]:
		classical |= 1 << tech
	var medieval := 0  # the Medieval's below it,
	var medieval_more := 0  # and the rest.
	for tech: int in Eras.HALLMARKS[Eras.Era.MEDIEVAL]:
		if tech < Knowledge.WORD:
			medieval |= 1 << tech
		else:
			medieval_more |= Knowledge.bit(tech)
	var one := 1 << Eras.HALLMARKS[Eras.Era.CLASSICAL][0]
	var two := one | 1 << Eras.HALLMARKS[Eras.Era.CLASSICAL][1]
	var turning := 1 << Eras.HALLMARKS[Eras.Era.MEDIEVAL][0] | 1 << Eras.HALLMARKS[Eras.Era.MEDIEVAL][1]
	var names := PackedStringArray([Eras.describe(Eras.score(0)), Eras.describe(Eras.score(one)),
			Eras.describe(Eras.score(two)), Eras.describe(Eras.score(classical)),
			Eras.describe(Eras.score(classical | turning)), Eras.describe(Eras.score(classical | medieval, medieval_more))])
	_check(Eras.score(0) == 0.0 and Eras.score(classical) == 1.0 and Eras.score(classical | medieval, medieval_more) == 2.0
			and medieval_more != 0 and Eras.score(classical | medieval) < 2.0
			and names[0] == "Ancient era" and names[1] == "Ancient era, turning Classical"
			and names[2] == "Ancient era, turning Classical" and names[3] == "Classical era"
			and names[4] == "Classical era, turning Medieval" and names[5] == "Medieval era",
			"a town moves through the eras as it learns their hallmarks, turning from one to the next (%s)" % [
			" → ".join(names)])

	var world := WorldGenerator.generate(_settings(1234))
	WorldSimulation.prepare(world)
	var towns := world.towns
	var bands := _live_bands(world)
	var first := bands[0]
	towns.known[first] |= classical
	Eras.monthly(world, world.day)
	var told_first := _told(world, Chronicle.Kind.ERA, first, "came into the Classical era, the first")
	var most := 0
	var people := 0
	for t in bands:
		people += towns.size[t]
	for t in bands:
		if most * 2 <= people:
			towns.known[t] |= classical
			most += towns.size[t]
	Eras.monthly(world, world.day)
	var told_most := false
	for k in world.chronicle.size():
		told_most = told_most or (world.chronicle.kinds[k] == Chronicle.Kind.ERA
				and world.chronicle.texts[k].contains("most of the world's people"))
	var era_now := Eras.describe(Eras.world_score(world))
	WorldSimulation.prepare(world)
	var told := world.chronicle.size()
	Eras.monthly(world, world.day)
	_check(told_first and told_most and era_now.contains("Classical") and world.chronicle.size() == told,
			"the chronicle tells of the first town into the Classical era, and of most people living in it, once (the world: %s)" % [
			era_now])

	# War is the ruler's to make: a bold chief turns on a weaker neighbour, kin or not, for its
	# land; a cautious chief in the same place doesn't, and nor does a council.
	var outcomes := {}
	for ruler: String in ["bold", "cautious", "council"]:
		world = WorldGenerator.generate(_settings(1234))
		WorldSimulation.prepare(world)
		towns = world.towns
		var a := _live_bands(world)[0]
		var b := _nearest_band(world, a, PackedInt32Array([a]))
		towns.known[a] |= 1 << Knowledge.Tech.COUNCILS | (0 if ruler == "council" else 1 << Knowledge.Tech.CHIEFDOMS)
		_plain_ways(world, a)
		_add_men(world, a, 30, 4000)
		world.relations.meet(a, b, world.day)
		var temper := Leaders.Temper.CAUTIOUS if ruler == "cautious" else Leaders.Temper.BOLD
		for i in world.people.members(a):
			if not world.people.is_child(i, world.day) and Leaders.temper(world, i) == temper:
				Leaders._set_leader(world, a, i, world.day)
				break
		var warred := -1
		for d in 3000:
			Diplomacy._border_war(world, a, world.day + d)
			if world.relations.at_war(a, b):
				warred = d
				break
		outcomes[ruler] = [warred, _told(world, Chronicle.Kind.WAR, a, "the bold chief of %s, went to war" % towns.town_name[a])
				and _told(world, Chronicle.Kind.WAR, a, "for the land between them"),
				roundi(world.relations.affinity(world, a, b, world.day)), towns.culture[a] == towns.culture[b]]
	_check(outcomes.bold[0] >= 0 and outcomes.bold[1] and outcomes.cautious[0] < 0 and outcomes.council[0] < 0,
			"a bold chief goes to war with a weaker neighbour for its land (kin: %s, affinity %d, after %d days), and the chronicle names them; a cautious chief doesn't, nor a council" % [
			outcomes.bold[3], outcomes.bold[2], outcomes.bold[0]])


## Phase 8f: arms of quality. Each town's skill at making each kind of arms sets the quality
## of what it makes; practice (making them, and going out with them) raises it, and neglect
## lets it fade; a town at war makes them faster and cruder; quality makes weapons strike
## harder and more often critically (past armour), and shields and armour guard better; a
## town with fine bows sends archers; masters are told of; splits take their skills; and it
## all loads back.
func _check_arms() -> void:
	var world := WorldGenerator.generate(_settings(1234))
	WorldSimulation.prepare(world)
	var towns := world.towns
	var people := world.people
	var day := world.day
	var bands := _live_bands(world)
	var hunters := bands[0]
	var smiths := bands[1]
	var kinds := Items.Kind.size()
	for t in bands:
		towns.known[t] |= 1 << Knowledge.Tech.SPEARS | 1 << Knowledge.Tech.BOWS
	# Skill sets quality: masters make masterwork, the unpractised crude ones.
	var at_bow := Arms.index_of(Items.Kind.BOW)
	towns.arms_skill[hunters * Arms.KINDS.size() + at_bow] = 0.95
	towns.arms_skill[smiths * Arms.KINDS.size() + at_bow] = 0.25
	for t: int in [hunters, smiths]:
		towns.items[t * kinds + Items.Kind.BOW] = 0
		for n in 4:
			towns.craft_kind[t] = Items.Kind.BOW
			towns.craft_metal[t] = 0
			towns.craft_work[t] = 0.0
			towns.craft(world, t, Items.DAYS[Items.Kind.BOW], day + n)
	var fine := Arms.quality(towns, hunters, Items.Kind.BOW)
	var crude := Arms.quality(towns, smiths, Items.Kind.BOW)
	_check(Arms.grade(fine) == "masterwork" and Arms.grade(crude) == "crude"
			and towns.tools_text(hunters).contains("bows (masterwork)"),
			"skill sets the quality of what a town makes (bows of %.2f from masters, %.2f from the unpractised; %s)" % [
			fine, crude, towns.tools_text(hunters)])

	# Practice raises skill (a hunt with a bow, a sword made), and neglect lets it fade.
	var start := Arms.skill(towns, smiths, Items.Kind.BOW)
	var hunter := -1
	for i in people.members(smiths):
		if hunter < 0 and people.is_man(i, day):
			hunter = i
	towns.items[smiths * kinds + Items.Kind.BOW] = 4
	people.tool[hunter] = towns.lend_tool(smiths, Items.Kind.BOW)
	people.job[hunter] = Towns.Job.HUNT
	people.task[hunter] = People.Task.RETURN
	people._place(world, hunter, towns.home[smiths])
	people._return(world, hunter, smiths, day)
	var after_hunt := Arms.skill(towns, smiths, Items.Kind.BOW)
	for n in 60:
		Arms.practise(world, smiths, Items.Kind.BOW, Arms.USE, day)
	var practised := Arms.skill(towns, smiths, Items.Kind.BOW)
	for month in 120:
		Arms.monthly(world, smiths)
	var neglected := Arms.skill(towns, smiths, Items.Kind.BOW)
	_check(after_hunt > start and practised > start + 0.1 and neglected < practised and neglected >= Arms.FLOOR,
			"practice raises a town's skill (a hunt with a bow: %.3f to %.3f; sixty: %.2f), and ten years' neglect lets it fade (%.2f)" % [
			start, after_hunt, practised, neglected])

	# A town at war makes its arms faster, and cruder.
	var at_spear := Arms.index_of(Items.Kind.SPEAR)
	var times := []
	var made := []
	for war: int in [0, 1]:
		towns.at_war[smiths] = war
		towns.arms_skill[smiths * Arms.KINDS.size() + at_spear] = 0.6
		towns.items[smiths * kinds + Items.Kind.SPEAR] = 20
		towns.arms_quality[smiths * Arms.KINDS.size() + at_spear] = 0.6
		towns.craft_kind[smiths] = Items.Kind.SPEAR
		towns.craft_metal[smiths] = 0
		towns.craft_work[smiths] = 0.0
		var days := 0.0
		while towns.craft_kind[smiths] == Items.Kind.SPEAR and days < 10.0:
			towns.craft(world, smiths, 0.1, day)
			days += 0.1
		times.append(days)
		made.append(Arms.quality(towns, smiths, Items.Kind.SPEAR))
	towns.at_war[smiths] = 0
	_check(times[1] < times[0] * 0.7 and made[1] < made[0],
			"a town at war makes its arms in a hurry: a spear in %.1f days, not %.1f, and cruder" % [times[1], times[0]])

	# Quality in a fight: fine swords strike harder and more often critically, and well-made
	# armour guards better; a town whose bows are finer than its spears sends archers.
	var at_sword := Arms.index_of(Items.Kind.SWORD)
	var at_armour := Arms.index_of(Items.Kind.ARMOUR)
	towns.arms_quality[hunters * Arms.KINDS.size() + at_sword] = 0.95
	towns.arms_quality[smiths * Arms.KINDS.size() + at_sword] = 0.1
	var strikes := Vector2(Arms.weapon_damage(towns, hunters, Items.Kind.SWORD, true),
			Arms.weapon_damage(towns, smiths, Items.Kind.SWORD, true))
	var crits := Vector2(Arms.crit_rate(towns, hunters, Items.Kind.SWORD), Arms.crit_rate(towns, smiths, Items.Kind.SWORD))
	towns.arms_quality[hunters * Arms.KINDS.size() + at_armour] = 0.95
	towns.arms_quality[smiths * Arms.KINDS.size() + at_armour] = 0.1
	var guards := Vector2(Arms.protection(Diplomacy.METAL_ARMOUR_GUARD, 0.95),
			Arms.protection(Diplomacy.METAL_ARMOUR_GUARD, 0.1))
	var past_armour := Vector2(Diplomacy._struck(guards.x, crits.x), Diplomacy._struck(guards.x, crits.y))
	towns.arms_quality[hunters * Arms.KINDS.size() + at_spear] = 0.1
	towns.items[hunters * kinds + Items.Kind.SPEAR] = 4
	towns.items[hunters * kinds + Items.Kind.SWORD] = 0
	towns.metal_items[hunters * kinds + Items.Kind.SWORD] = 0
	towns.in_use[hunters * kinds + Items.Kind.BOW] = 0
	var archer := -1
	for i in people.members(hunters):
		if archer < 0 and people.is_man(i, day) and people.tool[i] == 0:
			archer = i
	people.arm(world, archer, hunters)
	_check(strikes.x > strikes.y * 1.3 and crits.x > crits.y and guards.x < guards.y and past_armour.x > past_armour.y
			and Items.kind_of(people.tool[archer]) == Items.Kind.BOW,
			"fine swords strike harder (%.2f against %.2f) and more often critically (%.0f%% against %.0f%%, past armour), well-made armour guards better, and fine bows make archers" % [
			strikes.x, strikes.y, crits.x * 100.0, crits.y * 100.0])

	# Masters are told of; a split takes its town's skills; and it all loads back.
	for n in 200:
		Arms.practise(world, smiths, Items.Kind.SWORD, Arms.MAKE, day)
	var renowned := _told(world, Chronicle.Kind.MADE, smiths, "swordsmiths of %s" % towns.town_name[smiths])
	_add_men(world, smiths, 30, 5000)
	var split := _split_off(world, smiths)
	var inherited := split >= 0 and Arms.skill(towns, split, Items.Kind.SWORD) == Arms.skill(towns, smiths, Items.Kind.SWORD)
	world.name = "Arms"
	var saved := WorldSaves.save(world) == OK
	var back := WorldSaves.load_world(world.save_id) if saved else null
	_check(renowned and inherited and back != null and back.towns.arms_skill == towns.arms_skill
			and back.towns.arms_quality == towns.arms_quality and back.towns.arms_renown == towns.arms_renown
			and WorldChecks.problems(world).is_empty(),
			"masters are told of far and wide, a town that splits off takes its skills, and it all loads back")
	if saved:
		WorldSaves.delete(world.save_id)


func _check_fuel() -> void:
	var world := WorldGenerator.generate(_settings(1234))
	WorldSimulation.prepare(world)
	var towns := world.towns
	var people := world.people
	var t := _live_bands(world)[0]

	# A hearth for every household; dwellings keep the warmth in, tents none of it.
	var needed := towns._shelters_needed(t)
	var spots := PackedInt32Array()
	for i in Towns._tiles_within(world, towns.home[t], towns.radius[t]):
		if i != towns.home[t]:
			world.structure[i] = WorldData.Structure.NONE
			spots.append(i)
	var warmth := []
	for kinds: Array in [[], [WorldData.Structure.HUT], [WorldData.Structure.STONE_HOUSE],
			[WorldData.Structure.STONE_TIMBER_HOUSE], [WorldData.Structure.HUT, WorldData.Structure.HOUSE]]:
		for k in spots.size():
			world.structure[spots[k]] = WorldData.Structure.NONE if kinds.is_empty() or k >= needed \
					else kinds[k % kinds.size()]
		towns._count_buildings(world, t)
		warmth.append(towns.warmth(t))
	var mixed := (ceili(needed / 2.0) * Humans.HUT_FUEL + floori(needed / 2.0) * Humans.HOUSE_FUEL) / needed
	_check(towns.hearths(t) == ceili(towns.size[t] / float(Humans.HOUSEHOLD)) and spots.size() >= needed
			and warmth[0] == 1.0 and is_equal_approx(warmth[1], Humans.HUT_FUEL)
			and is_equal_approx(warmth[2], Humans.STONE_HOUSE_FUEL) and is_equal_approx(warmth[4], mixed)
			and is_equal_approx(warmth[3], Humans.STONE_TIMBER_HOUSE_FUEL)
			and Humans.STONE_HOUSE_FUEL < Humans.STONE_TIMBER_HOUSE_FUEL and Humans.STONE_TIMBER_HOUSE_FUEL < Humans.HOUSE_FUEL,
			"a town keeps a hearth for every %d people, and huts, houses, stone-and-timber and stone houses keep the warmth in (%s)" % [
			Humans.HOUSEHOLD, ", ".join(warmth.map(func(w: float) -> String: return "%.2f" % w))])

	# Brushwood and dung: more of a band's fuel where trees are scarce, and a village's straw
	# on top; only cooking fires out of winter; out of firewood, the cold bites as wood was
	# of the fuel.
	towns._find_places(world, t)
	var wooded := Vector2(towns._wood_share[t], towns.cold_illness(t))
	var reach := Towns._tiles_within(world, towns.home[t], Humans.WOOD_RANGE)
	var kept_trees := {}
	for i in reach:
		if Plants.IS_TREE[world.vegetation[i]] == 1:
			kept_trees[i] = Vector2(world.vegetation[i], world.wood[i])
			world.vegetation[i] = WorldData.Vegetation.GRASS
	towns._find_places(world, t)
	var bare := Vector2(towns._wood_share[t], towns.cold_illness(t))
	for i: int in kept_trees:
		world.vegetation[i] = int(kept_trees[i].x)
	towns.settled[t] = 2
	towns._find_places(world, t)
	var village := towns._wood_share[t]
	towns.settled[t] = 0
	towns._find_places(world, t)
	_check(wooded.x <= 1.0 - Humans.BRUSH and bare.x < wooded.x and village < wooded.x and bare.y < wooded.y
			and wooded.y <= Humans.COLD_ILLNESS
			and is_equal_approx(towns.fuel_today(world, t, false), towns.winter_fuel(t) * Humans.COOKING)
			and is_equal_approx(Diplomacy._need(world, t, Diplomacy.Goods.WOOD), towns.winter_wood(t)),
			"brushwood and dung are %d%% of a band's fuel among woods, %d%% where trees are scarce, %d%% among woods with a village's straw; out of firewood the cold bites less where wood was less of it" % [
			roundi(100.0 * (1.0 - wooded.x)), roundi(100.0 * (1.0 - bare.x)), roundi(100.0 * (1.0 - village))])

	# A band in rich woods lays in wood to sell; one with little deadwood left fells, if it
	# knows axes; coppiced stumps grow back faster than a thinned stand.
	var rich := towns._deadwood[t] >= Humans.RICH_WOODS * towns.winter_wood(t)
	towns.wood[t] = towns.wood_wanted(t)
	var for_sale := Diplomacy.spare(world, t, Diplomacy.Goods.WOOD)
	for i in towns._trees[t]:
		world.wood[i] = minf(world.wood[i], Humans.STANDING_WOOD * WorldSimulation.wood_capacity(world, i, world.plant_age[i]))
	towns.known[t] &= ~(1 << Knowledge.Tech.AXES)
	towns._find_places(world, t)
	var without_axes := towns.is_felling(t)
	towns.known[t] |= 1 << Knowledge.Tech.AXES
	towns._find_places(world, t)
	var grown := Vector2()
	for i in towns._trees[t]:
		if world.vegetation[i] != WorldData.Vegetation.TREES or world.plant_age[i] < 30 or world.plant_age[i] > 70:
			continue
		var year := world.year()
		world.wood[i] = 0.0
		WorldSimulation._grow_tree(world, i, year)
		if world.plant_age[i] == 0:
			continue  # It died.
		grown.x = world.wood[i] / WorldSimulation.wood_capacity(world, i, world.plant_age[i])  # Its soil, as it grew.
		var thinned := 0.5 * WorldSimulation.wood_capacity(world, i, world.plant_age[i])
		world.wood[i] = thinned
		world.plant_age[i] -= 1
		WorldSimulation._grow_tree(world, i, year)
		grown.y = (world.wood[i] - thinned) / (WorldSimulation.wood_capacity(world, i, world.plant_age[i]) - thinned)
		break
	_check(rich and for_sale > 0.0 and not without_axes and towns.is_felling(t)
			and absf(grown.x - WorldSimulation.WOOD_GROWTH * WorldSimulation.COPPICE_GROWTH) < 0.001
			and absf(grown.y - WorldSimulation.WOOD_GROWTH) < 0.001,
			"a band in rich woods lays in %d logs, %d to sell; with the deadwood gone it fells (with axes); coppice grows back %d%% a year, a thinned stand %d%%" % [
			roundi(towns.wood_wanted(t)), roundi(for_sale), roundi(100.0 * grown.x), roundi(100.0 * grown.y)])

	# Carts: a town with roads and oxen brings home three times the wood a trip; and the
	# panel tells of its fuel.
	var cutter := people.members(t)[0]
	people.job[cutter] = Towns.Job.WOOD
	var on_foot := people._load(world, cutter)
	towns.known[t] |= 1 << Knowledge.Tech.ROADS
	towns._oxen[t] = 1
	var carted := people._load(world, cutter)
	var text := towns.fuel_text(t)
	_check(is_equal_approx(carted, on_foot * Humans.CART) and text.contains("hearths") and text.contains("felling"),
			"a town with roads and oxen carts %d logs home a trip, not %d; the panel: %s" % [roundi(carted), roundi(on_foot), text])
	people.job[cutter] = Towns.Job.NONE

	# Charcoal: learned by those who cut wood, mine and smith, once they work copper. Ore
	# smelted over it gives a bar a load; over a wood fire, for want of it, less, for more wood.
	_check(Knowledge.NEEDS[Knowledge.Tech.CHARCOAL] == (1 << Knowledge.Tech.AXES | 1 << Knowledge.Tech.COPPER)
			and Knowledge.TAUGHT_BY[Knowledge.Tech.CHARCOAL] & (1 << Towns.Job.MINE) != 0,
			"charcoal burning comes with copper working, learned cutting wood, mining and smithing")
	towns.wood[t] = 50.0
	towns.charcoal[t] = 0.0
	var bars := towns.metals[t * 3]
	towns.smelt(t, WorldData.Ore.COPPER, 2.0)
	var over_wood := Vector2(towns.metals[t * 3] - bars, 50.0 - towns.wood[t])
	towns.charcoal[t] = 2.0
	bars = towns.metals[t * 3]
	towns.smelt(t, WorldData.Ore.COPPER, 2.0)
	_check(is_equal_approx(over_wood.x, 2.0 * Humans.WOOD_SMELT) and is_equal_approx(over_wood.y, 2.0 * Humans.SMELT_WOOD)
			and is_equal_approx(towns.metals[t * 3] - bars, 2.0) and towns.charcoal[t] == 0.0,
			"ore smelted over charcoal gives a bar a load; over a wood fire %.1f bars for %d logs" % [over_wood.x, roundi(over_wood.y)])

	# Forging: over charcoal, or over a wood fire, for more wood, and the cruder.
	var smith := Arms.index_of(Items.Kind.SWORD) + t * Arms.KINDS.size()
	var before := Vector2(towns.arms_skill[smith], towns.arms_quality[smith])
	var well := Arms.made(world, t, Items.Kind.SWORD, true, false, 0, false, world.day)
	towns.arms_skill[smith] = before.x
	towns.arms_quality[smith] = before.y
	var crude := Arms.made(world, t, Items.Kind.SWORD, true, false, 0, false, world.day, Humans.FORGE_CRUDER)
	var forging := []
	for fire in 2:
		towns.charcoal[t] = Humans.FORGE_CHARCOAL if fire == 0 else 0.0
		towns.wood[t] = 50.0
		var cruder := towns._forge(t)
		forging.append([cruder, 50.0 - towns.wood[t], towns.charcoal[t]])
	_check(is_equal_approx(well - crude, Humans.FORGE_CRUDER) and forging[0] == [0.0, 0.0, 0.0]
			and forging[1] == [Humans.FORGE_CRUDER, Humans.FORGE_WOOD, 0.0],
			"metal forged over charcoal burns no wood; over a wood fire %d logs, and comes out cruder (a sword %.2f against %.2f)" % [
			roundi(forging[1][1]), crude, well])

	# A town that knows it and works metal sends burners to the woods beyond its fields; a
	# burner builds a clamp, tends it, and brings home the charcoal; the woods are coppiced.
	towns.known[t] |= 1 << Knowledge.Tech.CHARCOAL | 1 << Knowledge.Tech.COPPER | 1 << Knowledge.Tech.FIELDS \
			| 1 << Knowledge.Tech.HUTS
	towns.settled[t] = 2
	towns.charcoal[t] = 0.0
	towns.food[t] = 10.0 * towns.size[t]
	towns._find_places(world, t)
	var site := -1
	var burner := -1
	for i in people.members(t):
		if site >= 0 or not people.is_man(i, world.day):
			continue
		for d in 60:
			var work := towns.find_work(world, t, i, world.day + d)
			if work.x == Towns.Job.CHARCOAL:
				site = work.y
				burner = i
				break
	var beyond := site >= 0 and PathFinder.distance(world, towns.home[t], site) > towns.field_far(t)
	var trip := []
	if site >= 0:
		var stood := world.wood[site]
		people.job[burner] = Towns.Job.CHARCOAL
		people._place(world, burner, site)
		people.task[burner] = People.Task.WORK
		people.busy[burner] = 0
		people._work(world, burner, t, world.day)
		trip.append(world.structure[site] == WorldData.Structure.CLAMP and stood - world.wood[site] >= Humans.CLAMP_WOOD - 0.01)
		for turn in Humans.CLAMP_TURNS:
			people._work(world, burner, t, world.day)
		trip.append(world.structure[site] == WorldData.Structure.NONE and people.task[burner] == People.Task.RETURN
				and is_equal_approx(people.carried[burner], Humans.CLAMP_WOOD / Humans.CHARCOAL_WOOD))
		people._place(world, burner, towns.home[t])
		people._return(world, burner, t, world.day)
		trip.append(is_equal_approx(towns.charcoal[t], Humans.CLAMP_WOOD / Humans.CHARCOAL_WOOD))
	_check(beyond and trip == [true, true, true] and towns.charcoal_needed(t) == Humans.CHARCOAL_STORE,
			"a village that works metal sends a charcoal burner beyond its fields, who builds a clamp, tends it and brings home %s loads (%s)" % [
			str(towns.charcoal[t]), str(trip)])

	# A clamp left untended goes out; a town out of firewood burns its charcoal; and a town
	# in rich woods burns charcoal to sell.
	towns.light_clamp(world, site)
	towns._clamps[site] = world.day - Humans.CLAMP_DAYS - 1
	var month_day := (world.day / WorldData.DAYS_PER_MONTH + 1) * WorldData.DAYS_PER_MONTH
	world.day = month_day
	towns.start_day(world, month_day)
	var gone := world.structure[site] == WorldData.Structure.NONE and not towns._clamps.has(site)
	towns.wood[t] = 0.0
	towns.charcoal[t] = 10.0
	var winter_day := (month_day / WorldData.DAYS_PER_YEAR + 1) * WorldData.DAYS_PER_YEAR + 10 * WorldData.DAYS_PER_MONTH \
			+ (t + 1) % WorldData.DAYS_PER_MONTH
	world.day = winter_day
	var burnt := towns.fuel_today(world, t, true)
	towns.start_day(world, winter_day)
	var warm := is_equal_approx(10.0 - towns.charcoal[t], burnt / Humans.CHARCOAL_HEAT) and not towns.out_of_fuel(t)
	towns._deadwood[t] = Humans.RICH_WOODS * towns.winter_wood(t) + 0.01  # (Kept in single precision.)
	towns.charcoal[t] = towns.charcoal_wanted(t)
	_check(gone and warm and towns.charcoal_wanted(t) == 2.0 * Humans.CHARCOAL_STORE
			and Diplomacy.spare(world, t, Diplomacy.Goods.CHARCOAL) > 0.0,
			"a clamp left untended goes out; out of firewood, a town burns charcoal (%.2f loads a winter day); with woods to spare it burns %d to sell" % [
			burnt / Humans.CHARCOAL_HEAT, roundi(towns.charcoal_wanted(t))])

	# It all loads back, and a clamp smouldering in a save goes out in time.
	towns.light_clamp(world, site)
	world.name = "Fuel"
	var saved := WorldSaves.save(world) == OK
	var back := WorldSaves.load_world(world.save_id) if saved else null
	if back != null:
		WorldSimulation.prepare(back)
	_check(back != null and back.towns.charcoal == towns.charcoal and back.structure[site] == WorldData.Structure.CLAMP
			and back.towns._clamps.has(site) and WorldChecks.problems(world).is_empty(),
			"charcoal and clamps load back")
	if saved:
		WorldSaves.delete(world.save_id)


func _check_light() -> void:
	_check(Knowledge.NEEDS[Knowledge.Tech.CANDLES] == 1 << Knowledge.Tech.WEAVING
			and Knowledge.NEEDS[Knowledge.Tech.LAMPS] == (1 << Knowledge.Tech.POTTERY | 1 << Knowledge.Tech.NETS),
			"candles come with weaving (for their wicks), lamps with pottery and nets")
	var world := WorldGenerator.generate(_settings(1234))
	WorldSimulation.prepare(world)
	var towns := world.towns
	var t := _live_bands(world)[0]
	var start := world.day

	# Oil from the fish and tallow from the game, once a town knows how to make lamps and
	# candles.
	towns.render(t, Towns.Job.FISH, 40.0)
	towns.render(t, Towns.Job.HUNT, 40.0)
	var before := Vector2(towns.oil[t], towns.tallow[t])
	towns.known[t] |= 1 << Knowledge.Tech.LAMPS | 1 << Knowledge.Tech.CANDLES
	towns.render(t, Towns.Job.FISH, 40.0)
	towns.render(t, Towns.Job.HUNT, 40.0)
	_check(before == Vector2.ZERO and is_equal_approx(towns.oil[t], 40.0 * Humans.FISH_OIL)
			and is_equal_approx(towns.tallow[t], 40.0 * Humans.GAME_TALLOW),
			"fishers bring home oil and hunters tallow, once their town makes lamps and candles")

	# Through the winter evenings, lamps first, then candles: lit, a town works, learns and
	# cheers the more; in summer it needs no light.
	var night := towns.hearths(t) * Humans.LIGHT
	towns.oil[t] = night * 0.5
	towns.tallow[t] = night
	var winter_day := (world.day / WorldData.DAYS_PER_YEAR + 1) * WorldData.DAYS_PER_YEAR + 10 * WorldData.DAYS_PER_MONTH \
			+ (t + 1) % WorldData.DAYS_PER_MONTH
	world.day = winter_day
	var dark_cheer := Unrest.cheer_of(world, t, winter_day)
	towns.start_day(world, winter_day)
	var lit := is_equal_approx(towns.lit_share(t), 1.0) and towns.oil[t] == 0.0 and is_equal_approx(towns.tallow[t], night * 0.5)
	var lit_cheer := Unrest.cheer_of(world, t, winter_day)
	towns.craft_kind[t] = Items.Kind.POT
	towns.craft_work[t] = 0.0
	towns.craft(world, t, 1.0, winter_day)
	var crafted := towns.craft_work[t]
	towns.tallow[t] = 0.0
	world.day = winter_day + 1
	towns.start_day(world, winter_day + 1)
	var dark := towns.lit_share(t) == 0.0
	towns.tallow[t] = night
	world.day = winter_day + 120
	towns.start_day(world, winter_day + 120)
	var summer := towns.lit_share(t) == 0.0 and towns.tallow[t] == night
	_check(lit and dark and summer and is_equal_approx(crafted, Humans.LIT_CRAFT)
			and is_equal_approx(lit_cheer - dark_cheer, Unrest.LIGHT_CHEER) and towns.light_text(t).begins_with("Lamps and candles"),
			"on winter evenings a town burns its lamps, then its candles: lit, its craftsmen get %.1f days' work done in a day, and it's the cheerier (%d against %d); out of light, or in summer, it's dark; the panel: %s" % [
			crafted, roundi(lit_cheer), roundi(dark_cheer), towns.light_text(t)])

	# Fire: a winter month's hearths may set a dwelling alight, the likelier with lamps lit; it
	# spreads through the thatch; some die in it, and the chronicle tells of it.
	var chances := Vector2(towns.fire_chance(t), 0.0)
	towns._light[t] = 1.0
	chances.y = towns.fire_chance(t)
	towns._light[t] = 0.0
	world.day = start  # (Back to when its people's ages were last counted.)
	towns.settled[t] = 2
	var spots := 0
	var first := -1
	for i in Towns._tiles_within(world, towns.home[t], towns.radius[t]):
		if i != towns.home[t]:
			world.structure[i] = WorldData.Structure.HUT
			spots += 1
			first = i
	towns._count_buildings(world, t)
	var people_before := towns.size[t]
	towns._burn(world, t, first, world.day)
	var burnt := 0
	for i in Towns._tiles_within(world, towns.home[t], towns.radius[t]):
		burnt += 1 if world.structure[i] == WorldData.Structure.DAMAGED_HUT else 0
	var told := _told(world, Chronicle.Kind.FIRE, t, "Fire broke out in %s" % towns.town_name[t])
	_check(chances.x > 0.0 and is_equal_approx(chances.y, chances.x * Humans.LIGHT_FIRES) and burnt >= 1 and told
			and towns._huts[t] == spots - burnt and people_before - towns.size[t] <= burnt
			and world.people.deaths[People.Death.FIRE] == people_before - towns.size[t],
			"fire breaks out in a village of huts (a %.1f%% chance a winter month, %.1f%% with lamps lit) and spreads through the thatch: %d of %d burnt, %d died" % [
			chances.x * 100.0, chances.y * 100.0, burnt, spots, people_before - towns.size[t]])

	# It all loads back.
	world.name = "Light"
	var saved := WorldSaves.save(world) == OK
	var back := WorldSaves.load_world(world.save_id) if saved else null
	var problems := WorldChecks.problems(world)
	_check(back != null and back.towns.tallow == towns.tallow and back.towns.oil == towns.oil and problems.is_empty(),
			"tallow and oil load back%s" % ("" if problems.is_empty() else " (" + "; ".join(problems) + ")"))
	if saved:
		WorldSaves.delete(world.save_id)


func _check_seas() -> void:
	# Each landscape with seas, on a small map (continents on a medium one): about its share
	# of sea; the land's hills their share of it, not of the map; one great land on a coast,
	# two or three continents, and islands; the peoples spread over the continents; and the
	# same world again from the same seed.
	var found := PackedStringArray()
	var ok := true
	for landscape: int in [WorldSettings.Landscape.COAST, WorldSettings.Landscape.CONTINENTS,
			WorldSettings.Landscape.ISLANDS]:
		var settings := _settings(1234)
		settings.landscape = landscape
		if landscape == WorldSettings.Landscape.CONTINENTS:
			settings.size = WorldSettings.Size.MEDIUM  # Room for three peoples, to spread.
		var world := WorldGenerator.generate(settings)
		var tiles := float(world.terrain.size())
		var water := (world.terrain.count(WorldData.Terrain.DEEP_WATER) + world.terrain.count(WorldData.Terrain.SHALLOW_WATER)) / tiles
		var land := tiles * (1.0 - water)
		var hills := world.terrain.count(WorldData.Terrain.HILLS) / land
		var sizes := _region_sizes(world)
		var total := 0
		for region_size in sizes:
			total += region_size
		var great := 0
		for region_size in sizes:
			great += 1 if region_size >= Humans.GREAT_LAND * total else 0
		var regions := world.ensure_regions()
		var settled := {}
		for t in _live_bands(world):
			settled[regions[world.towns.home[t]]] = true
		var shares: Array = WorldGenerator.SEA_SHARES[landscape]
		var again := WorldGenerator.generate(settings)
		var right_sea: bool = water >= shares[0] - 0.05 and water <= shares[1] + 0.1
		var right_lands: bool = great == 1 if landscape == WorldSettings.Landscape.COAST else (
				great >= 2 and great <= 3 if landscape == WorldSettings.Landscape.CONTINENTS else great >= 3)
		var spread := landscape != WorldSettings.Landscape.CONTINENTS or settled.size() >= 2
		ok = ok and right_sea and right_lands and spread and hills > 0.1 and hills < 0.2 \
				and again.terrain == world.terrain and not _live_bands(world).is_empty()
		found.append("%s: %d%% water, %d great lands, peoples on %d, hills %d%% of the land" % [
				WorldSettings.Landscape.keys()[landscape].to_lower(), roundi(water * 100.0), great, settled.size(),
				roundi(hills * 100.0)])
	_check(ok and WorldSettings.new().landscape == WorldSettings.Landscape.GRASSLAND,
			"landscapes with seas: " + "; ".join(found))


func _check_farm_buildings() -> void:
	_check(Knowledge.NEEDS[Knowledge.Tech.BARNS] == (1 << Knowledge.Tech.PLOUGH | 1 << Knowledge.Tech.AXES)
			and Knowledge.NEEDS[Knowledge.Tech.WATERMILLS] == (1 << Knowledge.Tech.GRINDING | 1 << Knowledge.Tech.IRON)
			and Knowledge.NEEDS[Knowledge.Tech.WINDMILLS] == (1 << Knowledge.Tech.WATERMILLS | 1 << Knowledge.Tech.MASONRY),
			"barns come after the plough, watermills after grinding stones and iron, windmills after them and masonry")
	var world := WorldGenerator.generate(_settings(1234))
	WorldSimulation.prepare(world)
	var towns := world.towns
	var t := _live_bands(world)[0]
	towns.settled[t] = 2
	var at := towns.home[t]
	var sown := 0
	for i in Towns._tiles_within(world, at, towns.field_far(t)):
		var steps := PathFinder.distance(world, at, i)
		if sown < Humans.MILL_FIELDS and steps >= towns.field_near(t) and Towns.sowable(world, i):
			world.terrain[i] = WorldData.Terrain.FARMLAND
			sown += 1
	towns._find_places(world, t)
	var before := Vector2i(towns.barns_wanted(t), towns.mills_wanted(t))
	towns.known[t] = 1 << Knowledge.Tech.BARNS | 1 << Knowledge.Tech.WATERMILLS
	var wanted := Vector2i(towns.barns_wanted(t), towns.mills_wanted(t))

	# A town that wants a barn sets about building one (with nothing else it knows to build
	# first).
	towns.wood[t] = 500.0
	towns.stone[t] = 500.0
	towns.food[t] = 100.0 * towns.size[t]
	towns._plan_building(world, t, world.day)
	var planned := false
	for k in towns.site_tile.size():
		planned = planned or (towns.site_town[k] == t and towns.site_kind[k] == WorldData.Structure.BARN)
	for k in range(towns.site_tile.size() - 1, -1, -1):
		if towns.site_town[k] == t:
			towns._remove_site(k)

	# A barn keeps its food dry, and its herds in milk and eggs.
	var spoiling := towns.spoiling(t)
	var barn := towns._free_in_rings(world, t, 2, towns.radius[t])
	world.structure[barn] = WorldData.Structure.BARN
	towns._count_buildings(world, t)
	var barn_ok := towns._barns[t] == 1 and towns.spoiling(t) < spoiling \
			and is_equal_approx(towns.barn_produce(t), 1.0 + (Humans.BARN_PRODUCE - 1.0) / towns.barns_wanted(t))
	var fields := towns._fields[t].size()
	_check(before == Vector2i.ZERO and fields == Humans.MILL_FIELDS
			and wanted == Vector2i(ceili(fields / float(Humans.BARN_FIELDS_EACH)), 1) and planned and barn_ok
			and towns.buildings_text(world, t).contains("barn"),
			"a village that knows barns sets about building one; its food spoils less (%.4f a day against %.4f), and its herds give %d%% more" % [
			towns.spoiling(t), spoiling, roundi(100.0 * (towns.barn_produce(t) - 1.0))])

	# Mills: a watermill by running water among the fields, else (knowing windmills) a
	# windmill on open ground; grain ground at the mill gives more than at grinding stones.
	var stream := -1
	var mill_site := -1
	for i in Towns._tiles_within(world, at, towns.field_far(t)):
		if stream >= 0:
			break
		if PathFinder.distance(world, at, i) <= towns.radius[t] + 1 or not Towns._open(world, i) \
				or world.structure[i] != WorldData.Structure.NONE:
			continue
		for next in world.neighbours(i):
			var dry := true  # (Away from other water, so it runs as a stream.)
			for beside in world.neighbours(next):
				dry = dry and world.terrain[beside] != WorldData.Terrain.SHALLOW_WATER \
						and world.terrain[beside] != WorldData.Terrain.DEEP_WATER
			if dry and world.terrain[next] != WorldData.Terrain.FARMLAND and world.structure[next] == WorldData.Structure.NONE:
				mill_site = i
				stream = next
				break
	world.terrain[stream] = WorldData.Terrain.SHALLOW_WATER  # A little stream: one tile of water.
	var by_water := towns._mill_spot(world, t, WorldData.Structure.WATERMILL)
	var beside := false
	for next in world.neighbours(by_water) if by_water >= 0 else PackedInt32Array():
		beside = beside or Towns._is_stream(world, next)
	towns.known[t] |= 1 << Knowledge.Tech.WINDMILLS
	var windy := towns._mill_spot(world, t, WorldData.Structure.WINDMILL)
	towns.items[t * Items.Kind.size() + Items.Kind.QUERN] = 0
	var by_hand := towns.grinding(t)
	world.structure[by_water] = WorldData.Structure.WATERMILL
	towns._count_buildings(world, t)
	var milled := towns.grinding(t)
	_check(by_water >= 0 and beside and windy >= 0 and PathFinder.distance(world, at, windy) > towns.radius[t]
			and by_hand == 1.0 and towns._mills[t] == 1
			and is_equal_approx(milled, Humans.MILL_FOOD)
			and towns.buildings_text(world, t).contains("watermill"),
			"a village with %d fields wants a mill: a watermill by running water among them, or a windmill on open ground; milled, their grain gives %.2f times the food (%.2f by hand without grinding stones)" % [
			Humans.MILL_FIELDS, milled, by_hand])


func _check_solid_buildings() -> void:
	# A row of houses across a plot, with a gap: the way across goes through the gap, never
	# through a house; a way to a house ends in it; the step nearer goes round one too, as
	# animals do (but into their pen).
	var plot := _plot(WorldData.Vegetation.GRASS, 0.5, Vector2i(16, 16))
	plot.ensure_neighbour_table()
	var row := PackedInt32Array()
	for x in 16:
		if x != 12:
			var i := plot.index_of(Vector2i(x, 8))
			plot.structure[i] = WorldData.Structure.HOUSE
			row.append(i)
	var from := plot.index_of(Vector2i(4, 2))
	var to := plot.index_of(Vector2i(4, 14))
	var across := PathFinder.find(plot, plot.neighbour_table, from, to, Humans.ACCESS, 2000)
	var through := false
	for i in across:
		through = through or WorldData.SOLID[plot.structure[i]] == 1
	var house := plot.index_of(Vector2i(4, 8))
	var into := PathFinder.find(plot, plot.neighbour_table, from, house, Humans.ACCESS, 2000)
	var below := plot.index_of(Vector2i(4, 7))
	var step := People._closer(plot, below, to)
	var into_step := People._closer(plot, below, house)
	plot.wildlife.prepare(plot)
	var beast := plot.wildlife._step_towards(plot, Species.Kind.COW, below, to)
	var home_step := plot.wildlife._step_towards(plot, Species.Kind.COW, below, house)
	var steps_round := (step < 0 or WorldData.SOLID[plot.structure[step]] == 0) \
			and (beast < 0 or WorldData.SOLID[plot.structure[beast]] == 0)
	_check(not across.is_empty() and across[-1] == to and not through and into[-1] == house and steps_round
			and into_step == house and home_step == house,
			"people and animals go round a row of houses, through the gap (%d steps, not %d), and into one only when it's where they're going" % [
			across.size(), PathFinder.distance(plot, from, to)])

	# A village keeps a lane through its camp clear of solid buildings as it fills up with
	# dwellings, so its fire can always be reached; a hut built on a lane before is pulled
	# down; and the panel's buildings still add up.
	var world := WorldGenerator.generate(_settings(1234))
	WorldSimulation.prepare(world)
	var towns := world.towns
	var t := _live_bands(world)[0]
	towns.settled[t] = 2
	towns.known[t] |= 1 << Knowledge.Tech.HUTS
	var lanes := towns.lanes_of(world, t)
	var built := 0
	for n in 30:
		var spot := towns._building_spot(world, t, WorldData.Structure.HUT)
		if spot < 0:
			break
		world.structure[spot] = WorldData.Structure.HUT
		built += 1
	var lanes_clear := lanes.size() == 2 * towns.radius[t]
	for i in lanes:
		lanes_clear = lanes_clear and WorldData.SOLID[world.structure[i]] == 0
	var outside := -1
	for i in Towns._tiles_within(world, towns.home[t], towns.radius[t] + 3):
		if PathFinder.distance(world, towns.home[t], i) == towns.radius[t] + 3 and Humans.can_walk(world.terrain[i]) \
				and world.terrain[i] != WorldData.Terrain.SHALLOW_WATER:
			outside = i
			break
	var way_in := PathFinder.find(world, world.neighbour_table, outside, towns.home[t], Humans.ACCESS, 2000)
	world.structure[lanes[0]] = WorldData.Structure.HUT  # As an old town might have.
	towns._clear_lanes(world, t)
	_check(built >= 8 and lanes_clear and not way_in.is_empty() and way_in[-1] == towns.home[t]
			and world.structure[lanes[0]] == WorldData.Structure.NONE and towns._huts[t] == built,
			"a village keeps a lane through its camp clear as it builds %d huts, so its fire can be reached; a hut on the lane is pulled down" % built)


## Ships (Phase 8h): a village that knows plank boats builds a dock by open water, then a
## ship at a slipway beside it; its people crew it, and it sails out to fish and brings the
## catch home; ships and their crews load back from a save.
@warning_ignore("integer_division")
func _check_ships() -> void:
	_check(Knowledge.NEEDS[Knowledge.Tech.PLANK_BOATS] == (1 << Knowledge.Tech.CANOES | 1 << Knowledge.Tech.BRONZE)
			and Knowledge.NEEDS[Knowledge.Tech.SAILS] == (1 << Knowledge.Tech.PLANK_BOATS | 1 << Knowledge.Tech.WEAVING)
			and Knowledge.TAUGHT_BY[Knowledge.Tech.SAILS] & (1 << Towns.Job.SAIL)
			and WorldData.SOLID[WorldData.Structure.DOCK] == 0 and WorldData.SOLID[WorldData.Structure.SHIP] == 0
			and Humans.BUILD_WOOD.size() == WorldData.Structure.size() and Humans.BUILD_DAYS.size() == WorldData.Structure.size(),
			"plank boats come after canoes and bronze, sail after them and weaving, which sailing teaches")
	# A bay: grassland to the west, the sea to the east (a shore of shallows, then deep water),
	# a pond inland, and a village by the shore.
	var bay := WorldData.new(Vector2i(48, 32), 17)
	bay.terrain.fill(WorldData.Terrain.GRASS)
	bay.vegetation.fill(WorldData.Vegetation.GRASS)
	bay.fertility.fill(0.6)
	bay.natural_fertility.fill(0.6)
	bay.forage.fill(1.0)  # The sea full of fish.
	for y in 32:
		for x in range(24, 48):
			bay.terrain[bay.index_of(Vector2i(x, y))] = WorldData.Terrain.SHALLOW_WATER if x == 24 \
					else WorldData.Terrain.DEEP_WATER
		for x: int in [3, 4]:
			bay.vegetation[bay.index_of(Vector2i(x, y))] = WorldData.Vegetation.TREES
	var pond := bay.index_of(Vector2i(12, 8))
	bay.terrain[pond] = WorldData.Terrain.SHALLOW_WATER
	bay.ensure_neighbour_table()
	bay.wildlife.prepare(bay)
	bay.ensure_regions()
	bay.people.prepare(bay)
	var waters := bay.ensure_waters()
	var sea := bay.index_of(Vector2i(30, 10))
	_check(waters[sea] >= 0 and bay.water_sizes[waters[sea]] == 24 * 32 and waters[pond] >= 0
			and bay.water_sizes[waters[pond]] == 1 and waters[bay.index_of(Vector2i(10, 10))] == -1,
			"the water is in stretches: the sea is one of %d tiles, and the pond one of 1" % (24 * 32))
	var towns := bay.towns
	var folk := bay.people
	var home := bay.index_of(Vector2i(20, 16))
	var t := towns._new_town(bay, bay.cultures.add(13), home, 0, -1, 3)
	for n in 40:
		folk.add(bay, t, home, -25 * WorldData.DAYS_PER_YEAR, n % 2 == 0, n)
	towns.settled[t] = 2
	towns.wood[t] = 500.0
	towns.food[t] = 50.0 * towns.size[t]
	towns._find_places(bay, t)
	var landlubbers := towns.docks_wanted(t)
	towns.known[t] = 1 << Knowledge.Tech.PLANK_BOATS | 1 << Knowledge.Tech.WEAVING
	towns._find_places(bay, t)
	var harbours_ok := not towns._harbours[t].is_empty()
	for i: int in towns._harbours[t]:
		harbours_ok = harbours_ok and towns._open_water_beside(bay, i) >= 0
	var day := bay.day
	towns._plan_building(bay, t, day)
	var dock_site := towns.site_tile[0] if not towns.site_tile.is_empty() else -1
	var planned_dock := dock_site >= 0 and towns.site_kind[0] == WorldData.Structure.DOCK \
			and bay.structure[dock_site] == WorldData.Structure.SITE
	if dock_site >= 0:
		towns.build(bay, t, dock_site, Humans.BUILD_DAYS[WorldData.Structure.DOCK], day)
	var dock := towns.dock_of(t)
	_check(not landlubbers and harbours_ok and planned_dock and dock == dock_site
			and bay.structure[dock] == WorldData.Structure.DOCK and not towns.docks_wanted(t)
			and towns.buildings_text(bay, t).contains("dock")
			and bay.chronicle.texts[-1].contains("built their first dock"),
			"a village that knows plank boats builds a dock on its shore, by the open sea")

	# A ship goes up on the stocks at a slipway beside the dock, and is launched to moor there.
	towns._plan_building(bay, t, day)
	var slipway := towns.site_tile[0] if not towns.site_tile.is_empty() else -1
	var on_stocks := slipway >= 0 and towns.site_kind[0] == WorldData.Structure.SHIP \
			and bay.structure[slipway] == WorldData.Structure.SHIP and PathFinder.distance(bay, dock, slipway) <= 2
	if slipway >= 0:
		towns.build(bay, t, slipway, Humans.BUILD_DAYS[WorldData.Structure.SHIP], day)
	var ships := bay.ships
	var berth := ships.berth[0] if ships.count() > 0 else -1
	_check(on_stocks and ships.count() == 1 and ships.kind[0] == Ships.Kind.PLANK_BOAT and ships.town[0] == t
			and ships.dock[0] == dock and PathFinder.distance(bay, dock, berth) == 1 and waters[berth] == waters[sea]
			and bay.structure[slipway] == WorldData.Structure.NONE and ships.text(t) == "a plank boat"
			and bay.chronicle.texts[-1].contains("launched their first plank boat"),
			"a ship goes up on the stocks beside the dock, and is launched to moor at it: %s" % ships.text(t))

	# Its hands: some of those asking for work are sent to the dock, and go aboard.
	var hands := PackedInt32Array()
	var sent := 0
	for i in folk.members(t):
		var work := towns.find_work(bay, t, i, day)
		if work.x == Towns.Job.SAIL and work.y == dock:
			sent += 1
	for i in folk.members(t):
		if hands.size() == Ships.CREW[Ships.Kind.PLANK_BOAT]:
			break
		folk._place(bay, i, dock)
		folk.job[i] = Towns.Job.SAIL
		folk.task[i] = People.Task.WORK
		folk.target[i] = dock
		folk._work(bay, i, t, day)
		hands.append(i)
	var aboard := true
	for i in hands:
		aboard = aboard and folk.task[i] == People.Task.ABOARD and folk.tile[i] == berth \
				and folk.describe(bay, i, day).contains("aboard a plank boat")
	_check(sent > 0 and aboard and ships.crew[0] == hands and ships.wants_hands(t) == -1,
			"%d of %d asking for work are sent to crew the ship, and its hands go aboard at the dock" % [
			sent, towns.size[t]])

	# A voyage: out over the water, away from the dock, fishing at the end of its way, and home
	# with the catch, which its hands carry ashore and home.
	var food := towns.food[t]
	ships.advance(bay, day)
	var way := ships.route[0]
	var way_ok := ships.task[0] == Ships.Task.OUT and way.size() >= 2 and way[0] == berth
	for k in way.size():
		way_ok = way_ok and waters[way[k]] == waters[sea] \
				and (k == 0 or PathFinder.distance(bay, dock, way[k]) >= PathFinder.distance(bay, dock, way[k - 1]))
	var furthest := 0
	var fished := false
	var caught := 0.0
	var mid_voyage: WorldData = null
	for d in range(day + 1, day + 60):
		bay.day = d
		ships.advance(bay, d)
		furthest = maxi(furthest, PathFinder.distance(bay, dock, ships.tile[0]))
		fished = fished or ships.task[0] == Ships.Task.FISHING
		caught = maxf(caught, ships.catch[0])
		var still_aboard := true
		for i in hands:
			still_aboard = still_aboard and folk.tile[i] == ships.tile[0]
		way_ok = way_ok and (ships.task[0] == Ships.Task.MOORED or still_aboard)
		if ships.task[0] == Ships.Task.MOORED:
			break
	var ashore := 0.0
	var walking := true
	for i in hands:
		ashore += folk.carried[i]
		walking = walking and folk.task[i] == People.Task.RETURN and folk.job[i] == Towns.Job.SAIL \
				and folk.tile[i] == dock and folk.describe(bay, hands[0], bay.day).contains("bringing home the catch")
	var lessons := towns.lessons[t * Knowledge.Tech.size() + Knowledge.Tech.SAILS]
	folk._place(bay, hands[0], home)
	folk._return(bay, hands[0], t, bay.day)
	_check(way_ok and furthest >= Ships.RANGE[Ships.Kind.PLANK_BOAT] / 2 and fished and caught > 0.0
			and ships.task[0] == Ships.Task.MOORED and ships.tile[0] == berth and ships.crew[0].is_empty()
			and is_equal_approx(ashore, caught) and walking
			and is_equal_approx(towns.food[t], food + ashore / hands.size())
			and towns.lessons[t * Knowledge.Tech.size() + Knowledge.Tech.SAILS] > lessons,
			"a ship sails out %d tiles over the water, fishes, and comes home with %d days of food, which its hands carry home (and sailing teaches sail)" % [
			furthest, roundi(caught)])

	# Out again, and saved at sea: the ship, its way and its crew load back exactly; a save
	# from before ships loads with none.
	folk._place(bay, hands[0], dock)
	folk.job[hands[0]] = Towns.Job.SAIL
	folk.task[hands[0]] = People.Task.WORK
	folk._work(bay, hands[0], t, bay.day)
	for i in hands.slice(1):
		folk._place(bay, i, dock)
		folk.job[i] = Towns.Job.SAIL
		folk.task[i] = People.Task.WORK
		folk._work(bay, i, t, bay.day)
	ships.advance(bay, bay.day)
	bay.day += 1
	ships.advance(bay, bay.day)
	bay.name = "Ships"
	var saved := WorldSaves.save(bay) == OK
	var back := WorldSaves.load_world(bay.save_id) if saved else null
	var same := back != null and back.ships.town == ships.town and back.ships.tile == ships.tile \
			and back.ships.task == ships.task and back.ships.route == ships.route and back.ships.crew == ships.crew \
			and back.ships.leg == ships.leg and back.ships.launched == ships.launched and back.people.task == folk.task \
			and ships.task[0] == Ships.Task.OUT and back.structure[dock] == WorldData.Structure.DOCK
	var older_ok := false
	if saved:
		var reader := FileAccess.open_compressed(WorldSaves._path(bay.save_id), FileAccess.READ,
				FileAccess.COMPRESSION_ZSTD)
		var parts := [reader.get_var(), reader.get_var(), reader.get_var(), reader.get_var()]
		reader.close()
		parts[0].version = 19
		parts[3].erase("ships")
		var writer := FileAccess.open_compressed(WorldSaves._path("version-19"), FileAccess.WRITE,
				FileAccess.COMPRESSION_ZSTD)
		for part: Variant in parts:
			writer.store_var(part)
		writer.close()
		var nineteenth := WorldSaves.load_world("version-19")
		older_ok = nineteenth != null and nineteenth.ships.count() == 0
		WorldSaves.delete("version-19")
		WorldSaves.delete(bay.save_id)
	_check(saved and same and older_ok and WorldChecks.problems(bay).is_empty(),
			"a ship at sea, its way and its crew load back exactly; a save from before ships loads with none")

	# No hands in winter, and a ship in from sea when winter comes; a town that's no more puts
	# its crews ashore; a ship is broken up when it's old.
	bay.day = 9 * WorldData.DAYS_PER_MONTH
	ships.advance(bay, bay.day)
	var wintered := ships.task[0] == Ships.Task.HOME and ships.wants_hands(t) == -1
	for d in 30:
		bay.day += 1
		ships.advance(bay, bay.day)
	wintered = wintered and ships.task[0] == Ships.Task.MOORED and ships.crew[0].is_empty()
	var hand := hands[1]
	folk._place(bay, hand, dock)
	ships.crew[0] = PackedInt32Array([hand])
	folk.go_aboard(bay, hand, berth, bay.day)
	ships.drop_town(bay, t)
	var dropped := ships.count() == 0 and folk.task[hand] == People.Task.RETURN and folk.tile[hand] == dock
	bay.day = WorldData.DAYS_PER_YEAR
	towns._launch(bay, t, slipway, bay.day - Ships.LIFE_YEARS * WorldData.DAYS_PER_YEAR)
	ships.advance(bay, bay.day)
	_check(wintered and dropped and ships.count() == 0,
			"no ship takes on hands in winter, and one at sea comes home; a town gone puts its crews ashore; old ships are broken up")


func _check_building_styles() -> void:
	# Each people builds in a style of its own, by its seed, the same in a save loaded back;
	# all the styles turn up among many peoples.
	var cultures := Cultures.new()
	var seen := {}
	for p in 40:
		cultures.add(hash(["styles", p]))
		seen[cultures.style(p)] = true
	var again := Cultures.new()
	again.add(cultures.seeds[7])
	_check(seen.size() == Cultures.STYLES and again.style(0) == cultures.style(7),
			"each people builds in a style of its own (all %d among 40 peoples)" % Cultures.STYLES)

	# A town's region is by the land round its camp: desert among sand, alpine among
	# mountains, grassland elsewhere; and the map draws each of its buildings for its region,
	# in its people's style.
	var plot := _plot(WorldData.Vegetation.GRASS, 0.5, Vector2i(20, 20))
	plot.ensure_neighbour_table()
	var middle := plot.index_of(Vector2i(10, 10))
	var regions := [BuildingStyles.region_at(plot, middle)]
	plot.terrain.fill(WorldData.Terrain.SAND)
	regions.append(BuildingStyles.region_at(plot, middle))
	plot.terrain.fill(WorldData.Terrain.MOUNTAIN)
	regions.append(BuildingStyles.region_at(plot, middle))
	var world := WorldGenerator.generate(_settings(1234))
	WorldSimulation.prepare(world)
	var towns := world.towns
	var right := true
	var tents := 0
	var looks := TerrainLayer.build_styles(world).get_data()
	for t in _live_bands(world):
		var look := BuildingStyles.region_at(world, towns.home[t]) * Cultures.STYLES + world.cultures.style(towns.culture[t])
		for i in Towns._tiles_within(world, towns.home[t], towns.radius[t]):
			if world.structure[i] == WorldData.Structure.TENT and towns.builder_of(world, i) == t:
				tents += 1
				right = right and looks[i * 2] == look and looks[i * 2 + 1] == WorldData.Structure.NONE
	_check(regions == [BuildingStyles.Region.GRASSLAND, BuildingStyles.Region.DESERT, BuildingStyles.Region.ALPINE]
			and tents > 0 and right and BuildingStyles.describe(BuildingStyles.Region.ALPINE * Cultures.STYLES + 1)
			== "longhouses of turf and tar, alpine",
			"a town builds for its region (grassland, desert among sand, alpine among mountains) in its people's style: its %d tents drawn so" % tents)

	# The building sheets: one for each region, labelled by it, a row for each styled building
	# and, for each state (standing, burned, ruined, flooded), two columns for each people's
	# style; every cell has something drawn in it.
	var sheets_ok := true
	var empty := 0
	for region in BuildingStyles.Region.size():
		var sheet := Image.load_from_file(ProjectSettings.globalize_path(BuildingStyles.SHEETS[region]))
		sheets_ok = sheets_ok and sheet != null and BuildingStyles.SHEETS[region].ends_with(
				BuildingStyles.REGION_NAMES[region] + ".png") and sheet.get_width() \
				== 16 * BuildingStyles.STATE_COLUMNS * BuildingStyles.State.size() and sheet.get_height() == 24 * BuildingStyles.KINDS.size()
		if not sheets_ok:
			break
		for row in BuildingStyles.KINDS.size():
			for column in BuildingStyles.STATE_COLUMNS * BuildingStyles.State.size():
				if sheet.get_region(Rect2i(column * 16, row * 24, 16, 24)).is_invisible():
					empty += 1
	_check(sheets_ok and empty == 0 and BuildingStyles.KIND_LABELS.size() == BuildingStyles.KINDS.size()
			and BuildingStyles.STATE_LABELS.size() == BuildingStyles.State.size()
			and BuildingStyles.NAMES.all(func(names: Array) -> bool: return names.size() == BuildingStyles.KINDS.size()),
			"each region's buildings are drawn on a sheet of its own (art/buildings/<region>.png), a row for each kind and, standing, burned, ruined and flooded, two columns for each people's style (%d cells empty)" % empty)

	# A burned or flooded building is drawn as what it was, in its builders' look, and so is a
	# ruin, even once they're gone; the map's looks texture carries what stood there.
	var t := _live_bands(world)[0]
	var spot := Towns._around(world, towns.home[t])[0]
	var built_look := BuildingStyles.look_of_town(world, t)
	world.structure[spot] = WorldData.Structure.STONE_TIMBER_HOUSE
	var standing_text := BuildingStyles.describe_tile(world, spot)
	BuildingStyles.remember(world, spot, WorldData.Structure.STONE_TIMBER_HOUSE, built_look, true)
	world.structure[spot] = Towns.DAMAGED[WorldData.Structure.STONE_TIMBER_HOUSE]
	var flood_look := BuildingStyles.drawn_as(world, spot)
	var flood_text := BuildingStyles.describe_tile(world, spot)
	var texture := TerrainLayer.build_styles(world).get_data()
	var textured := texture[spot * 2] == built_look and texture[spot * 2 + 1] == WorldData.Structure.STONE_TIMBER_HOUSE + BuildingStyles.FLOODED
	world.structure[spot] = WorldData.Structure.RUIN
	var ruin_look := BuildingStyles.drawn_as(world, spot)
	var ruin_text := BuildingStyles.describe_tile(world, spot)
	var saved_remains := {"tiles": PackedInt32Array(world.remains.keys()), "values": PackedInt32Array(world.remains.values())}
	var valid := WorldSaves._valid_remains(saved_remains, world.terrain.size())
	BuildingStyles.forget(world, spot)
	world.structure[spot] = WorldData.Structure.NONE
	_check(standing_text.contains("stone-and-timber") and flood_look == Vector2i(built_look, WorldData.Structure.STONE_TIMBER_HOUSE + BuildingStyles.FLOODED)
			and flood_text.begins_with("a flood-damaged ") and textured
			and ruin_look == Vector2i(built_look, WorldData.Structure.STONE_TIMBER_HOUSE) and ruin_text.begins_with("the ruin of ")
			and valid and not world.remains.has(spot),
			"a damaged or ruined building is drawn and described as what stood there, in its builders' look (%s; %s; %s)" % [
			standing_text, flood_text, ruin_text])


## Dwellings by what they're built of (Phase 10): huts, timber houses, houses of stone and
## timber, and stone houses catch fire, from hearths, neighbours and raiders' torches, less
## and less readily, more in a drought; hard winters and dry summers set more fires; floods
## harm them less and less; repairs cost by what stood there, less after a flood; stone ruins
## outlast timber ones.
func _check_dwelling_materials() -> void:
	var world := WorldGenerator.generate(_settings(1234))
	WorldSimulation.prepare(world)
	var towns := world.towns
	var t := _live_bands(world)[0]
	var spots := Towns._around(world, towns.home[t])
	var kinds: Array[int] = [WorldData.Structure.HUT, WorldData.Structure.HOUSE, WorldData.Structure.STONE_TIMBER_HOUSE,
			WorldData.Structure.STONE_HOUSE]
	world.day = 4 * WorldData.DAYS_PER_MONTH  # Summer.
	_set_weather(world, -1, 0, 0.0)
	var catching := []
	for k in kinds.size():
		world.structure[spots[k]] = kinds[k]
		catching.append(Towns.catches(world, spots[k]))
	var in_order := true
	for k in range(1, kinds.size()):
		in_order = in_order and catching[k] < catching[k - 1] \
				and Humans.FLOOD_HARMS[kinds[k]] < Humans.FLOOD_HARMS[kinds[k - 1]] \
				and Humans.REPAIR_SHARES[kinds[k]] <= Humans.REPAIR_SHARES[kinds[k - 1]]
	_set_weather(world, Weather.Kind.DROUGHT, towns.home[t], 1.0)
	var dry_stone := Towns.catches(world, spots[3])
	_check(in_order and catching[0] == 1.0 and Towns.catches(world, spots[0]) == 1.0
			and is_equal_approx(dry_stone, catching[3] * (1.0 + Humans.DROUGHT_FIRE))
			and Towns.catches(world, towns.home[t]) == 0.0,
			"huts, timber houses, stone-and-timber and stone houses catch fire less and less readily (%s), and more in a drought (stone %.2f)" % [
			", ".join(catching.map(func(c: float) -> String: return "%.2f" % c)), dry_stone])

	# The weather fans the fires: a hard winter's hearths set more alight, and a drought's
	# summer cooking fires some; an ordinary summer none.
	for k in kinds.size():
		world.structure[spots[k]] = WorldData.Structure.HUT
	towns._count_buildings(world, t)
	var dry_summer := towns.fires_this_month(world, t)
	_set_weather(world, -1, 0, 0.0)
	var summer := towns.fires_this_month(world, t)
	world.day = 10 * WorldData.DAYS_PER_MONTH  # Winter.
	_set_weather(world, -1, 0, 0.0)
	var winter := towns.fires_this_month(world, t)
	_set_weather(world, Weather.Kind.HARD_WINTER, towns.home[t], 1.0)
	var hard := towns.fires_this_month(world, t)
	_check(summer == 0.0 and is_equal_approx(dry_summer, towns.fire_chance(t) * Humans.SUMMER_FIRES)
			and is_equal_approx(winter, towns.fire_chance(t))
			and is_equal_approx(hard, towns.fire_chance(t) * (1.0 + Humans.WINTER_FIRES)),
			"hearths set fires in winter (%.3f a month), more in a hard one (%.3f), and a drought's summer cooking fires some (%.3f)" % [
			winter, hard, dry_summer])

	# Raiders' torches find what burns: a hut more often than a stone house beside it.
	_set_weather(world, -1, 0, 0.0)
	for i in Towns._tiles_within(world, towns.home[t], towns.radius[t]):
		if Towns.DAMAGED.has(world.structure[i]) or Towns.REPAIRED.has(world.structure[i]):
			world.structure[i] = WorldData.Structure.NONE
	var huts_burned := 0
	for day in 200:
		for k in 2:
			world.structure[spots[k]] = [WorldData.Structure.HUT, WorldData.Structure.STONE_HOUSE][k]
			BuildingStyles.forget(world, spots[k])
		towns.damage_camp(world, t, world.day + day)
		if world.structure[spots[0]] == WorldData.Structure.DAMAGED_HUT:
			huts_burned += 1
	for k in 2:
		world.structure[spots[k]] = WorldData.Structure.NONE
		BuildingStyles.forget(world, spots[k])
	towns._count_buildings(world, t)
	var expected := 200.0 / (1.0 + Humans.FIRE_CATCHES[WorldData.Structure.STONE_HOUSE])
	_check(absf(huts_burned - expected) < 25.0,
			"raiders burn a hut beside a stone house %d times in 200 (about %d)" % [huts_burned, roundi(expected)])

	# Repairs cost by what stood there: a stone house's walls stand through a fire, less still
	# to mend after a flood; a dwelling rebuilt better than it was is built anew; a town that's
	# forgotten masonry still roofs a burned stone house again.
	var spot := spots[0]
	world.structure[spot] = WorldData.Structure.STONE_HOUSE
	BuildingStyles.remember(world, spot, WorldData.Structure.STONE_HOUSE, BuildingStyles.look_of_town(world, t))
	world.structure[spot] = WorldData.Structure.DAMAGED_HUT
	var burned_share := Towns.repair_share(world, spot, WorldData.Structure.STONE_HOUSE)
	var as_before := towns._repair_kind(world, t, spot)
	BuildingStyles.remember(world, spot, WorldData.Structure.STONE_HOUSE, BuildingStyles.look_of_town(world, t), true)
	var flood_share := Towns.repair_share(world, spot, WorldData.Structure.STONE_HOUSE)
	BuildingStyles.remember(world, spot, WorldData.Structure.HUT, BuildingStyles.look_of_town(world, t))
	var anew := Towns.repair_share(world, spot, WorldData.Structure.STONE_HOUSE)
	BuildingStyles.forget(world, spot)
	var unknown := Towns.repair_share(world, spot, WorldData.Structure.HUT)
	world.structure[spot] = WorldData.Structure.NONE
	towns._count_buildings(world, t)
	_check(is_equal_approx(burned_share, Humans.REPAIR_SHARES[WorldData.Structure.STONE_HOUSE])
			and burned_share < Humans.REPAIR_SHARE
			and is_equal_approx(flood_share, burned_share * Humans.FLOOD_REPAIR) and anew == 1.0
			and unknown == Humans.REPAIR_SHARE and as_before == WorldData.Structure.STONE_HOUSE
			and towns._dwelling(t) != WorldData.Structure.STONE_HOUSE,
			"a burned stone house takes %d%% of building it to mend (%d%% after a flood), and is mended in stone even by a town that builds in timber" % [
			roundi(100.0 * burned_share), roundi(100.0 * flood_share)])

	# Floods harm a dwelling by what it's built of: year after year, the huts on a river's
	# bank by a camp are damaged more often than the stone houses beside them.
	var valley := _river_valley()
	var band := valley.towns._new_town(valley, valley.cultures.add(3), valley.index_of(Vector2i(18, 12)), 0, -1, 1)
	var bank := PackedInt32Array()
	for i in valley.wildlife.floodplain:
		if valley.towns.camp_near(valley, i) == band and i != valley.towns.home[band]:
			bank.append(i)
	_set_weather(valley, Weather.Kind.WET, valley.index_of(Vector2i(20, 12)), 1.0)
	var by_kind := [0, 0]
	var tried := [0, 0]
	var as_flooded := true
	for year in 12:
		var flood_day := year * WorldData.DAYS_PER_YEAR + Weather.FLOOD_DAY
		for k in bank.size():
			valley.structure[bank[k]] = WorldData.Structure.HUT if k % 2 == 0 else WorldData.Structure.STONE_HOUSE
			BuildingStyles.forget(valley, bank[k])
		for rise in Weather.FLOOD_RISE:
			valley.weather._flood_share(valley, rise, flood_day, true)
		for k in bank.size():
			tried[k % 2] += 1
			if valley.structure[bank[k]] == WorldData.Structure.DAMAGED_HUT:
				by_kind[k % 2] += 1
				as_flooded = as_flooded and BuildingStyles.flooded(valley, bank[k])
	_check(tried[1] > 0 and as_flooded and by_kind[0] == tried[0]
			and float(by_kind[1]) / tried[1] < 2.0 * Humans.FLOOD_HARMS[WorldData.Structure.STONE_HOUSE] + 0.1,
			"floods damage %d of %d huts on a river's bank but %d of %d stone houses, each remembered as flooded" % [
			by_kind[0], tried[0], by_kind[1], tried[1]])

	# Ruins of stone outlast ruins of timber.
	var problems := WorldChecks.problems(world)
	_check(WorldSimulation.RUIN_LASTS[WorldData.Structure.STONE_HOUSE] > WorldSimulation.RUIN_LASTS[WorldData.Structure.STONE_TIMBER_HOUSE]
			and WorldSimulation.RUIN_LASTS[WorldData.Structure.STONE_TIMBER_HOUSE] > WorldSimulation.RUIN_LASTS[WorldData.Structure.HOUSE]
			and WorldSimulation.RUIN_LASTS[WorldData.Structure.HOUSE] > WorldSimulation.RUIN_LASTS[WorldData.Structure.HUT]
			and problems.is_empty(),
			"the ruins of stone houses outlast those of timber ones, and the world's bookkeeping holds%s" % (
			"" if problems.is_empty() else ": " + "; ".join(problems)))


## Choosing what to build (Phase 10, part 2): a town weighs what it wants by how short of it
## it is and by its leanings. Shelter comes first while most of its people are in tents; once
## most are housed, barns and the like come before the last dwellings; a devout people sees
## to its faith first, a worldly one doesn't.
func _check_building_choice() -> void:
	var world := WorldGenerator.generate(_settings(1234))
	WorldSimulation.prepare(world)
	var towns := world.towns
	var t := _live_bands(world)[0]
	towns.settled[t] = 2
	towns.known[t] |= 1 << Knowledge.Tech.HUTS | 1 << Knowledge.Tech.BARNS | 1 << Knowledge.Tech.PRIESTS
	towns.at_war[t] = 0
	towns.unrest[t] = 0.0
	var fields := PackedInt32Array()
	fields.resize(Humans.BARN_FIELDS)
	fields.fill(towns.home[t])
	towns._fields[t] = fields
	_plain_ways(world, t)
	for i in Towns._tiles_within(world, towns.home[t], towns.radius[t]):
		if Towns._is_dwelling(world.structure[i]):
			world.structure[i] = WorldData.Structure.NONE
	towns._count_buildings(world, t)
	var needed := towns._shelters_needed(t)
	var first := towns.choose_building(world, t)
	var huts := PackedInt32Array()
	while towns._huts[t] < ceili(needed * 0.7):
		var spot := towns._building_spot(world, t, WorldData.Structure.HUT)
		if spot < 0:
			break
		world.structure[spot] = WorldData.Structure.HUT
		huts.append(spot)
		towns._count_buildings(world, t)
	var mostly_housed := towns.choose_building(world, t)
	var sacred := towns._sacred_building(world, t)
	var by_ways := []
	for devout in [0.8, -0.8]:
		world.cultures.set_born(towns.culture[t], PackedFloat32Array([0.0, 0.0, devout, 0.0, 0.0, 0.0]))
		by_ways.append(towns.choose_building(world, t).x)
	_plain_ways(world, t)
	for spot in huts:
		world.structure[spot] = WorldData.Structure.NONE
	towns._count_buildings(world, t)
	var kinds: Array[int] = []
	var scores: Array[float] = []
	towns.wanted_buildings(world, t, kinds, scores)
	var labels := []
	for k in kinds.size():
		labels.append("%s %.2f" % [WorldData.Structure.keys()[absi(kinds[k])], scores[k]])
	_check(first.x == WorldData.Structure.HUT and first.y >= 0 and needed > 1 and huts.size() > 0
			and mostly_housed.x != WorldData.Structure.HUT and mostly_housed.y >= 0
			and sacred != WorldData.Structure.NONE and by_ways[0] == sacred and by_ways[1] != sacred,
			"a town weighs what to build: shelter while most are in tents, then a %s before its last huts; a devout people its %s first, a worldly one a %s (%s)" % [
			WorldData.Structure.keys()[mostly_housed.x].to_lower(), WorldData.Structure.keys()[sacred].to_lower(),
			WorldData.Structure.keys()[by_ways[1]].to_lower(), ", ".join(labels)])


## Artisans (Phase 10, part 3): each trade has its workshop, names, goods, leaning and costs; a
## village takes up a trade its land offers, more readily the more it offers, and builds its
## workshop by the street; the workshop takes on a shift a day, which turns its materials into
## goods, and sends for more when they run low; goods wear out, and in plenty cheer the town,
## keep the winter cough away and lend its rule prestige; neighbouring towns favour different
## trades; a workshop burns and is repaired as it was; toolmakers work at the workshop of
## their tool's trade; and goods survive a save, older saves having none.
func _check_artisans() -> void:
	var n := Artisans.Trade.size()
	var structures := WorldData.Structure.size()
	var tables := Artisans.WORKSHOPS.size() == n and Artisans.NAMES.size() == n and Artisans.PLURALS.size() == n \
			and Artisans.GOODS.size() == n and Artisans.WORK.size() == n and Artisans.USES.size() == n \
			and Artisans.USED.size() == n and Artisans.TOOL_TRADES.size() == Items.Kind.size() \
			and Leanings.Choice.TAKE_UP_POTTERY + n - 1 == Leanings.Choice.TAKE_UP_SMOKING \
			and Leanings.WEIGHTS.size() == Leanings.Choice.size() * Leanings.COUNT \
			and Humans.BUILD_WOOD.size() == structures and Humans.BUILD_STONE.size() == structures \
			and Humans.BUILD_CLAY.size() == structures and Humans.BUILD_DAYS.size() == structures \
			and WorldData.SOLID.size() == structures and WorldData.INDOORS.size() == structures \
			and Artisans.trade_of(WorldData.Structure.INN) < 0 and Artisans.trade_of(structures) < 0
	for trade in n:
		var shop: int = Artisans.WORKSHOPS[trade]
		tables = tables and shop == WorldData.Structure.POTTERY + trade and Artisans.trade_of(shop) == trade \
				and BuildingStyles.kind_of(shop) >= 0 and Towns.BUILDING_NAMES.has(shop) and Towns.DAMAGED.has(shop) \
				and Humans.FIRE_CATCHES.has(shop) and Humans.FLOOD_HARMS.has(shop) and Humans.BUILD_DAYS[shop] > 0.0 \
				and WorldData.SOLID[shop] == 1
	_check(tables, "each of the %d trades has its workshop, its names, its goods, its leaning and its costs" % n)

	var world := WorldGenerator.generate(_settings(1234))
	WorldSimulation.prepare(world)
	var towns := world.towns
	var bands := _live_bands(world)
	var t := bands[0]
	var day := world.day
	_plain_ways(world, t)
	towns.settled[t] = 2
	towns.known[t] = Knowledge.MIDDLE_STONE_AGE | 1 << Knowledge.Tech.POTTERY
	towns.size[t] = 60
	towns.food[t] = 100.0 * towns.size[t]
	towns.clay[t] = 50.0
	towns._shore[t] = PackedInt32Array()
	towns._fields[t] = PackedInt32Array()
	var clays := PackedInt32Array()
	clays.resize(int(Artisans.PLENTY_CLAYS))
	clays.fill(towns.home[t])
	towns._clays[t] = clays
	for i in Towns._tiles_within(world, towns.home[t], towns.radius[t]):
		if Artisans.trade_of(world.structure[i]) >= 0:
			world.structure[i] = WorldData.Structure.NONE
	towns._count_buildings(world, t)
	var lean := Leanings.vector(world, t)
	var plenty := Artisans.weigh(world, t, Artisans.Trade.POTTER, lean)
	towns._clays[t] = PackedInt32Array([towns.home[t]])
	var little := Artisans.weigh(world, t, Artisans.Trade.POTTER, lean)
	towns._clays[t] = clays
	var best := Artisans.best_trade(world, t, lean)
	var kinds: Array[int] = []
	var scores: Array[float] = []
	towns.wanted_buildings(world, t, kinds, scores)
	var spot := towns._building_spot(world, t, WorldData.Structure.POTTERY)
	_check(Artisans.shops_wanted(towns, t) == 1 and best == Artisans.Trade.POTTER
			and kinds.has(WorldData.Structure.POTTERY) and is_equal_approx(plenty / little, 1.5 / (0.5 + 1.0 / Artisans.PLENTY_CLAYS))
			and spot >= 0 and Artisans.shops_wanted(towns, bands[1]) == 0,
			"a village of %d by clay pits takes up pottery (%.2f, against %.2f with a pit), and has a spot for its workshop"
			% [towns.size[t], plenty, little])

	world.structure[spot] = WorldData.Structure.POTTERY
	towns._count_buildings(world, t)
	var first := towns._shop_takes_on(world, t, day)
	var second := towns._shop_takes_on(world, t, day)
	var next_day := towns._shop_takes_on(world, t, day + 1)
	var clay_before := towns.clay[t]
	Artisans.work(world, t, spot, day)
	var made := towns.goods[t * n + Artisans.Trade.POTTER]
	var used := clay_before - towns.clay[t]
	towns.clay[t] = 0.0
	var without := towns._shop_takes_on(world, t, day + 2)
	var fetch := towns._workshop_short_of(world, t)
	_check(towns.workshop(t, Artisans.Trade.POTTER) == spot and towns.workshop_count(t) == 1 and first == spot
			and second < 0 and next_day == spot and is_equal_approx(made, 1.0)
			and is_equal_approx(used, Artisans.USED[Artisans.Trade.POTTER]) and without < 0 and fetch == Towns.Job.CLAY
			and Artisans.describe(towns, t).begins_with("potters"),
			"its pottery takes on a shift a day, which turns %.1f clay into a load of pots, and without clay it sends for more (%s)"
			% [used, Artisans.describe(towns, t)])

	# Bakers (as brewers and fish smokers) work only from a surplus of food.
	var food_was := towns.food[t]
	world.structure[spot] = WorldData.Structure.BAKEHOUSE
	towns._count_buildings(world, t)
	towns.food[t] = (Artisans.SURPLUS_FOOD - 1.0) * towns.size[t]
	var lean_bakers := towns._shop_takes_on(world, t, day + 3)
	towns.food[t] = (Artisans.SURPLUS_FOOD + 10.0) * towns.size[t]
	var bakers := towns._shop_takes_on(world, t, day + 4)
	var stores := towns.food[t]
	Artisans.work(world, t, spot, day)
	var baked := stores - towns.food[t]
	towns.food[t] = food_was
	towns.goods[t * n + Artisans.Trade.BAKER] = 0.0
	world.structure[spot] = WorldData.Structure.POTTERY
	towns._count_buildings(world, t)
	_check(lean_bakers < 0 and bakers == spot and is_equal_approx(baked, Artisans.USED[Artisans.Trade.BAKER]),
			"a bakehouse bakes only from a surplus: not with %d days of food a head put by, and %.1f food a shift with more"
			% [roundi(Artisans.SURPLUS_FOOD) - 1, baked])

	towns.goods[t * n + Artisans.Trade.POTTER] = 0.0
	var bare_cheer := Unrest.cheer_of(world, t, day)
	towns.goods[t * n + Artisans.Trade.POTTER] = towns.size[t] * Artisans.PLENTY_EACH
	var potted_cheer := Unrest.cheer_of(world, t, day)
	Artisans.monthly(world, t)
	var worn := towns.goods[t * n + Artisans.Trade.POTTER] / (towns.size[t] * Artisans.PLENTY_EACH)
	var was_day := world.day
	world.day = 10 * WorldData.DAYS_PER_MONTH + 5  # Winter.
	var cold := Diseases._outbreak_chance(world, t, Diseases.Kind.COUGH)
	for trade: int in [Artisans.Trade.WEAVER, Artisans.Trade.TANNER]:
		towns.goods[t * n + trade] = towns.size[t] * Artisans.PLENTY_EACH
	var clothed := Diseases._outbreak_chance(world, t, Diseases.Kind.COUGH)
	world.day = was_day
	var start := towns.legitimacy[t]
	Leaders._drift(world, t, day)
	var plain := towns.legitimacy[t]
	towns.legitimacy[t] = start
	for trade: int in Artisans.FINE:
		towns.goods[t * n + trade] = towns.size[t] * Artisans.PLENTY_EACH
	Leaders._drift(world, t, day)
	var fine := towns.legitimacy[t]
	_check(is_equal_approx(potted_cheer - bare_cheer, Artisans.COMFORT_CHEER / Artisans.COMFORT_KINDS)
			and is_equal_approx(worn, 1.0 - Artisans.WEAR) and cold > 0.0
			and is_equal_approx(clothed / cold, 1.0 - Artisans.WARM_CLOTHES)
			and is_equal_approx(fine - plain, Leaders.DRIFT * Artisans.FINERY_LEGITIMACY),
			"goods wear out; pots in plenty cheer the town by %.1f, cloth and leather keep %d%% of winter coughs away, and fine goods raise legitimacy"
			% [potted_cheer - bare_cheer, roundi(100.0 * (1.0 - clothed / cold))])

	var favoured := {}
	for o in bands:
		favoured[Artisans.favoured(towns, o)] = true
	towns.craft_kind[t] = Items.Kind.POT
	towns.craft_metal[t] = 0
	var pots_made_at := towns.craft_place(t)
	towns.craft_kind[t] = Items.Kind.SPEAR
	var spears_made_at := towns.craft_place(t)
	_check(favoured.size() >= mini(3, bands.size()) and pots_made_at == spot and spears_made_at == towns.home[t],
			"%d towns favour %d different trades; pots are made at the pottery, spears by the fire" % [bands.size(), favoured.size()])

	var look := BuildingStyles.look_of_town(world, t)
	var catching := Towns.catches(world, spot)
	BuildingStyles.remember(world, spot, WorldData.Structure.POTTERY, look)
	world.structure[spot] = Towns.DAMAGED[WorldData.Structure.POTTERY]
	var burned_text := BuildingStyles.describe_tile(world, spot)
	var rebuilt := towns._repair_kind(world, t, spot)
	var share := Towns.repair_share(world, spot, rebuilt)
	towns.count_people(world)  # (Its size was made up.)
	var checks := WorldChecks.problems(world)
	BuildingStyles.forget(world, spot)
	world.structure[spot] = WorldData.Structure.POTTERY
	_check(catching > 0.0 and burned_text.begins_with("a burned ") and burned_text.contains("pottery")
			and rebuilt == WorldData.Structure.POTTERY and is_equal_approx(share, Humans.REPAIR_SHARE) and checks.is_empty(),
			"a workshop catches fire (%.2f), and is repaired as it stood (%s)" % [catching, burned_text])

	# With no room left, a household takes up a trade at home: its house becomes a workshop.
	var lanes := towns.lanes_of(world, t)
	var filled := PackedInt32Array()
	var house := -1
	for i in Towns._tiles_within(world, towns.home[t], towns.radius[t]):
		if i == towns.home[t] or lanes.has(i) or not Towns._open(world, i) or world.structure[i] != WorldData.Structure.NONE:
			continue
		world.structure[i] = WorldData.Structure.WELL if house >= 0 else WorldData.Structure.HOUSE
		if house < 0:
			house = i
		filled.append(i)
	towns._count_buildings(world, t)
	var sheltered := towns._huts[t]
	var warm := towns.warmth(t)
	var taken := towns._building_spot(world, t, WorldData.Structure.SMITHY)
	world.structure[house] = WorldData.Structure.SMITHY
	towns._count_buildings(world, t)
	var sheltered_after := towns._huts[t]
	var warm_after := towns.warmth(t)
	for i in filled:
		world.structure[i] = WorldData.Structure.NONE
	_check(house >= 0 and filled.size() > 1 and taken == house and sheltered == 2 and sheltered_after == sheltered
			and is_equal_approx(warm_after, warm),
			"with no room left, a household turns its house into a smithy, which shelters them as the house did (%d shelters, the pottery's household and theirs)"
			% sheltered_after)

	towns._count_buildings(world, t)
	towns.goods[t * n + Artisans.Trade.SMOKER] = 7.5
	world.name = "Artisans"
	var saved := WorldSaves.save(world) == OK
	var back := WorldSaves.load_world(world.save_id) if saved else null
	var older_goods := -1.0
	if saved:
		var reader := FileAccess.open_compressed(WorldSaves._path(world.save_id), FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
		var parts := [reader.get_var(), reader.get_var(), reader.get_var(), reader.get_var()]
		reader.close()
		parts[0].version = 24
		parts[3].towns.erase("goods")
		var writer := FileAccess.open_compressed(WorldSaves._path("version-24"), FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
		for part: Variant in parts:
			writer.store_var(part)
		writer.close()
		var older := WorldSaves.load_world("version-24")
		if older != null:
			WorldSimulation.prepare(older)
			older_goods = 0.0
			for value in older.towns.goods:
				older_goods += value
			if older.towns.goods.size() != older.towns.culture.size() * n:
				older_goods = -1.0
		WorldSaves.delete("version-24")
		WorldSaves.delete(world.save_id)
	_check(back != null and back.towns.goods == towns.goods and older_goods == 0.0,
			"goods load back exactly, and the towns of older saves have none")


## Manufacturing and mills (Phase 10, part 4): the techs from Knowledge.WORD on, held in a
## second number; a brickworks whose tiles keep fires from spreading, an oil press, the
## trades' mills turned by water, a horse mill where no other can be built, and workshops grown
## into works in big towns.
func _check_manufacturing() -> void:
	var count := Knowledge.Tech.size()
	var tables := count > Knowledge.WORD and count <= 2 * Knowledge.WORD and Knowledge.NAMES.size() == count \
			and Knowledge.LEARNED.size() == count and Knowledge.CATEGORIES.size() == count \
			and Knowledge.LESSONS.size() == count and Knowledge.NEEDS.size() == count \
			and Knowledge.NEEDS_MORE.size() == count and Knowledge.TAUGHT_BY.size() == count \
			and Knowledge.FRAGILE_MORE >> (count - Knowledge.WORD) == 0 \
			and Knowledge.has(0, 1, Knowledge.WORD) and not Knowledge.has(1, 0, Knowledge.WORD) \
			and not Knowledge.has(0, 1, 0) and not Knowledge.can_learn(0, 0, Knowledge.Tech.GUILDS)
	var closed := true
	for tech in count:
		tables = tables and Knowledge.NEEDS_MORE[tech] >> (count - Knowledge.WORD) == 0
		for other in count:
			if Knowledge.needs(tech, other) and Knowledge.is_fragile(other) and not Knowledge.is_fragile(tech):
				closed = false
	var structures := WorldData.Structure.size()
	for kind: int in [WorldData.Structure.BRICKWORKS, WorldData.Structure.OIL_PRESS, WorldData.Structure.SAWMILL,
			WorldData.Structure.FULLING_MILL, WorldData.Structure.HAMMER_MILL, WorldData.Structure.HORSE_MILL]:
		tables = tables and kind < structures and Towns.BUILDING_NAMES.has(kind) and Towns.FAR_LASTING.has(kind) \
				and Towns.LASTING.has(kind) and kind in Towns.FAR and WorldData.SOLID[kind] == 1 \
				and Humans.BUILD_DAYS[kind] > 0.0 and not Humans.FIRE_CATCHES.has(kind)
	for trade in Artisans.Trade.size():
		var shop: int = Artisans.WORKSHOPS[trade]
		var works: int = Artisans.WORKS[trade]
		tables = tables and works == WorldData.Structure.POTTERY_WORKS + trade and Artisans.trade_of(works) == trade \
				and Artisans.is_works(works) and not Artisans.is_works(shop) and BuildingStyles.kind_of(works) >= 0 \
				and Towns.BUILDING_NAMES.has(works) and Towns.DAMAGED.has(works) and Humans.FIRE_CATCHES.has(works) \
				and Humans.FLOOD_HARMS.has(works) and Humans.BUILD_DAYS[works] > Humans.BUILD_DAYS[shop] \
				and WorldData.SOLID[works] == 1 and Industry.MILLS.size() == Artisans.Trade.size() \
				and (Artisans.TEACHES[trade] < 0 or Artisans.TEACHES[trade] < count)
	_check(tables and closed,
			"%d techs fill two numbers, every table has one for each, and what needs a fragile tech is fragile too; the mills, the brickworks, the oil press and the works have their names and costs" % count)

	var world := WorldGenerator.generate(_settings(1234))
	WorldSimulation.prepare(world)
	var towns := world.towns
	var bands := _live_bands(world)
	var t := bands[0]
	var h := bands[1]
	var day := world.day
	var n := Artisans.Trade.size()
	_plain_ways(world, t)
	_plain_ways(world, h)
	for town: int in [t, h]:
		towns.settled[town] = 2
		var camp := towns.home[town]
		var sown := 0
		for i in Towns._tiles_within(world, camp, towns.field_far(town)):
			if sown < Humans.MILL_FIELDS and PathFinder.distance(world, camp, i) >= towns.field_near(town) \
					and Towns.sowable(world, i):
				world.terrain[i] = WorldData.Terrain.FARMLAND
				sown += 1
		towns._find_places(world, town)
		for i in Towns._tiles_within(world, camp, towns.radius[town]):
			if Artisans.trade_of(world.structure[i]) >= 0:
				world.structure[i] = WorldData.Structure.NONE
	towns.size[t] = Industry.WORKS_SIZE
	towns.food[t] = 100.0 * towns.size[t]
	towns.wood[t] = 500.0
	towns.stone[t] = 500.0
	towns.clay[t] = 500.0
	towns._clays[t] = PackedInt32Array([towns.home[t]])
	for kind: int in [WorldData.Structure.SMITHY, WorldData.Structure.CARPENTRY, WorldData.Structure.WEAVERY]:
		world.structure[towns._building_spot(world, t, kind)] = kind
	towns._count_buildings(world, t)
	# A little stream among its fields: one tile of water, away from other water.
	var at := towns.home[t]
	var stream := -1
	for i in Towns._tiles_within(world, at, towns.field_far(t)):
		if stream >= 0:
			break
		if PathFinder.distance(world, at, i) <= towns.radius[t] + 1 or not Towns._open(world, i) \
				or world.structure[i] != WorldData.Structure.NONE:
			continue
		for next in world.neighbours(i):
			var dry := true
			for beside in world.neighbours(next):
				dry = dry and world.terrain[beside] != WorldData.Terrain.SHALLOW_WATER \
						and world.terrain[beside] != WorldData.Terrain.DEEP_WATER
			if dry and world.terrain[next] != WorldData.Terrain.FARMLAND and world.structure[next] == WorldData.Structure.NONE:
				stream = next
				break
	if stream >= 0:
		world.terrain[stream] = WorldData.Terrain.SHALLOW_WATER
	var before: Array[int] = []
	var scores: Array[float] = []
	towns.wanted_buildings(world, t, before, scores)

	# Knowing how, a village of 150 by clay pits, with ten fields and a smithy, a carpentry and a
	# weavery, wants a brickworks, an oil press and its trades' mills, and to grow a workshop into a
	# works; the brickworks and the press go out among its fields, the mills by the stream.
	for tech: int in [Knowledge.Tech.KILNS, Knowledge.Tech.OIL_PRESSES, Knowledge.Tech.SAWMILLS, Knowledge.Tech.FULLING,
			Knowledge.Tech.TRIP_HAMMERS, Knowledge.Tech.GUILDS]:
		_teach(towns, t, tech)
	var kinds: Array[int] = []
	towns.wanted_buildings(world, t, kinds, scores)
	var lean := Leanings.vector(world, t)
	var next_works := Industry.next_works(world, t, lean)
	var industry: Array[int] = [WorldData.Structure.BRICKWORKS, WorldData.Structure.OIL_PRESS, WorldData.Structure.SAWMILL,
			WorldData.Structure.FULLING_MILL, WorldData.Structure.HAMMER_MILL]
	var wants_all := next_works >= 0 and kinds.has(-Artisans.WORKS[next_works]) and Industry.works_wanted(towns, t) == 1 \
			and towns._outdated(world, t, Artisans.WORKS[next_works]) == towns.workshop(t, next_works)
	for kind in industry:
		wants_all = wants_all and kinds.has(kind) and not before.has(kind)
	var placed := {}
	var out_among_fields := true
	for kind in industry:
		var spot := towns._building_spot(world, t, kind)
		if spot < 0 and kind != WorldData.Structure.SAWMILL:
			spot = towns._mill_spot(world, t, WorldData.Structure.BRICKWORKS)  # (Room by the stream for one.)
		placed[kind] = spot
		if spot >= 0:
			world.structure[spot] = kind
			var steps := PathFinder.distance(world, at, spot)
			out_among_fields = out_among_fields and steps > towns.radius[t] and steps <= towns.field_far(t)
	var by_stream := false
	for next in world.neighbours(placed[WorldData.Structure.SAWMILL]) if placed[WorldData.Structure.SAWMILL] >= 0 \
			else PackedInt32Array():
		by_stream = by_stream or Towns._is_stream(world, next)
	towns._count_buildings(world, t)
	var after: Array[int] = []
	towns.wanted_buildings(world, t, after, scores)
	var wanted_again := false
	for kind in industry:
		wanted_again = wanted_again or after.has(kind)
	_check(stream >= 0 and wants_all and out_among_fields and by_stream and not wanted_again,
			"knowing how, a village of %d wants a brickworks, an oil press, its trades' mills and a works; they stand among its fields, the sawmill by the stream" % towns.size[t])

	# What they do: tiles on its roofs, oil pressed from its harvest for its lamps, more made at
	# a workshop with its mill, and less wood for planks sawn at the sawmill.
	var carpentry := towns.workshop(t, Artisans.Trade.CARPENTER)
	towns.goods[t * n + Artisans.Trade.CARPENTER] = 0.0
	Artisans.work(world, t, carpentry, day)
	var made := towns.goods[t * n + Artisans.Trade.CARPENTER]
	towns.oil[t] = 0.0
	towns.render(t, Towns.Job.FARM, 10.0)
	var pressed := towns.oil[t]
	var planks := towns._needs(t, WorldData.Structure.HOUSE).x
	var described := Industry.describe(towns, t)
	_check(Industry.tiled(towns, t) and Industry.pressing(towns, t) and towns.makes_lamps(t)
			and Industry.has_mill_for(towns, t, Artisans.Trade.CARPENTER) and Industry.has_mill_for(towns, t, Artisans.Trade.WEAVER)
			and Industry.has_mill_for(towns, t, Artisans.Trade.SMITH) and not Industry.has_mill_for(towns, t, Artisans.Trade.POTTER)
			and is_equal_approx(made, Industry.MILL_GOODS) and is_equal_approx(pressed, 10.0 * Industry.PRESS_OIL)
			and is_equal_approx(planks, Humans.BUILD_WOOD[WorldData.Structure.HOUSE] * Industry.SAWN_WOOD)
			and described == "Roofs of tile · lamps of pressed oil · the smiths', carpenters' and weavers' mills",
			"a shift at the carpentry makes %.1f loads with the sawmill, its planks go further, and its farmers bring home pressed oil (%s)"
			% [made, described])

	# The workshop it weighs best grows into a works: it's rebuilt in place, the chronicle tells of
	# it, and it takes on three times the hands, and fetches three times the materials.
	var shop := towns.workshop(t, next_works)
	var works: int = Artisans.WORKS[next_works]
	towns.site_tile.append(shop)
	towns.site_town.append(t)
	towns.site_kind.append(works)
	towns.site_work.append(0.0)
	towns.site_repair.append(0)
	world.structure[shop] = WorldData.Structure.SITE
	towns._count_buildings(world, t)
	var rebuilding := towns.workshop(t, next_works) < 0
	var unfinished := towns.build(world, t, shop, Humans.BUILD_DAYS[works], day)
	var grew := _told(world, Chronicle.Kind.BUILT, t, "'s %s grew into %s." % [
			Towns.BUILDING_NAMES[Artisans.WORKSHOPS[next_works]][0], BuildingStyles._a(Towns.BUILDING_NAMES[works][0])])
	var more: Array[int] = []
	towns.wanted_buildings(world, t, more, scores)
	var tally := {}
	for k in 100:
		var at_shop := towns._shop_takes_on(world, t, day + 1)
		if at_shop < 0:
			break
		tally[at_shop] = tally.get(at_shop, 0) + 1
	var each := maxi(roundi(towns.size[t] / Artisans.SHIFT_STAFF), 1)
	var hands_ok: bool = tally.get(shop, 0) == Industry.WORKS_HANDS * each and tally.size() == 3
	for other: int in tally:
		hands_ok = hands_ok and (other == shop or tally[other] == each)
	var no_more := true
	for kind in more:
		no_more = no_more and not (kind < 0 and Artisans.is_works(-kind))
	_check(rebuilding and not unfinished and grew and world.structure[shop] == works and towns._works[t] == 1
			and towns.workshop(t, next_works) == shop and towns.workshop_count(t) == 3 and no_more and hands_ok
			and Industry.describe(towns, t).ends_with(" · a works"),
			"its %s grows into %s, which takes on %d shifts a day to the other workshops' %d" % [
			Towns.BUILDING_NAMES[Artisans.WORKSHOPS[next_works]][0], BuildingStyles._a(Towns.BUILDING_NAMES[works][0]),
			tally.get(shop, 0), each])

	var month := WorldData.DAYS_PER_MONTH * maxf(roundf(towns.size[t] / Artisans.SHIFT_STAFF), 1.0)
	towns.wood[t] = 2.0 * Artisans.USED[Artisans.Trade.CARPENTER] * month
	world.structure[carpentry] = WorldData.Structure.CARPENTRY
	towns._count_buildings(world, t)
	var shop_fetches := towns._workshop_short_of(world, t)
	world.structure[carpentry] = WorldData.Structure.JOINERY
	towns._count_buildings(world, t)
	var works_fetches := towns._workshop_short_of(world, t)
	for list: Variant in [towns.wood, towns.stone, towns.clay]:
		list[t] = 500.0
	var look := BuildingStyles.look_of_town(world, t)
	BuildingStyles.remember(world, carpentry, WorldData.Structure.JOINERY, look)
	world.structure[carpentry] = Towns.DAMAGED[WorldData.Structure.JOINERY]
	towns._count_buildings(world, t)
	var burned_text := BuildingStyles.describe_tile(world, carpentry)
	var told := world.chronicle.size()
	towns._plan_building(world, t, day)
	var mending := false
	for k in towns.site_tile.size():
		mending = mending or (towns.site_town[k] == t and towns.site_tile[k] == carpentry
				and towns.site_kind[k] == WorldData.Structure.JOINERY and towns.site_repair[k] == 1)
	var mended := not towns.build(world, t, carpentry, Humans.BUILD_DAYS[WorldData.Structure.JOINERY], day) \
			and world.structure[carpentry] == WorldData.Structure.JOINERY
	_check(shop_fetches == Towns.Job.NONE and works_fetches == Towns.Job.WOOD and mending and mended
			and world.chronicle.size() == told and burned_text.begins_with("a burned ") and burned_text.contains("joinery")
			and towns._works[t] == (1 if next_works == Artisans.Trade.CARPENTER else 2),
			"a joinery sends for three times the wood a carpentry does, and burned (%s), is mended as a joinery, untold" % burned_text)

	# A horse mill grinds a village's grain where it has horses or cattle to turn it and knows no
	# other mill; it stands among the fields.
	_teach(towns, h, Knowledge.Tech.HORSE_MILLS)
	var no_beasts: Array[int] = []
	towns.wanted_buildings(world, h, no_beasts, scores)
	var had_beasts := Industry.has_draught(world, h)
	world.wildlife.add_group(world, Species.Kind.HORSE, towns.home[h], 2)
	for i in world.wildlife.animals_near(world, world.cell_of(towns.home[h]), 1):
		if world.wildlife.species[i] == Species.Kind.HORSE and world.wildlife.owner_of(i) < 0:
			towns.tamed(world, h, i, day)
	var with_beasts: Array[int] = []
	towns.wanted_buildings(world, h, with_beasts, scores)
	var horse_spot := towns._building_spot(world, h, WorldData.Structure.HORSE_MILL)
	var horse_steps := PathFinder.distance(world, towns.home[h], horse_spot) if horse_spot >= 0 else -1
	if horse_spot >= 0:
		world.structure[horse_spot] = WorldData.Structure.HORSE_MILL
	towns._count_buildings(world, h)
	towns.items[h * Items.Kind.size() + Items.Kind.QUERN] = 0
	var ground := towns.grinding(h)
	_check(towns.mills_wanted(h) == 1 and not had_beasts and not no_beasts.has(WorldData.Structure.HORSE_MILL)
			and with_beasts.has(WorldData.Structure.HORSE_MILL) and not with_beasts.has(WorldData.Structure.WATERMILL)
			and horse_steps > towns.radius[h] and towns._mills[h] == 1 and towns._fields[h].size() == Humans.MILL_FIELDS
			and is_equal_approx(ground, Humans.MILL_FOOD) and towns.buildings_text(world, h).contains("horse mill"),
			"a village with horses, knowing no other mill, builds a horse mill among its fields, and its grain gives %.2f times the food" % ground)

	# Knowing windmills too, it would rather the mill its land and herds suit: a windmill with
	# few beasts, a horse mill on the flat with a herd to turn it, and a windmill on a rise.
	_teach(towns, h, Knowledge.Tech.WINDMILLS)
	world.structure[horse_spot] = WorldData.Structure.NONE
	towns._count_buildings(world, h)
	var few: Array[int] = []
	towns.wanted_buildings(world, h, few, scores)
	var beasts_before := Industry.draught_beasts(world, h)
	world.wildlife.add_group(world, Species.Kind.HORSE, towns.home[h], 8)
	for i in world.wildlife.animals_near(world, world.cell_of(towns.home[h]), 2):
		if world.wildlife.species[i] == Species.Kind.HORSE and world.wildlife.owner_of(i) < 0:
			towns.tamed(world, h, i, day)
	var herd: Array[int] = []
	towns.wanted_buildings(world, h, herd, scores)
	var rise := towns._mill_spot(world, h, WorldData.Structure.WINDMILL)
	var flat_ground := world.terrain[rise]
	world.terrain[rise] = WorldData.Terrain.HILLS
	var windy: Array[int] = []
	towns.wanted_buildings(world, h, windy, scores)
	world.terrain[rise] = flat_ground
	towns.known[h] &= ~(1 << Knowledge.Tech.WINDMILLS)
	world.structure[horse_spot] = WorldData.Structure.HORSE_MILL
	towns._count_buildings(world, h)
	var mill_kinds := [WorldData.Structure.WINDMILL, WorldData.Structure.HORSE_MILL]
	_check(beasts_before < Industry.BEASTS_FOR_MILL and Industry.draught_beasts(world, h) >= Industry.BEASTS_FOR_MILL
			and _first_of(few, mill_kinds) == WorldData.Structure.WINDMILL and _first_of(herd, mill_kinds) == WorldData.Structure.HORSE_MILL
			and _first_of(windy, mill_kinds) == WorldData.Structure.WINDMILL,
			"knowing windmills too, it would rather a windmill with %d beasts, a horse mill on the flat with %d, and a windmill on a rise"
			% [beasts_before, Industry.draught_beasts(world, h)])

	# A tech past the first number: shifts at a carpentry teach sawmills to a village that knows
	# watermills; it learns them, and cut off, forgets them before the watermills they need.
	_teach(towns, h, Knowledge.Tech.WATERMILLS)
	_teach(towns, h, Knowledge.Tech.FORESTRY)
	towns.wood[h] = 500.0
	towns.food[h] = 100.0 * towns.size[h]
	var carpenters := towns._building_spot(world, h, WorldData.Structure.CARPENTRY)
	world.structure[carpenters] = WorldData.Structure.CARPENTRY
	towns._count_buildings(world, h)
	var saws := Knowledge.Tech.SAWMILLS
	var k := h * count + saws
	var learnable := Knowledge.can_learn(towns.known[h], towns.known_more[h], saws)
	Artisans.work(world, h, carpenters, day)
	var taught := towns.lessons[k] > 0.0
	var felling := towns.lessons[k]
	towns.learn_by_doing(world, h, Towns.Job.WOOD, day)
	var felled := towns.lessons[k] > felling
	for lesson in 200:
		if towns.knows(h, saws):
			break
		towns.learn_lessons(world, h, saws, Knowledge.LESSONS[saws], day)
	var learned := towns.knows(h, saws) and towns.known_more[h] & Knowledge.bit(saws) != 0 \
			and Knowledge.NAMES[saws] in towns.known_names(h) \
			and _told(world, Chronicle.Kind.LEARNED, h, "learned to " + Knowledge.LEARNED[saws])
	var mills := Knowledge.Tech.WATERMILLS
	var year := day
	for tries in 2000:
		var only := Towns._roll(world, 2000003 + h, year, 100 + mills) < Knowledge.FORGET_CHANCE \
				and Towns._roll(world, 2000003 + h, year, 200 + saws) >= Knowledge.RELEARN_CHANCE
		for tech in count:
			if only and tech != mills and Knowledge.is_fragile(tech) and towns.knows(h, tech) \
					and Towns._roll(world, 2000003 + h, year, 100 + tech) < Knowledge.FORGET_CHANCE:
				only = false
		if only:
			break
		year += WorldData.DAYS_PER_YEAR
	towns._forget(world, h, year)
	var forgot := not towns.knows(h, saws) and towns.knows(h, mills) and towns.forgotten_more[h] == Knowledge.bit(saws) \
			and Knowledge.NAMES[saws] in towns.forgotten_names(h) \
			and _told(world, Chronicle.Kind.LEARNED, h, "forgot how to " + Knowledge.LEARNED[saws])
	var kept := towns.lessons[k]
	towns.learn_lessons(world, h, saws, 50.0, year)
	_check(towns.size[h] < Knowledge.KEPT_BY and learnable and taught and felled and learned and forgot
			and is_equal_approx(kept, Knowledge.LESSONS[saws] * Knowledge.KEPT_LESSONS) and towns.lessons[k] == kept,
			"shifts at a carpentry and felling teach a village sawmills; cut off, it forgets them before its watermills, and can't learn them again for now")

	# Guilds need fulling mills (in the second number) as well as town planning (in the first).
	var o := bands[2]
	_teach(towns, o, Knowledge.Tech.TOWN_PLANNING)
	var without_fulling := Knowledge.can_learn(towns.known[o], towns.known_more[o], Knowledge.Tech.GUILDS)
	_teach(towns, o, Knowledge.Tech.FULLING)
	var with_fulling := Knowledge.can_learn(towns.known[o], towns.known_more[o], Knowledge.Tech.GUILDS)
	_check(not without_fulling and with_fulling and towns.known_more[o] == Knowledge.bit(Knowledge.Tech.FULLING),
			"guilds can be learned only once a town knows both town planning and fulling mills")

	# What towns know past the first number, and what they're mending, load back exactly; towns in
	# older saves know none of it, and build all they have going up as new.
	towns.count_people(world)  # (Their sizes were made up.)
	towns.site_tile.append(carpentry)
	towns.site_town.append(t)
	towns.site_kind.append(WorldData.Structure.JOINERY)
	towns.site_work.append(1.0)
	towns.site_repair.append(1)
	var problems := WorldChecks.problems(world)
	world.name = "Manufacturing"
	var saved := WorldSaves.save(world) == OK
	var back := WorldSaves.load_world(world.save_id) if saved else null
	var older_known := -1
	if saved:
		var reader := FileAccess.open_compressed(WorldSaves._path(world.save_id), FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
		var parts := [reader.get_var(), reader.get_var(), reader.get_var(), reader.get_var()]
		reader.close()
		parts[0].version = 26
		for layer: String in WorldSaves.TOWN_LAYERS_27:
			parts[3].towns.erase(layer)
		for layer: String in WorldSaves.SITE_LAYERS_27:
			parts[3].sites.erase(layer)
		var writer := FileAccess.open_compressed(WorldSaves._path("version-26"), FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
		for part: Variant in parts:
			writer.store_var(part)
		writer.close()
		var older := WorldSaves.load_world("version-26")
		if older != null:
			WorldSimulation.prepare(older)
			older_known = 0
			for value in older.towns.known_more:
				older_known |= value
			for value in older.towns.forgotten_more:
				older_known |= value
			if older.towns.known_more.size() != older.towns.culture.size() \
					or older.towns.forgotten_more.size() != older.towns.culture.size() \
					or older.towns.site_repair.size() != older.towns.site_tile.size() or older.towns.site_repair.has(1):
				older_known = -1
		WorldSaves.delete("version-26")
		WorldSaves.delete(world.save_id)
	var kept_mending := back != null and back.towns.site_repair == towns.site_repair and towns.site_repair[-1] == 1
	towns._remove_site(towns.site_tile.size() - 1)
	_check(problems.is_empty() and back != null and back.towns.known_more == towns.known_more
			and back.towns.forgotten_more == towns.forgotten_more and kept_mending and older_known == 0,
			"what towns know and have forgotten past the first number, and what they're mending, loads back exactly, and towns in older saves know none of it%s" % (
			"" if problems.is_empty() else " (" + "; ".join(problems) + ")"))

	# Under roofs of tile, fire spreads from house to house a quarter as often.
	world.day = 4 * WorldData.DAYS_PER_MONTH  # Summer.
	_set_weather(world, -1, 0, 0.0)
	var cluster := PackedInt32Array()
	var stood := PackedInt32Array()
	for i in Towns._tiles_within(world, at, 2):
		if i != at:
			cluster.append(i)
			stood.append(world.structure[i])
	var brickworks: int = placed[WorldData.Structure.BRICKWORKS]
	var burned := [0, 0]
	for tiled in 2:
		world.structure[brickworks] = WorldData.Structure.BRICKWORKS if tiled == 1 else WorldData.Structure.NONE
		for fire in 16:
			for i in cluster:
				world.structure[i] = WorldData.Structure.HUT
				BuildingStyles.forget(world, i)
			towns._count_buildings(world, t)
			towns._burn(world, t, cluster[0], world.day + fire)
			for i in cluster:
				if world.structure[i] == WorldData.Structure.DAMAGED_HUT:
					burned[tiled] += 1
	for c in cluster.size():
		world.structure[cluster[c]] = stood[c]
		BuildingStyles.forget(world, cluster[c])
	world.structure[brickworks] = WorldData.Structure.BRICKWORKS
	towns._count_buildings(world, t)
	_check(burned[1] >= 16 and burned[1] < burned[0] and Industry.TILED_SPREAD < 1.0,
			"under roofs of tile, 16 fires burn %d huts, against %d under thatch" % [burned[1], burned[0]])


## Strips the land round a town bare: no wild food, forage or fish for a while.
func _strip(world: WorldData, t: int) -> void:
	var grown := Wildlife.growing_days(world.day)
	for i in Towns._tiles_within(world, world.towns.home[t], Humans.FORAGE_RANGE + 3):
		world.forage[i] = 0.0
		world.forage_grown[i] = grown
		world.food[i] = 0.0


## Lays all of town `t`'s road works, as its road builders would, a day's work at a time.
func _lay_roads(world: WorldData, t: int) -> void:
	var at := world.road_works.next_tile(world, t)
	for n in 2000:
		if at < 0:
			return
		at = world.road_works.work_on(world, t, at, 1.0)


## The tiles within `reach` of tile `home` with a road of `kind`.
func _roads_within(world: WorldData, home: int, reach: int, kind: int) -> PackedInt32Array:
	var found := PackedInt32Array()
	for i in Towns._tiles_within(world, home, reach):
		if world.roads[i] & Roads.KIND == kind:
			found.append(i)
	return found


## Adds or takes away people of the town army `k` is besieging until neither side is strong
## enough to fight it out: the army can't storm the walls, and the town can't sally out.
func _stalemate(world: WorldData, k: int, seed_value: int) -> void:
	var armies := world.armies
	var town := armies.target[k]
	for tries in 60:
		var attack := Armies._army_strength(world, armies.members[k], armies.realm[k])
		var defence := Armies._town_strength(world, town) * Diplomacy.AT_HOME
		if Armies._odds(defence, attack) >= Armies.SALLY_ODDS - 0.1:
			world.people.remove(world, world.people.members(town)[0], People.Death.ILLNESS)
		elif Armies._odds(attack, defence * Walls.defence(world, town, armies.realm[k])) >= Armies.STORM_ODDS - 0.1:
			_add_men(world, town, 1, seed_value + tries)
		else:
			return


## Adds `n` grown men to town `t`, at its camp.
func _add_men(world: WorldData, t: int, n: int, seed_value: int) -> void:
	for k in n:
		world.people.add(world, t, world.towns.home[t], world.day - 25 * WorldData.DAYS_PER_YEAR, true, seed_value + k)


## Temples grow and spread (docs/humans-plan.md, Phase 10, part 5): rebuilt in stone and then
## as a great temple, with modules beside it (Modules).
func _check_temples() -> void:
	var structures := WorldData.Structure.size()
	var sprite_rows: Array = load("res://tools/draw_tiles.gd").ROWS
	var sizes := Modules.Kind.size()
	var tables := Modules.CORES.size() == sizes and Modules.TECHS.size() == sizes and Modules.LEAST_PEOPLE.size() == sizes \
			and Modules.OF_STONE.size() == sizes and Modules.CHOICES.size() == sizes and Modules.BUILT_AS.size() == sizes \
			and Modules.KIND_NAMES.size() == sizes and Modules.SACRED_PLACES.size() == Faiths.Spirit.size()
	for kind: int in [WorldData.Structure.GREAT_TEMPLE, WorldData.Structure.PRIESTS_HOUSE, WorldData.Structure.TEMPLE_TOWER]:
		tables = tables and kind < structures and Towns.BUILDING_NAMES.has(kind) and Towns.LASTING.has(kind) \
				and BuildingStyles.kind_of(kind) >= 0 and WorldData.SOLID[kind] == 1 and Humans.BUILD_DAYS[kind] > 0.0 \
				and not Humans.FIRE_CATCHES.has(kind) and not Towns.DAMAGED.has(kind) \
				and WorldSimulation.RUIN_LASTS.has(kind)
	for place: int in Modules.SACRED_PLACES:
		tables = tables and place < structures and Modules.kind_of(place) == Modules.Kind.SACRED_PLACE \
				and Towns.LEFT_STANDING.has(place) and BuildingStyles.kind_of(place) < 0 \
				and Towns.BUILDING_NAMES.has(place) and Modules.TOLD.has(place) and WorldData.SOLID[place] == 0 \
				and sprite_rows.has(WorldData.Structure.keys()[place].to_lower()) and Humans.BUILD_DAYS[place] > 0.0
	_check(tables, "a great temple, a priests' house, a tower and the five sacred places have their names, costs and drawings, and none of them burns")

	# A village with a neighbour near enough for its festivals; it follows a faith of the old
	# forest, knows priests and sacred places, and has stone near its camp.
	var world := WorldGenerator.generate(_settings(1234))
	WorldSimulation.prepare(world)
	var towns := world.towns
	var faiths := world.faiths
	var day := world.day
	var t := -1
	var guest := -1
	for b in _live_bands(world):
		for o in world.relations.acquaintances(b):
			if t < 0 and towns.culture[o] >= 0 \
					and PathFinder.distance(world, towns.home[o], towns.home[b]) <= Faiths.FESTIVAL_RANGE:
				t = b
				guest = o
	if not _check(t >= 0, "a village has a neighbour near enough for its festivals"):
		return
	_plain_ways(world, t)
	towns.settled[t] = 2
	towns.size[t] = 120
	towns.wood[t] = 1000.0
	towns.stone[t] = 1000.0
	towns.clay[t] = 1000.0
	towns.food[t] = 100.0 * towns.size[t]
	towns._stones[t] = PackedInt32Array([towns.home[t]])
	for tech: int in [Knowledge.Tech.PRIESTS, Knowledge.Tech.SACRED_PLACES, Knowledge.Tech.FESTIVALS]:
		_teach(towns, t, tech)
	var f := faiths.found(world, t, day)
	faiths.spirit[f] = Faiths.Spirit.FOREST
	# Its temple on the edge of its rings, a tile within them beside it (`inner`), and one past
	# them (`outer`); every other tile round it a street for now.
	var home := towns.home[t]
	var lanes := towns.lanes_of(world, t)
	var core := -1
	var inner := -1
	var outer := -1
	for i in Walls.ring(world, home, towns.radius[t]):
		if core >= 0 or lanes.has(i):
			continue
		var a := -1
		var b := -1
		for next in Towns._around(world, i):
			if PathFinder.distance(world, home, next) <= towns.radius[t]:
				if a < 0 and not lanes.has(next) and next != home:
					a = next
			elif b < 0:
				b = next
		if a >= 0 and b >= 0:
			core = i
			inner = a
			outer = b
	for i: int in [core, inner, outer]:
		world.terrain[i] = WorldData.Terrain.GRASS
		world.vegetation[i] = WorldData.Vegetation.NONE
		world.structure[i] = WorldData.Structure.NONE
		world.roads[i] = 0
	for next in Towns._around(world, core):
		world.roads[next] = Roads.Kind.DIRT
	world.structure[core] = WorldData.Structure.TEMPLE
	towns._count_buildings(world, t)
	var kinds: Array[int] = []
	var scores: Array[float] = []
	towns.wanted_buildings(world, t, kinds, scores)
	var wants := kinds.has(WorldData.Structure.PRIESTS_HOUSE) and kinds.has(WorldData.Structure.GROVE) \
			and not kinds.has(WorldData.Structure.TEMPLE_TOWER) and not kinds.has(-WorldData.Structure.GREAT_TEMPLE)
	var boxed := Modules.spot(world, t, WorldData.Structure.PRIESTS_HOUSE)
	world.roads[inner] = 0
	var open_spot := Modules.spot(world, t, WorldData.Structure.GROVE)
	world.structure[inner] = WorldData.Structure.HOUSE
	world.roads[outer] = 0
	world.terrain[outer] = WorldData.Terrain.FARMLAND
	var field_spot := Modules.spot(world, t, WorldData.Structure.GROVE)
	world.roads[outer] = Roads.Kind.DIRT
	var house_spot := Modules.spot(world, t, WorldData.Structure.PRIESTS_HOUSE)
	world.roads[outer] = 0
	_check(core >= 0 and towns.temple(t) == WorldData.Structure.TEMPLE and towns.temple_at(t) == core and wants
			and boxed < 0 and open_spot == inner and field_spot == outer and house_spot == inner,
			"a village with a temple wants a priests' house and a grove for the old forest, and finds room for them beside it: open ground, else a field past its rings, else a house")

	# It plants the grove on the field, cleared for it, and builds the priests' house where the
	# house stood, whose household it shelters; the chronicle tells of each.
	towns._count_buildings(world, t)
	var homes := towns._huts[t]
	towns._begin_site(world, t, WorldData.Structure.GROVE, outer, 1.0)
	var cleared := world.terrain[outer] == WorldData.Terrain.DIRT and not towns._fields[t].has(outer)
	towns.build(world, t, outer, Humans.BUILD_DAYS[WorldData.Structure.GROVE], day)
	towns._begin_site(world, t, WorldData.Structure.PRIESTS_HOUSE, inner, 1.0)
	towns.build(world, t, inner, Humans.BUILD_DAYS[WorldData.Structure.PRIESTS_HOUSE], day)
	_check(world.structure[outer] == WorldData.Structure.GROVE and world.structure[inner] == WorldData.Structure.PRIESTS_HOUSE
			and cleared and Modules.count(towns, t, Modules.Kind.SACRED_PLACE) == 1
			and Modules.count(towns, t, Modules.Kind.PRIESTS_HOUSE) == 1 and towns._huts[t] == homes
			and TerrainLayer._code(world, outer) & 31 != TerrainLayer.Feature.CAMP_GROUND
			and _told(world, Chronicle.Kind.BUILT, t, "planted a sacred grove beside their temple, for " + faiths.name_of(f))
			and _told(world, Chronicle.Kind.BUILT, t, "beside their temple for its priests"),
			"it plants the grove on a field past its rings, cleared for it, and builds the priests' house where a house stood, sheltering its household; the chronicle tells of each")

	# It grows: in stone once it knows masonry, with room for a tower; in a town of
	# GREAT_TEMPLE_SIZE, as a great temple with room for two; its modules still beside it.
	towns._stones[t] = PackedInt32Array([home])
	_teach(towns, t, Knowledge.Tech.MASONRY)
	kinds.clear()
	towns.wanted_buildings(world, t, kinds, scores)
	var to_stone := kinds.has(-WorldData.Structure.STONE_TEMPLE) \
			and towns._outdated(world, t, WorldData.Structure.STONE_TEMPLE) == core
	towns._begin_site(world, t, WorldData.Structure.STONE_TEMPLE, core, 1.0)
	towns.build(world, t, core, Humans.BUILD_DAYS[WorldData.Structure.STONE_TEMPLE], day)
	kinds.clear()
	towns.wanted_buildings(world, t, kinds, scores)
	var small := not kinds.has(-WorldData.Structure.GREAT_TEMPLE) and kinds.has(WorldData.Structure.TEMPLE_TOWER) \
			and Modules.room_for(towns, t, Modules.Kind.TOWER) == 1
	towns.size[t] = Humans.GREAT_TEMPLE_SIZE
	kinds.clear()
	towns.wanted_buildings(world, t, kinds, scores)
	var to_great := kinds.has(-WorldData.Structure.GREAT_TEMPLE) \
			and towns._outdated(world, t, WorldData.Structure.GREAT_TEMPLE) == core
	towns._begin_site(world, t, WorldData.Structure.GREAT_TEMPLE, core, 1.0)
	towns.build(world, t, core, Humans.BUILD_DAYS[WorldData.Structure.GREAT_TEMPLE], day)
	var image := TerrainLayer.build_structures(world)
	_check(to_stone and small and to_great and towns.temple(t) == WorldData.Structure.GREAT_TEMPLE
			and towns.temple_at(t) == core and Modules.count(towns, t, Modules.Kind.PRIESTS_HOUSE) == 1
			and Modules.count(towns, t, Modules.Kind.SACRED_PLACE) == 1 and Modules.room_for(towns, t, Modules.Kind.TOWER) == 2
			and roundi(image.get_pixelv(world.cell_of(core)).r * 255.0) == WorldData.Structure.GREAT_TEMPLE
			and _told(world, Chronicle.Kind.BUILT, t, "stone temple grew into a great temple to " + faiths.name_of(f)),
			"knowing masonry, it rebuilds its temple in stone, with room for a tower; at %d people, as a great temple, with room for two, its modules still beside it" % Humans.GREAT_TEMPLE_SIZE)

	# What they do: the great temple, its priests and its grove hold the town to its faith, and
	# its tower makes the faith pull harder on others.
	var third := -1
	for next in Towns._around(world, core):
		if third < 0 and next != inner and next != outer and not lanes.has(next):
			third = next
	world.roads[third] = 0
	world.terrain[third] = WorldData.Terrain.GRASS
	world.vegetation[third] = WorldData.Vegetation.NONE
	world.structure[third] = WorldData.Structure.NONE
	var tower := Modules.spot(world, t, WorldData.Structure.TEMPLE_TOWER)
	if tower >= 0:
		world.structure[tower] = WorldData.Structure.TEMPLE_TOWER
	towns._count_buildings(world, t)
	var hold := Faiths.temple_hold(towns, t)
	var pull := Faiths.temple_pull(towns, t)
	_check(tower == third and Modules.count(towns, t, Modules.Kind.TOWER) == 1
			and is_equal_approx(hold, Faiths.HOLD_GREAT_TEMPLE + Modules.HOLD_PRIESTS + Modules.HOLD_SACRED)
			and is_equal_approx(pull, Faiths.PULL_GREAT_TEMPLE * Modules.PULL_TOWER),
			"a great temple, its priests' house and its grove hold the town to its faith (%.1f), and its tower makes the faith pull harder (%.2f)" % [hold, pull])

	# Its priests keep its learning: it forgets its fragile techs half as often (over a
	# thousand years, as a few hundred of one town's rolls can stray).
	var forgot := [0, 0]
	for priests in 2:
		world.structure[inner] = WorldData.Structure.PRIESTS_HOUSE if priests == 1 else WorldData.Structure.HOUSE
		towns._count_buildings(world, t)
		for year in 1000:
			_teach(towns, t, Knowledge.Tech.MASONRY)
			_teach(towns, t, Knowledge.Tech.WATERMILLS)
			towns._forget(world, t, day + year * WorldData.DAYS_PER_YEAR)
			forgot[priests] += 0 if towns.knows(t, Knowledge.Tech.WATERMILLS) else 1
	world.structure[inner] = WorldData.Structure.PRIESTS_HOUSE
	towns._count_buildings(world, t)
	_check(forgot[1] > 0 and forgot[1] < forgot[0] * 0.75,
			"a town with a priests' house forgets its fragile techs about half as often (watermills: %d times in 1,000 years against %d)" % [forgot[1], forgot[0]])

	# Its festivals draw more from each town of its faith that comes.
	towns.faith[guest] = f
	world.day = Faiths.FESTIVAL_MONTHS[0] * WorldData.DAYS_PER_MONTH + 2
	Faiths.festival(world, t, world.day)
	var went := -1
	for k in world.parties.count():
		if world.parties.from[k] == guest and world.parties.kind[k] == Parties.Kind.FESTIVAL:
			went = world.parties.members[k].size()
	_check(went == Faiths.FESTIVAL_GUESTS + Modules.SACRED_GUESTS,
			"a temple with its sacred place draws %d to its festival from a town of its faith (%d)" % [
			Faiths.FESTIVAL_GUESTS + Modules.SACRED_GUESTS, went])

	# When the town goes, its great temple, priests' house and tower fall into ruin, remembered
	# as what they were, even past its rings; its grove stands on.
	towns._strike_camp(world, t)
	_check(world.structure[core] == WorldData.Structure.RUIN
			and BuildingStyles.former(world, core) == WorldData.Structure.GREAT_TEMPLE
			and world.structure[inner] == WorldData.Structure.RUIN
			and BuildingStyles.former(world, inner) == WorldData.Structure.PRIESTS_HOUSE
			and world.structure[third] == WorldData.Structure.RUIN
			and BuildingStyles.former(world, third) == WorldData.Structure.TEMPLE_TOWER
			and world.structure[outer] == WorldData.Structure.GROVE,
			"when its town goes, a great temple, its priests' house and tower fall into ruin as what they were; its grove stands on")


## Rulers' tombs (docs/humans-plan.md, Phase 10, part 5): a ruling house's barrow, or stone
## tomb, raised when its first chief dies in power, and rebuilt as a royal tomb (Tombs).
func _check_tombs() -> void:
	var structures := WorldData.Structure.size()
	var sprite_rows: Array = load("res://tools/draw_tiles.gd").ROWS
	var tables := Tombs.KINDS.size() == 3 and Tombs.TOLD.size() == 3 and sprite_rows.has("barrow") \
			and Towns.LEFT_STANDING.has(WorldData.Structure.BARROW) and BuildingStyles.kind_of(WorldData.Structure.BARROW) < 0
	for kind: int in Tombs.KINDS:
		tables = tables and kind < structures and Towns.BUILDING_NAMES.has(kind) and Humans.BUILD_DAYS[kind] > 0.0 \
				and Tombs.is_tomb(kind) and Towns.FAR.has(kind) and not Humans.FIRE_CATCHES.has(kind) \
				and not Towns.DAMAGED.has(kind)
	for kind: int in [WorldData.Structure.TOMB, WorldData.Structure.ROYAL_TOMB]:
		tables = tables and Towns.LASTING.has(kind) and BuildingStyles.kind_of(kind) >= 0 \
				and WorldSimulation.RUIN_LASTS.get(kind, 0.0) > WorldSimulation.RUIN_LASTS[WorldData.Structure.KEEP]
	_check(tables, "a barrow, a stone tomb and a royal tomb have their names, costs and drawings, none burns, and the stone ones' ruins outlast a keep's")

	# A village ruled by chiefs, its first chief dying in power.
	var world := WorldGenerator.generate(_settings(1234))
	WorldSimulation.prepare(world)
	var towns := world.towns
	var people := world.people
	var day := world.day
	var t := _live_bands(world)[0]
	_plain_ways(world, t)
	towns.settled[t] = 2
	towns.wood[t] = 1000.0
	towns.stone[t] = 1000.0
	towns.clay[t] = 1000.0
	towns.food[t] = 100.0 * towns.size[t]
	towns._stones[t] = PackedInt32Array()
	_teach(towns, t, Knowledge.Tech.CHIEFDOMS)
	Leaders._first_chief(world, t, day)
	var house := towns.ruling_house[t]
	var chief := towns.leader[t]
	var kinds: Array[int] = []
	var scores: Array[float] = []
	towns.wanted_buildings(world, t, kinds, scores)
	var none_yet := house >= 0 and world.house_tomb.size() == world.houses.size() and world.house_tomb[house] == -1 \
			and towns.tomb_owed[t] == -1 and not kinds.has(WorldData.Structure.BARROW)
	people.remove(world, chief, People.Death.OLD_AGE)
	kinds.clear()
	towns.wanted_buildings(world, t, kinds, scores)
	var owed := towns.tomb_owed[t] == house and kinds.has(WorldData.Structure.BARROW) \
			and not kinds.has(WorldData.Structure.TOMB)
	# Where: open ground past its rings, a rise first.
	var spot := Tombs.spot(world, t)
	var home := towns.home[t]
	var hill := -1
	for i in Towns._tiles_within(world, home, towns.field_far(t)):
		var distance := PathFinder.distance(world, home, i)
		if hill < 0 and i != spot and distance >= towns.field_near(t) and world.roads[i] == 0 and Towns.sowable(world, i) \
				and world.regions[i] == world.regions[home]:
			hill = i
	if hill >= 0:
		world.terrain[hill] = WorldData.Terrain.HILLS
	var on_hill := Tombs.spot(world, t)
	var distance_out := PathFinder.distance(world, home, on_hill) if on_hill >= 0 else -1
	_check(none_yet and owed and spot >= 0 and hill >= 0 and on_hill == hill and distance_out >= towns.field_near(t)
			and distance_out <= towns.field_far(t),
			"when the first chief of a house dies in power, their village owes the house a tomb, and wants a barrow for it, out past its rings on a rise")

	# It raises the barrow, the house's tomb from now on, which holds the town to its rule.
	towns._begin_site(world, t, WorldData.Structure.BARROW, on_hill, 1.0)
	towns.build(world, t, on_hill, Humans.BUILD_DAYS[WorldData.Structure.BARROW], day)
	var house_name := Leaders.house_name(world, house)
	var raised := world.structure[on_hill] == WorldData.Structure.BARROW and world.house_tomb[house] == on_hill \
			and towns.tomb_owed[t] == -1 and Tombs.of_house(world, house) == on_hill \
			and _told(world, Chronicle.Kind.BUILT, t, "raised a barrow for the dead of " + house_name)
	kinds.clear()
	towns.wanted_buildings(world, t, kinds, scores)
	var drift: Array[float] = []
	for standing in 2:
		world.structure[on_hill] = WorldData.Structure.BARROW if standing == 1 else WorldData.Structure.NONE
		towns.legitimacy[t] = 50.0
		Leaders._drift(world, t, day)
		drift.append(towns.legitimacy[t])
	world.structure[on_hill] = WorldData.Structure.BARROW
	var image := TerrainLayer.build_structures(world)
	_check(raised and not kinds.has(WorldData.Structure.BARROW) and is_equal_approx(Tombs.legitimacy(world, t), Tombs.LEGITIMACY)
			and is_equal_approx(drift[1] - drift[0], Tombs.LEGITIMACY * Leaders.DRIFT)
			and roundi(image.get_pixelv(world.cell_of(on_hill)).r * 255.0) == WorldData.Structure.BARROW,
			"it raises the barrow, drawn there, and the chronicle tells of it; while it stands, the house holds the town the more firmly (%.1f against %.1f)" % [
			drift[1], drift[0]])

	# Made a kingdom's capital, knowing masonry with stone near camp, it rebuilds the barrow as a
	# royal tomb, in place.
	_teach(towns, t, Knowledge.Tech.MASONRY)
	towns._stones[t] = PackedInt32Array([home])
	kinds.clear()
	towns.wanted_buildings(world, t, kinds, scores)
	var not_yet := not kinds.has(-WorldData.Structure.ROYAL_TOMB)
	towns.kingdom_since[t] = day
	kinds.clear()
	towns.wanted_buildings(world, t, kinds, scores)
	var royal := not_yet and kinds.has(-WorldData.Structure.ROYAL_TOMB) \
			and towns._outdated(world, t, WorldData.Structure.ROYAL_TOMB) == on_hill
	towns._begin_site(world, t, WorldData.Structure.ROYAL_TOMB, on_hill, 1.0)
	towns.build(world, t, on_hill, Humans.BUILD_DAYS[WorldData.Structure.ROYAL_TOMB], day)
	_check(royal and world.structure[on_hill] == WorldData.Structure.ROYAL_TOMB and world.house_tomb[house] == on_hill
			and is_equal_approx(Tombs.legitimacy(world, t), Tombs.ROYAL_LEGITIMACY)
			and _told(world, Chronicle.Kind.BUILT, t, "rebuilt the tomb of %s as a royal tomb" % house_name),
			"a kingdom's capital that knows masonry rebuilds its house's barrow as a royal tomb, in place, and it lends the house more")

	# A new house comes to rule it; its first chief dies, and it builds them a stone tomb,
	# beside the royal tomb, so the town has a burial ground.
	var heir := -1
	for i in people.members(t):
		if heir < 0 and not people.is_child(i, day):
			heir = i
	people.house[heir] = -1
	towns.leader[t] = heir
	towns.leader_born[t] = people.born[heir]
	var second := Leaders._found_house(world, t, heir)
	people.remove(world, heir, People.Death.KILLED)
	kinds.clear()
	towns.wanted_buildings(world, t, kinds, scores)
	var stone_spot := Tombs.spot(world, t)
	var beside := false
	for next in Towns._around(world, stone_spot):
		beside = beside or next == on_hill
	towns._begin_site(world, t, WorldData.Structure.TOMB, stone_spot, 1.0)
	towns.build(world, t, stone_spot, Humans.BUILD_DAYS[WorldData.Structure.TOMB], day)
	_check(second != house and towns.tomb_owed[t] == -1 and kinds.has(WorldData.Structure.TOMB) and beside
			and world.structure[stone_spot] == WorldData.Structure.TOMB and world.house_tomb[second] == stone_spot
			and world.house_tomb[house] == on_hill and is_equal_approx(Tombs.legitimacy(world, t), Tombs.LEGITIMACY)
			and _told(world, Chronicle.Kind.BUILT, t, "built a stone tomb for the dead of " + Leaders.house_name(world, second))
			and WorldChecks.problems(world).is_empty(),
			"a new house's first chief dies, and the town, knowing masonry, builds them a stone tomb beside the royal tomb")

	# The tombs survive a save; a save from before them has none.
	world.name = "Tombs"
	var saved := WorldSaves.save(world) == OK
	var back := WorldSaves.load_world(world.save_id) if saved else null
	var tombless: WorldData = null
	if saved:
		var reader := FileAccess.open_compressed(WorldSaves._path(world.save_id), FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
		var parts := [reader.get_var(), reader.get_var(), reader.get_var(), reader.get_var()]
		reader.close()
		parts[3].erase("house_tomb")
		parts[3].towns.erase("tomb_owed")
		var writer := FileAccess.open_compressed(WorldSaves._path("tombless"), FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
		for part: Variant in parts:
			writer.store_var(part)
		writer.close()
		tombless = WorldSaves.load_world("tombless")
		if tombless != null:
			WorldSimulation.prepare(tombless)
		WorldSaves.delete("tombless")
		WorldSaves.delete(world.save_id)
	_check(back != null and back.house_tomb == world.house_tomb and back.towns.tomb_owed == towns.tomb_owed
			and tombless != null and tombless.house_tomb.size() == tombless.houses.size()
			and tombless.house_tomb.count(-1) == tombless.houses.size()
			and tombless.towns.tomb_owed.count(-1) == tombless.towns.tomb_owed.size()
			and tombless.towns.leader_born == towns.leader_born and tombless.towns.leader_since == towns.leader_since
			and tombless.towns.shaman_born == towns.shaman_born and tombless.towns.legitimacy == towns.legitimacy,
			"houses' tombs and the tombs towns owe load back exactly; a save from before tombs has none, and keeps its leaders")

	# When the town goes, its royal and stone tombs fall into ruin, remembered as what they were;
	# a barrow stands on.
	var mound := -1
	for i in Towns._tiles_within(world, home, towns.field_far(t)):
		if mound < 0 and PathFinder.distance(world, home, i) > towns.radius[t] and Towns.sowable(world, i) and world.roads[i] == 0:
			mound = i
	world.structure[mound] = WorldData.Structure.BARROW
	towns._strike_camp(world, t)
	_check(world.structure[on_hill] == WorldData.Structure.RUIN
			and BuildingStyles.former(world, on_hill) == WorldData.Structure.ROYAL_TOMB
			and world.structure[stone_spot] == WorldData.Structure.RUIN
			and BuildingStyles.former(world, stone_spot) == WorldData.Structure.TOMB
			and world.structure[mound] == WorldData.Structure.BARROW and Tombs.of_house(world, house) < 0,
			"when its town goes, its royal tomb and stone tomb fall into ruin as what they were, and a barrow stands on")


## What a town puts up in its square (docs/humans-plan.md, Phase 10, part 5): a fountain, a
## ruler's statue and a monument to its victories (Decorations).
func _check_decorations() -> void:
	var sprite_rows: Array = load("res://tools/draw_tiles.gd").ROWS
	var tables := Decorations.BUILT_AS.size() == Decorations.Kind.size() \
			and Decorations.CHOICES.size() == Decorations.Kind.size() \
			and Towns.LASTING.has(WorldData.Structure.FOUNTAIN) and Towns.LEFT_STANDING.has(WorldData.Structure.STATUE) \
			and Towns.LEFT_STANDING.has(WorldData.Structure.MONUMENT)
	for kind: int in Decorations.BUILT_AS:
		tables = tables and kind < WorldData.Structure.size() and Towns.BUILDING_NAMES.has(kind) \
				and Humans.BUILD_DAYS[kind] > 0.0 and WorldData.SOLID[kind] == 0 and BuildingStyles.kind_of(kind) < 0 \
				and sprite_rows.has(WorldData.Structure.keys()[kind].to_lower()) and not Humans.FIRE_CATCHES.has(kind) \
				and TerrainLayer.IN_THE_OPEN.has(kind)
	_check(tables, "a fountain, a statue and a victory monument have their names, costs and drawings, none burns, and none is in the way")

	# A town of three rings, its square round its fire paved in stone, its main streets running
	# out from three of its six tiles.
	var world := WorldGenerator.generate(_settings(1234))
	WorldSimulation.prepare(world)
	var towns := world.towns
	var day := world.day
	var t := _live_bands(world)[0]
	_plain_ways(world, t)
	towns.settled[t] = 2
	towns.radius[t] = Towns.BASE_RADIUS + 1
	towns.wood[t] = 1000.0
	towns.stone[t] = 1000.0
	towns.clay[t] = 1000.0
	towns.food[t] = 100.0 * towns.size[t]
	var home := towns.home[t]
	var square := PackedInt32Array()
	for direction in 6:
		var at := world.neighbour_table[home * 6 + direction]
		square.append(at)
		world.structure[at] = WorldData.Structure.NONE
		world.roads[at] = Roads.Kind.STONE
		var on := world.neighbour_table[at * 6 + direction]
		world.roads[on] = Roads.Kind.STONE if direction % 2 == 0 else 0
	towns._count_buildings(world, t)
	var kinds: Array[int] = []
	var scores: Array[float] = []
	towns.wanted_buildings(world, t, kinds, scores)
	var unplanned := not kinds.has(WorldData.Structure.FOUNTAIN)
	_teach(towns, t, Knowledge.Tech.TOWN_PLANNING)
	_teach(towns, t, Knowledge.Tech.MASONRY)
	_set_size(world, t, TownPlans.TOWN_SIZE - 1)  # Too few for a square (TownPlans.lays_square).
	kinds.clear()
	towns.wanted_buildings(world, t, kinds, scores)
	unplanned = unplanned and not kinds.has(WorldData.Structure.FOUNTAIN)
	_set_size(world, t, TownPlans.TOWN_SIZE)
	kinds.clear()
	towns.wanted_buildings(world, t, kinds, scores)
	var fountain := Decorations.spot(world, t)
	var before := Unrest.cheer_of(world, t, day)
	towns._begin_site(world, t, WorldData.Structure.FOUNTAIN, fountain, 1.0)
	towns.build(world, t, fountain, Humans.BUILD_DAYS[WorldData.Structure.FOUNTAIN], day)
	var image := TerrainLayer.build_structures(world)
	_check(unplanned and kinds.has(WorldData.Structure.FOUNTAIN) and not kinds.has(WorldData.Structure.STATUE)
			and not kinds.has(WorldData.Structure.MONUMENT) and fountain == square[1]
			and world.structure[fountain] == WorldData.Structure.FOUNTAIN and world.roads[fountain] == Roads.Kind.STONE
			and Decorations.has(towns, t, Decorations.Kind.FOUNTAIN)
			and is_equal_approx(Unrest.cheer_of(world, t, day) - before, Decorations.FOUNTAIN_CHEER)
			and roundi(image.get_pixelv(world.cell_of(fountain)).r * 255.0) == WorldData.Structure.FOUNTAIN
			and _told(world, Chronicle.Kind.BUILT, t, "built a fountain in their square"),
			"a planned town of 100 that knows masonry builds a fountain on its paved square, off its main streets, and it cheers its people; one of 99 doesn't")

	# Once its chief has ruled it a good while, it raises a statue of them, which lends their
	# rule legitimacy.
	_teach(towns, t, Knowledge.Tech.CHIEFDOMS)
	Leaders._first_chief(world, t, day)
	var chief := towns.leader[t]
	kinds.clear()
	towns.wanted_buildings(world, t, kinds, scores)
	var newly := not kinds.has(WorldData.Structure.STATUE)
	towns.leader_since[t] = world.day - Decorations.STATUE_REIGN * WorldData.DAYS_PER_YEAR
	kinds.clear()
	towns.wanted_buildings(world, t, kinds, scores)
	var statue := Decorations.spot(world, t)
	towns._begin_site(world, t, WorldData.Structure.STATUE, statue, 1.0)
	towns.build(world, t, statue, Humans.BUILD_DAYS[WorldData.Structure.STATUE], day)
	var drift: Array[float] = []
	for standing in 2:
		world.structure[statue] = WorldData.Structure.STATUE if standing == 1 else WorldData.Structure.NONE
		towns._count_buildings(world, t)
		towns.legitimacy[t] = 50.0
		Leaders._drift(world, t, day)
		drift.append(towns.legitimacy[t])
	world.structure[statue] = WorldData.Structure.STATUE
	towns._count_buildings(world, t)
	_check(newly and kinds.has(WorldData.Structure.STATUE) and statue == square[3]
			and Decorations.has(towns, t, Decorations.Kind.STATUE)
			and is_equal_approx(drift[1] - drift[0], Decorations.STATUE_LEGITIMACY * Leaders.DRIFT)
			and _told(world, Chronicle.Kind.BUILT, t, "raised a statue of %s, their chief, in their square" % world.people.names[chief]),
			"once its chief has ruled it ten years, it raises a statue of them in its square, which lends their rule legitimacy")

	# A realm's capital, its glory high from battles won, raises a monument to its victories,
	# which holds the realm together once the glory has faded.
	var r := world.history.begin(world, t, day)
	kinds.clear()
	towns.wanted_buildings(world, t, kinds, scores)
	var inglorious := not kinds.has(WorldData.Structure.MONUMENT)
	world.history.glory[r] = Decorations.MONUMENT_GLORY
	kinds.clear()
	towns.wanted_buildings(world, t, kinds, scores)
	var monument := Decorations.spot(world, t)
	towns._begin_site(world, t, WorldData.Structure.MONUMENT, monument, 1.0)
	towns.build(world, t, monument, Humans.BUILD_DAYS[WorldData.Structure.MONUMENT], day)
	world.history.glory[r] = 0.0
	var remembered := false
	for reason: Array in Realms.cohesion_reasons(world, t, day):
		remembered = remembered or (reason[0] == "a victory monument" and is_equal_approx(reason[1], Decorations.MONUMENT_COHESION))
	_check(inglorious and kinds.has(WorldData.Structure.MONUMENT) and monument == square[5] and remembered
			and Decorations.spot(world, t) == square[0]
			and _told(world, Chronicle.Kind.BUILT, t, "raised a monument to their victories in their square"),
			"a realm's capital, glorious from battles won, raises a monument to its victories, which holds its realm together after the glory fades")

	# When the town goes, its fountain falls into ruin; its statue and monument stand on.
	towns._strike_camp(world, t)
	_check(world.structure[fountain] == WorldData.Structure.RUIN
			and BuildingStyles.former(world, fountain) == WorldData.Structure.FOUNTAIN
			and world.structure[statue] == WorldData.Structure.STATUE and world.structure[monument] == WorldData.Structure.MONUMENT,
			"when its town goes, its fountain falls into ruin, and its statue and monument stand on")


## Towns that grow into cities, part 1 (docs/humans-plan.md): room to grow. Barns, pens,
## pits, racks and smelters go out in a town's yards, and those within its rings are moved out
## for the room; a village short of shelter with no room grows a ring; streets keep to their
## lines, in proportion, and wait for homes with nowhere to go; and everyone wants shelter.
func _check_growth() -> void:
	var tables := TownPlans.GROW_LEAST.size() == Roads.MOST_RADIUS - Towns.BASE_RADIUS \
			and TownPlans.TOWN_SIZE < TownPlans.CITY_SIZE
	for kind: int in TownPlans.YARDS + TownPlans.MOVED_OUT:
		tables = tables and TownPlans.YARD_KINDS.has(kind)
	for kind: int in TownPlans.YARDS:
		tables = tables and not Towns.CENTRAL_BUILDINGS.has(kind) and not Towns.FAR.has(kind)
	_check(tables, "what goes in a town's yards, what it moves out to them, and the sizes it grows at are all in order")

	var world := WorldGenerator.generate(_settings(1234))
	WorldSimulation.prepare(world)
	var towns := world.towns
	var day := world.day
	var t := _live_bands(world)[0]
	var home := towns.home[t]
	_plain_ways(world, t)
	_open_ground(world, home, 7)
	towns.settled[t] = 2
	for tech: int in [Knowledge.Tech.HUTS, Knowledge.Tech.STORAGE, Knowledge.Tech.DRYING, Knowledge.Tech.BARNS]:
		_teach(towns, t, tech)
	towns.wood[t] = 5000.0
	towns.stone[t] = 5000.0
	towns.clay[t] = 5000.0
	towns.food[t] = 100.0 * towns.size[t]
	_add_men(world, t, 60 - towns.size[t], 3100)
	towns._find_places(world, t)
	towns._count_buildings(world, t)

	# Its first pit goes out in its yards: past its rings, not straight out from its fire, where
	# its roads leave it; on a field there, cleared for it, if there's no open ground, though
	# not while a crop grows there.
	var straight := TownPlans._straight_out(world, home, 3, 4)
	var ring_fields := PackedInt32Array()
	for i in Towns._tiles_within(world, home, 3):
		if PathFinder.distance(world, home, i) == 3 and Towns._open(world, i) and not straight.has(i):
			world.terrain[i] = WorldData.Terrain.FARMLAND
			world.vegetation[i] = WorldData.Vegetation.WHEAT
			ring_fields.append(i)
	var growing := towns._building_spot(world, t, WorldData.Structure.STORAGE_PIT)
	var spared := growing >= 0 and not ring_fields.has(growing)
	for i in ring_fields:
		world.vegetation[i] = WorldData.Vegetation.NONE  # Reaped.
	var pit := towns._building_spot(world, t, WorldData.Structure.STORAGE_PIT)
	var was_field := pit >= 0 and world.terrain[pit] == WorldData.Terrain.FARMLAND
	if pit >= 0:
		towns._begin_site(world, t, WorldData.Structure.STORAGE_PIT, pit, 1.0)
		towns.build(world, t, pit, Humans.BUILD_DAYS[WorldData.Structure.STORAGE_PIT], day)
	_check(spared and pit >= 0 and PathFinder.distance(world, home, pit) == 3 and not straight.has(pit) and was_field
			and world.terrain[pit] != WorldData.Terrain.FARMLAND and world.structure[pit] == WorldData.Structure.STORAGE_PIT
			and towns._pits[t] == 1 and towns._count(world, t, WorldData.Structure.STORAGE_PIT) == 1,
			"a village digs its storage pit out in its yards, past its rings, on a field cleared for it once its crop is in, and counts it its own")

	# Its pen, barn and smelter go beside it, making a farmyard; its herds are kept in the pen.
	var yard := PackedInt32Array([pit])
	var beside := true
	for kind: int in [WorldData.Structure.PEN, WorldData.Structure.BARN, WorldData.Structure.SMELTER]:
		var spot := towns._building_spot(world, t, kind)
		if spot < 0:
			beside = false
			continue
		var touching := false
		for k in range(spot * 6, spot * 6 + 6):
			touching = touching or yard.has(world.neighbour_table[k])
		beside = beside and touching and PathFinder.distance(world, home, spot) > towns.radius[t] \
				and PathFinder.distance(world, home, spot) <= TownPlans.yard_far(towns, t)
		towns._begin_site(world, t, kind, spot, 1.0)
		towns.build(world, t, spot, Humans.BUILD_DAYS[kind], day)
		yard.append(spot)
	_check(beside and yard.size() == 4 and towns._pens[t] == yard[1] and towns.herd_home(t) == yard[1]
			and towns._barns[t] == 1 and towns.smelters(t) == yard[3],
			"its pen, barn and smelter go beside it, making a farmyard, and its herds are kept in the pen there")

	# A full village moves what stands in its yards out of its rings for a home: the pit there
	# comes down for it, and it wants another pit, out in its yards. With nowhere in its yards
	# to put it, it keeps it.
	var lanes := towns.lanes_of(world, t)
	var inner_pit := -1
	for i in Towns._tiles_within(world, home, towns.radius[t]):
		if i == home or not Towns._open(world, i):
			continue
		if inner_pit < 0 and PathFinder.distance(world, home, i) == 2 and not lanes.has(i):
			inner_pit = i
			world.structure[i] = WorldData.Structure.STORAGE_PIT
		else:
			world.structure[i] = WorldData.Structure.WELL
	towns._count_buildings(world, t)
	var pits_before := towns._pits[t]
	var spot := towns._building_spot(world, t, towns._dwelling(t))
	var moved := spot == inner_pit and inner_pit >= 0
	if moved:
		towns._begin_site(world, t, towns._dwelling(t), spot, 1.0)
	var kinds: Array[int] = []
	var scores: Array[float] = []
	towns.wanted_buildings(world, t, kinds, scores)
	var again := towns._building_spot(world, t, WorldData.Structure.STORAGE_PIT)
	_check(moved and towns._pits[t] == pits_before - 1 and kinds.has(WorldData.Structure.STORAGE_PIT) and again >= 0
			and PathFinder.distance(world, home, again) > towns.radius[t],
			"a full village takes down a pit within its rings to build a home there, and digs it again out in its yards")
	world.structure[spot] = WorldData.Structure.STORAGE_PIT
	_remove_sites(towns, t)
	var walled_in := PackedInt32Array()
	for i in Towns._tiles_within(world, home, TownPlans.yard_far(towns, t)):
		if PathFinder.distance(world, home, i) > towns.radius[t] and world.structure[i] == WorldData.Structure.NONE \
				and world.vegetation[i] != WorldData.Vegetation.TREES:
			world.terrain[i] = WorldData.Terrain.GRASS
			world.vegetation[i] = WorldData.Vegetation.TREES
			walled_in.append(i)
	towns._count_buildings(world, t)
	_check(TownPlans.movable(world, t) < 0 and towns._building_spot(world, t, towns._dwelling(t)) < 0,
			"with no room in its yards, it keeps what stands within its rings")
	for i in walled_in:
		world.vegetation[i] = WorldData.Vegetation.GRASS

	# Short of shelter with no room left, a village of 40 grows a ring in winter, once its harvest
	# is in, roads or no roads; one of 30 doesn't, nor one with room, nor any in summer.
	world.structure[inner_pit] = WorldData.Structure.WELL  # Nothing left to move out.
	towns._count_buildings(world, t)
	var small := towns.size[t] >= 40
	var winter := WorldData.DAYS_PER_MONTH * 3 * TownPlans.GROWS_IN
	world.day = winter
	day = winter
	_set_size(world, t, 30)
	TownPlans.grow(world, t, day)
	var tried_small := towns.radius[t]
	_set_size(world, t, 45)
	towns._count_buildings(world, t)
	var free := -1
	for i in Towns._tiles_within(world, home, towns.radius[t]):
		if world.structure[i] == WorldData.Structure.WELL and PathFinder.distance(world, home, i) == 2 and not lanes.has(i):
			free = i
			break
	world.structure[free] = WorldData.Structure.NONE
	TownPlans.grow(world, t, day)
	var roomy := towns.radius[t]
	world.structure[free] = WorldData.Structure.WELL
	towns._count_buildings(world, t)
	var short := towns._huts[t] < towns._shelters_needed(t)
	world.day = WorldData.DAYS_PER_MONTH * 4  # Mid-summer.
	TownPlans.grow(world, t, world.day)
	var summer := towns.radius[t]
	world.day = winter
	TownPlans.grow(world, t, day)
	_check(small and tried_small == Towns.BASE_RADIUS and roomy == Towns.BASE_RADIUS and summer == Towns.BASE_RADIUS
			and short and not towns.knows(t, Knowledge.Tech.ROADS) and towns.radius[t] == Towns.BASE_RADIUS + 1
			and towns.field_near(t) == Towns.BASE_RADIUS + 2
			and _told(world, Chronicle.Kind.BUILT, t, "built out over their nearest fields, to make room"),
			"a village of 40 short of shelter with no room left grows a third ring in winter, without roads; one of 30 doesn't, nor one with room, nor one in summer")
	var next_home := towns._building_spot(world, t, towns._dwelling(t))
	_check(next_home >= 0 and PathFinder.distance(world, home, next_home) == 3 and towns._pits[t] == 1
			and PathFinder.distance(world, home, yard[0]) <= towns.radius[t],
			"it builds its next home in its new ring, and still counts the pit it has grown over")

	# Everyone wants shelter: a village of 150 with 18 shelters wants 30, and the share of its
	# people under a roof keeps that share warm.
	_set_size(world, t, 150)
	var needed := towns._shelters_needed(t)
	towns._huts[t] = 18
	var share := towns.housed_share(t)
	towns._huts[t] = 0
	var none := towns.housed_share(t)
	towns._huts[t] = 40
	var all := towns.housed_share(t)
	towns.settled[t] = 0
	var band := towns._shelters_needed(t)
	towns.settled[t] = 2
	towns._count_buildings(world, t)
	_check(needed == 30 and is_equal_approx(share, 0.6) and none == 0.0 and all == 1.0 and band == Humans.MAX_TENTS,
			"a village wants a shelter for every five of its people (30 for 150), and the share of them housed is kept warm")

	# Village, town and city are words for its size.
	_set_size(world, t, 99)
	var words := TownPlans.town_word(towns, t)
	_set_size(world, t, 100)
	words += " " + TownPlans.town_word(towns, t)
	_set_size(world, t, 250)
	words += " " + TownPlans.town_word(towns, t)
	_check(words == "village town city", "a village of 100 is called a town, and one of 250 a city (%s)" % words)

	# A damaged pit out in its yards is mended.
	_set_size(world, t, 60)
	towns.radius[t] = Towns.BASE_RADIUS
	towns._count_buildings(world, t)
	world.structure[yard[0]] = WorldData.Structure.DAMAGED_PIT
	_remove_sites(towns, t)
	towns._plan_building(world, t, day)
	_check(towns.site_tile.has(yard[0]), "a pit damaged out in its yards is mended")
	_remove_sites(towns, t)
	world.structure[yard[0]] = WorldData.Structure.STORAGE_PIT

	# When the town goes, what stands in its yards falls into ruin (its pen to the weeds).
	towns._strike_camp(world, t)
	_check(world.structure[yard[0]] == WorldData.Structure.RUIN and world.structure[yard[2]] == WorldData.Structure.RUIN
			and world.structure[yard[1]] == WorldData.Structure.NONE,
			"when the town goes, its pits and barn out in its yards fall into ruin, and its pen is left to the weeds")

	_check_street_plans()
	_check_dense_homes()
	_check_trading_hubs()
	_check_town_plans()
	_check_home_in_woods()
	_check_walled_in()
	_check_harvest_to_barn()
	_check_homes_of_their_own()
	_check_walls_and_suburbs()


## Part 1's streets: in proportion, kept to their lines, and waiting for homes.
func _check_street_plans() -> void:
	var world := WorldGenerator.generate(_settings(1234))
	WorldSimulation.prepare(world)
	var towns := world.towns
	var works := world.road_works
	var bands := _live_bands(world)
	var t := bands[0]
	var home := towns.home[t]
	_open_ground(world, home, 6)
	towns.settled[t] = 2
	_teach(towns, t, Knowledge.Tech.ROADS)
	_add_men(world, t, 70 - towns.size[t], 3200)
	towns._count_buildings(world, t)

	# A village of two rings, full of homes, with no room left: its street waits for them.
	var lanes := towns.lanes_of(world, t)
	for i in Towns._tiles_within(world, home, towns.radius[t]):
		if i != home and Towns._open(world, i):
			world.structure[i] = WorldData.Structure.HUT if lanes.has(i) else WorldData.Structure.WELL
	towns._count_buildings(world, t)
	Roads._plan_streets(world, t)
	var waits := _street_tiles(works, t).is_empty()
	# With room for one, one comes down: each line of street stops at the next.
	works.drop_town(t)
	var freed := -1
	for i in Towns._tiles_within(world, home, towns.radius[t]):
		if world.structure[i] == WorldData.Structure.WELL and PathFinder.distance(world, home, i) == 2:
			freed = i
			break
	world.structure[freed] = WorldData.Structure.NONE
	Roads._plan_streets(world, t)
	var homes_taken := 0
	var along := true
	for i in _street_tiles(works, t):
		homes_taken += 1 if world.structure[i] == WorldData.Structure.HUT else 0
		along = along and lanes.has(i)
	_check(waits and homes_taken == 1 and along,
			"a village's street runs along its lane, and waits for homes whose households have nowhere to build again")

	# A town of three rings lays three streets, every other way round; once laid, they stay on
	# their lines when it turns to face another way.
	works.drop_town(t)
	for i in Towns._tiles_within(world, home, 4):
		if i != home and world.structure[i] != WorldData.Structure.NONE:
			world.structure[i] = WorldData.Structure.NONE
	towns.radius[t] = Towns.BASE_RADIUS + 1
	towns._count_buildings(world, t)
	Roads._plan_streets(world, t)
	_lay_roads(world, t)
	var lines := Roads._street_lines(world, t)
	var other := -1
	for o in bands:
		if o != t and Roads.direction_to(world, home, towns.home[o]) % 2 != lines:
			other = o
			break
	towns.overlord[t] = other
	var turned := other >= 0 and Roads._facing(world, t) % 2 != lines
	Roads._plan_streets(world, t)
	var stayed := not works.is_building(t, true) and Roads._street_lines(world, t) == lines
	var arms := 0
	for direction in 6:
		var two := world.neighbour_table[world.neighbour_table[home * 6 + direction] * 6 + direction]
		arms += 1 if world.roads[two] & Roads.KIND else 0
	_check(turned and stayed and arms == 3,
			"a town of three rings lays three streets, one along its lane, and keeps them on their lines when it turns to face another way (%d ways out)" % arms)

	# A planned town of three rings paves a square round its fire only once it's a town (with
	# ways that lean neither way: see _check_town_plans).
	towns.overlord[t] = -1
	_set_ways(world, t, [0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	_teach(towns, t, Knowledge.Tech.TOWN_PLANNING)
	_set_size(world, t, 70)
	Roads._plan_streets(world, t)
	var ring := Walls.ring(world, home, 1)
	var spokes := 0  # (Its streets paved in stone, where they leave the fire: four at most.)
	for i in _street_tiles(works, t):
		spokes += 1 if ring.has(i) else 0
	works.drop_town(t)
	_set_size(world, t, 100)
	Roads._plan_streets(world, t)
	var squared := 0
	for i in _street_tiles(works, t):
		squared += 1 if ring.has(i) else 0
	_check(spokes <= 4 and squared >= 5,
			"a planned village of 70 lays no square; once it's a town of 100 it paves one round its fire (%d of its six tiles)" % squared)
	works.drop_town(t)


## Part 2's homes packed tighter (TownPlans.dense_home): rows of houses and tenements, built
## new and in place of homes as a town's ways lean, sheltering more households, and burning
## along their rows.
func _check_dense_homes() -> void:
	var dense: Array[int] = [WorldData.Structure.ROW_HOUSES, WorldData.Structure.STONE_ROW, WorldData.Structure.TENEMENT]
	var tables := Leanings.WEIGHTS.size() == Leanings.Choice.size() * Leanings.COUNT \
			and Humans.BUILD_DAYS.size() == WorldData.Structure.size() and TownPlans.ROWS_PLANNED < TownPlans.TOWN_SIZE \
			and Humans.ROW_SPREAD > 1.0 and Humans.ROW_HOUSES_FUEL < Humans.HOUSE_FUEL \
			and Humans.STONE_ROW_FUEL < Humans.STONE_HOUSE_FUEL and Humans.TENEMENT_FUEL < Humans.STONE_TIMBER_HOUSE_FUEL \
			and Humans.FIRE_CATCHES[WorldData.Structure.STONE_ROW] < Humans.FIRE_CATCHES[WorldData.Structure.ROW_HOUSES] \
			and Towns.single_home(WorldData.Structure.HUT) and Towns.single_home(WorldData.Structure.STONE_HOUSE)
	for kind: int in Towns.DWELLINGS:
		tables = tables and Humans.HOUSEHOLDS.has(kind) and Humans.DWELLING_FUEL.has(kind) and Humans.FIRE_CATCHES.has(kind)
	for kind: int in dense:
		tables = tables and Towns.BUILDING_NAMES.has(kind) and Towns.DAMAGED.get(kind, -1) == WorldData.Structure.DAMAGED_HUT \
				and WorldData.SOLID[kind] == 1 and WorldData.INDOORS[kind] == 1 and WorldSimulation.RUIN_LASTS.has(kind) \
				and Humans.BUILD_DAYS[kind] > Humans.BUILD_DAYS[WorldData.Structure.STONE_HOUSE] \
				and Humans.FLOOD_HARMS.has(kind) and Humans.REPAIR_SHARES.has(kind) and BuildingStyles.kind_of(kind) >= 0 \
				and not Towns.single_home(kind) and Humans.HOUSEHOLDS[kind] > Humans.HOUSEHOLDS[WorldData.Structure.STONE_HOUSE]
	_check(tables, "the homes a town packs tighter are named, drawn, built, burned, flooded, mended and warmed, and each shelters more households than a house")

	var world := WorldGenerator.generate(_settings(1234))
	WorldSimulation.prepare(world)
	var towns := world.towns
	var t := _live_bands(world)[0]
	var home := towns.home[t]
	_plain_ways(world, t)
	_open_ground(world, home, 7)
	_set_weather(world, -1, 0, 0.0)
	towns.settled[t] = 2
	for tech: int in [Knowledge.Tech.HUTS, Knowledge.Tech.BRONZE]:
		_teach(towns, t, tech)
	for tech: int in [Knowledge.Tech.TOWN_PLANNING, Knowledge.Tech.MASONRY, Knowledge.Tech.KILNS, Knowledge.Tech.IRON]:
		_unteach(towns, t, tech)
	towns.wood[t] = 5000.0
	towns.stone[t] = 5000.0
	towns.clay[t] = 5000.0
	_add_men(world, t, 160 - towns.size[t], 3300)
	towns.food[t] = 100.0 * towns.size[t]
	towns._find_places(world, t)
	towns._stones[t] = PackedInt32Array()
	towns._count_buildings(world, t)

	# A town of timber houses packs them in rows once it's a town of 100 (a planned village of
	# 60), of stone where its houses are; and as a planned city of 250 that knows masonry, with
	# stone near it or kilns for brick, in tenements. Huts it doesn't pack.
	var seen: Array[String] = []
	_set_size(world, t, 99)
	seen.append(_dense_word(towns, t))
	_set_size(world, t, 100)
	seen.append(_dense_word(towns, t))
	_teach(towns, t, Knowledge.Tech.TOWN_PLANNING)
	_set_size(world, t, 59)
	seen.append(_dense_word(towns, t))
	_set_size(world, t, 60)
	seen.append(_dense_word(towns, t))
	_teach(towns, t, Knowledge.Tech.MASONRY)
	towns._stones[t] = PackedInt32Array([home])
	seen.append(_dense_word(towns, t))
	_set_size(world, t, 250)
	seen.append(_dense_word(towns, t))
	towns._stones[t] = PackedInt32Array()
	seen.append(_dense_word(towns, t))
	_teach(towns, t, Knowledge.Tech.KILNS)
	seen.append(_dense_word(towns, t))
	_unteach(towns, t, Knowledge.Tech.TOWN_PLANNING)
	seen.append(_dense_word(towns, t))
	for tech: int in [Knowledge.Tech.BRONZE, Knowledge.Tech.IRON]:
		_unteach(towns, t, tech)
	seen.append(_dense_word(towns, t))
	var words := " ".join(seen)
	_check(words == "NONE ROW_HOUSES NONE ROW_HOUSES STONE_ROW TENEMENT ROW_HOUSES TENEMENT ROW_HOUSES NONE",
			"a town packs its timber houses in rows at 100 people (a planned one at 60), its stone ones in rows of stone, and as a planned city with masonry and stone or brick, in tenements; not its huts (%s)" % words)
	_teach(towns, t, Knowledge.Tech.BRONZE)
	for tech: int in [Knowledge.Tech.MASONRY, Knowledge.Tech.KILNS]:
		_unteach(towns, t, tech)
	_set_size(world, t, 130)

	# A house shelters a household, a row three and a tenement six, each warmer for less.
	var lanes := towns.lanes_of(world, t)
	var inner := PackedInt32Array()
	var outer := PackedInt32Array()
	for i in Towns._tiles_within(world, home, 2):
		if i != home and not lanes.has(i):
			if PathFinder.distance(world, home, i) == 1:
				inner.append(i)
			else:
				outer.append(i)
	world.structure[outer[0]] = WorldData.Structure.HOUSE
	world.structure[outer[3]] = WorldData.Structure.ROW_HOUSES
	world.structure[outer[6]] = WorldData.Structure.TENEMENT
	towns._count_buildings(world, t)
	var fuel := Humans.HOUSE_FUEL + 3 * Humans.ROW_HOUSES_FUEL + 6 * Humans.TENEMENT_FUEL
	var text := towns.buildings_text(world, t)
	_check(towns._huts[t] == 10 and absf(towns._dwelling_fuel[t] - fuel) < 0.001 and text.contains("row of houses")
			and text.contains("tenement"),
			"a house shelters one household, a row of houses three and a tenement six, and they keep warm on less (%d households: %s)" % [
			towns._huts[t], text])

	# Short of shelter, a town that leans to packing in wants a row before a house apart, and in
	# place of a home; one that leans to spreading out wants a house first, and a row only on
	# open ground, until it can build out no further.
	var kinds: Array[int] = []
	var scores: Array[float] = []
	_set_ways(world, t, [0.0, 3.0, 0.0, -3.0, 3.0, 3.0])
	towns.wanted_buildings(world, t, kinds, scores)
	var packing := kinds.has(-WorldData.Structure.ROW_HOUSES) and kinds.has(WorldData.Structure.ROW_HOUSES) \
			and scores[kinds.find(WorldData.Structure.ROW_HOUSES)] > scores[kinds.find(WorldData.Structure.HOUSE)]
	var choice_packing := towns.choose_building(world, t)
	_set_ways(world, t, [0.0, -3.0, 0.0, 3.0, -3.0, -3.0])
	kinds.clear()
	scores.clear()
	towns.wanted_buildings(world, t, kinds, scores)
	var spreading := not kinds.has(-WorldData.Structure.ROW_HOUSES) and kinds.has(WorldData.Structure.ROW_HOUSES) \
			and scores[kinds.find(WorldData.Structure.ROW_HOUSES)] < scores[kinds.find(WorldData.Structure.HOUSE)]
	var choice_spreading := towns.choose_building(world, t)
	towns.radius[t] = Roads.MOST_RADIUS
	kinds.clear()
	scores.clear()
	towns.wanted_buildings(world, t, kinds, scores)
	var hemmed := kinds.has(-WorldData.Structure.ROW_HOUSES)
	towns.radius[t] = Towns.BASE_RADIUS
	_check(packing and spreading and hemmed and choice_packing.x == WorldData.Structure.ROW_HOUSES
			and world.structure[choice_packing.y] == WorldData.Structure.NONE and choice_spreading.x == WorldData.Structure.HOUSE,
			"a town leaning to pack in builds rows first, new and in place of its homes; one leaning to spread out builds houses apart, and packs in only once it can build out no further")

	# A row goes in place of the home sheltering fewest (nearest the fire first), a tenement in
	# place of a row; with every home packed, there's none to pack.
	world.structure[inner[0]] = WorldData.Structure.STONE_HOUSE
	world.structure[outer[6]] = WorldData.Structure.STONE_ROW
	var for_row := TownPlans.to_pack(world, t, WorldData.Structure.ROW_HOUSES)
	var outdated := towns._outdated(world, t, WorldData.Structure.ROW_HOUSES)
	world.structure[outer[0]] = WorldData.Structure.TENEMENT
	world.structure[inner[0]] = WorldData.Structure.TENEMENT
	var for_tenement := TownPlans.to_pack(world, t, WorldData.Structure.TENEMENT)
	var none_left := TownPlans.to_pack(world, t, WorldData.Structure.ROW_HOUSES)
	# A household takes up a trade in a home of its own, never in a row's or a tenement.
	world.structure[inner[1]] = WorldData.Structure.HOUSE
	var at_home := towns._outer_dwelling(world, t, lanes)
	_check(for_row == outer[0] and outdated == for_row and for_tenement == outer[3] and none_left < 0 and at_home == inner[1],
			"a row is built in place of the home sheltering fewest, a tenement in place of a row, none once all are packed, and a trade taken up at home only in a house")
	for i: int in [inner[0], inner[1], outer[0], outer[3], outer[6]]:
		world.structure[i] = WorldData.Structure.NONE

	# Full, short of shelter in winter: a town leaning to pack in rebuilds a home as a row
	# rather than growing a ring; one leaning to spread out grows the ring.
	for i in Towns._tiles_within(world, home, towns.radius[t]):
		if i != home and Towns._open(world, i):
			world.structure[i] = WorldData.Structure.WELL
	world.structure[outer[0]] = WorldData.Structure.HOUSE
	towns._count_buildings(world, t)
	world.day = WorldData.DAYS_PER_MONTH * 3 * TownPlans.GROWS_IN
	_set_ways(world, t, [0.0, 3.0, 0.0, -3.0, 3.0, 3.0])
	TownPlans.grow(world, t, world.day)
	var packed_in := towns.radius[t] == Towns.BASE_RADIUS and TownPlans.packs_tighter(world, t)
	var packing_choice := towns.choose_building(world, t)
	_set_ways(world, t, [0.0, -3.0, 0.0, 3.0, -3.0, -3.0])
	var spreading_choice := towns.choose_building(world, t)
	TownPlans.grow(world, t, world.day)
	_check(packed_in and packing_choice == Vector2i(WorldData.Structure.ROW_HOUSES, outer[0])
			and spreading_choice.x != WorldData.Structure.ROW_HOUSES and towns.radius[t] == Towns.BASE_RADIUS + 1,
			"full and short of shelter in winter, a town leaning to pack in rebuilds a home as a row of houses; one leaning to spread out grows a ring")
	towns.radius[t] = Towns.BASE_RADIUS
	for i in Towns._tiles_within(world, home, Towns.BASE_RADIUS + 1):
		if world.structure[i] == WorldData.Structure.WELL or world.structure[i] == WorldData.Structure.HOUSE:
			world.structure[i] = WorldData.Structure.NONE
	towns._count_buildings(world, t)

	# Fire takes a household's member with it for each household a home shelters.
	world.day = 4 * WorldData.DAYS_PER_MONTH  # Summer.
	var dead := [0, 0]
	for k in 2:
		for fire in 12:
			world.structure[outer[0]] = WorldData.Structure.TENEMENT if k == 0 else WorldData.Structure.HOUSE
			BuildingStyles.forget(world, outer[0])
			var before := world.people.members(t).size()
			towns._burn(world, t, outer[0], world.day + fire)
			dead[k] += before - world.people.members(t).size()
	world.structure[outer[0]] = WorldData.Structure.NONE
	BuildingStyles.forget(world, outer[0])
	_check(dead[0] > 2 * dead[1] and dead[0] > 0,
			"a fire in a tenement takes more lives than one in a house: %d against %d in 12 fires each" % [dead[0], dead[1]])

	# Fire runs along rows of timber houses more readily than between houses apart, and hardly
	# through rows of stone.
	var cluster := PackedInt32Array()
	for i in Towns._tiles_within(world, home, 2):
		if i != home:
			cluster.append(i)
	var burned := [0, 0, 0]
	var built: Array[int] = [WorldData.Structure.ROW_HOUSES, WorldData.Structure.HOUSE, WorldData.Structure.STONE_ROW]
	for k in 3:
		for fire in 8:
			for i in cluster:
				world.structure[i] = built[k]
				BuildingStyles.forget(world, i)
			towns._count_buildings(world, t)
			towns._burn(world, t, cluster[0], world.day + 40 + fire)
			for i in cluster:
				if world.structure[i] == WorldData.Structure.DAMAGED_HUT:
					burned[k] += 1
	for i in cluster:
		world.structure[i] = WorldData.Structure.NONE
		BuildingStyles.forget(world, i)
	towns._count_buildings(world, t)
	_check(burned[0] > burned[1] and burned[2] < burned[1] and burned[2] >= 8,
			"8 fires burn %d rows of timber houses, %d houses apart and %d rows of stone" % burned)


## The home town `t` packs tighter (TownPlans.dense_home), by its name in WorldData.Structure.
## Where new villages are founded, oases and trading hubs. A party that splits away weighs food
## first, then what the land offers a village and the ease of trading, as its ways lean; a
## camp at the only water for a day's walk is an oasis; a settled town that trades regularly
## with enough towns (fewer at an oasis) becomes a trading hub, which traders seek out, whose
## market keeps dues, and which wants an inn sooner; and what towns were founded for, and
## which are hubs, load back from saves.
func _check_trading_hubs() -> void:
	_check(Leanings.WEIGHTS.size() == Leanings.Choice.size() * Leanings.COUNT
			and Towns.FOUNDING_TEXT.size() == Towns.Founding.size() and Humans.HUB_KEEP < Humans.OASIS_PARTNERS
			and Humans.OASIS_PARTNERS < Humans.HUB_PARTNERS and Humans.HUB_INN_SIZE < Humans.INN_SIZE
			and Humans.HUB_DRAW > 1.0 and Humans.HUB_DUES > 0.0 and Humans.HUB_DUES < 1.0
			and maxi(Humans.WOOD_RANGE, Humans.OASIS_REACH) <= Towns.DISK_RADIUS,
			"what a town is founded for is named, and a hub needs fewer partners at an oasis, keeps a few, draws traders and wants an inn sooner")

	var settings := _settings(1234)
	settings.size = WorldSettings.Size.MEDIUM  # For enough bands.
	var world := WorldGenerator.generate(settings)
	WorldSimulation.prepare(world)
	var towns := world.towns
	var relations := world.relations
	var day := world.day
	var bands := _live_bands(world)
	var t := bands[0]
	var at := towns.home[t]
	_set_ways(world, t, [0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	# Open grass round a camp, of poor soil within the foragers' reach, so nothing stands out;
	# and a lake on the edge of a day's walk, more water than an oasis has.
	_open_ground(world, at, Humans.OASIS_REACH + 2)
	var ring := []  # Beyond the foragers' reach, within the woodcutters'.
	var close := []  # Two steps out.
	var near := []  # Six steps out.
	var lake := []
	for i in Towns._tiles_within(world, at, Humans.OASIS_REACH):
		var steps := PathFinder.distance(world, at, i)
		if steps <= Humans.FORAGE_RANGE:
			world.fertility[i] = 0.2
		elif steps < Humans.OASIS_REACH:
			ring.append(i)
		elif lake.size() <= Humans.OASIS_WATER:
			lake.append(i)
		if steps == 2:
			close.append(i)
		elif steps == 6:
			near.append(i)
	for i: int in lake:
		world.terrain[i] = WorldData.Terrain.SHALLOW_WATER
	world.regions = PackedInt32Array()
	world.ensure_regions()
	world.wildlife.water_distance = world.wildlife._water_distance(world)
	var none := PackedInt32Array()
	var base := towns._site_worth(world, t, at, day, 1, none)
	for k in 80:
		world.vegetation[ring[k]] = WorldData.Vegetation.TREES
	var wooded := towns._site_worth(world, t, at, day, 1, none)
	for k in 80:
		world.vegetation[ring[k]] = WorldData.Vegetation.GRASS
		world.terrain[ring[k]] = WorldData.Terrain.HILLS
	var stony := towns._site_worth(world, t, at, day, 1, none)
	for k in 80:
		world.terrain[ring[k]] = WorldData.Terrain.GRASS
	_check(base[2] > 0.0 and base[1] == Towns.Founding.LAND and is_zero_approx(base[4]) and is_zero_approx(base[5])
			and not Towns.is_oasis(world, at) and wooded[1] == Towns.Founding.TIMBER and is_equal_approx(wooded[2], base[2])
			and is_equal_approx(wooded[3] - base[3], 1.0) and is_equal_approx(wooded[0] - base[0], base[2] * Humans.RESOURCES)
			and stony[1] == Towns.Founding.STONE and is_equal_approx(stony[3] - base[3], 1.0)
			and is_equal_approx(stony[0] - base[0], base[2] * Humans.RESOURCES),
			"a party weighs what the land offers a village besides its food: woods found it for its timber, hills for its stone")

	# Food first: for a party with less than half again the food it needs to settle there, a
	# place is worth only its food, less than any with food enough, whatever its land.
	var party := ceili(towns._food_around(world, at, day) / Humans.SETTLE_FOOD)
	var hungry := towns._site_worth(world, t, at, day, party, none)
	for k in 80:
		world.vegetation[ring[k]] = WorldData.Vegetation.TREES
	var hungry_wooded := towns._site_worth(world, t, at, day, party, none)
	for k in 80:
		world.vegetation[ring[k]] = WorldData.Vegetation.GRASS
	_check(hungry[2] < Humans.FOOD_ENOUGH and is_equal_approx(hungry[0], hungry[2])
			and is_equal_approx(hungry_wooded[0], hungry[0]) and hungry[0] < base[0],
			"food first: a place without food enough for the party is worth only its food, less than any with enough, whatever its woods")

	# Towns to trade with within reach, and a road going by: there it settles where trade is
	# easy; and where its water is the only water for a day's walk, between them, at an oasis.
	# Towns so near they'd be rivals for its land count for nothing.
	var beyond := []  # Twenty steps out: beyond rivals' reach, within traders'.
	for i in Towns._tiles_within(world, at, 20):
		if PathFinder.distance(world, at, i) == 20:
			beyond.append(i)
	var friends := PackedInt32Array()
	for k in 6:
		friends.append(beyond[k * beyond.size() / 6])
	var ready := Leanings.ready(world, t, Leanings.Choice.SETTLE_TRADE)
	var partners := minf(6.0 / (1.0 + 20.0 / 20.0) / Humans.PARTNERS_FULL, 1.0)
	var crowded := towns._site_worth(world, t, at, day, 1, PackedInt32Array([near[0], near[near.size() / 2]]))
	var trading := towns._site_worth(world, t, at, day, 1, friends)
	world.roads[close[0]] = Roads.Kind.DIRT
	var on_road := towns._site_worth(world, t, at, day, 1, friends)
	for i: int in lake:
		world.terrain[i] = WorldData.Terrain.GRASS
	var oasis := Towns.is_oasis(world, at)
	var at_oasis := towns._site_worth(world, t, at, day, 1, friends)
	var alone := towns._site_worth(world, t, at, day, 1, PackedInt32Array([friends[0]]))
	var rivals_only := towns._site_worth(world, t, at, day, 1, PackedInt32Array([near[0], near[near.size() / 2]]))
	for i: int in lake:
		world.terrain[i] = WorldData.Terrain.SHALLOW_WATER
	_check(is_equal_approx(trading[4], partners * ready) and trading[0] > base[0]
			and is_equal_approx(on_road[4], (partners + Humans.ROAD_SITE) * ready) and on_road[1] == Towns.Founding.TRADE
			and oasis and at_oasis[5] == 1.0 and at_oasis[1] == Towns.Founding.OASIS
			and is_equal_approx(at_oasis[4], (partners + Humans.ROAD_SITE + Humans.OASIS_SITE) * ready)
			and alone[5] == 0.0 and is_zero_approx(crowded[4]) and is_equal_approx(rivals_only[4], Humans.ROAD_SITE * ready)
			and rivals_only[5] == 0.0,
			"a party weighs the ease of trading: towns within reach but not so near they're rivals for its land, a road by, and an oasis on the way between towns")

	# Its ways decide between a trading place and a wooded one: the mercantile and open settle
	# where trade is easy, the close-knit and self-sufficient by the woods.
	var worths := []
	for ways: Array in [[0.0, 0.8, 0.0, 0.5, 0.0, 0.0], [0.0, -0.8, 0.0, -0.5, 0.8, 0.0]]:
		_set_ways(world, t, ways)
		world.roads[close[0]] = Roads.Kind.DIRT
		var market := towns._site_worth(world, t, at, day, 1, friends)[0]
		world.roads[close[0]] = 0
		for k in 80:
			world.vegetation[ring[k]] = WorldData.Vegetation.TREES
		var woods := towns._site_worth(world, t, at, day, 1, none)[0]
		for k in 80:
			world.vegetation[ring[k]] = WorldData.Vegetation.GRASS
		worths.append([market, woods])
	_check(worths[0][0] > worths[0][1] and worths[1][1] > worths[1][0],
			"the mercantile and open settle where trade is easy, the close-knit and self-sufficient by the woods")
	for i: int in lake:
		world.terrain[i] = WorldData.Terrain.GRASS
	world.regions = PackedInt32Array()
	world.ensure_regions()
	world.wildlife.water_distance = world.wildlife._water_distance(world)

	# A foraging band's party follows the food, to the place with the most of the first few
	# found, as a band moving camp does.
	var forager := bands[1]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([world.world_seed, "split", forager, world.day])
	var by_food := towns._find_site(world, rng, towns.home[forager], Humans.SPLIT_DISTANCE[0],
			Humans.SPLIT_DISTANCE[1], towns._camps(-1), Humans.CAMP_SPACING, world.day, towns._water_reach(forager),
			towns.best_boat(forager) != Items.NONE)
	var foraging := _split_off(world, forager)
	_check(not towns.can_settle(forager) and by_food >= 0 and foraging >= 0 and towns.home[foraging] == by_food
			and towns.founded_for[foraging] == Towns.Founding.LAND,
			"a foraging band's party follows the food, and settles for nothing else")

	# One from a people who can settle down chooses its ground, settles for what it chose it for,
	# and the chronicle says so.
	towns.known[forager] |= 1 << Knowledge.Tech.HUTS | 1 << Knowledge.Tech.DRYING
	_add_men(world, forager, 30, 7900)
	var new := _split_off(world, forager)
	var why: int = towns.founded_for[new] if new >= 0 else -1
	_check(towns.can_settle(forager) and new >= 0 and why == towns._founding_why and towns.hub[new] == 0
			and (why == Towns.Founding.LAND or _told(world, Chronicle.Kind.SPLIT, new, Towns.FOUNDING_TEXT[why])),
			"a new town remembers what it was founded for (%s), and the chronicle tells of it" % (
			Towns.Founding.keys()[why] if why >= 0 else "none"))

	# A settled town that trades regularly with five towns becomes a trading hub, and the
	# chronicle tells of it; it stays one until it has fewer than three.
	var h := -1
	for o in bands:
		if o != t and o != bands[1] and not Towns.is_oasis(world, towns.home[o]):
			h = o
			break
	var others := PackedInt32Array()
	for o in _live_bands(world):
		if o != h and others.size() < Humans.HUB_PARTNERS:
			others.append(o)
	towns.settled[h] = 2
	for k in Humans.HUB_PARTNERS - 1:
		relations.adjust(h, others[k], Relations.Reason.TRADED, Humans.HUB_TIE, 0.0, Diplomacy.MOST_TRADED, day)
	towns._weigh_hub(world, h, day)
	var four := towns.is_hub(h)
	relations.adjust(h, others[4], Relations.Reason.TRADED, Humans.HUB_TIE, 0.0, Diplomacy.MOST_TRADED, day)
	towns._weigh_hub(world, h, day)
	var five := towns.is_hub(h) and _told(world, Chronicle.Kind.TRADE, h, "became a trading hub")
	var listed := towns.regular_partners(world, h, day).size() == Humans.HUB_PARTNERS
	relations.drop(h, others[0], Relations.Reason.TRADED)
	relations.drop(h, others[1], Relations.Reason.TRADED)
	towns._weigh_hub(world, h, day)
	var three := towns.is_hub(h)
	relations.drop(h, others[2], Relations.Reason.TRADED)
	towns._weigh_hub(world, h, day)
	var two := towns.is_hub(h)
	_check(h >= 0 and not four and five and listed and three and not two,
			"a town that trades regularly with five towns becomes a trading hub, and stays one while it trades with three")

	# Only the busiest market among them: a hub one of whose partners comes to trade with two
	# more towns than it does is one no longer, and a town with a busier partner doesn't become
	# one; with the partner back to trading only with it, it's the hub again.
	for k in 3:
		relations.adjust(h, others[k], Relations.Reason.TRADED, Humans.HUB_TIE, 0.0, Diplomacy.MOST_TRADED, day)
	towns._weigh_hub(world, h, day)
	var busy := others[0]
	var extra := PackedInt32Array()
	for o in _live_bands(world):
		if o != h and not others.has(o) and extra.size() < Humans.HUB_PARTNERS + Humans.HUB_KEEP - 1:
			extra.append(o)
	for o in extra:
		relations.adjust(busy, o, Relations.Reason.TRADED, Humans.HUB_TIE, 0.0, Diplomacy.MOST_TRADED, day)
	var was_hub := towns.is_hub(h)
	towns._weigh_hub(world, h, day)
	var outdone := not towns.is_hub(h) and towns.regular_partners(world, busy, day).size() \
			== Humans.HUB_PARTNERS + Humans.HUB_KEEP
	relations.drop(busy, extra[0], Relations.Reason.TRADED)
	towns._weigh_hub(world, h, day)
	var still_outdone := not towns.is_hub(h)
	for o in extra:
		relations.drop(busy, o, Relations.Reason.TRADED)
	towns._weigh_hub(world, h, day)
	_check(was_hub and outdone and still_outdone and towns.is_hub(h),
			"a trading hub is the busiest market among its partners: a busier partner unmakes it, or keeps it from becoming one")
	for k in 3:
		relations.drop(h, others[k], Relations.Reason.TRADED)
	towns._weigh_hub(world, h, day)

	# At an oasis, three are enough; and a town that isn't settled is no hub.
	_open_ground(world, towns.home[h], Humans.OASIS_REACH)
	towns._weigh_hub(world, h, day)
	var oasis_two := towns.is_hub(h)
	relations.adjust(h, others[0], Relations.Reason.TRADED, Humans.HUB_TIE, 0.0, Diplomacy.MOST_TRADED, day)
	towns._weigh_hub(world, h, day)
	var oasis_three := towns.is_hub(h) and _told(world, Chronicle.Kind.TRADE, h, "The oasis of " + towns.town_name[h])
	towns.settled[h] = 0
	towns._weigh_hub(world, h, day)
	var unsettled := towns.is_hub(h)
	towns.settled[h] = 2
	towns._weigh_hub(world, h, day)
	_check(Towns.is_oasis(world, towns.home[h]) and not oasis_two and oasis_three and not unsettled and towns.is_hub(h),
			"an oasis becomes a trading hub trading with three towns; a band that isn't settled is no hub")

	# Traders seek out a trading hub: a further one over a nearer town that wants as much. (Two
	# towns of a trader's people brought to a camp far from any other.)
	var c := bands[1]
	var region := world.ensure_regions()
	var remote := -1
	for i in range(0, world.terrain.size(), 97):
		if region[i] != region[towns.home[c]] or not towns._good_camp(world, i):
			continue
		var far := true
		for o in _live_bands(world):
			if PathFinder.distance(world, i, towns.home[o]) <= Diplomacy.TRADE_RANGE + 20:
				far = false
				break
		if far:
			remote = i
			break
	var p1 := -1
	var p2 := -1
	for kin: bool in [true, false]:  # Of its own people, if there are two.
		for o in _live_bands(world):
			if o != c and o != h and o != p1 and p2 < 0 and (towns.culture[o] == towns.culture[c]) == kin \
					and not relations.at_war(c, o):
				if p1 < 0:
					p1 = o
				else:
					p2 = o
	var spots := [-1, -1]
	if remote >= 0:
		for i in Towns._tiles_within(world, remote, 14):
			var steps := PathFinder.distance(world, remote, i)
			if region[i] == region[remote] and steps == 10 and spots[0] < 0:
				spots[0] = i
			elif region[i] == region[remote] and steps == 14 and spots[1] < 0:
				spots[1] = i
	var drawn := false
	var dues_kept := false
	if remote >= 0 and p1 >= 0 and p2 >= 0 and spots[0] >= 0 and spots[1] >= 0:
		var homes := [towns.home[c], towns.home[p1], towns.home[p2]]
		towns.home[c] = remote
		towns.home[p1] = spots[0]
		towns.home[p2] = spots[1]
		relations.meet(c, p1, day)
		relations.meet(c, p2, day)
		for o: int in [p1, p2]:  # Each wanting charcoal as much, with nothing to give back.
			for list: PackedFloat32Array in [towns.food, towns.wood, towns.stone, towns.clay, towns.charcoal]:
				list[o] = 0.0
			towns.settled[o] = 2
		var nearer := Diplomacy.trade_partner(world, c, Diplomacy.Goods.CHARCOAL, day)
		towns.hub[p2] = 1
		var hub_first := Diplomacy.trade_partner(world, c, Diplomacy.Goods.CHARCOAL, day)
		drawn = nearer == p1 and hub_first == p2

		# The market at a hub keeps its dues: the traders take back worth for the rest.
		for o: int in [p1, p2]:
			towns.wood[o] = 10000.0
			for list: PackedFloat32Array in [towns.stone, towns.clay, towns.charcoal]:
				list[o] = 0.0
		towns.wood[c] = 0.0
		Diplomacy.exchange(world, c, p1, Diplomacy.Goods.FOOD, 90.0, day)
		var from_plain := towns.wood[c]
		towns.wood[c] = 0.0
		Diplomacy.exchange(world, c, p2, Diplomacy.Goods.FOOD, 90.0, day)
		var from_market := towns.wood[c]
		dues_kept = is_equal_approx(from_plain, 90.0 * Diplomacy.WORTH[Diplomacy.Goods.FOOD] / Diplomacy.WORTH[Diplomacy.Goods.WOOD])
		dues_kept = dues_kept and is_equal_approx(from_market, from_plain * (1.0 - Humans.HUB_DUES))
		towns.home[c] = homes[0]
		towns.home[p1] = homes[1]
		towns.home[p2] = homes[2]
	_check(drawn, "traders seek out a trading hub, over a nearer town that wants their goods as much")
	_check(dues_kept, "the market at a trading hub keeps its dues, and the traders take back worth for the rest")

	# A hub wants an inn sooner: it has travellers to lodge.
	_teach(towns, h, Knowledge.Tech.INNS)
	_set_size(world, h, Humans.HUB_INN_SIZE + 5)
	var hub_inns := towns.inns_wanted(h)
	towns.hub[h] = 0
	var plain_inns := towns.inns_wanted(h)
	towns.hub[h] = 1
	towns.count_people(world)
	_check(hub_inns == 1 and plain_inns == 0, "a trading hub wants an inn sooner than a town that isn't one")

	# What towns were founded for, and which are hubs, load back exactly; towns in older saves
	# were founded for their land, and none is a hub until it's next weighed.
	towns.founded_for[h] = Towns.Founding.OASIS
	var problems := WorldChecks.problems(world)
	world.name = "Trading hubs"
	var saved := WorldSaves.save(world) == OK
	var back := WorldSaves.load_world(world.save_id) if saved else null
	var older_ok := false
	if saved:
		var reader := FileAccess.open_compressed(WorldSaves._path(world.save_id), FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
		var parts := [reader.get_var(), reader.get_var(), reader.get_var(), reader.get_var()]
		reader.close()
		parts[0].version = 28
		for layer: String in WorldSaves.TOWN_LAYERS_29:
			parts[3].towns.erase(layer)
		var writer := FileAccess.open_compressed(WorldSaves._path("version-28"), FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
		for part: Variant in parts:
			writer.store_var(part)
		writer.close()
		var older := WorldSaves.load_world("version-28")
		if older != null:
			WorldSimulation.prepare(older)
			older_ok = older.towns.founded_for.size() == older.towns.culture.size() \
					and older.towns.hub.size() == older.towns.culture.size() \
					and older.towns.founded_for.count(Towns.Founding.LAND) == older.towns.culture.size() \
					and older.towns.hub.count(0) == older.towns.culture.size()
		WorldSaves.delete("version-28")
		WorldSaves.delete(world.save_id)
	_check(problems.is_empty() and back != null and back.towns.founded_for == towns.founded_for and back.towns.hub == towns.hub
			and older_ok, "what towns were founded for, and which are trading hubs, load back; older saves' towns were founded for their land")


## Part 3's plans (TownPlans.Plan): until a village knows town planning it grows as it will;
## then its people's style lays it out, each its own way, and its ways bend the plan.
## A village that settled in the woods, with no open ground left in its rings, fells a grove
## there for a home: the nearest woods past its square, off its lanes. It fells nothing for
## what isn't a home (a temple).
func _check_home_in_woods() -> void:
	var world := WorldGenerator.generate(_settings(1234))
	WorldSimulation.prepare(world)
	var towns := world.towns
	var t := _live_bands(world)[0]
	var home := towns.home[t]
	_plain_ways(world, t)
	_open_ground(world, home, 7)
	towns.settled[t] = 2
	_teach(towns, t, Knowledge.Tech.HUTS)
	var lanes := towns.lanes_of(world, t)
	for i in Towns._tiles_within(world, home, towns.radius[t]):
		if i != home and not lanes.has(i):
			world.vegetation[i] = WorldData.Vegetation.TREES
			world.wood[i] = 40.0
	towns._find_places(world, t)
	towns._count_buildings(world, t)
	var temple := towns._building_spot(world, t, WorldData.Structure.TEMPLE)
	var spot := towns._building_spot(world, t, WorldData.Structure.HUT)
	var nearest := spot >= 0 and PathFinder.distance(world, home, spot) == 2 and not lanes.has(spot) \
			and world.vegetation[spot] == WorldData.Vegetation.TREES
	if spot >= 0:
		towns._begin_site(world, t, WorldData.Structure.HUT, spot, 1.0)
	var felled := spot >= 0 and world.vegetation[spot] == WorldData.Vegetation.GRASS and world.wood[spot] == 0.0 \
			and world.structure[spot] == WorldData.Structure.SITE and not towns._trees[t].has(spot)
	_check(WorldData.SOLID[WorldData.Structure.TEMPLE] == 1 and temple < 0 and nearest and felled,
			"a village with no open ground left in its rings fells the nearest woods past its square for a home, and none for a temple")


## A site only where its builders can get to it (they build standing on it): in a town full
## of huts, a tile they wall in isn't built on, nor counted as room to grow by (TownPlans.grow
## asks _building_spot), even beside a stretch of old road they wall in too; a tile beside a
## lane is; and a site walled in before towns looked (an old save's) is given up, its ground
## left bare.
func _check_walled_in() -> void:
	var world := WorldGenerator.generate(_settings(1234))
	WorldSimulation.prepare(world)
	var towns := world.towns
	var t := _live_bands(world)[0]
	var home := towns.home[t]
	_plain_ways(world, t)
	_open_ground(world, home, 8)
	towns.settled[t] = 2
	towns.radius[t] = 4
	_teach(towns, t, Knowledge.Tech.HUTS)
	var lanes := towns.lanes_of(world, t)
	# Its rings full of huts but for its lanes, a tile in its second ring away from them, and a
	# stretch of old road beside that one in its third.
	var walled := -1
	var stub := -1
	for i in Towns._tiles_within(world, home, 2):
		if walled >= 0 or PathFinder.distance(world, home, i) != 2 or not _clear_of(world, i, lanes):
			continue
		for next in Towns._around(world, i):
			if stub < 0 and PathFinder.distance(world, home, next) == 3 and _clear_of(world, next, lanes):
				stub = next
		if stub >= 0:
			walled = i
	var by_lane := -1  # A tile past the first ring beside a lane, away from those two.
	var edge := -1  # One at its edge, open to its fields.
	for i in Towns._tiles_within(world, home, 4):
		if i == home or i == walled or lanes.has(i):
			continue
		world.structure[i] = WorldData.Structure.HUT
		var ring := PathFinder.distance(world, home, i)
		if edge < 0 and ring == 4:
			edge = i
		if by_lane < 0 and ring >= 2 and walled >= 0 and i != stub and _clear_of(world, i, PackedInt32Array([walled, stub])):
			for next in Towns._around(world, i):
				if lanes.has(next):
					by_lane = i
	if stub >= 0:
		world.structure[stub] = WorldData.Structure.NONE
		world.roads[stub] = Roads.Kind.STONE
	towns._count_buildings(world, t)
	var shut := walled >= 0 and by_lane >= 0 and not towns.reachable(world, t, walled) \
			and towns.reachable(world, t, edge)
	var no_room := towns._building_spot(world, t, WorldData.Structure.HUT) < 0

	# A site there from before is given up as the town plans its next building.
	world.structure[walled] = WorldData.Structure.SITE
	towns.site_tile.append(walled)
	towns.site_town.append(t)
	towns.site_kind.append(WorldData.Structure.HUT)
	towns.site_work.append(0.0)
	towns.site_repair.append(0)
	towns._plan_building(world, t, world.day)
	var given_up := world.structure[walled] == WorldData.Structure.NONE and not towns.site_tile.has(walled)

	# Room beside a lane, open to the fire, is built on.
	world.structure[by_lane] = WorldData.Structure.NONE
	var spot := towns._building_spot(world, t, WorldData.Structure.HUT)
	_check(shut and no_room and given_up and spot == by_lane,
			"a town builds only where its builders can get to: not on a tile its huts wall in, even beside old road (nor counting it room), and a site walled in from before is given up (%s, %s, %s, %d of %d)" % [
			shut, no_room, given_up, spot, by_lane])


## Harvests to the barns: a reaper laden nearer a barn of their town than its fire takes the
## harvest there (the oil press taking its share, as at home) and goes back to reaping, their
## trip going on, until it's done; with no barn nearer, or none they can get to, or the barn
## gone on the way, they take it home.
func _check_harvest_to_barn() -> void:
	var world := WorldGenerator.generate(_settings(1234))
	WorldSimulation.prepare(world)
	var towns := world.towns
	var people := world.people
	var day := world.day
	var t := _live_bands(world)[0]
	var home := towns.home[t]
	_open_ground(world, home, 9)
	towns.settled[t] = 2
	towns.radius[t] = 2
	# Straight out from the fire: a barn at the edge of its yards, four out, and two ripe
	# fields past it, six and seven out.
	var line := PackedInt32Array([home])
	for k in 7:
		line.append(world.neighbour_table[line[k] * 6])
	var barn := line[4]
	var fields := PackedInt32Array([line[6], line[7]])
	world.structure[barn] = WorldData.Structure.BARN
	for f in fields:
		world.terrain[f] = WorldData.Terrain.FARMLAND
		world.vegetation[f] = WorldData.Vegetation.WHEAT
		world.food[f] = 10.0
		world.plant_age[f] = WorldSimulation.FoodStage.RIPE
	towns._fields[t] = fields
	towns._count_buildings(world, t)
	towns._press[t] = 1  # An oil press, which takes its share of the harvest at the barn too.
	towns.oil[t] = 0.0
	var farmer := people.members(t)[0]
	people.job[farmer] = Towns.Job.FARM
	people.tool[farmer] = 0
	people.task[farmer] = People.Task.WORK
	people.target[farmer] = fields[0]
	people._place(world, farmer, fields[0])
	people.carried[farmer] = 0.0
	people.busy[farmer] = 0

	# Laden after two turns' reaping, they make for the barn.
	people._farm(world, farmer, t, day)
	people._farm(world, farmer, t, day)
	var to_barn := people.task[farmer] == People.Task.STORE and people.target[farmer] == barn \
			and people.describe(world, farmer, day).contains("taking the harvest to the barn")
	# There, they put it in the town's stores, and go back to the field nearest the barn.
	var load := people.carried[farmer]
	var stores := towns.food[t]
	for turn in 6:
		if people.carried[farmer] <= 0.0:
			break
		people._turn(world, farmer, t, day)
	var stored := load > 0.0 and people.carried[farmer] == 0.0 and is_equal_approx(towns.food[t], stores + load) \
			and is_equal_approx(towns.oil[t], load * Industry.PRESS_OIL) \
			and people.task[farmer] == People.Task.STORE and people.target[farmer] == fields[0]
	for turn in 6:
		if people.task[farmer] != People.Task.STORE:
			break
		people._turn(world, farmer, t, day)
	var back := people.task[farmer] == People.Task.WORK and people.tile[farmer] == fields[0] and people.busy[farmer] == 2
	# Their trip done (LONGEST_TRIP turns at work), they take the last load to the barn, and
	# head home from there.
	people._farm(world, farmer, t, day)
	people._farm(world, farmer, t, day)
	var last := people.task[farmer] == People.Task.STORE
	stores = towns.food[t]
	for turn in 6:
		if people.carried[farmer] <= 0.0:
			break
		people._turn(world, farmer, t, day)
	var done := last and towns.food[t] > stores and people.task[farmer] == People.Task.RETURN \
			and people.target[farmer] == home

	# With no barn nearer than the fire, a laden reaper takes the harvest home.
	world.structure[barn] = WorldData.Structure.NONE
	towns._count_buildings(world, t)
	people.task[farmer] = People.Task.WORK
	people._place(world, farmer, fields[1])
	people.carried[farmer] = Humans.HARVEST_LOAD - 1.0
	people.busy[farmer] = 0
	people._farm(world, farmer, t, day)
	var no_barn := people.task[farmer] == People.Task.RETURN
	# Nor to a barn they can't get to, walled in by pens.
	world.structure[barn] = WorldData.Structure.BARN
	for next in Towns._around(world, barn):
		world.structure[next] = WorldData.Structure.PEN
	towns._count_buildings(world, t)
	var shut_in := towns.barn_near(world, t, fields[1]) < 0
	# And one on the way to a barn that burns takes the harvest home.
	for next in Towns._around(world, barn):
		world.structure[next] = WorldData.Structure.NONE
	people.task[farmer] = People.Task.STORE
	people.target[farmer] = barn
	people.carried[farmer] = 40.0
	world.structure[barn] = WorldData.Structure.RUIN
	people._turn(world, farmer, t, day)
	var burned := people.task[farmer] == People.Task.RETURN and people.carried[farmer] == 40.0
	_check(to_barn and stored and back and done and no_barn and shut_in and burned,
			"a reaper laden nearer a barn than the fire takes the harvest there, the oil press taking its share, and goes back to reaping, their trip going on, until it's done; with no barn nearer, none they can get to, or the barn gone, they take it home (%s)" % [
			[to_barn, stored, back, done, no_barn, shut_in, burned]])


## Homes of their own, and setting out from them (part 4): each of a town's dwellings takes in
## its households' people (People.home, given by Towns._give_homes), who live by it and set out
## for work from it and come back to it, not to the town's fire; a household whose home goes
## lives by the fire again. The native core walks it all as the GDScript does.
func _check_homes_of_their_own() -> void:
	var world := WorldGenerator.generate(_settings(1234))
	WorldSimulation.prepare(world)
	var towns := world.towns
	var people := world.people
	var day := world.day
	var t := _live_bands(world)[0]
	var home := towns.home[t]
	_open_ground(world, home, 9)
	_plain_ways(world, t)
	towns.settled[t] = 2
	towns.radius[t] = 2
	_add_men(world, t, 40 - towns.size[t], 3100)
	# Three dwellings a ring out from its fire: two huts and a house, five people to a home.
	var dwellings := PackedInt32Array()
	for i in Towns._tiles_within(world, home, 2):
		if dwellings.size() < 3 and i != home and Towns._open(world, i) and PathFinder.distance(world, home, i) == 2:
			dwellings.append(i)
	var kinds: Array[int] = [WorldData.Structure.HUT, WorldData.Structure.HUT, WorldData.Structure.HOUSE]
	for k in dwellings.size():
		world.structure[dwellings[k]] = kinds[k]
	towns._count_buildings(world, t)
	var housed := 0
	var homes_hold := true
	var the_rest_by_the_fire := true
	for i in people.members(t):
		if people.home[i] >= 0:
			housed += 1
			if not Towns._is_dwelling(world.structure[people.home[i]]) or people.home_tile(world, i) != people.home[i]:
				homes_hold = false
		elif people.home_tile(world, i) != home:
			the_rest_by_the_fire = false
	_check(dwellings.size() == 3 and housed == 3 * Humans.PEOPLE_PER_TENT and homes_hold and the_rest_by_the_fire,
			"each of a town's dwellings takes in its households' people, who live by it and are at home there, and the rest live by the fire (%d housed of %d)" % [
			housed, people.members(t).size()])

	# One of them sets out from its home for work out among the fields, and comes back to it.
	var walker := -1
	for i in people.members(t):
		if people.home[i] >= 0:
			walker = i
			break
	var dwelling := people.home[walker]
	var work := -1
	for i in Towns._tiles_within(world, home, 8):
		if work < 0 and i != home and not dwellings.has(i) and Towns._open(world, i) \
				and PathFinder.distance(world, home, i) == 7:
			work = i
	people._place(world, walker, dwelling)
	people.task[walker] = People.Task.GO
	people.target[walker] = work
	people.job[walker] = Towns.Job.GATHER
	people.carried[walker] = 0.0
	people.busy[walker] = 0
	var out_by := PathFinder.distance(world, dwelling, work)
	people._turn(world, walker, t, day)
	var set_out := PathFinder.distance(world, people.tile[walker], work) < out_by
	var arrived := false
	for turn in 16:
		if people.tile[walker] == work:
			arrived = true
			break
		people._turn(world, walker, t, day)
	people.task[walker] = People.Task.RETURN
	people.job[walker] = Towns.Job.NONE
	people.carried[walker] = 0.0
	var came_back := false
	for turn in 16:
		if PathFinder.distance(world, people.tile[walker], dwelling) <= 1:
			came_back = true
			break
		people._turn(world, walker, t, day)
	_check(set_out and arrived and came_back and people.home_tile(world, walker) == dwelling and dwelling != home,
			"people live by their own home, set out from it for work out among the fields and come back to it, not to the fire (%s)" % [
			[set_out, arrived, came_back]])

	# A household whose home burns does not live in the ruin; with every home gone, they all
	# live by the fire again.
	world.structure[dwelling] = WorldData.Structure.RUIN
	towns._count_buildings(world, t)
	var none_lives_in_a_ruin := true
	for i in people.members(t):
		if people.home[i] >= 0 and world.structure[people.home[i]] == WorldData.Structure.RUIN:
			none_lives_in_a_ruin = false
	for d in dwellings:
		world.structure[d] = WorldData.Structure.RUIN
	towns._count_buildings(world, t)
	var all_by_the_fire := true
	for i in people.members(t):
		if people.home_tile(world, i) != home:
			all_by_the_fire = false
	_check(none_lives_in_a_ruin and all_by_the_fire,
			"a household whose home burns does not live in the ruin, and with every home gone the town's people live by the fire again")

	# The native core walks a home's people just as the GDScript does.
	for k in dwellings.size():
		world.structure[dwellings[k]] = kinds[k]
	towns._count_buildings(world, t)
	var far := -1
	for j in Towns._tiles_within(world, home, 6):
		if far < 0 and j != home and Towns._open(world, j) and PathFinder.distance(world, home, j) >= 5:
			far = j
	var wanderers := 0
	for i in people.members(t):
		if far >= 0 and people.home[i] >= 0 and wanderers < 12:
			people._place(world, i, far)
			people.task[i] = People.Task.RETURN
			people.job[i] = Towns.Job.NONE
			people.carried[i] = 0.0
			wanderers += 1
	_check_walks_alike(world, 10, "people of homes of their own,")


## Walls and suburbs (part 4): a town's walls stay round the core it had when it raised them,
## and it grows suburbs outside them; new walls take the suburbs in, the warlike and a capital
## keeping their old walls as a citadel and the rest pulling them down for a street; and
## raiders burn the suburbs first, which have no walls to fight behind.
func _check_walls_and_suburbs() -> void:
	var settings := _settings(1234)
	settings.size = WorldSettings.Size.MEDIUM  # For enough bands.
	var world := WorldGenerator.generate(settings)
	WorldSimulation.prepare(world)
	var towns := world.towns
	var day := world.day
	var bands := _live_bands(world)

	# A warlike village raises a palisade round the ring it builds in (ring three).
	var t := bands[0]
	var home := towns.home[t]
	_open_ground(world, home, 8)
	_set_ways(world, t, [1.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	towns.settled[t] = 2
	towns.radius[t] = 3
	towns.known[t] |= 1 << Knowledge.Tech.PALISADES
	towns.wood[t] = 2000.0
	towns.stone[t] = 500.0
	var first_spot := towns._building_spot(world, t, WorldData.Structure.PALISADE)
	towns._begin_site(world, t, WorldData.Structure.PALISADE, first_spot, 1.0)
	towns.build(world, t, first_spot, Humans.BUILD_DAYS[WorldData.Structure.PALISADE], day)
	towns._count_buildings(world, t)
	_check(first_spot >= 0 and towns._wall_ring[t] == 3 and towns.wall_level(t) == Walls.Level.PALISADE \
			and _told(world, Chronicle.Kind.BUILT, t, "palisade"),
			"a warlike village raises a palisade round its core, on the ring it builds in")

	# It grows a ring past its walls, and raiders burn a hut out among the suburbs sooner than
	# one within them, which have walls to fight behind.
	towns.radius[t] = 4
	towns._count_buildings(world, t)
	var core_tile := -1
	var suburb_tile := -1
	for i in Towns._tiles_within(world, home, 5):
		if core_tile < 0 and PathFinder.distance(world, home, i) == 2 and Towns._open(world, i):
			core_tile = i
		elif suburb_tile < 0 and PathFinder.distance(world, home, i) == 4 and Towns._open(world, i):
			suburb_tile = i
	world.structure[core_tile] = WorldData.Structure.HUT
	world.structure[suburb_tile] = WorldData.Structure.HUT
	towns._count_buildings(world, t)
	var core_burns := 0
	var suburb_burns := 0
	for d in 200:
		world.structure[core_tile] = WorldData.Structure.HUT
		world.structure[suburb_tile] = WorldData.Structure.HUT
		towns.damage_camp(world, t, day + d)
		if world.structure[core_tile] == WorldData.Structure.DAMAGED_HUT:
			core_burns += 1
		if world.structure[suburb_tile] == WorldData.Structure.DAMAGED_HUT:
			suburb_burns += 1
	_check(core_tile >= 0 and suburb_tile >= 0 and suburb_burns > core_burns,
			"raiders burn a walled town's suburbs first, which have no walls to fight behind (%d of 200 fires fell on the suburbs, %d on the core)" % [
			suburb_burns, core_burns])

	# Its rings fill up, and the next home goes up outside its walls, in its suburbs.
	world.structure[core_tile] = WorldData.Structure.NONE
	world.structure[suburb_tile] = WorldData.Structure.NONE
	var lanes := towns.lanes_of(world, t)
	for i in Towns._tiles_within(world, home, 3):
		if i != home and not lanes.has(i) and Towns._open(world, i):
			world.structure[i] = WorldData.Structure.HUT
	towns._count_buildings(world, t)
	var next_home := towns._building_spot(world, t, WorldData.Structure.HUT)
	_check(next_home >= 0 and PathFinder.distance(world, home, next_home) > towns._wall_ring[t],
			"a town that has grown past its walls builds its next home outside them, in its suburbs (%d steps out, its walls at %d)" % [
			PathFinder.distance(world, home, next_home) if next_home >= 0 else -1, towns._wall_ring[t]])

	# New walls take the suburbs in. The warlike keep their old walls as a citadel round the
	# old town.
	towns.walls_since[t] = day - Humans.REWALL_EVERY - 1
	var rewall_spot := towns._building_spot(world, t, WorldData.Structure.PALISADE)
	towns._begin_site(world, t, WorldData.Structure.PALISADE, rewall_spot, 1.0)
	towns.build(world, t, rewall_spot, Humans.BUILD_DAYS[WorldData.Structure.PALISADE], day)
	towns._count_buildings(world, t)
	var citadel := true
	for i in Walls.ring(world, home, 3):
		if world.walls[i] & Walls.EDGES == 0:
			citadel = false
	var new_walls := false
	for i in Walls.ring(world, home, 4):
		if world.walls[i] & Walls.EDGES != 0:
			new_walls = true
	_check(towns._wall_ring[t] == 4 and citadel and new_walls \
			and _told(world, Chronicle.Kind.BUILT, t, "took their suburbs in"),
			"new walls take a warlike town's suburbs in, its old walls standing as a citadel round the old town")

	# Walls come sooner to a town raided often, and to a rich trading hub.
	_set_size(world, t, 40)
	towns.at_war[t] = 0
	towns.raided[t] = 0
	towns.hub[t] = 0
	var quiet := not towns._threatened(world, t)
	towns.raided[t] = Humans.RAIDED_WALLS * 4
	var raided_threatens := towns._threatened(world, t)
	towns.raided[t] = 0
	towns.hub[t] = 1
	towns.gold[t] = Humans.RICH_WALLS
	var rich_threatens := towns._threatened(world, t)
	_check(quiet and raided_threatens and rich_threatens,
			"a town feels threatened once it has been raided often enough, or grown rich at its market")

	# A town whose ways do not keep them pulls its old walls down and lays a street where they
	# stood, as new walls take its suburbs in.
	var u := bands[1]
	var uhome := towns.home[u]
	_open_ground(world, uhome, 8)
	_set_ways(world, u, [-1.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	towns.settled[u] = 2
	towns.radius[u] = 3
	towns.known[u] |= 1 << Knowledge.Tech.PALISADES
	towns.wood[u] = 2000.0
	towns.stone[u] = 500.0
	var u_first := towns._building_spot(world, u, WorldData.Structure.PALISADE)
	towns._begin_site(world, u, WorldData.Structure.PALISADE, u_first, 1.0)
	towns.build(world, u, u_first, Humans.BUILD_DAYS[WorldData.Structure.PALISADE], day)
	towns._count_buildings(world, u)
	towns.radius[u] = 4
	var u_rewall := towns._building_spot(world, u, WorldData.Structure.PALISADE)
	towns._begin_site(world, u, WorldData.Structure.PALISADE, u_rewall, 1.0)
	towns.build(world, u, u_rewall, Humans.BUILD_DAYS[WorldData.Structure.PALISADE], day)
	towns._count_buildings(world, u)
	var pulled_down := true
	var street := 0
	for i in Walls.ring(world, uhome, 3):
		if world.walls[i] & Walls.EDGES != 0:
			pulled_down = false
		if world.roads[i] & Roads.KIND != 0:
			street += 1
	var u_new := false
	for i in Walls.ring(world, uhome, 4):
		if world.walls[i] & Walls.EDGES != 0:
			u_new = true
	_check(towns._wall_ring[u] == 4 and pulled_down and street > 0 and u_new \
			and _told(world, Chronicle.Kind.BUILT, u, "took their suburbs in"),
			"a town whose ways do not keep them pulls its old walls down and lays a street where they stood, as new walls take its suburbs in")


## Whether tile `i` and the tiles round it are all off `tiles`.
func _clear_of(world: WorldData, i: int, tiles: PackedInt32Array) -> bool:
	if tiles.has(i):
		return false
	for next in Towns._around(world, i):
		if tiles.has(next):
			return false
	return true


func _check_town_plans() -> void:
	var tables := Leanings.WEIGHTS.size() == Leanings.Choice.size() * Leanings.COUNT \
			and TownPlans.Plan.size() == 1 + Cultures.STYLES and TownPlans.RING_ROAD < Roads.MOST_RADIUS \
			and TownPlans.ROW_STREETS < Roads.MOST_RADIUS and TownPlans.MARKET_OUT < Towns.BASE_RADIUS + 1 \
			and Humans.SPLIT_SIZE < Humans.VILLAGE_SPLIT and TownPlans.FARMSTEAD_YARD > 8
	for trade: int in TownPlans.NOXIOUS:
		tables = tables and trade >= 0 and trade < Artisans.Trade.size()
	_check(tables, "the plans, one for each style, and what they need are all in order")

	var world := WorldGenerator.generate(_settings(1234))
	WorldSimulation.prepare(world)
	var towns := world.towns
	var works := world.road_works
	var t := _live_bands(world)[0]
	var p := towns.culture[t]
	var home := towns.home[t]
	_open_ground(world, home, 8)
	var plain := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	_set_ways(world, t, plain)
	var proud := _lead_with(world, t, Leaders.Temper.PROUD)  # (Its people's ways alone bend its plan.)
	towns.settled[t] = 2
	_teach(towns, t, Knowledge.Tech.ROADS)
	_unteach(towns, t, Knowledge.Tech.TOWN_PLANNING)
	towns.radius[t] = Roads.MOST_RADIUS
	towns._count_buildings(world, t)

	# Until it knows town planning a town grows as it will: three streets out from its fire,
	# every other way round, and its homes by the fire first. Once it knows town planning, its
	# people's style lays it out; a homestead not yet a village still grows as it will.
	_set_size(world, t, 120)
	var grown := TownPlans.plan_of(world, t) == TownPlans.Plan.GROWN and _plan_shape(world, t) == "3 ways" \
			and PathFinder.distance(world, home, towns._building_spot(world, t, WorldData.Structure.HUT)) == 1
	_teach(towns, t, Knowledge.Tech.TOWN_PLANNING)
	var styled := true
	for style in Cultures.STYLES:
		_set_style(world, p, style)
		styled = styled and TownPlans.plan_of(world, t) == TownPlans.Plan.RINGS + style
	towns.settled[t] = 1
	styled = styled and TownPlans.plan_of(world, t) == TownPlans.Plan.GROWN
	towns.settled[t] = 2
	var told: Array[String] = []
	for style in Cultures.STYLES:
		_set_style(world, p, style)
		told.append(TownPlans.plan_text(world, t))
	_unteach(towns, t, Knowledge.Tech.TOWN_PLANNING)
	var untold := TownPlans.plan_text(world, t).is_empty()
	_teach(towns, t, Knowledge.Tech.TOWN_PLANNING)
	_check(grown and styled and untold and told[0] == "laid out in rings round its fire, with a square"
			and told[3] == "laid out in rows along straight streets, with a square",
			"a village grows as it will until it knows town planning, and then lays itself out in its people's style, as its panel tells (%s)" % "; ".join(told))

	# Each style lays its streets along its lane, in proportion: as a village of two rings, its
	# one street; as a town of four rings, its one street (roundhouses and longhouses), two
	# crossing at its fire (courtyard houses), or two more beside its main street (tall houses);
	# and as a city more, with its grand street, a ring road round its third ring (roundhouses)
	# or an avenue, and a market square (see below).
	var shapes: Array[String] = []
	for style in Cultures.STYLES:
		_set_style(world, p, style)
		towns.radius[t] = Towns.BASE_RADIUS
		_set_size(world, t, 30)
		var village := _plan_shape(world, t)
		towns.radius[t] = Roads.MOST_RADIUS
		_set_size(world, t, 99)
		var town := _plan_shape(world, t)
		_set_size(world, t, 250)
		shapes.append("%s, %s, %s" % [village, town, _plan_shape(world, t)])
	var drawn := "; ".join(shapes)
	_check(drawn == "2 ways, 2 ways, 2 ways and 18+6; 2 ways, 2 ways, 4 ways and 8+6; 2 ways, 4 ways, 6 ways and 8+6; 2 ways, 2 ways and 6+6, 4 ways and 6+6+8+6",
			"each style lays out its streets its own way, in proportion as it grows (%s)" % drawn)

	# A street beside the main one goes round a home whose household has nowhere to build
	# again, and lays the rest.
	_set_style(world, p, TownPlans.Plan.ROWS - TownPlans.Plan.RINGS)
	_set_size(world, t, 99)
	var beside: PackedInt32Array = TownPlans.streets(world, t)[2][0]
	var lanes := towns.lanes_of(world, t)
	var planned_streets := TownPlans.street_tiles(world, t)
	for i in Towns._tiles_within(world, home, towns.radius[t]):
		if i != home and not lanes.has(i) and not planned_streets.has(i):
			world.structure[i] = WorldData.Structure.WELL  # No room left.
	world.structure[beside[1]] = WorldData.Structure.HUT
	towns._count_buildings(world, t)
	Roads._plan_streets(world, t)
	var laid := _street_tiles(works, t)
	var rounded := beside.size() == 6 and laid.has(beside[0]) and not laid.has(beside[1]) and laid.has(beside[2])
	works.drop_town(t)
	for i in Towns._tiles_within(world, home, towns.radius[t]):
		if i != home:
			world.structure[i] = WorldData.Structure.NONE
	towns._count_buildings(world, t)
	_check(rounded, "a street beside the main one goes round a home with nowhere to build again, and lays the rest")

	# Its homes go past its square, never where its streets will go: nearest the fire first
	# (roundhouses); out among its fields, past its rings, apart (longhouses); beside one
	# another (courtyard houses); by a street (tall houses, once its streets are laid).
	var homes_seen: Array[String] = []
	var home_rings := PackedInt32Array()  # The farther of each style's two homes from its fire.
	for style in Cultures.STYLES:
		_set_style(world, p, style)
		if style == TownPlans.Plan.ROWS - TownPlans.Plan.RINGS:
			Roads._plan_streets(world, t)
			_lay_roads(world, t)
		var streets := TownPlans.street_tiles(world, t)
		var first := towns._building_spot(world, t, WorldData.Structure.HUT)
		world.structure[first] = WorldData.Structure.HUT
		var second := towns._building_spot(world, t, WorldData.Structure.HUT)
		world.structure[first] = WorldData.Structure.NONE
		var together := Towns._around(world, first).has(second)
		var ring_first := PathFinder.distance(world, home, first)
		var ring_second := PathFinder.distance(world, home, second)
		home_rings.append(maxi(ring_first, ring_second))
		homes_seen.append("%d %d%s%s%s" % [ring_first, ring_second,
				" beside" if together else " apart", " by a street" if TownPlans._by_street(world, first) else "",
				" on a street" if streets.has(first) or streets.has(second) else ""])
	var homes_drawn := "; ".join(homes_seen)
	_check(homes_seen[0].begins_with("2 2") and home_rings[1] > towns.radius[t]
			and homes_seen[1].ends_with(" apart") and homes_seen[2].begins_with("2 ")
			and homes_seen[2].contains("beside") and homes_seen[3].ends_with("by a street")
			and not homes_drawn.contains("on a street"),
			"homes go nearest the fire, out among the fields apart, beside one another, or by a street, by style (%s)" % homes_drawn)

	# A longhouse town puts what goes in its yards beside its homes, so each is a farmstead;
	# a roundhouse town nearest its rings, as it always did.
	_set_style(world, p, 0)
	var yard := TownPlans.yard_spot(world, t)
	var farmstead := -1
	for i in Walls.ring(world, home, towns.radius[t]):
		if Towns._open(world, i) and not towns.lanes_of(world, t).has(i) and not TownPlans.street_tiles(world, t).has(i) \
				and (farmstead < 0 or PathFinder.distance(world, yard, i) > PathFinder.distance(world, yard, farmstead)):
			farmstead = i
	world.structure[farmstead] = WorldData.Structure.HUT
	var unmoved := TownPlans.yard_spot(world, t) == yard
	_set_style(world, p, 1)
	var barn := TownPlans.yard_spot(world, t)
	world.structure[farmstead] = WorldData.Structure.NONE
	_check(unmoved and barn >= 0 and Towns._around(world, barn).has(farmstead),
			"a longhouse town builds its barns and pens beside its homes, as farmsteads")

	# Its ways bend the plan: the hierarchical lay their square sooner, and their grand street,
	# a roundhouse town's ring road or others' avenue beside the main street; the egalitarian
	# later. The mercantile lay a market square on
	# the main street; the devout a precinct round their temple, leaving room for its modules.
	_set_style(world, p, 0)
	var squares: Array[int] = []
	for order in [0.0, 0.7, -0.7]:
		_set_ways(world, t, [0.0, 0.0, 0.0, 0.0, 0.0, order])
		squares.append(_least_size(world, t, func(w: WorldData, town: int) -> bool: return TownPlans.lays_square(w, town)))
	_set_ways(world, t, [0.0, 0.0, 0.0, 0.0, 0.0, 0.7])
	_set_size(world, t, 125)
	var avenue := _plan_shape(world, t)
	_set_style(world, p, 1)
	avenue += "; " + _plan_shape(world, t)
	_set_style(world, p, 0)
	_set_ways(world, t, plain)
	var no_avenue := _plan_shape(world, t)
	_set_size(world, t, 75)
	var no_market := TownPlans.market_at(world, t) < 0
	_set_ways(world, t, [0.0, 0.7, 0.0, 0.0, 0.0, 0.0])
	var market := TownPlans.market_at(world, t)
	var on_main := PathFinder.distance(world, home, market) == TownPlans.MARKET_OUT \
			and towns.lanes_of(world, t).has(market) and _plan_shape(world, t) == "2 ways and 6"
	_set_size(world, t, 74)
	no_market = no_market and TownPlans.market_at(world, t) < 0
	_check(proud and str(squares) == "[100, 50, 202]" and avenue == "2 ways and 18; 2 ways and 8" and no_avenue == "2 ways"
			and on_main and no_market,
			"the hierarchical lay their square sooner (%s) and their grand street, a ring road or an avenue (%s), whatever their ruler's temper; the mercantile a market square on the main street" % [squares, avenue])

	_set_style(world, p, 1)  # Longhouses: its one street, along its lane.
	_set_size(world, t, 75)
	_set_ways(world, t, plain)
	var temple := -1
	var kept_clear := towns.lanes_of(world, t)
	kept_clear.append_array(TownPlans.street_tiles(world, t))
	for i in Walls.ring(world, home, 2):
		var clear := not kept_clear.has(i)
		for next in Towns._around(world, i):
			clear = clear and not kept_clear.has(next)
		if clear:
			temple = i
			break
	world.structure[temple] = WorldData.Structure.TEMPLE
	towns._count_buildings(world, t)
	var no_precinct := TownPlans.precinct(world, t).is_empty()
	_set_ways(world, t, [0.0, 0.0, 0.7, 0.0, 0.0, 0.0])
	var court := TownPlans.precinct(world, t)
	var priests := Modules.spot(world, t, WorldData.Structure.PRIESTS_HOUSE)
	var room_kept := priests >= 0 and not court.has(priests) and not court.has(home)
	Roads._plan_streets(world, t)
	_lay_roads(world, t)
	var paved := 0
	for i in court:
		paved += 1 if world.roads[i] & Roads.KIND else 0
	priests = Modules.spot(world, t, WorldData.Structure.PRIESTS_HOUSE)
	world.structure[priests] = WorldData.Structure.PRIESTS_HOUSE
	towns._count_buildings(world, t)
	var grew := TownPlans.precinct(world, t).size() > court.size()
	_check(no_precinct and not court.is_empty() and room_kept and paved == court.size()
			and Towns._around(world, temple).has(Modules.spot(world, t, WorldData.Structure.TEMPLE_TOWER)) and grew,
			"the devout pave a precinct round their temple, leaving room beside it for its modules, and it grows with them")
	for i in Towns._tiles_within(world, home, towns.radius[t] + 1):
		if i != home:
			world.structure[i] = WorldData.Structure.NONE
			world.roads[i] = 0
	towns._count_buildings(world, t)

	# The warlike raise their keep as a citadel, on a hill in their rings if there's one, else
	# at their edge; others by their fire, as a town that doesn't plan does.
	_set_ways(world, t, [0.7, 0.0, 0.0, 0.0, 0.0, 0.0])
	var hill := -1
	for i in Walls.ring(world, home, 3):
		if not towns.lanes_of(world, t).has(i) and not TownPlans.street_tiles(world, t).has(i):
			hill = i
			break
	world.terrain[hill] = WorldData.Terrain.HILLS
	var on_hill := towns._building_spot(world, t, WorldData.Structure.KEEP) == hill
	world.terrain[hill] = WorldData.Terrain.GRASS
	var at_edge := PathFinder.distance(world, home, towns._building_spot(world, t, WorldData.Structure.KEEP)) == towns.radius[t]
	_set_ways(world, t, [0.0, 0.0, 0.0, 0.0, 0.0, 0.7])
	var central := TownPlans.builds_citadel(world, t) == false \
			and PathFinder.distance(world, home, towns._building_spot(world, t, WorldData.Structure.KEEP)) <= 2
	_set_ways(world, t, [0.7, 0.0, 0.0, 0.0, 0.0, 0.0])
	_unteach(towns, t, Knowledge.Tech.TOWN_PLANNING)
	var unplanned := not TownPlans.builds_citadel(world, t)
	_teach(towns, t, Knowledge.Tech.TOWN_PLANNING)
	_check(on_hill and at_edge and central and unplanned,
			"the warlike raise their keep as a citadel, on a hill or at their edge; others keep it by the fire")

	# Noxious and fiery trades go by the water or to the edge; clean ones near the centre, by a
	# street, or by the market square, as does the inn there; a town that doesn't plan puts
	# them all by the road in, as it always did.
	_set_ways(world, t, plain)
	_set_size(world, t, 99)
	Roads._plan_streets(world, t)
	_lay_roads(world, t)
	for i in Towns._tiles_within(world, home, towns.radius[t] + 2):
		world.wildlife.water_distance[i] = 5
	var wet := -1
	for i in Walls.ring(world, home, 3):
		if Towns._open(world, i) and not towns.lanes_of(world, t).has(i) and not TownPlans.street_tiles(world, t).has(i):
			wet = i
			break
	world.wildlife.water_distance[wet] = 1
	var tannery := towns._building_spot(world, t, WorldData.Structure.TANNERY)
	world.wildlife.water_distance[wet] = 5
	var smithy := towns._building_spot(world, t, WorldData.Structure.SMITHY)
	var bakehouse := towns._building_spot(world, t, WorldData.Structure.BAKEHOUSE)
	var inn := towns._building_spot(world, t, WorldData.Structure.INN)
	var zoned := tannery == wet and PathFinder.distance(world, home, smithy) == towns.radius[t] \
			and PathFinder.distance(world, home, bakehouse) == 2 and TownPlans._by_street(world, bakehouse) \
			and PathFinder.distance(world, home, inn) == towns.radius[t]
	_set_ways(world, t, [0.0, 0.7, 0.0, 0.0, 0.0, 0.0])
	market = TownPlans.market_at(world, t)
	var by_market := market >= 0 \
			and PathFinder.distance(world, market, towns._building_spot(world, t, WorldData.Structure.BAKEHOUSE)) == 2 \
			and PathFinder.distance(world, market, towns._building_spot(world, t, WorldData.Structure.INN)) == 2
	_unteach(towns, t, Knowledge.Tech.TOWN_PLANNING)
	world.wildlife.water_distance[wet] = 1
	var as_ever := towns._building_spot(world, t, WorldData.Structure.TANNERY) == towns._roadside(world, t, towns.lanes_of(world, t))
	world.wildlife.water_distance[wet] = 5
	_teach(towns, t, Knowledge.Tech.TOWN_PLANNING)
	_check(zoned and by_market and as_ever,
			"noxious trades go by the water or to the edge, clean ones near the centre or by the market, as does the inn; an unplanned town's by the road in")

	# A close-knit village grows bigger before it splits, an open one splits sooner, though
	# never sooner than a band; a band splits as it always did.
	var splits: Array[float] = []
	for ways: Array in [plain, [0.0, 0.0, 0.0, 0.0, 0.7, 0.0], [0.0, 0.0, 0.0, 0.7, 0.0, 0.0],
			[0.0, 0.0, 0.0, 1.5, -1.5, 0.0]]:
		_set_ways(world, t, ways)
		splits.append(TownPlans.split_size(world, t))
	towns.settled[t] = 1
	splits.append(TownPlans.split_size(world, t))
	towns.settled[t] = 2
	_check(splits[0] == Humans.VILLAGE_SPLIT and splits[1] > Humans.VILLAGE_SPLIT and splits[2] < Humans.VILLAGE_SPLIT
			and splits[2] > Humans.SPLIT_SIZE and splits[3] == Humans.SPLIT_SIZE and splits[4] == Humans.SPLIT_SIZE,
			"a close-knit village grows bigger before it splits, and an open one splits sooner (%s)" % [splits])


## Town `t`'s plan's streets (TownPlans.streets) but its square: "N ways" out from its fire,
## and the length of each of the rest, in order.
func _plan_shape(world: WorldData, t: int) -> String:
	var ways := 0
	var rest: Array[String] = []
	var square := Walls.ring(world, world.towns.home[t], 1)
	for street: Array in TownPlans.streets(world, t):
		var tiles: PackedInt32Array = street[0]
		if not street[1]:
			ways += 1
		elif tiles != square:
			rest.append(str(tiles.size()))
	return "%d ways%s" % [ways, "" if rest.is_empty() else " and " + "+".join(rest)]


## The fewest people town `t` needs for `test` (a TownPlans check of a world and a town).
func _least_size(world: WorldData, t: int, test: Callable) -> int:
	for n in range(1, 1000):
		_set_size(world, t, n)
		if test.call(world, t):
			return n
	return -1


## Gives people `p` a seed that builds in `style` (Cultures.style).
func _set_style(world: WorldData, p: int, style: int) -> void:
	while world.cultures.style(p) != style:
		world.cultures.seeds[p] += 1


func _dense_word(towns: Towns, t: int) -> String:
	return WorldData.Structure.keys()[TownPlans.dense_home(towns, t)]


## Gives town `t`'s people `ways` (in Leanings.Lean's order), born to them, none come since.
func _set_ways(world: WorldData, t: int, ways: Array) -> void:
	var p := world.towns.culture[t]
	world.cultures.set_born(p, PackedFloat32Array(ways))
	for k in Leanings.COUNT:
		world.cultures.drift[p * Leanings.COUNT + k] = 0.0


## Clears the land within `reach` of tile `home` (but its fire, and any other town's) to open
## grass: no water, trees, crops, buildings or roads.
func _open_ground(world: WorldData, home: int, reach: int) -> void:
	for i in Towns._tiles_within(world, home, reach):
		if i != home and world.towns.home.has(i):
			continue
		world.terrain[i] = WorldData.Terrain.GRASS
		world.vegetation[i] = WorldData.Vegetation.GRASS
		world.food[i] = 0.0
		world.wood[i] = 0.0
		world.roads[i] = 0
		world.walls[i] = 0
		if i != home:
			world.structure[i] = WorldData.Structure.NONE
	world.regions = PackedInt32Array()  # Walked over afresh.
	world.ensure_regions()


## The tiles of town `t`'s street works.
func _street_tiles(works: RoadWorks, t: int) -> PackedInt32Array:
	var found := PackedInt32Array()
	for k in works.count():
		if works.town[k] == t and works.street[k] == 1:
			found.append_array(works.tiles[k])
	return found


## Sets town `t`'s count of people to `n` (for what's weighed by it), without its people.
func _set_size(world: WorldData, t: int, n: int) -> void:
	world.towns.size[t] = n


## Drops what town `t` has begun building.
func _remove_sites(towns: Towns, t: int) -> void:
	for k in range(towns.site_tile.size() - 1, -1, -1):
		if towns.site_town[k] == t:
			towns._remove_site(k)


## A new town split off from town `t` (with a share of its people), nearby; -1 if it
## couldn't.
func _split_off(world: WorldData, t: int) -> int:
	var before := world.towns.culture.size()
	var free := world.towns.culture.find(-1)
	world.towns._split(world, t, world.day)
	for o in world.towns.culture.size():
		if world.towns.culture[o] >= 0 and world.towns.parent[o] == t and world.towns.founded[o] == world.day \
				and (o >= before or o == free):
			return o
	return -1


## The towns still standing.
func _live_bands(world: WorldData) -> PackedInt32Array:
	var found := PackedInt32Array()
	for t in world.towns.culture.size():
		if world.towns.culture[t] >= 0:
			found.append(t)
	return found


## Whether the annals have an entry of `kind` about realm `r` that mentions `text`.
func _annal(world: WorldData, kind: Chronicle.Kind, r: int, text: String) -> bool:
	var annals := world.annals
	for k in annals.size():
		if annals.kinds[k] == kind and annals.realms[k] == r and annals.texts[k].contains(text):
			return true
	return false


## The band nearest town `t`'s camp, leaving out `except`, or -1.
func _nearest_band(world: WorldData, t: int, except: PackedInt32Array) -> int:
	var best := -1
	var best_distance := 1 << 30
	for o in _live_bands(world):
		var distance := PathFinder.distance(world, world.towns.home[t], world.towns.home[o])
		if not except.has(o) and distance < best_distance:
			best_distance = distance
			best = o
	return best


## Runs the world a day at a time while `going` says so, for at most `days` days.
func _run_while(world: WorldData, going: Callable, days: int) -> void:
	for day in days:
		if not going.call():
			return
		WorldSimulation.advance_days(world, 1)
		world.changed_tiles.clear()
		world.wildlife.changed.clear()
		world.people.changed.clear()


## Whether the chronicle has an entry of `kind` about town `t` that mentions `text`.
## Gives town `t`'s people no ways of their own (Leanings), born or since, so its ruler's
## temperament alone leans it.
func _plain_ways(world: WorldData, t: int) -> void:
	var p := world.towns.culture[t]
	world.cultures.set_born(p, PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0]))
	for k in Leanings.COUNT:
		world.cultures.drift[p * Leanings.COUNT + k] = 0.0


## Makes the first grown-up of town `t` of temperament `temper` its leader; returns whether
## there was one.
func _lead_with(world: WorldData, t: int, temper: int) -> bool:
	for i in world.people.members(t):
		if not world.people.is_child(i, world.day) and Leaders.temper(world, i) == temper:
			Leaders._set_leader(world, t, i, world.day)
			return true
	return false


## Whichever of `among` comes first in `kinds`, or -1 if none is there.
func _first_of(kinds: Array[int], among: Array) -> int:
	for kind in kinds:
		if kind in among:
			return kind
	return -1


func _told(world: WorldData, kind: Chronicle.Kind, t: int, text: String) -> bool:
	for k in world.chronicle.size():
		if world.chronicle.kinds[k] == kind and world.chronicle.towns[k] == t and world.chronicle.texts[k].contains(text):
			return true
	return false


## The hexagonal grid: neighbours go both ways and are one step apart, distances count
## steps, and every point of the map belongs to the tile drawn there.
func _check_hex_grid() -> void:
	var grid := WorldData.new(Vector2i(9, 7))
	var symmetric := true
	var one_step := true
	var fewest := 6
	for i in grid.terrain.size():
		var around := grid.neighbours(i)
		fewest = mini(fewest, around.size())
		for next in around:
			symmetric = symmetric and i in grid.neighbours(next)
			one_step = one_step and HexGrid.distance(grid.cell_of(i), grid.cell_of(next)) == 1
	_check(symmetric and one_step and grid.neighbours(grid.index_of(Vector2i(4, 3))).size() == 6 and fewest == 2,
			"each tile has six neighbours (fewer at the map's edges), one step away and neighbours back")
	_check(HexGrid.distance(Vector2i(0, 0), Vector2i(3, 0)) == 3 and HexGrid.distance(Vector2i(0, 0), Vector2i(1, 2)) == 2
			and HexGrid.distance(Vector2i(2, 5), Vector2i(2, 1)) == 4 and HexGrid.distance(Vector2i(5, 3), Vector2i(0, 4)) == 6,
			"distances count the steps between tiles")
	var picks_right := true
	for cell: Vector2i in [Vector2i(0, 0), Vector2i(3, 1), Vector2i(4, 4), Vector2i(8, 6)]:
		var middle := HexGrid.center(cell)
		picks_right = picks_right and HexGrid.cell_at(middle) == cell \
				and HexGrid.cell_at(middle + Vector2(7.5, 0.0)) == cell \
				and HexGrid.cell_at(middle + Vector2(8.5, 0.0)) == HexGrid.neighbour(cell, HexGrid.Direction.EAST) \
				and HexGrid.cell_at(middle + Vector2(0.0, 7.5)) == cell \
				and HexGrid.cell_at(middle + Vector2(4.5, -6.5)) == HexGrid.neighbour(cell, HexGrid.Direction.NORTH_EAST) \
				and HexGrid.cell_at(middle + Vector2(-4.5, 6.5)) == HexGrid.neighbour(cell, HexGrid.Direction.SOUTH_WEST)
	_check(picks_right and HexGrid.map_size(Vector2i(128, 128)) == Vector2(2056, 1540),
			"pointing at the map picks the hexagon drawn there, right up to its edges")


func _check_settings_round_trip() -> void:
	var original_vsync := Settings.vsync
	var original_volume := Settings.master_volume
	Settings.vsync = not original_vsync
	Settings.master_volume = 0.25
	Settings.save_file()
	Settings.vsync = original_vsync
	Settings.master_volume = original_volume
	Settings.load_file()
	var restored := Settings.vsync != original_vsync and is_equal_approx(Settings.master_volume, 0.25)
	_check(restored, "settings survive a save and reload")
	Settings.vsync = original_vsync
	Settings.master_volume = original_volume


func _check_saves() -> void:
	var world := WorldGenerator.generate(_settings(99))
	world.name = "Round Trip"
	# Let the world live a little, and change it the way people will.
	WorldSimulation.advance_days(world, 200)
	var field := world.cell_of(world.vegetation.find(WorldData.Vegetation.GRASS))
	var woods := world.cell_of(world.vegetation.find(WorldData.Vegetation.PINES))
	WorldSimulation.sow_crop(world, field, WorldData.Vegetation.BEANS)
	WorldSimulation.take_wood(world, woods, 3.0)
	# And a homestead that knows a few things, with a hut going up.
	var builders := world.towns.culture.find(0)
	world.towns.known[builders] = 1 << Knowledge.Tech.AXES | 1 << Knowledge.Tech.HUTS | 1 << Knowledge.Tech.DRYING
	world.towns.lessons[builders * Knowledge.Tech.size() + Knowledge.Tech.STORAGE] = 12.0
	world.towns.settled[builders] = 1
	world.towns.wood[builders] = 100.0
	world.towns.stone[builders] = 7.0
	world.towns.clay[builders] = 20.0
	world.towns._plan_building(world, builders, world.day)
	_check(WorldSaves.save(world) == OK and not world.save_id.is_empty(), "a world can be saved")
	var loaded := WorldSaves.load_world(world.save_id)
	_check(loaded != null and loaded.name == world.name and loaded.size == world.size
			and loaded.world_seed == world.world_seed and loaded.terrain == world.terrain
			and loaded.elevation == world.elevation and loaded.fertility == world.fertility
			and loaded.vegetation == world.vegetation and loaded.day == world.day
			and loaded.natural_fertility == world.natural_fertility and loaded.plant_age == world.plant_age
			and loaded.wood == world.wood and loaded.food == world.food and loaded.last_crop == world.last_crop,
			"a saved world loads back exactly, down to the date, the trees and the crops")
	var wild := world.wildlife
	var back := loaded.wildlife if loaded != null else Wildlife.new()
	_check(back.species == wild.species and back.tile == wild.tile and back.born == wild.born
			and back.energy == wild.energy and back.herd == wild.herd and back.herd_leader == wild.herd_leader
			and back.herd_home == wild.herd_home and loaded.forage == world.forage
			and loaded.forage_grown == world.forage_grown and not wild.species.is_empty(),
			"the animals and their grazing load back exactly")
	var folk := world.people
	var folk_back := loaded.people if loaded != null else People.new()
	_check(folk_back.names == folk.names and folk_back.tile == folk.tile and folk_back.town == folk.town
			and folk_back.task == folk.task and loaded.towns.town_name == world.towns.town_name
			and loaded.towns.food == world.towns.food and loaded.cultures.seeds == world.cultures.seeds
			and loaded.relations.known == world.relations.known and loaded.chronicle.texts == world.chronicle.texts
			and loaded.structure == world.structure and folk.count > 0,
			"the people, their bands, peoples, friendships and history load back exactly")
	var towns_back := loaded.towns if loaded != null else Towns.new()
	_check(towns_back.known == world.towns.known and towns_back.lessons == world.towns.lessons
			and towns_back.settled == world.towns.settled and towns_back.stone == world.towns.stone
			and towns_back.clay == world.towns.clay and towns_back.site_tile == world.towns.site_tile
			and towns_back.site_town == world.towns.site_town and towns_back.site_kind == world.towns.site_kind
			and towns_back.site_work == world.towns.site_work and not world.towns.site_tile.is_empty(),
			"what the bands know and are learning, their homesteads and buildings going up load back exactly")
	# A version 7 save, from before knowledge and building: its bands know nothing new yet.
	var reader := FileAccess.open_compressed(WorldSaves._path(world.save_id), FileAccess.READ,
			FileAccess.COMPRESSION_ZSTD)
	var parts := [reader.get_var(), reader.get_var(), reader.get_var(), reader.get_var()]
	reader.close()
	parts[0].version = 7
	for layer: String in WorldSaves.TOWN_LAYERS_8.keys() + ["lessons"]:
		parts[3].towns.erase(layer)
	parts[3].erase("sites")
	var writer := FileAccess.open_compressed(WorldSaves._path("version-7"), FileAccess.WRITE,
			FileAccess.COMPRESSION_ZSTD)
	for part: Variant in parts:
		writer.store_var(part)
	writer.close()
	var seventh := WorldSaves.load_world("version-7")
	if seventh != null:
		WorldSimulation.prepare(seventh)
	_check(seventh != null and seventh.towns.town_name == world.towns.town_name
			and seventh.towns.known.size() == seventh.towns.culture.size() and seventh.towns.known.count(0) == seventh.towns.known.size()
			and seventh.towns.lessons.size() == seventh.towns.culture.size() * Knowledge.Tech.size()
			and seventh.towns.site_tile.is_empty(),
			"saves from before knowledge and building still load, their bands knowing nothing new yet")
	WorldSaves.delete("version-7")
	_check(WorldSaves.list()[0].get("day") == 200, "the save list knows each world's date")
	var first_id := world.save_id
	WorldSaves.save(world)
	_check(world.save_id == first_id and WorldSaves.list().size() == 1, "saving again replaces that world's save")
	_check(WorldSaves.load_world("missing") == null, "a missing save loads as nothing")

	# A version 1 save, from before vegetation, had a yes/no trees layer instead.
	var trees := PackedByteArray()
	trees.resize(world.terrain.size())
	trees[0] = 1
	var file := FileAccess.open_compressed(WorldSaves.directory.path_join("version-1.save"), FileAccess.WRITE,
			FileAccess.COMPRESSION_ZSTD)
	file.store_var({"version": 1, "name": "Old World", "saved_at": 0, "size": world.size, "seed": world.world_seed})
	file.store_var({"terrain": world.terrain, "elevation": world.elevation, "fertility": world.fertility, "trees": trees})
	file.close()
	var old := WorldSaves.load_world("version-1")
	_check(old != null and old.vegetation[0] == WorldData.Vegetation.TREES
			and old.vegetation.count(WorldData.Vegetation.TREES) == 1
			and old.vegetation.count(WorldData.Vegetation.GRASS) > 0, "saves from before vegetation still load")
	# A version 2 save had vegetation, but no date, tree ages, lumber or food.
	file = FileAccess.open_compressed(WorldSaves.directory.path_join("version-2.save"), FileAccess.WRITE,
			FileAccess.COMPRESSION_ZSTD)
	file.store_var({"version": 2, "name": "Older World", "saved_at": 0, "size": world.size, "seed": world.world_seed})
	file.store_var({"terrain": world.terrain, "elevation": world.elevation, "fertility": world.fertility,
			"vegetation": world.vegetation})
	file.close()
	var older := WorldSaves.load_world("version-2")
	_check(old != null and old.day == 0 and old.plant_age[0] > 0 and old.natural_fertility == old.fertility
			and older != null and older.vegetation == world.vegetation and older.day == 0
			and older.wood[world.index_of(woods)] > 0.0, "saves from before the living land start it afresh")

	WorldSaves.delete(world.save_id)
	WorldSaves.delete("version-1")
	WorldSaves.delete("version-2")
	_check(WorldSaves.list().is_empty(), "deleting a save removes it")


func _check_world_generation() -> void:
	var world := WorldGenerator.generate(_settings(1234))
	var tiles := world.size.x * world.size.y
	_check(world.size == WorldSettings.MAP_SIZES[WorldSettings.Size.SMALL] and world.terrain.size() == tiles
			and world.elevation.size() == tiles and world.fertility.size() == tiles
			and world.vegetation.size() == tiles, "world data covers every tile")

	var normal := WorldSettings.Amount.NORMAL
	_check_share(world.terrain.count(WorldData.Terrain.HILLS), tiles, WorldGenerator.HILLS_SHARES[normal], "hills")
	_check_share(world.terrain.count(WorldData.Terrain.MOUNTAIN), tiles,
			WorldGenerator.MOUNTAIN_SHARES[normal], "mountains")
	_check_share(world.terrain.count(WorldData.Terrain.IMPASSABLE_MOUNTAIN), tiles,
			WorldGenerator.IMPASSABLE_SHARES[normal], "impassable mountains")
	var forest_range: Array = WorldGenerator.FOREST_SHARES[normal]
	# Lone trees and ties in the woodland noise add a little on top of the forests.
	_check_share(_tree_count(world), tiles, [forest_range[0], forest_range[1] + 0.03], "trees")
	var shallow := world.terrain.count(WorldData.Terrain.SHALLOW_WATER)
	var deep := world.terrain.count(WorldData.Terrain.DEEP_WATER)
	var lake_range: Array = WorldGenerator.WATER_SHARES[normal]
	# Rivers and ponds come on top of the lakes and seas.
	_check_share(shallow + deep, tiles, [lake_range[0], lake_range[1] + 0.04], "water")
	_check(shallow > 0 and deep > 0, "there is both shallow and deep water")
	_check(_river_tiles(world) > 20, "rivers run across the land")

	var bare_ground := [WorldData.Terrain.IMPASSABLE_MOUNTAIN, WorldData.Terrain.SHALLOW_WATER,
			WorldData.Terrain.DEEP_WATER, WorldData.Terrain.SAND, WorldData.Terrain.DIRT, WorldData.Terrain.GRAVEL]
	var shores := [WorldData.Terrain.SAND, WorldData.Terrain.DIRT, WorldData.Terrain.GRAVEL]
	var plants_on_bare_ground := 0
	var shores_away_from_water := 0
	var walkable_matches_terrain := true
	for i in tiles:
		var ground := world.terrain[i]
		var cell := world.cell_of(i)
		if ground in bare_ground and world.vegetation[i] != WorldData.Vegetation.NONE:
			plants_on_bare_ground += 1
		if ground in shores and not _water_within(world, cell, 2):
			shores_away_from_water += 1
		var blocked := ground == WorldData.Terrain.IMPASSABLE_MOUNTAIN or ground == WorldData.Terrain.DEEP_WATER
		if world.is_walkable(cell) == blocked:
			walkable_matches_terrain = false
	_check(plants_on_bare_ground == 0, "nothing grows in water, on sand, dirt or gravel, or on impassable mountains")
	_check(walkable_matches_terrain, "only impassable mountains and deep water can't be walked")
	var costs := WorldData.WALK_COSTS
	_check(costs[WorldData.Terrain.SHALLOW_WATER] > costs[WorldData.Terrain.GRASS]
			and costs[WorldData.Terrain.DEEP_WATER] == INF, "shallow water slows walkers and deep water stops them")

	var sand := world.terrain.count(WorldData.Terrain.SAND)
	var dirt := world.terrain.count(WorldData.Terrain.DIRT)
	var gravel := world.terrain.count(WorldData.Terrain.GRAVEL)
	_check(sand > 0 and dirt > 0 and gravel > 0 and shores_away_from_water == 0,
			"sand, dirt and gravel line the water and are found nowhere else (%d, %d, %d tiles)" % [sand, dirt, gravel])
	var vegetation := world.vegetation
	_check(vegetation.count(WorldData.Vegetation.GRASS) > tiles / 3.0 and vegetation.count(WorldData.Vegetation.TALL_GRASS) > 0
			and vegetation.count(WorldData.Vegetation.FLOWERS) > 0, "grassland has short grass, tall grass and flowers")
	var leafy := _average_elevation(world, WorldData.Vegetation.TREES)
	var pines := _average_elevation(world, WorldData.Vegetation.PINES)
	_check(vegetation.count(WorldData.Vegetation.PINES) > 0 and pines > leafy,
			"pines grow on higher ground than leafy trees (%.2f vs %.2f)" % [pines, leafy])

	var fertility := Array(world.fertility)
	var lowest: float = fertility.min()
	var highest: float = fertility.max()
	_check(lowest >= 0.0 and highest <= 1.0 and highest - lowest > 0.2,
			"fertility varies within 0..1 (got %.2f..%.2f)" % [lowest, highest])
	var by_water := _average_grass_fertility(world, true)
	var inland := _average_grass_fertility(world, false)
	_check(by_water > inland, "grass beside water is more fertile (%.2f vs %.2f)" % [by_water, inland])

	var tree_sizes := [0, 0, 0, 0]
	var lumber_matches_age := true
	for i in tiles:
		if Plants.is_tree(world.vegetation[i]):
			tree_sizes[WorldSimulation.tree_size(world.plant_age[i])] += 1
			lumber_matches_age = lumber_matches_age \
					and (world.wood[i] > 0.0) == (world.plant_age[i] >= WorldSimulation.SAPLING_YEARS)
	_check(not tree_sizes.has(0) and lumber_matches_age,
			"forests start with seedlings, young, mature and old trees, with lumber to match %s" % [tree_sizes])
	var food_kinds := 0
	var food_off_grassland := 0
	for plants in Plants.FOOD:
		food_kinds += 1 if vegetation.count(plants) > 0 else 0
	for i in tiles:
		if Plants.is_food_plant(vegetation[i]) and world.terrain[i] != WorldData.Terrain.GRASS:
			food_off_grassland += 1
	_check(food_kinds == Plants.FOOD.size() and food_off_grassland == 0,
			"wild wheat, beans, vegetables and berry bushes grow on the grassland")
	_check(world.day == 0 and world.food.count(0.0) == tiles and world.natural_fertility == world.fertility,
			"a new world starts on the first day of spring, with nothing ripe yet and the soil at rest")

	var connected := true
	var mostly_connected := true
	for seed_value in [1234, 1, 2, 3]:
		var mountainous := _settings(seed_value)
		mountainous.mountains = WorldSettings.Amount.MANY
		mountainous.water = WorldSettings.Amount.NONE
		connected = connected and _count_regions(WorldGenerator.generate(mountainous)) == 1
		mountainous.water = WorldSettings.Amount.MANY
		mostly_connected = mostly_connected and _largest_region_share(WorldGenerator.generate(mountainous)) > 0.98
	_check(connected, "with no water, mountain passes join all the land into one area")
	_check(mostly_connected, "with lots of water, fords keep nearly all land reachable on foot")

	var bare_settings := _settings(1234)
	bare_settings.mountains = WorldSettings.Amount.NONE
	bare_settings.hills = WorldSettings.Amount.NONE
	bare_settings.forests = WorldSettings.Amount.NONE
	bare_settings.water = WorldSettings.Amount.NONE
	var bare := WorldGenerator.generate(bare_settings)
	_check(bare.terrain.count(WorldData.Terrain.GRASS) == tiles and _tree_count(bare) == 0,
			"with no mountains, hills, forests or water the world is open grass")
	var forested_settings := _settings(1234)
	forested_settings.forests = WorldSettings.Amount.MANY
	var forested := WorldGenerator.generate(forested_settings)
	_check(forested.terrain == world.terrain and _tree_count(forested) > _tree_count(world),
			"more forests add trees without changing the land")

	var again := WorldGenerator.generate(_settings(1234))
	_check(again.elevation == world.elevation and again.terrain == world.terrain
			and again.vegetation == world.vegetation and again.fertility == world.fertility
			and again.plant_age == world.plant_age and again.wood == world.wood,
			"the same settings give the same world")
	_check(WorldGenerator.generate(_settings(4321)).terrain != world.terrain, "another seed gives another world")
	_check(WorldSettings.seed_from_text(" 42 ") == 42
			and WorldSettings.seed_from_text("river valley") == WorldSettings.seed_from_text("river valley")
			and WorldSettings.seed_from_text("river valley") != WorldSettings.seed_from_text("river valleys"),
			"seeds can be numbers or any text")


## The wild animals: where they start, what they do to the land, and how their numbers
## hold up over the years.
func _check_wildlife() -> void:
	var year := WorldData.DAYS_PER_YEAR
	var meadows := [WorldData.Vegetation.GRASS, WorldData.Vegetation.TALL_GRASS, WorldData.Vegetation.FLOWERS]

	# A real world over three years.
	var small := _settings(99)
	small.size = WorldSettings.Size.SMALL
	var world := WorldGenerator.generate(small)
	var wildlife := world.wildlife
	var start := wildlife.counts.duplicate()
	_check(not start.has(0), "a new world has deer, rabbits, chickens, cattle, horses and wolves (%s)" % [start])
	var pack_sizes := []
	var with_pairs := true
	for group in wildlife.herd_species.size():
		if wildlife.herd_species[group] != Species.Kind.WOLF:
			continue
		pack_sizes.append(wildlife.herd_size[group])
		var grown := [0, 0]  # Females, males.
		for i in wildlife.slot_count():
			if wildlife.species[i] == Species.Kind.WOLF and wildlife.herd[i] == group and not wildlife.is_young(i, world.day):
				grown[wildlife.male[i]] += 1
		with_pairs = with_pairs and grown[0] > 0 and grown[1] > 0
	_check(not pack_sizes.is_empty() and pack_sizes.min() >= 5 and pack_sizes.max() <= 9 and with_pairs,
			"wolf packs start with five to nine wolves, a grown male and female among them (%s)" % [pack_sizes])
	WorldSimulation.advance_days(world, 3 * year)
	wildlife.changed.clear()
	var on_their_ground := true
	var with_their_herd := true
	for i in wildlife.slot_count():
		var kind := wildlife.species[i]
		if kind == Species.NONE:
			continue
		on_their_ground = on_their_ground and Species.can_enter(kind, world.terrain[wildlife.tile[i]])
		if not Species.ANCHORED[kind]:
			var group := wildlife.herd[i]
			var reach := Species.RANGE[kind] + floori(wildlife.herd_size[group] / 5.0) + 3
			with_their_herd = with_their_herd and HexGrid.distance(world.cell_of(wildlife.tile[i]),
					world.cell_of(wildlife.tile[wildlife.herd_leader[group]])) <= reach
	var kinds_left := 0
	var within_means := true
	for kind: int in Species.Kind.values():
		kinds_left += 1 if wildlife.counts[kind] > 0 else 0
		within_means = within_means and wildlife.counts[kind] <= wildlife.supported[kind] * 1.25
	_check(on_their_ground, "animals keep to ground their kind can walk on")
	_check(with_their_herd, "herds and bands keep together with their leaders")
	_check(kinds_left >= 4 and within_means,
			"after three years the animals live on, as many as the land supports (%s of %s)" % [wildlife.counts, wildlife.supported])
	var again := WorldGenerator.generate(small)
	WorldSimulation.advance_days(again, 3 * year)
	_check(again.wildlife.species == wildlife.species and again.wildlife.tile == wildlife.tile
			and again.wildlife.energy == wildlife.energy, "the animals of a world always live the same lives")
	# The game spreads each day's work over the frames it takes; that mustn't change what
	# happens.
	WorldSimulation.advance_days(world, 40)
	var end_day := again.day + 40
	while again.day < end_day - 1:
		WorldSimulation.advance(again, 0.37)
	WorldSimulation.advance_day(again)
	_check(again.day == world.day and again.vegetation == world.vegetation and again.wildlife.tile == world.wildlife.tile
			and again.wildlife.energy == world.wildlife.energy and again.wildlife.species == world.wildlife.species
			and again.people.tile == world.people.tile and again.towns.food == world.towns.food,
			"a day's work spread over several frames gives the same world as whole days")

	# Wolves hold on over the years rather than dying out (seed 1234 has had the most
	# trouble keeping them).
	var wolf_land := WorldGenerator.generate(_settings(1234))
	var fewest_wolves := wolf_land.wildlife.counts[Species.Kind.WOLF]
	for y in 10:
		WorldSimulation.advance_days(wolf_land, year)
		wolf_land.wildlife.changed.clear()
		wolf_land.changed_tiles.clear()
		fewest_wolves = mini(fewest_wolves, wolf_land.wildlife.counts[Species.Kind.WOLF])
	_check(fewest_wolves > 0, "wolves live on for ten years on a small map (%d at the fewest, at year ends)" % fewest_wolves)

	# Cattle graze tall grass down to short grass, and stay well fed doing it.
	var pasture := _plot(WorldData.Vegetation.TALL_GRASS, 0.8, Vector2i(10, 10))
	pasture.wildlife.add_group(pasture, Species.Kind.COW, 55, 8)
	WorldSimulation.advance_days(pasture, 45)
	var fed := 0.0
	for i in pasture.wildlife.slot_count():
		fed += pasture.wildlife.energy[i] / pasture.wildlife.slot_count()
	_check(_smallest(pasture.forage) < 0.5 and pasture.vegetation.count(WorldData.Vegetation.GRASS) > 0 and fed > 0.5,
			"grazing cattle eat tall grass down to short grass, and stay well fed (%.2f)" % fed)

	# Deer raid ripe crops, and browse seedlings.
	var farm := _plot(WorldData.Vegetation.GRASS, 0.8, Vector2i(6, 6))
	for i in farm.terrain.size():
		WorldSimulation.sow_crop(farm, farm.cell_of(i), WorldData.Vegetation.WHEAT)
	_advance_to(farm, 6 * WorldData.DAYS_PER_MONTH)
	var harvest := _total(farm.food)
	farm.wildlife.add_group(farm, Species.Kind.DEER, 14, 6)
	_advance_to(farm, 6 * WorldData.DAYS_PER_MONTH + 15)
	_check(_total(farm.food) < harvest - 1.0, "deer raid ripe crops (%.0f grain left of %.0f)" % [_total(farm.food), harvest])
	var thicket := _plot(WorldData.Vegetation.TREES, 0.8)
	thicket.wildlife.add_group(thicket, Species.Kind.DEER, 27, 8)
	WorldSimulation.advance_days(thicket, year)
	var browsed := 0
	for plants in thicket.vegetation:
		browsed += 1 if plants in meadows else 0
	_check(browsed > 5, "browsing deer kill seedlings, holding back young woods (%d of 64 tiles cleared)" % browsed)

	# Rabbits breed in spring and summer.
	var warren := _plot(WorldData.Vegetation.TALL_GRASS, 0.8, Vector2i(12, 12))
	_advance_to(warren, WorldData.DAYS_PER_MONTH)
	warren.wildlife.add_group(warren, Species.Kind.RABBIT, 78, 6)
	warren.wildlife.supported[Species.Kind.RABBIT] = 100  # Room for many more than such a small plot holds.
	_advance_to(warren, 6 * WorldData.DAYS_PER_MONTH)
	var kits := 0
	for i in warren.wildlife.slot_count():
		if warren.wildlife.species[i] == Species.Kind.RABBIT and warren.wildlife.is_young(i, warren.day):
			kits += 1
	_check(kits > 0, "rabbits breed in spring and summer (%d young)" % kits)

	# Old animals die of old age.
	var meadow := _plot(WorldData.Vegetation.GRASS, 0.8)
	meadow.wildlife.add_group(meadow, Species.Kind.HORSE, 27, 6)
	for i in meadow.wildlife.slot_count():
		meadow.wildlife.born[i] = -40 * year
	WorldSimulation.advance_days(meadow, year)
	var old_age := meadow.wildlife.deaths[Species.Kind.HORSE * Wildlife.Death.size() + Wildlife.Death.OLD_AGE]
	_check(meadow.wildlife.counts[Species.Kind.HORSE] == 0 and old_age == 6, "old animals die of old age")

	# Wolves: a hungry pack hunts deer down and is fed by the kill.
	var range_land := _plot(WorldData.Vegetation.GRASS, 0.8, Vector2i(30, 20))
	range_land.wildlife.add_group(range_land, Species.Kind.WOLF, range_land.index_of(Vector2i(5, 10)), 5)
	range_land.wildlife.add_group(range_land, Species.Kind.DEER, range_land.index_of(Vector2i(15, 10)), 8)
	var pack := range_land.wildlife.herd[0]
	for i in range_land.wildlife.slot_count():
		if range_land.wildlife.species[i] == Species.Kind.WOLF:
			range_land.wildlife.energy[i] = 0.4
	WorldSimulation.advance_days(range_land, 60)
	var kills := range_land.wildlife.deaths[Species.Kind.DEER * Wildlife.Death.size() + Wildlife.Death.KILLED]
	var pack_fed := 0.0
	for i in range_land.wildlife.slot_count():
		if range_land.wildlife.species[i] == Species.Kind.WOLF:
			pack_fed = maxf(pack_fed, range_land.wildlife.energy[i])
	_check(kills > 0 and pack_fed > 0.5 and range_land.wildlife.herd_size[pack] > 0,
			"a hungry wolf pack hunts deer down and the kill feeds it (%d killed)" % kills)

	# Deer run from wolves close by.
	var glade := _plot(WorldData.Vegetation.GRASS, 0.8, Vector2i(20, 12))
	glade.wildlife.add_group(glade, Species.Kind.DEER, glade.index_of(Vector2i(10, 6)), 1)
	glade.wildlife.add_group(glade, Species.Kind.WOLF, glade.index_of(Vector2i(8, 6)), 1)
	for i in glade.wildlife.slot_count():
		glade.wildlife.energy[i] = 1.0  # A wolf that isn't hunting still frightens them.
	var deer := glade.wildlife.species.find(Species.Kind.DEER)
	var wolf := glade.wildlife.species.find(Species.Kind.WOLF)
	var apart := HexGrid.distance(glade.cell_of(glade.wildlife.tile[deer]), glade.cell_of(glade.wildlife.tile[wolf]))
	WorldSimulation.advance_days(glade, Wildlife.TURN_DAYS)
	var later := HexGrid.distance(glade.cell_of(glade.wildlife.tile[deer]), glade.cell_of(glade.wildlife.tile[wolf]))
	_check(later > apart, "deer run from wolves close by (%d tiles apart, then %d)" % [apart, later])

	# Wolves without prey starve.
	var empty := _plot(WorldData.Vegetation.GRASS, 0.8, Vector2i(12, 12))
	empty.wildlife.add_group(empty, Species.Kind.WOLF, 78, 4)
	WorldSimulation.advance_days(empty, year)
	_check(empty.wildlife.counts[Species.Kind.WOLF] == 0
			and empty.wildlife.deaths[Species.Kind.WOLF * Wildlife.Death.size() + Wildlife.Death.STARVED] > 0,
			"wolves with nothing to hunt starve")

	# Only one she-wolf in a pack has pups, once a year in spring.
	var den_land := _plot(WorldData.Vegetation.GRASS, 0.8, Vector2i(12, 12))
	_advance_to(den_land, WorldData.DAYS_PER_MONTH - 1)
	den_land.wildlife.add_group(den_land, Species.Kind.WOLF, 78, 2)
	den_land.wildlife.supported[Species.Kind.WOLF] = 100
	for i in den_land.wildlife.slot_count():
		den_land.wildlife.male[i] = 0
		den_land.wildlife.born[i] = den_land.day - 3 * year
		den_land.wildlife.energy[i] = 1.0
	_advance_to(den_land, 3 * WorldData.DAYS_PER_MONTH + 1)
	var pups := 0
	var mothers := {}  # Pack: how many she-wolves in it had pups. A big pack may have split.
	for i in den_land.wildlife.slot_count():
		if den_land.wildlife.species[i] != Species.Kind.WOLF:
			continue
		if den_land.wildlife.is_young(i, den_land.day):
			pups += 1
		if den_land.wildlife.litters[i] > 0:
			mothers[den_land.wildlife.herd[i]] = mothers.get(den_land.wildlife.herd[i], 0) + 1
	_check(pups >= Species.LITTER_MIN[Species.Kind.WOLF] and not mothers.is_empty() and mothers.values().max() == 1,
			"only one she-wolf in a pack has pups in spring (%d pups, mothers by pack %s)" % [pups, mothers.values()])

	# A world that had no wolves can have some added, as when loading a save from before them.
	var wolfless := WorldGenerator.generate(small)
	for i in wolfless.wildlife.slot_count():
		if wolfless.wildlife.species[i] == Species.Kind.WOLF:
			wolfless.wildlife.species[i] = Species.NONE
	wolfless.wildlife.populate_kind(wolfless, Species.Kind.WOLF)
	_check(wolfless.wildlife.counts[Species.Kind.WOLF] > 0, "wolves can be added to a world that has none")

	# A thirsty herd heads for water.
	var shore := _plot(WorldData.Vegetation.GRASS, 0.8, Vector2i(24, 6))
	for y in shore.size.y:
		shore.terrain[shore.index_of(Vector2i(0, y))] = WorldData.Terrain.SHALLOW_WATER
	shore.wildlife.add_group(shore, Species.Kind.COW, shore.index_of(Vector2i(20, 3)), 5)
	var herd := shore.wildlife.herd[0]
	for i in shore.wildlife.slot_count():
		shore.wildlife.thirst[i] = 60
	WorldSimulation.advance_days(shore, 60)
	var leader := shore.wildlife.herd_leader[herd]
	_check(shore.wildlife.water_distance[shore.wildlife.tile[leader]] <= 3, "a thirsty herd's leader takes it to water")


## The living land, tried on small made-up plots where every number is known.
func _check_simulation() -> void:
	var year := WorldData.DAYS_PER_YEAR
	var month := WorldData.DAYS_PER_MONTH
	var trees := WorldData.Vegetation.TREES
	var wheat := WorldData.Vegetation.WHEAT
	var meadows := [WorldData.Vegetation.GRASS, WorldData.Vegetation.TALL_GRASS, WorldData.Vegetation.FLOWERS]

	# Trees: lumber grows with age, old trees die, and seedlings fill the gaps.
	var forest := _plot(trees, 0.8)
	var young := WorldSimulation.wood_capacity(forest, 0, 10)
	var grown := WorldSimulation.wood_capacity(forest, 0, 60)
	_check(WorldSimulation.wood_capacity(forest, 0, WorldSimulation.SAPLING_YEARS - 1) == 0.0 and young > 0.0
			and grown > young * 2.0 and grown < Plants.TREES[trees].max_wood,
			"saplings have no lumber, and trees hold more as they grow (%.1f logs at 10 years, %.1f at 60)" % [young, grown])
	forest.plant_age.fill(WorldSimulation.SAPLING_YEARS)
	WorldSimulation.advance_days(forest, 10 * year)
	var aged := forest.plant_age.count(WorldSimulation.SAPLING_YEARS + 10)
	_check(aged > forest.plant_age.size() * 0.9 and _average(forest.wood) > 5.0,
			"trees age a year at a time and put on wood (%.1f logs after ten years)" % _average(forest.wood))

	var old := _plot(trees, 0.6, Vector2i(12, 12))
	old.plant_age.fill(150)
	old.wood.fill(20.0)
	WorldSimulation.advance_days(old, 5 * year)
	var saplings := 0
	var opened := 0
	for i in old.vegetation.size():
		if old.vegetation[i] == trees and old.plant_age[i] < WorldSimulation.SAPLING_YEARS:
			saplings += 1
		elif old.vegetation[i] in meadows:
			opened += 1
	_check(saplings + opened == old.vegetation.size() and saplings > 0 and opened > 0,
			"old trees die, and young trees (%d) or meadows (%d) take their place" % [saplings, opened])

	var gappy := _plot(trees, 0.9, Vector2i(12, 12))
	gappy.plant_age.fill(30)
	for i in gappy.vegetation.size():
		var cell := gappy.cell_of(i)
		if (cell.x + cell.y) % 2 == 1:
			gappy.vegetation[i] = WorldData.Vegetation.GRASS
	var trees_before := _tree_count(gappy)
	WorldSimulation.advance_days(gappy, 10 * year)
	_check(_tree_count(gappy) > trees_before + 5,
			"seedlings fill the gaps between trees (%d to %d tiles of trees)" % [trees_before, _tree_count(gappy)])

	# Lumber.
	var woodlot := _plot(trees, 0.8, Vector2i(2, 1))
	woodlot.plant_age.fill(40)
	woodlot.wood.fill(30.0)
	woodlot.plant_age[1] = 2
	woodlot.wood[1] = 0.0
	var cut := WorldSimulation.take_wood(woodlot, Vector2i(0, 0), 10.0)
	var thinned := woodlot.vegetation[0] == trees and woodlot.wood[0] == 20.0
	var felled := WorldSimulation.take_wood(woodlot, Vector2i(0, 0), 100.0)
	_check(cut == 10.0 and thinned and felled == 20.0 and woodlot.vegetation[0] in meadows and woodlot.wood[0] == 0.0
			and WorldSimulation.take_wood(woodlot, Vector2i(1, 0), 10.0) == 0.0,
			"cutting lumber leaves fewer logs, cutting the last fells the trees, and saplings have none to give")
	var coppice := _plot(trees, 0.8, Vector2i(1, 1))
	coppice.plant_age.fill(40)
	coppice.wood.fill(30.0)
	var coppiced := WorldSimulation.take_wood(coppice, Vector2i(0, 0), 100.0, true)
	var stools := coppice.vegetation[0] == trees and coppice.plant_age[0] == 40 and coppice.wood[0] == 0.0
	WorldSimulation.advance_days(coppice, year)
	_check(coppiced == 30.0 and stools and coppice.wood[0] >= 3.0,
			"coppiced woods sprout again from their stumps, and grow back wood within a year (%.1f logs)" % coppice.wood[0])

	# Wild food ripens in its season, can be gathered, and is gone once the season is over.
	var ripe: Array = Plants.FOOD[wheat].ripe
	var wild := _plot(wheat, 0.8, Vector2i(4, 4))
	_advance_to(wild, ripe[0] * month)
	var before_season := _total(wild.food)
	_advance_to(wild, (ripe[0] + 1) * month)
	var in_season := _smallest(wild.food)
	var picked := WorldSimulation.take_food(wild, Vector2i(1, 1), 1.0)
	var rest := WorldSimulation.take_food(wild, Vector2i(1, 1), 100.0)
	_check(picked == 1.0 and is_equal_approx(rest, in_season - 1.0) and wild.food[wild.index_of(Vector2i(1, 1))] == 0.0,
			"gathering takes food from a plant until there is none left")
	# As if the world were saved and loaded again part-way through the month.
	_advance_to(wild, (ripe[0] + 1) * month + 5)
	wild.seasonal_mask = PackedByteArray()
	_advance_to(wild, (ripe[0] + 2) * month + 20)
	_check(wild.food[wild.index_of(Vector2i(1, 1))] == 0.0 and _smallest(wild.food) == 0.0
			and wild.food.count(0.0) == 1, "gathered plants stay bare until next year, even after loading a save")
	_advance_to(wild, (ripe[1] + 2) * month)
	var after_season := _total(wild.food)
	_advance_to(wild, year + (ripe[0] + 1) * month)
	_check(before_season == 0.0 and in_season > 1.0 and after_season == 0.0 and _smallest(wild.food) > 1.0,
			"wild wheat ripens in late summer, is gone after autumn, and ripens again the next year")

	# Crops yield far more than wild plants, and every harvest wears the soil, three times
	# as fast without crop rotation. Beans put some back.
	var fields := _plot(WorldData.Vegetation.GRASS, 0.8, Vector2i(3, 1))
	fields.last_crop[0] = wheat
	fields.last_crop[1] = WorldData.Vegetation.BEANS
	var sown := WorldSimulation.sow_crop(fields, Vector2i(0, 0), wheat) \
			and WorldSimulation.sow_crop(fields, Vector2i(1, 0), wheat) \
			and WorldSimulation.sow_crop(fields, Vector2i(2, 0), WorldData.Vegetation.BEANS)
	_check(sown and fields.terrain.count(WorldData.Terrain.FARMLAND) == 3, "crops can be sown on grassland, which becomes farmland")
	_check(not WorldSimulation.sow_crop(_plot(trees, 0.8, Vector2i(1, 1)), Vector2i.ZERO, wheat)
			and not WorldSimulation.sow_crop(fields, Vector2i.ZERO, WorldData.Vegetation.BERRIES),
			"crops can't be sown among trees, and berry bushes can't be sown at all")
	_advance_to(fields, (ripe[0] + 1) * month)
	var wheat_after_wheat := WorldSimulation.harvest_crop(fields, Vector2i(0, 0))
	var wheat_after_beans := WorldSimulation.harvest_crop(fields, Vector2i(1, 0))
	var beans := WorldSimulation.harvest_crop(fields, Vector2i(2, 0))
	_check(wheat_after_wheat > in_season * 2.0 and is_equal_approx(wheat_after_wheat, wheat_after_beans) and beans > 0.0,
			"a crop yields far more than the same plant growing wild (%.1f grain vs %.1f)" % [wheat_after_beans, in_season])
	var monoculture_loss := 0.8 - fields.fertility[0]
	var rotated_loss := 0.8 - fields.fertility[1]
	_check(rotated_loss > 0.0 and is_equal_approx(monoculture_loss, rotated_loss * WorldSimulation.NO_ROTATION_PENALTY)
			and fields.fertility[2] > 0.8,
			"harvests wear the soil down (%.2f), three times as fast without rotation (%.2f), and beans restore it"
			% [rotated_loss, monoculture_loss])
	_check(fields.vegetation.count(WorldData.Vegetation.NONE) == 3 and fields.last_crop[0] == wheat
			and WorldSimulation.harvest_crop(fields, Vector2i(0, 0)) == 0.0,
			"a harvest clears the field and is remembered for crop rotation")

	var late := _plot(WorldData.Vegetation.GRASS, 0.8, Vector2i(2, 1))
	WorldSimulation.sow_crop(late, Vector2i(0, 0), wheat)
	_advance_to(late, (ripe[1] + 1) * month)
	WorldSimulation.sow_crop(late, Vector2i(1, 0), wheat)
	_advance_to(late, (ripe[1] + 2) * month)
	var spoiled := late.vegetation[0] == WorldData.Vegetation.NONE and late.terrain[0] == WorldData.Terrain.FARMLAND
	var waiting := late.vegetation[1] == wheat and late.food[1] == 0.0
	_advance_to(late, year + (ripe[0] + 1) * month)
	_check(spoiled and waiting and late.food[1] > 0.0,
			"a crop nobody harvests spoils, and one sown after its season ripens the next year")

	# Worn-out soil rests while nothing grows on it, but not under a crop.
	var worn := _plot(WorldData.Vegetation.NONE, 0.3, Vector2i(2, 1))
	worn.terrain.fill(WorldData.Terrain.FARMLAND)
	worn.natural_fertility.fill(0.8)
	WorldSimulation.sow_crop(worn, Vector2i(1, 0), wheat)
	_advance_to(worn, (ripe[0] - 1) * month)
	var under_crop := worn.fertility[1]
	_advance_to(worn, 5 * year)
	_check(is_equal_approx(under_crop, 0.3) and worn.fertility[0] > 0.6 and worn.fertility[0] <= 0.8,
			"soil left fallow recovers (30%% to %d%% in five years), but not under a crop" % roundi(worn.fertility[0] * 100.0))

	# A real world, twice: it always unfolds the same way.
	var small := _settings(77)
	small.size = WorldSettings.Size.SMALL
	var first := WorldGenerator.generate(small)
	var second := WorldGenerator.generate(small)
	var started := Time.get_ticks_usec()
	WorldSimulation.advance_days(first, 2 * year)
	var day_ms := (Time.get_ticks_usec() - started) / 1000.0 / (2 * year)
	WorldSimulation.advance_days(second, 2 * year)
	_check(first.vegetation == second.vegetation and first.plant_age == second.plant_age and first.wood == second.wood
			and first.food == second.food and first.fertility == second.fertility,
			"the same world always unfolds the same way (a day takes %.2f ms on a small map)" % day_ms)


## Whether the chronicle has an entry of `kind` about town `t`.
func _chronicled(world: WorldData, kind: Chronicle.Kind, t: int) -> bool:
	for k in world.chronicle.size():
		if world.chronicle.kinds[k] == kind and world.chronicle.towns[k] == t:
			return true
	return false


func _check_share(count: int, tiles: int, share_range: Array, label: String) -> void:
	var share := count / float(tiles)
	var low: float = share_range[0]
	var high: float = share_range[1]
	# Half a percent of slack for passes cut through ridges and ties at the boundaries.
	_check(share >= low - 0.005 and share <= high + 0.005,
			"%s cover %.1f%% (expected %.1f–%.1f%%)" % [label, share * 100.0, low * 100.0, high * 100.0])


## A small plot of grassland, all growing `plants`, with soil at the given fertility (which
## is also its natural fertility). Trees on it are seedlings with no lumber yet.
func _plot(plants: int, fertility: float, plot_size := Vector2i(8, 8)) -> WorldData:
	var plot := WorldData.new(plot_size, 99)
	plot.terrain.fill(WorldData.Terrain.GRASS)
	plot.elevation.fill(0.3)
	plot.vegetation.fill(plants)
	plot.fertility.fill(fertility)
	plot.natural_fertility.fill(fertility)
	return plot


func _advance_to(world: WorldData, day: int) -> void:
	WorldSimulation.advance_days(world, day - world.day)


func _total(values: PackedFloat32Array) -> float:
	var total := 0.0
	for value in values:
		total += value
	return total


func _average(values: PackedFloat32Array) -> float:
	return _total(values) / maxi(values.size(), 1)


func _smallest(values: PackedFloat32Array) -> float:
	return Array(values).min()


func _tree_count(world: WorldData) -> int:
	return world.vegetation.count(WorldData.Vegetation.TREES) + world.vegetation.count(WorldData.Vegetation.PINES)


func _average_elevation(world: WorldData, plants: WorldData.Vegetation) -> float:
	var total := 0.0
	var count := 0
	for i in world.vegetation.size():
		if world.vegetation[i] == plants:
			total += world.elevation[i]
			count += 1
	return total / maxi(count, 1)


## Whether there is water within `distance` steps of `cell`.
func _water_within(world: WorldData, cell: Vector2i, distance: int) -> bool:
	for dy in range(-distance, distance + 1):
		for dx in range(-distance - 1, distance + 2):
			var near := cell + Vector2i(dx, dy)
			if world.has_cell(near) and HexGrid.distance(cell, near) <= distance and world.is_water(near):
				return true
	return false


## Small worlds keep the test quick.
func _settings(seed_value: int) -> WorldSettings:
	var settings := WorldSettings.new()
	settings.world_seed = seed_value
	settings.size = WorldSettings.Size.SMALL
	return settings


func _count_regions(world: WorldData) -> int:
	return _region_sizes(world).size()


## Share of walkable tiles in the largest area you can walk around in.
func _largest_region_share(world: WorldData) -> float:
	var sizes := _region_sizes(world)
	var total := 0
	for region_size in sizes:
		total += region_size
	return sizes.max() / float(total)


## Sizes of the separate walkable areas, moving from tile to neighbouring tile.
func _region_sizes(world: WorldData) -> Array[int]:
	var seen := PackedByteArray()
	seen.resize(world.terrain.size())
	var sizes: Array[int] = []
	for start in world.terrain.size():
		if seen[start] or not world.is_walkable(world.cell_of(start)):
			continue
		var region_size := 0
		seen[start] = 1
		var stack := PackedInt32Array([start])
		while not stack.is_empty():
			var i := stack[-1]
			stack.resize(stack.size() - 1)
			region_size += 1
			for next in world.neighbours(i):
				if not seen[next] and world.is_walkable(world.cell_of(next)):
					seen[next] = 1
					stack.append(next)
		sizes.append(region_size)
	return sizes


## Stretches of river: water tiles with land on two opposite sides and water on at least
## two others.
func _river_tiles(world: WorldData) -> int:
	var count := 0
	for i in world.terrain.size():
		var cell := world.cell_of(i)
		if not world.is_water(cell) or cell.x == 0 or cell.y == 0 \
				or cell.x == world.size.x - 1 or cell.y == world.size.y - 1:
			continue
		var water: Array[bool] = []
		for direction in HexGrid.Direction.size():
			water.append(world.is_water(HexGrid.neighbour(cell, direction)))
		for axis in 3:
			if not water[axis] and not water[axis + 3] and water.count(true) >= 2:
				count += 1
				break
	return count


## Average fertility of grass tiles next to water (`by_water`) or not next to it.
func _average_grass_fertility(world: WorldData, by_water: bool) -> float:
	var total := 0.0
	var count := 0
	for i in world.terrain.size():
		if world.terrain[i] != WorldData.Terrain.GRASS:
			continue
		var beside_water := false
		for next in world.neighbours(i):
			if world.is_water(world.cell_of(next)):
				beside_water = true
		if beside_water == by_water:
			total += world.fertility[i]
			count += 1
	return total / maxi(count, 1)


## Waits until the scene at `path` is current (and is not `previous`), or gives up.
## Waits for the scene at `path` to replace `previous`, and for a world scene to finish
## making or loading its world.
func _wait_for_scene(path: String, previous: Node = null) -> Node:
	for i in 120:
		await get_tree().process_frame
		var scene := get_tree().current_scene
		if scene != null and scene != previous and scene.scene_file_path == path:
			if scene is World and not scene.is_loaded():
				await scene.loaded
			return scene
	return null


func _press(action: StringName) -> void:
	for pressed in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await get_tree().process_frame


func _remove_test_files() -> void:
	if FileAccess.file_exists(TEST_SETTINGS):
		DirAccess.remove_absolute(TEST_SETTINGS)
	for summary in WorldSaves.list():
		WorldSaves.delete(summary.id)
	if DirAccess.dir_exists_absolute(TEST_SAVES):
		DirAccess.remove_absolute(TEST_SAVES)


func _check(ok: bool, description: String) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", description])
	if not ok:
		_failures.append(description)
	return ok


func _finish(error := "") -> void:
	if _finished:
		return
	_finished = true
	get_tree().paused = false
	_remove_test_files()
	if error:
		_failures.append(error)
	if _failures.is_empty():
		print("Smoke test passed.")
		get_tree().quit(0)
	else:
		printerr("Smoke test failed: %s" % ", ".join(_failures))
		get_tree().quit(1)
