extends Node
## Player settings: loaded at startup, applied to the engine, saved to user://settings.cfg.
##
## To change a setting, assign the value, call apply() to use it, then save_file() to keep it.
## Launching with `-- --windowed` (for example `tools/godot.sh -- --windowed`) starts the
## game in a window, as if Fullscreen were switched off in Settings.

const SETTINGS_PATH := "user://settings.cfg"
## Share of the screen a window covers in windowed mode.
const WINDOW_SCREEN_SHARE := 0.8

var fullscreen := true
var vsync := true
## Linear volume of the Master bus, from 0.0 (silent) to 1.0 (full).
var master_volume := 1.0
## Where save_file() and load_file() read and write by default. Tests point this elsewhere.
var file_path := SETTINGS_PATH


func _ready() -> void:
	load_file()
	if "--windowed" in OS.get_cmdline_user_args():
		fullscreen = false
	apply()


## Pushes the current values to the window, renderer and audio server.
func apply() -> void:
	var window := get_window()
	var is_fullscreen := window.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
	if fullscreen != is_fullscreen:
		# Exclusive fullscreen also stops the macOS Dock and menu bar from popping up at
		# the screen edges.
		window.mode = Window.MODE_EXCLUSIVE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED
		if not fullscreen:
			_fit_window_to_screen()

	var vsync_mode := DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED
	if DisplayServer.window_get_vsync_mode() != vsync_mode:
		DisplayServer.window_set_vsync_mode(vsync_mode)

	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(&"Master"), master_volume)


func save_file(path := "") -> Error:
	var config := ConfigFile.new()
	config.set_value("display", "fullscreen", fullscreen)
	config.set_value("display", "vsync", vsync)
	config.set_value("audio", "master_volume", master_volume)
	var err := config.save(path if path else file_path)
	if err != OK:
		push_error("Could not save settings to %s: %s" % [path if path else file_path, error_string(err)])
	return err


## Reads values written by save_file(). Missing or mistyped entries keep their current value.
func load_file(path := "") -> void:
	var config := ConfigFile.new()
	if config.load(path if path else file_path) != OK:
		return  # First launch, or the file is unreadable: keep the defaults.
	fullscreen = _read(config, "display", "fullscreen", fullscreen)
	vsync = _read(config, "display", "vsync", vsync)
	master_volume = clampf(_read(config, "audio", "master_volume", master_volume), 0.0, 1.0)


func _read(config: ConfigFile, section: String, key: String, fallback: Variant) -> Variant:
	var value: Variant = config.get_value(section, key, fallback)
	return value if typeof(value) == typeof(fallback) else fallback


## Windowed mode covers most of the screen, centred, rather than the small project size
## (on a Retina MacBook that would be a quarter of the screen).
func _fit_window_to_screen() -> void:
	# Leaving fullscreen takes a moment on macOS, which animates it. Wait until it's done.
	for i in 120:
		if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED:
			break
		await get_tree().process_frame
	var window := get_window()
	var usable := DisplayServer.screen_get_usable_rect(window.current_screen)
	if usable.size == Vector2i.ZERO:
		return  # No real screen, as in headless runs.
	var size := Vector2i(Vector2(usable.size) * WINDOW_SCREEN_SHARE)
	window.size = size
	window.position = usable.position + (usable.size - size) / 2
