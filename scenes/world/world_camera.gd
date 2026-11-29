class_name WorldCamera
extends Camera2D
## Top-down camera for the world map.
##
## Move: WASD or arrow keys, right- or middle-drag, or a two-finger trackpad swipe.
## Zoom: mouse wheel, trackpad pinch, or the + and - keys.

const MAX_ZOOM := 4.0
const KEY_PAN_SPEED := 900.0  # Screen pixels per second.
const KEY_ZOOM_RATE := 2.5  # Zoom multiplier per second while + or - is held.
const WHEEL_ZOOM_STEP := 1.15
const PAN_GESTURE_SPEED := 20.0

var _bounds := Rect2()
var _min_zoom := 0.1


func _ready() -> void:
	get_viewport().size_changed.connect(_update_min_zoom)


## Shows all of `bounds` (in world units) and keeps the view centred inside it.
func frame(bounds: Rect2) -> void:
	_bounds = bounds
	position = bounds.get_center()
	_update_min_zoom()
	zoom = Vector2.ONE * _min_zoom


func _process(delta: float) -> void:
	var pan := Input.get_vector(&"camera_pan_left", &"camera_pan_right", &"camera_pan_up", &"camera_pan_down")
	if pan != Vector2.ZERO:
		_pan(pan * KEY_PAN_SPEED * delta)
	var zoom_direction := Input.get_axis(&"camera_zoom_out", &"camera_zoom_in")
	if zoom_direction != 0.0:
		_zoom_at(get_viewport_rect().size / 2.0, pow(KEY_ZOOM_RATE, zoom_direction * delta))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_at(event.position, WHEEL_ZOOM_STEP)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_at(event.position, 1.0 / WHEEL_ZOOM_STEP)
		else:
			return
	elif event is InputEventMouseMotion and event.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE):
		_pan(-event.relative)
	elif event is InputEventPanGesture:
		_pan(event.delta * PAN_GESTURE_SPEED)
	elif event is InputEventMagnifyGesture:
		_zoom_at(event.position, event.factor)
	else:
		return
	get_viewport().set_input_as_handled()


## Moves the view by `screen_offset` screen pixels.
func _pan(screen_offset: Vector2) -> void:
	position += screen_offset / zoom.x
	_clamp_to_bounds()


## Zooms by `factor`, keeping the point of the map under `screen_point` where it is.
func _zoom_at(screen_point: Vector2, factor: float) -> void:
	var new_zoom := clampf(zoom.x * factor, _min_zoom, MAX_ZOOM)
	var from_center := screen_point - get_viewport_rect().size / 2.0
	position += from_center / zoom.x - from_center / new_zoom
	zoom = Vector2.ONE * new_zoom
	_clamp_to_bounds()


## Zooming out stops once the whole map is in view.
func _update_min_zoom() -> void:
	var view := get_viewport_rect().size
	# Headless runs (CI) have no window, so the view can be empty.
	if _bounds.has_area() and view.x > 0.0 and view.y > 0.0:
		_min_zoom = minf(view.x / _bounds.size.x, view.y / _bounds.size.y)
	zoom = Vector2.ONE * clampf(zoom.x, _min_zoom, MAX_ZOOM)


func _clamp_to_bounds() -> void:
	if _bounds.has_area():
		position = position.clamp(_bounds.position, _bounds.end)
