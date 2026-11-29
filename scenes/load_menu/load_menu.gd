class_name LoadMenu
extends MenuPanel
## Lists saved worlds, newest first. Load opens one; Delete removes it after confirming.

## Emitted with the loaded world when the player picks a save.
signal world_loaded(world: WorldData)

@onready var _scroll: ScrollContainer = %Scroll
@onready var _list: VBoxContainer = %SaveList
@onready var _empty: Label = %EmptyLabel
@onready var _status: Label = %Status
@onready var _back_button: Button = %BackButton


func _ready() -> void:
	_back_button.pressed.connect(close)


func open() -> void:
	_status.hide()
	_refresh()
	super()


func _refresh() -> void:
	for row in _list.get_children():
		_list.remove_child(row)
		row.queue_free()
	var saves := WorldSaves.list()
	for summary in saves:
		_list.add_child(_make_row(summary))
	_empty.visible = saves.is_empty()
	_scroll.visible = not saves.is_empty()
	# Focus the newest save's Load button, or Back when there is nothing to load.
	if saves.is_empty():
		first_focus = _back_button
	else:
		first_focus = _list.get_child(0).get_node("Load") as Control


@warning_ignore("integer_division")
func _make_row(summary: Dictionary) -> Control:
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title := Label.new()
	title.text = summary.name
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var details := Label.new()
	details.theme_type_variation = &"MutedLabel"
	details.text = "%d × %d tiles · seed %d · saved %s" % [summary.size.x, summary.size.y, summary.seed,
			_local_time(summary.saved_at)]
	if summary.get("day") is int:
		details.text = "Year %d · %s" % [summary.day / WorldData.DAYS_PER_YEAR + 1, details.text]
	text.add_child(title)
	text.add_child(details)

	var load_button := Button.new()
	load_button.name = "Load"
	load_button.text = "Load"
	load_button.pressed.connect(_load.bind(summary.id))
	var delete_button := ConfirmButton.new()
	delete_button.text = "Delete"
	delete_button.confirm_text = "Delete?"
	delete_button.custom_minimum_size.x = 120
	delete_button.confirmed.connect(_delete.bind(summary.id))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.add_child(text)
	row.add_child(load_button)
	row.add_child(delete_button)
	return row


func _load(id: String) -> void:
	var world := WorldSaves.load_world(id)
	if world == null:
		_status.text = "That save could not be read."
		_status.show()
		return
	world_loaded.emit(world)


func _delete(id: String) -> void:
	WorldSaves.delete(id)
	_refresh()
	first_focus.grab_focus()


## "2026-11-24 14:32" in the player's time zone.
static func _local_time(unix_time: int) -> String:
	var local := Time.get_datetime_dict_from_unix_time(unix_time + Time.get_time_zone_from_system().bias * 60)
	return "%d-%02d-%02d %02d:%02d" % [local.year, local.month, local.day, local.hour, local.minute]
