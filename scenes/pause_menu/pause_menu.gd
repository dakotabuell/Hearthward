class_name PauseMenu
extends MenuPanel
## The in-game menu. The world is paused while it is open.

const MAIN_MENU_SCENE := "res://scenes/main_menu/main_menu.tscn"

## The world being played. The world scene sets this.
var world: WorldData

@onready var _panel: Control = %Panel
@onready var _resume_button: Button = %ResumeButton
@onready var _save_button: Button = %SaveButton
@onready var _load_button: Button = %LoadButton
@onready var _settings_button: Button = %SettingsButton
@onready var _quit_button: ConfirmButton = %QuitButton
@onready var _status: Label = %Status
@onready var _load_menu: LoadMenu = %LoadMenu
@onready var _settings_menu: SettingsMenu = %SettingsMenu


func _ready() -> void:
	_resume_button.pressed.connect(close)
	_save_button.pressed.connect(_save)
	_load_button.pressed.connect(_load_menu.open_over.bind(_panel, _load_button))
	_settings_button.pressed.connect(_settings_menu.open_over.bind(_panel, _settings_button))
	_quit_button.confirmed.connect(_quit_to_main_menu)
	_load_menu.world_loaded.connect(_play)


func open() -> void:
	get_tree().paused = true
	_show_status("")
	_update_quit_button()
	super()


func close() -> void:
	get_tree().paused = false
	super()


func _save() -> void:
	var error := WorldSaves.save(world)
	if error == OK:
		_show_status("Saved “%s”." % world.name)
	else:
		_show_status("Could not save: %s." % error_string(error))
	_update_quit_button()


## The status line only takes up space when it has something to say.
func _show_status(text: String) -> void:
	_status.text = text
	_status.visible = not text.is_empty()


## Quitting a world that has never been saved asks for a second press.
func _update_quit_button() -> void:
	_quit_button.needs_confirmation = world == null or world.save_id.is_empty()


func _play(loaded: WorldData) -> void:
	get_tree().paused = false
	World.open(get_tree(), loaded)


func _quit_to_main_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)
