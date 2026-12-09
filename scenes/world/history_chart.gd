class_name HistoryChart
extends Control
## The History panel's chart (docs/humans-plan.md, Phase 9): the world's people over the
## years, and below it each realm's share of them, year by year, as a band in the realm's
## colour on the map, so empires can be watched swelling and breaking. The grey band at the
## top is the towns of no realm. Great events from the annals are marked: risings, kingdoms
## proclaimed and fallen, and capitals taken on their realm's band; eras, great plagues and
## peoples dying out on the world's line. Pointing at the chart shows that year's realms, or
## the event pointed at.
##
## The world runs on a worker thread while frames are drawn, so the chart copies what it
## shows from the world's History in `refresh`, which the world scene calls between steps,
## and never reads the world as it draws. The bands are worked out when the samples change
## or the chart is resized; pointing redraws only the overlay.

## The annals marked on their realm's band, and those marked on the world's line.
const REALM_EVENTS: Array[int] = [Chronicle.Kind.KINGDOM, Chronicle.Kind.REBELLION, Chronicle.Kind.CONQUEST,
		Chronicle.Kind.THRONE]
const WORLD_EVENTS: Array[int] = [Chronicle.Kind.ERA, Chronicle.Kind.SICKNESS, Chronicle.Kind.DIED_OUT]
## Colours, from the game's theme: the chart's surface (and the gaps between bands), its
## hairlines, its text and muted text, the line of the world's people, and the towns of no
## realm.
const SURFACE := Color(0.0588, 0.102, 0.133)
const GRID := Color(0.16, 0.22, 0.27)
const TEXT := Color(0.925, 0.894, 0.816)
const MUTED := Color(0.561, 0.639, 0.678)
const DARK_TEXT := Color(0.07, 0.08, 0.09)
const LINE := Color(0.851, 0.706, 0.373)
const NO_REALM := Color(0.33, 0.38, 0.41)
## How strongly a realm's colour fills its band, over the surface (the map tints its land
## lightly too).
const FILL_ALPHA := 0.62
## Room for the axes' labels, the share of the height the world's people take, and the
## space between the two charts.
const LEFT := 58.0
const RIGHT := 14.0
const BOTTOM := 26.0
const PEOPLE_SHARE := 0.22
const BETWEEN := 22.0
const FONT_SIZE := 14
## The most realms the readout lists for a year, and how near (in pixels) the pointer must
## be to an event's mark to show it.
const LISTED := 7
const NEAR := 12.0

## What the chart shows, copied from the world's History (see refresh): the samples, the
## realms' names and colours, and the marked events (their days, realms, kinds and texts).
var _days := PackedInt32Array()
var _people := PackedInt32Array()
var _towns := PackedInt32Array()
var _eras := PackedFloat32Array()
var _first := PackedInt32Array()
var _realm := PackedInt32Array()
var _realm_people := PackedInt32Array()
var _realm_towns := PackedInt32Array()
var _names := PackedStringArray()
var _short_names := PackedStringArray()
var _colours := PackedColorArray()
var _event_days := PackedInt32Array()
var _event_realms := PackedInt32Array()
var _event_texts := PackedStringArray()
## Worked out from them for the chart's size (see _lay_out): the bands' triangles, the
## line of the world's people, the realms' labels, and each event's mark.
var _points := PackedVector2Array()
var _point_colours := PackedColorArray()
var _indices := PackedInt32Array()
var _line := PackedVector2Array()
var _labels: Array = []
var _marks := PackedVector2Array()
var _people_top := 0.0
var _people_most := 1
var _shares_top := 0.0
var _shares_bottom := 0.0
## Where the pointer is over the chart, if it is.
var _pointer := Vector2(-1.0, -1.0)
var _overlay: Control


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay = Control.new()
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)
	resized.connect(_lay_out)
	mouse_exited.connect(func() -> void:
		_pointer = Vector2(-1.0, -1.0)
		_overlay.queue_redraw())


## Copies what the chart shows from `world`'s History, and redraws it. Call it between the
## world's steps.
func refresh(world: WorldData) -> void:
	var history := world.history
	_days = history.sample_day.duplicate()
	_people = history.world_people.duplicate()
	_towns = history.world_towns.duplicate()
	_eras = history.world_era.duplicate()
	_first = history.sample_first.duplicate()
	_realm = history.sampled_realm.duplicate()
	_realm_people = history.sampled_people.duplicate()
	_realm_towns = history.sampled_towns.duplicate()
	_names.resize(history.count())
	_short_names.resize(history.count())
	_colours.resize(history.count())
	for r in history.count():
		_names[r] = history.name_of(r)
		_short_names[r] = history.realm_name[r]
		_colours[r] = TerrainLayer.seat_colour(world, history.realm_seat[r], history.realm_kingdom[r] >= 0)
	_event_days.clear()
	_event_realms.clear()
	_event_texts.clear()
	var annals := world.annals
	for k in annals.size():
		var realm := annals.realms[k]
		var kind := annals.kinds[k]
		if (realm >= 0 and kind in REALM_EVENTS) or (realm < 0 and kind in WORLD_EVENTS):
			_event_days.append(annals.days[k])
			_event_realms.append(realm)
			_event_texts.append(annals.texts[k])
	_lay_out()


## How many years the chart shows.
func years() -> int:
	return _days.size()


## Works out the chart's shapes for its size, and redraws it.
func _lay_out() -> void:
	_points.clear()
	_point_colours.clear()
	_indices.clear()
	_line.clear()
	_labels.clear()
	_marks.clear()
	var samples := _days.size()
	_people_top = 6.0
	var plot := size.y - BOTTOM - _people_top
	_shares_top = _people_top + plot * PEOPLE_SHARE + BETWEEN
	_shares_bottom = size.y - BOTTOM
	if samples < 2 or size.x <= LEFT + RIGHT + 10.0 or _shares_bottom - _shares_top < 40.0:
		queue_redraw()
		_overlay.queue_redraw()
		return
	var most := 1
	for people in _people:
		most = maxi(most, people)
	_people_most = _nice_ceiling(most)
	for j in samples:
		_line.append(Vector2(_x(j), _people_y(_people[j])))
	var floor_y := _people_y(0)
	for j in samples - 1:
		_quad(_line[j].x, _line[j].y, floor_y, _line[j + 1].x, _line[j + 1].y, floor_y, SURFACE.lerp(LINE, 0.1))
	# Each sample's realms, stacked from the bottom in the order they began, then the towns of
	# no realm: where each band's bottom and top are, as shares.
	var bottoms := PackedFloat32Array()
	var tops := PackedFloat32Array()
	bottoms.resize(_realm.size())
	tops.resize(_realm.size())
	var realm_tops := PackedFloat32Array()
	realm_tops.resize(samples)
	for j in samples:
		var span := _span(j)
		var below := 0.0
		for k in range(span.x, span.y):
			bottoms[k] = below
			below += _realm_people[k] / float(maxi(_people[j], 1))
			tops[k] = below
		realm_tops[j] = minf(below, 1.0)
	# The bands: a quad for each year a realm stands into the next, 1 pixel in from each edge,
	# so a gap of the surface's colour parts neighbours.
	var thickest := {}
	for j in samples - 1:
		var here := _span(j)
		var next := _span(j + 1)
		var k2 := next.x
		for k in range(here.x, here.y):
			var r := _realm[k]
			while k2 < next.y and _realm[k2] < r:
				k2 += 1
			var top := _share_y(tops[k]) + 1.0
			var bottom := _share_y(bottoms[k]) - 1.0
			if bottom - top > thickest.get(r, [0.0])[0]:
				thickest[r] = [bottom - top, j, (top + bottom) / 2.0]
			if k2 < next.y and _realm[k2] == r:
				_quad(_x(j), top, bottom, _x(j + 1), _share_y(tops[k2]) + 1.0, _share_y(bottoms[k2]) - 1.0,
						_fill(_colours[r]))
		_quad(_x(j), _shares_top, _share_y(realm_tops[j]) - 1.0, _x(j + 1), _shares_top,
				_share_y(realm_tops[j + 1]) - 1.0, _fill(NO_REALM))
	# A label in each realm's band where it's thickest, if its name fits there.
	var font := get_theme_default_font()
	for r: int in thickest:
		var at: Array = thickest[r]
		var text := _short_names[r]
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
		if at[0] < FONT_SIZE + 6 or width + 8.0 > _band_room(r, at[1], tops, bottoms):
			continue
		var fill := _fill(_colours[r])
		_labels.append([Vector2(_x(at[1]) - width / 2.0, at[2] + FONT_SIZE * 0.35), text,
				DARK_TEXT if fill.get_luminance() > 0.55 else Color.WHITE])
	# The events' marks: on their realm's band in the year they happened, or the year before
	# (a realm that fell has no sample after), or else on the world's line.
	for e in _event_days.size():
		var j := _sample_at(_event_days[e])
		var mark := Vector2(_x(j), _people_y(_people[j]))
		var r := _event_realms[e]
		if r >= 0:
			for back in 2:
				var k := _find(maxi(j - back, 0), r)
				if k >= 0:
					mark = Vector2(_x(maxi(j - back, 0)), (_share_y(tops[k]) + _share_y(bottoms[k])) / 2.0)
					break
		_marks.append(mark)
	queue_redraw()
	_overlay.queue_redraw()


## How wide (in pixels) realm `r`'s band stays at least a label's height thick, either side
## of sample `j`.
func _band_room(r: int, j: int, tops: PackedFloat32Array, bottoms: PackedFloat32Array) -> float:
	var x := _x(j)
	var left := x
	var right := x
	for step: int in [-1, 1]:
		var o := j
		while o + step >= 0 and o + step < _days.size():
			var k := _find(o + step, r)
			if k < 0 or _share_y(bottoms[k]) - _share_y(tops[k]) - 2.0 < FONT_SIZE + 4:
				break
			o += step
		if step < 0:
			left = _x(o)
		else:
			right = _x(o)
	return 2.0 * minf(x - left, right - x)


func _quad(x0: float, top0: float, bottom0: float, x1: float, top1: float, bottom1: float, colour: Color) -> void:
	if bottom0 < top0:
		top0 = (top0 + bottom0) / 2.0
		bottom0 = top0
	if bottom1 < top1:
		top1 = (top1 + bottom1) / 2.0
		bottom1 = top1
	if bottom0 - top0 < 0.25 and bottom1 - top1 < 0.25:
		return
	var at := _points.size()
	_points.append_array([Vector2(x0, top0), Vector2(x1, top1), Vector2(x1, bottom1), Vector2(x0, bottom0)])
	for k in 4:
		_point_colours.append(colour)
	_indices.append_array([at, at + 1, at + 2, at, at + 2, at + 3])


## A realm's colour as it fills its band, over the surface.
func _fill(colour: Color) -> Color:
	return SURFACE.lerp(colour, FILL_ALPHA)


@warning_ignore("integer_division")
func _draw() -> void:
	var font := get_theme_default_font()
	var right := size.x - RIGHT
	var people_bottom := _people_y(0)
	if _days.size() < 2 or _shares_bottom - _shares_top < 40.0:
		draw_string(font, Vector2(LEFT, 40.0), "The realms are counted at the start of each year: the chart begins once two years have been.",
				HORIZONTAL_ALIGNMENT_LEFT, size.x - LEFT, FONT_SIZE + 2, MUTED)
		return
	draw_rect(Rect2(LEFT, _people_top, right - LEFT, people_bottom - _people_top), SURFACE)
	draw_rect(Rect2(LEFT, _shares_top, right - LEFT, _shares_bottom - _shares_top), SURFACE)
	# The wash under the world's people and the realms' bands; then the people's hairlines at
	# nought, half and the top, and their line.
	if not _indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _indices, _points, _point_colours)
	for value: int in [0, _people_most / 2, _people_most]:
		var y := _people_y(value)
		draw_line(Vector2(LEFT, y), Vector2(right, y), GRID, 1.0)
		_label(font, _short(value), Vector2(LEFT - 6.0, y), MUTED, true)
	draw_polyline(_line, LINE, 2.0, true)
	draw_string(font, Vector2(LEFT + 6.0, _people_top + FONT_SIZE + 2.0), "People", HORIZONTAL_ALIGNMENT_LEFT, -1,
			FONT_SIZE, TEXT)
	# The realms' shares, and their labels.
	for share: float in [0.0, 0.5, 1.0]:
		_label(font, "%d%%" % roundi(share * 100.0), Vector2(LEFT - 6.0, _share_y(share)), MUTED, true)
	for label: Array in _labels:
		draw_string(font, label[0], label[1], HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, label[2])
	# The events: a dot with a ring of the surface's colour.
	for mark in _marks:
		draw_circle(mark, 6.0, SURFACE)
		draw_circle(mark, 4.0, TEXT)
	# The years along the bottom.
	var first := History.year_of(_days[0])
	var last := History.year_of(_days[_days.size() - 1])
	var step := _nice_step(last - first, (right - LEFT) / 90.0)
	var year := ceili(first / float(step)) * step
	while year <= last:
		var x := _x_of_day((year - 1) * WorldData.DAYS_PER_YEAR)
		draw_line(Vector2(x, _shares_bottom), Vector2(x, _shares_bottom + 4.0), GRID, 1.0)
		var text := "Year %d" % year
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
		draw_string(font, Vector2(clampf(x - width / 2.0, 0.0, size.x - width), _shares_bottom + 4.0 + FONT_SIZE),
				text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, MUTED)
		year += step


## The overlay: where the pointer is, a hairline at the year it points to, and what's there.
func _draw_overlay() -> void:
	if _pointer.x < LEFT or _days.size() < 2 or _shares_bottom - _shares_top < 40.0:
		return
	var font := get_theme_default_font()
	var event := -1
	var nearest := NEAR
	for e in _marks.size():
		var distance := _marks[e].distance_to(_pointer)
		if distance <= nearest:
			nearest = distance
			event = e
	if event >= 0:
		_overlay.draw_circle(_marks[event], 7.0, TEXT, false, 2.0)
		_readout(font, "%s: %s" % [Chronicle.when(_event_days[event]), _event_texts[event]], [])
		return
	var j := clampi(roundi((_pointer.x - LEFT) / (size.x - RIGHT - LEFT) * (_days.size() - 1)), 0, _days.size() - 1)
	var x := _x(j)
	_overlay.draw_line(Vector2(x, _people_top), Vector2(x, _shares_bottom), TEXT, 1.0)
	var span := _span(j)
	var order := []
	for k in range(span.x, span.y):
		order.append(k)
	order.sort_custom(func(a: int, b: int) -> bool: return _realm_people[a] > _realm_people[b])
	var rows := []
	var in_realms := 0
	for k: int in order:
		in_realms += _realm_people[k]
	for k: int in order.slice(0, LISTED):
		rows.append([_colours[_realm[k]], "%s · %d%%" % [_number(_realm_people[k]), roundi(100.0 * _realm_people[k] / maxi(_people[j], 1))],
				"%s, %d %s" % [_names[_realm[k]], _realm_towns[k], "town" if _realm_towns[k] == 1 else "towns"]])
	if order.size() > LISTED:
		rows.append([Color(0, 0, 0, 0), "", "and %d more %s" % [order.size() - LISTED, "realm" if order.size() - LISTED == 1 else "realms"]])
	var free := _people[j] - in_realms
	if free > 0:
		rows.append([NO_REALM, "%s · %d%%" % [_number(free), roundi(100.0 * free / maxi(_people[j], 1))], "in towns of no realm"])
	_readout(font, "Year %d · %s people in %d towns · the %s" % [History.year_of(_days[j]), _number(_people[j]), _towns[j],
			Eras.describe(_eras[j])], rows)


## Draws the readout box by the pointer: a heading, then rows of [colour, value, name], each
## keyed by a short line of its colour.
func _readout(font: Font, heading: String, rows: Array) -> void:
	var width := 0.0
	var heading_size := font.get_multiline_string_size(heading, HORIZONTAL_ALIGNMENT_LEFT, 420.0, FONT_SIZE)
	width = heading_size.x
	var line_height := FONT_SIZE + 6.0
	for row: Array in rows:
		var row_width := 22.0 + font.get_string_size(row[1] + "  ", HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x \
				+ font.get_string_size(row[2], HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
		width = maxf(width, row_width)
	var box := Vector2(width + 20.0, heading_size.y + 14.0 + rows.size() * line_height)
	var at := _pointer + Vector2(18.0, 18.0)
	if at.x + box.x > size.x:
		at.x = _pointer.x - 18.0 - box.x
	at.y = clampf(at.y, 0.0, maxf(size.y - box.y, 0.0))
	at.x = maxf(at.x, 0.0)
	_overlay.draw_rect(Rect2(at, box), Color(0.078, 0.133, 0.173, 0.97))
	_overlay.draw_rect(Rect2(at, box), Color(0.184, 0.29, 0.361), false, 1.0)
	_overlay.draw_multiline_string(font, at + Vector2(10.0, 8.0 + FONT_SIZE), heading, HORIZONTAL_ALIGNMENT_LEFT, 420.0,
			FONT_SIZE, -1, TEXT)
	var y := at.y + heading_size.y + 10.0
	for row: Array in rows:
		var baseline := y + FONT_SIZE
		if row[0].a > 0.0:
			_overlay.draw_line(Vector2(at.x + 10.0, baseline - FONT_SIZE * 0.35), Vector2(at.x + 24.0, baseline - FONT_SIZE * 0.35),
					row[0], 3.0)
		var value_width := font.get_string_size(row[1] + "  ", HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
		_overlay.draw_string(font, Vector2(at.x + 30.0, baseline), row[1], HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, TEXT)
		_overlay.draw_string(font, Vector2(at.x + 30.0 + value_width, baseline), row[2], HORIZONTAL_ALIGNMENT_LEFT, -1,
				FONT_SIZE, MUTED)
		y += line_height


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_pointer = event.position
		_overlay.queue_redraw()


func _label(font: Font, text: String, at: Vector2, colour: Color, right_aligned: bool) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	draw_string(font, Vector2(at.x - width if right_aligned else at.x, at.y + FONT_SIZE * 0.35), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, colour)


## The range of the sampled realms holding sample `j`'s.
func _span(j: int) -> Vector2i:
	return Vector2i(_first[j], _first[j + 1] if j + 1 < _first.size() else _realm.size())


## Where realm `r` is in sample `j`'s realms, or -1.
func _find(j: int, r: int) -> int:
	var span := _span(j)
	for k in range(span.x, span.y):
		if _realm[k] == r:
			return k
	return -1


## The sample taken on or before `day` (the first, before any).
func _sample_at(day: int) -> int:
	var j := _days.bsearch(day, false) - 1
	return clampi(j, 0, _days.size() - 1)


func _x(j: int) -> float:
	return _x_of_day(_days[j])


func _x_of_day(day: int) -> float:
	var first := _days[0]
	var last := _days[_days.size() - 1]
	return LEFT + (size.x - RIGHT - LEFT) * (day - first) / float(maxi(last - first, 1))


func _people_y(people: int) -> float:
	var bottom := _shares_top - BETWEEN
	return bottom - (bottom - _people_top - FONT_SIZE - 6.0) * people / float(_people_most)


func _share_y(share: float) -> float:
	return _shares_bottom - (_shares_bottom - _shares_top) * share


## The smallest round number (1, 2 or 5 times a power of ten) at or above `value`.
static func _nice_ceiling(value: int) -> int:
	var power := 1
	while power * 10 <= value:
		power *= 10
	for factor: int in [1, 2, 5, 10]:
		if factor * power >= value:
			return factor * power
	return 10 * power


## A round step (in years) for about `ticks` ticks over `span` years.
static func _nice_step(span: int, ticks: float) -> int:
	var rough := maxf(span / maxf(ticks, 1.0), 1.0)
	for step: int in [1, 2, 5, 10, 20, 25, 50, 100, 200, 250, 500, 1000]:
		if step >= rough:
			return step
	return 1000


## "1,203".
static func _number(value: int) -> String:
	var text := str(absi(value))
	var grouped := ""
	while text.length() > 3:
		grouped = "," + text.right(3) + grouped
		text = text.left(text.length() - 3)
	return ("-" if value < 0 else "") + text + grouped


## "800", "4,000", "12K".
@warning_ignore("integer_division")
static func _short(value: int) -> String:
	if value >= 10000:
		return "%dK" % (value / 1000) if value % 1000 == 0 else "%.1fK" % (value / 1000.0)
	return _number(value)
