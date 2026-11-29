class_name MenuPanel
extends Control
## Base for the game's overlay menus (Settings, New World, Load and Pause): a full-screen
## panel shown over whatever is behind it, which closes with its Back button or Esc.

signal closed

## Gets keyboard focus when the menu opens.
@export var first_focus: Control


func open() -> void:
	show()
	if first_focus:
		first_focus.grab_focus()


func close() -> void:
	hide()
	closed.emit()


## Opens this menu in place of `content`, which stays hidden until the menu closes.
## Keyboard focus then returns to `return_focus`.
func open_over(content: Control, return_focus: Control) -> void:
	content.hide()
	closed.connect(func() -> void:
		content.show()
		return_focus.grab_focus()
	, CONNECT_ONE_SHOT)
	open()


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
