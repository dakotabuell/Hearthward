class_name NewWorldMenu
extends MenuPanel
## The New World screen: name the world, choose a landscape, size, terrain amounts,
## wildlife, people and seed, then press Create World to generate it.

## Emitted with the chosen settings when the player presses Create World. The world scene
## then makes the world, showing how far it has got.
signal world_requested(settings: WorldSettings)

## The landscape the screen starts on: continents, whose peoples need ships to meet (the
## settings themselves, and so the tests, default to grassland).
const FIRST_LANDSCAPE := WorldSettings.Landscape.CONTINENTS
## Names and descriptions shown for each WorldSettings.Landscape.
const LANDSCAPES := {
	WorldSettings.Landscape.GRASSLAND: ["Grassland", "Fertile plains with forests, hills, mountains, rivers and lakes."],
	WorldSettings.Landscape.COAST: ["Coast", "Land running down to the sea along one side, with islands offshore."],
	WorldSettings.Landscape.CONTINENTS: ["Continents",
			"Two or three great lands with seas between them: their peoples must take to the sea to meet."],
	WorldSettings.Landscape.ISLANDS: ["Islands", "Islands large and small, scattered over the sea."],
}
## Names shown for each WorldSettings.Amount.
const AMOUNT_NAMES: Array[String] = ["None", "Few", "Normal", "Many"]

@onready var _name: LineEdit = %NameEdit
@onready var _landscape: OptionButton = %LandscapeOption
@onready var _size: OptionButton = %SizeOption
@onready var _mountains: OptionButton = %MountainsOption
@onready var _hills: OptionButton = %HillsOption
@onready var _forests: OptionButton = %ForestsOption
@onready var _water: OptionButton = %WaterOption
@onready var _wildlife: OptionButton = %WildlifeOption
@onready var _people: OptionButton = %PeopleOption
@onready var _seed: LineEdit = %SeedEdit
@onready var _description: Label = %LandscapeDescription
@onready var _create_button: Button = %CreateButton


func _ready() -> void:
	for landscape: int in LANDSCAPES:
		_landscape.add_item(LANDSCAPES[landscape][0], landscape)
	for size: int in WorldSettings.Size.values():
		var tiles := WorldSettings.MAP_SIZES[size]
		_size.add_item("%s (%d × %d)" % [WorldSettings.Size.keys()[size].capitalize(), tiles.x, tiles.y], size)
	for option: OptionButton in [_mountains, _hills, _forests, _water, _wildlife, _people]:
		for amount: int in WorldSettings.Amount.values():
			option.add_item(AMOUNT_NAMES[amount], amount)
	var first := WorldSettings.new()
	first.landscape = FIRST_LANDSCAPE
	_apply_settings(first)
	_roll_seed()

	_landscape.item_selected.connect(_show_description.unbind(1))
	%NewSeedButton.pressed.connect(_roll_seed)
	%RandomizeButton.pressed.connect(_randomize)
	%BackButton.pressed.connect(close)
	_name.text_submitted.connect(_create_world.unbind(1))
	_seed.text_submitted.connect(_create_world.unbind(1))
	_create_button.pressed.connect(_create_world)


## The settings currently chosen on screen.
func current_settings() -> WorldSettings:
	var settings := WorldSettings.new()
	var world_name := _name.text.strip_edges()
	if world_name:
		settings.world_name = world_name
	settings.landscape = _landscape.get_selected_id() as WorldSettings.Landscape
	settings.size = _size.get_selected_id() as WorldSettings.Size
	settings.mountains = _mountains.get_selected_id() as WorldSettings.Amount
	settings.hills = _hills.get_selected_id() as WorldSettings.Amount
	settings.forests = _forests.get_selected_id() as WorldSettings.Amount
	settings.water = _water.get_selected_id() as WorldSettings.Amount
	settings.wildlife = _wildlife.get_selected_id() as WorldSettings.Amount
	settings.people = _people.get_selected_id() as WorldSettings.Amount
	settings.world_seed = WorldSettings.seed_from_text(_seed.text)
	return settings


func _apply_settings(settings: WorldSettings) -> void:
	_name.text = settings.world_name
	_landscape.select(_landscape.get_item_index(settings.landscape))
	_size.select(_size.get_item_index(settings.size))
	_mountains.select(_mountains.get_item_index(settings.mountains))
	_hills.select(_hills.get_item_index(settings.hills))
	_forests.select(_forests.get_item_index(settings.forests))
	_water.select(_water.get_item_index(settings.water))
	_wildlife.select(_wildlife.get_item_index(settings.wildlife))
	_people.select(_people.get_item_index(settings.people))
	_show_description()


func _show_description() -> void:
	_description.text = LANDSCAPES[_landscape.get_selected_id()][1]


func _roll_seed() -> void:
	_seed.text = str(randi())


## A new seed plus random amounts of mountains, hills, forests, water, wildlife and people
## (never none).
func _randomize() -> void:
	for option: OptionButton in [_mountains, _hills, _forests, _water, _wildlife, _people]:
		option.select(option.get_item_index(randi_range(WorldSettings.Amount.FEW, WorldSettings.Amount.MANY)))
	_roll_seed()


func _create_world() -> void:
	if _create_button.disabled:
		return  # Already creating one.
	if _seed.text.strip_edges().is_empty():
		_roll_seed()
	_create_button.disabled = true
	world_requested.emit(current_settings())
