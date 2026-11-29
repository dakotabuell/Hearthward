extends Control
## Title screen and entry point of the game.

@onready var _content: Control = %Content
@onready var _new_button: Button = %NewButton
@onready var _load_button: Button = %LoadButton
@onready var _settings_button: Button = %SettingsButton
@onready var _quit_button: Button = %QuitButton
@onready var _new_world_menu: NewWorldMenu = %NewWorldMenu
@onready var _load_menu: LoadMenu = %LoadMenu
@onready var _settings_menu: SettingsMenu = %SettingsMenu
@onready var _version_label: Label = %VersionLabel


func _ready() -> void:
	_new_button.pressed.connect(_new_world_menu.open_over.bind(_content, _new_button))
	_load_button.pressed.connect(_load_menu.open_over.bind(_content, _load_button))
	_settings_button.pressed.connect(_settings_menu.open_over.bind(_content, _settings_button))
	_quit_button.pressed.connect(get_tree().quit)
	_new_world_menu.world_requested.connect(_create)
	_load_menu.world_loaded.connect(_play)
	# Deferred, so it runs after the Load screen hands focus back to its button.
	_load_menu.closed.connect(_update_load_button, CONNECT_DEFERRED)
	_version_label.text = "v%s" % ProjectSettings.get_setting("application/config/version")
	_update_load_button()
	_new_button.grab_focus()


func _create(settings: WorldSettings) -> void:
	World.create(get_tree(), settings)


func _play(world: WorldData) -> void:
	World.open(get_tree(), world)


## Load World is only available when there is something to load.
func _update_load_button() -> void:
	var has_saves := not WorldSaves.list().is_empty()
	_load_button.disabled = not has_saves
	_load_button.tooltip_text = "" if has_saves else "No saved worlds yet"
	if not has_saves and _load_button.has_focus():
		_new_button.grab_focus()
