class_name SettingsMenu
extends MenuPanel
## Settings overlay. Changes apply immediately and are saved when the menu closes.

@onready var _fullscreen_toggle: CheckButton = %FullscreenToggle
@onready var _vsync_toggle: CheckButton = %VSyncToggle
@onready var _volume_slider: HSlider = %VolumeSlider
@onready var _volume_value: Label = %VolumeValue
@onready var _back_button: Button = %BackButton


func _ready() -> void:
	_fullscreen_toggle.toggled.connect(_on_fullscreen_toggled)
	_vsync_toggle.toggled.connect(_on_vsync_toggled)
	_volume_slider.value_changed.connect(_on_volume_changed)
	_back_button.pressed.connect(close)


func open() -> void:
	_fullscreen_toggle.set_pressed_no_signal(Settings.fullscreen)
	_vsync_toggle.set_pressed_no_signal(Settings.vsync)
	_volume_slider.set_value_no_signal(Settings.master_volume * 100.0)
	_update_volume_label()
	super()


func close() -> void:
	Settings.save_file()
	super()


func _on_fullscreen_toggled(on: bool) -> void:
	Settings.fullscreen = on
	Settings.apply()


func _on_vsync_toggled(on: bool) -> void:
	Settings.vsync = on
	Settings.apply()


func _on_volume_changed(value: float) -> void:
	Settings.master_volume = value / 100.0
	Settings.apply()
	_update_volume_label()


func _update_volume_label() -> void:
	_volume_value.text = "%d%%" % roundi(_volume_slider.value)
