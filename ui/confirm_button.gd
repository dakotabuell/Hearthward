class_name ConfirmButton
extends Button
## A button for actions that can't be undone. The first press only changes the text to
## ask for confirmation; a second press within a few seconds emits `confirmed`.

signal confirmed

const CONFIRM_SECONDS := 3.0

## Text shown while waiting for the second press.
@export var confirm_text := "Are you sure?"
## When false, one press is enough.
@export var needs_confirmation := true

var _asking := false
var _normal_text := ""
var _times_asked := 0


func _ready() -> void:
	pressed.connect(_on_pressed)


func _on_pressed() -> void:
	if _asking or not needs_confirmation:
		_stop_asking()
		confirmed.emit()
		return
	_asking = true
	_normal_text = text
	text = confirm_text
	_times_asked += 1
	var this_time := _times_asked
	get_tree().create_timer(CONFIRM_SECONDS).timeout.connect(func() -> void:
		if _times_asked == this_time:
			_stop_asking()
	)


func _stop_asking() -> void:
	if _asking:
		_asking = false
		text = _normal_text
