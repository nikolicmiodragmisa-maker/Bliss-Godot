extends Node2D
## Use the same floor, slot order and clearance checks as right-click.
## Neither hovering nor changing selection gives an order to the sentry.
const INK := Color("0d171eec")
const GOLD := Color("f5ca86")
const JADE := Color("85efbe")
const BLUE := Color("91cfff")
const PALE := Color("ecedef")
const DIM := Color("a1b0bb")
const WalkSpace = preload("res://walk_space.gd")
const Footprint = preload("res://footprint.gd")
const REJECTED := Color("ffac8c")
@onready var field = get_parent()
@onready var screen = $"../View/Screen"
@onready var sentry = $"../Sentry"
@onready var font := ThemeDB.fallback_font
var result: Array[bool] = []
var pointer := Vector2(-1, -1)
var _returned := Vector2(-1, -1)
var _pixel := Vector2(-1, -1)
var _slots: Array[Rect2] = []
var commands_rect := Rect2()
var _pressed := -1
var _paint := []
var targets: Array[Vector3] = []
var _markers := []
var _rings := {}
var _issues: Array[String] = []
var _notifications := {}
var _lines: Array[String] = []
var _mouse_info := ""
var _notice := ""
var _notice_until := 0

func _ready() -> void:
	process_physics_priority = 2
	field.edit_rejected.connect(_rejected)
	if field.routed:
		get_node("../Wall").layout_changed.connect(_clear_notice)
	screen.drag_started.connect(_begin_pan)
	screen.cursor_returned.connect(_restore_pointer)
	get_window().mouse_exited.connect(_leave)
	get_window().focus_exited.connect(_leave)

func _clear_notice() -> void:
	_notice_until = 0

func _rejected(message: String) -> void:
	if field.show_failures and not screen.panel_open:
		_notice = message
		_notice_until = Time.get_ticks_msec() + roundi(1000 * field.failure_seconds)

func _begin_pan() -> void:
	_leave()
	# Hide both the 3D targets and the 2D card before the next draw.
	_clear_preview()
	for ring in _rings.values():
		ring.hide()
	_paint.clear()
	queue_redraw()

func _restore_pointer(pixel: Vector2) -> void:
	# Restoring the OS cursor is not an instruction to inspect the ground.
	_returned = pixel

func watch(unit) -> void:
	unit.order_ended.connect(_report.bind(unit))
	var ring := Footprint.new()
	ring.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	ring.hide()
	add_child(ring)
	_rings[unit] = ring

func _report(_id: int, code: StringName, unit) -> void:
	var reason := WalkSpace.reason(code)
	if field.show_failures and not reason.is_empty():
		_notifications[unit] = [reason, Time.get_ticks_msec() + 1000 * field.failure_seconds]

func _leave() -> void:
	pointer = Vector2(-1, -1)
	_returned = Vector2(-1, -1)
	_pressed = -1

func set_menu_open(active: bool) -> void:
	_leave()
	set_process_input(not active)
	set_process_unhandled_input(not active)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if screen.dragging:
			return
		if _returned.x >= 0:
			if event.position.distance_squared_to(_returned) <= 1.0:
				return
			_returned = Vector2(-1,-1)
		pointer = event.position
	elif _pressed >= 0 and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if not event.pressed:
			if not event.canceled and _pressed < _slots.size() and _slots[_pressed].has_point(event.position):
				field.request_slot(_pressed + 1)
			_pressed = -1
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	# The camera restores the cursor before either a portrait or the ground
	# receives a new press. Keep ownership of the matching release above.
	if not field.show_party or not event is InputEventMouseButton:
		return
	if event.button_index == MOUSE_BUTTON_LEFT and event.pressed and not event.canceled:
		for i in _slots.size():
			if _slots[i].has_point(event.position):
				_pressed = i
				get_viewport().set_input_as_handled()
				return

func _clear_preview() -> void:
	result.clear()
	targets.clear()
	_markers = []
	_issues = []

func _physics_process(_dt: float) -> void:
	_clear_preview()
	_lines = []
	if field.show_failures and not screen.panel_open and Time.get_ticks_msec() < _notice_until:
		_lines.append(_notice)
	for unit in _notifications.keys():
		var note: Array = _notifications[unit]
		if not field.show_failures or not unit.blocked or unit not in field.members or Time.get_ticks_msec() > note[1]:
			_notifications.erase(unit)
		else:
			_lines.append(("Kain" if unit == field.actor else "Saputnik") + "  ·  " + note[0])
	_inspect()
	_mouse_info = screen.mouse_readout() if screen.show_mouse else ""
	for member in _rings:
		_rings[member].visible = not _markers.is_empty() and member in field.selected
	var paint := [field.editing, field.show_party, field.show_initials, field.actor in field.selected, field.partner in field.selected,
		get_viewport_rect().size, field.view.right_inset, _pixel, result.duplicate(), _markers, _issues, _lines, field.selected.duplicate(), _mouse_info]
	if paint != _paint:
		_paint = paint
		queue_redraw()

func _inspect() -> void:
	if field.editing or screen.dragging or screen.menu_open or field.selected.is_empty() or field._dragging:
		return
	var pixel := pointer
	if pixel.x < 0 or get_viewport().gui_get_hovered_control():
		return
	for slot in _slots:
		if slot.has_point(pixel):
			return
	var slots: bool = field.show_slots and (field.routed or field.selected.size() > 1)
	var risk: bool = field.show_pointer and sentry.cone_visible and sentry.cone_opacity > 0
	if not slots and not risk:
		return
	var view: Camera3D = field.view
	var hit: Dictionary = field.walk_hit(view.ray_at(pixel, WalkSpace.FLOOR))
	if hit.is_empty():
		return
	var plan: Dictionary = field.plan_at(hit)
	var inside := false
	_pixel = pixel
	for member in field.preview_units():
		var goal: WalkSpace.Goal = plan[member]
		targets.append(goal.point)
		_issues.append(WalkSpace.reason(goal.problem))
		if slots and (field.selected.size() > 1 or goal.point.distance_to(hit.position) > 0.001 or goal.problem != &""):
			var ring: Footprint = _rings[member]
			var rejected := goal.problem != &""
			ring.global_position = goal.point + Vector3.UP * Footprint.LIFT
			ring.paint(member.footprint_radius, REJECTED if rejected else member.ring_color, field.ring_width, field.preview_fill)
			var extent: float = member.footprint_radius * get_viewport_rect().size.y / view.size
			_markers.append([view.unproject_position(ring.global_position), member == field.actor, rejected, extent])
		var delta: Vector3 = sentry.sight_basis.inverse() * (goal.point - sentry.global_position)
		if Vector2(delta.x, delta.z).length() <= sentry.reach and absf(delta.x) * sentry._edge.x + delta.z * sentry._edge.y <= 0:
			inside = true
	if risk and inside:
		for member in field.preview_units():
			result.append(plan[member].problem == &"" and sentry.preview_at(plan[member].point, member))

func _plate(rect: Rect2, colour: Color, border := Color.TRANSPARENT) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = colour
	style.set_corner_radius_all(6)
	if border.a > 0:
		style.border_color = border
		style.set_border_width_all(1)
	draw_style_box(style, rect)

func _text(p: Vector2, s: String, col: Color, size_px := 13) -> void:
	draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, col)

func _bust(p: Vector2, tall: bool) -> void:
	draw_set_transform(p)
	var c := BLUE if tall else JADE
	draw_circle(Vector2.ZERO, 11, c.darkened(0.74), true, -1, true)
	draw_circle(Vector2.ZERO, 11, c, false, 1.0, true)
	draw_colored_polygon(PackedVector2Array([Vector2(-8,6),Vector2(-7,3),Vector2(-2,1),
		Vector2(2,1),Vector2(7,3),Vector2(8,6),Vector2(0,9)]), c.darkened(0.24))
	draw_circle(Vector2(0,-3), 4.6, c, true, -1, true)
	if tall:
		draw_line(Vector2(-5,-4), Vector2(-7,-9), c, 2, true)
		draw_line(Vector2(5,-4), Vector2(7,-9), c, 2, true)
		draw_line(Vector2(-4,-3), Vector2(4,-3), INK, 2, true)
	else:
		draw_line(Vector2(-4,-5), Vector2(-6,2), c, 2, true)
		draw_line(Vector2(4,-5), Vector2(6,2), c, 2, true)
	draw_set_transform(Vector2.ZERO)

func _eye(p: Vector2, exposed: bool) -> void:
	var c := GOLD if exposed else JADE
	draw_set_transform(p)
	draw_polyline(PackedVector2Array([Vector2(-9,0),Vector2(-5,-4),Vector2(0,-5),
		Vector2(5,-4),Vector2(9,0),Vector2(5,4),Vector2(0,5),Vector2(-5,4),Vector2(-9,0)]), c, 1.4, true)
	draw_circle(Vector2.ZERO, 2.6, c, true, -1, true)
	if not exposed:
		draw_line(Vector2(-8,7), Vector2(8,-7), INK, 4, true)
		draw_line(Vector2(-8,7), Vector2(8,-7), c, 1.6, true)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	var bounds := get_viewport_rect().size
	bounds.x -= field.view.right_inset
	if not _mouse_info.is_empty():
		var rows := _mouse_info.split("\n")
		_plate(Rect2(14, 62, 360, 14 + 19 * rows.size()), INK, Color("334652"))
		for i in rows.size():
			_text(Vector2(26, 83 + 19 * i), rows[i], GOLD if i == 0 else PALE)
	_slots.clear()
	for i in _lines.size():
		var w := minf(208, bounds.x - 12)
		var pos := Vector2(0.5 * (bounds.x - w), 56 + i * 32)
		_plate(Rect2(pos, Vector2(w, 28)), INK, Color("775342"))
		_text(pos + Vector2(12,19), _lines[i], REJECTED)
	for marker in _markers:
		if not field.show_initials and not marker[2]:
			continue
		var p: Vector2 = marker[0]
		var ink := REJECTED if marker[2] else (JADE if marker[1] else BLUE)
		var glyph := "×" if marker[2] else ("K" if marker[1] else "S")
		var origin := p + Vector2(-4.5, 4.5)
		draw_string_outline(font, origin, glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, INK)
		_text(origin, glyph, ink, 13)
	if field.show_party and not field.editing and bounds.x >= 362:
		var y := bounds.y - 50
		var x := 14.0
		for i in 3:
			var extent: float = [96,136,100][i]
			var lit: bool = [field.actor in field.selected, field.partner in field.selected, field.selected.size() == 2][i]
			_slots.append(Rect2(x,y,extent,36))
			_plate(_slots[i], INK, (BLUE if i == 1 else JADE) if lit else Color("334652"))
			_text(Vector2(x+9,y+23),str(i+1),GOLD)
			if i != 2:
				_bust(Vector2(x+36,y+18), i == 1)
			_text(Vector2(x+(54 if i != 2 else 27),y+23),["Kain","Saputnik","Obojica"][i], PALE if lit else DIM)
			x += extent + 5
	if result.is_empty() or result.size() != field.preview_units().size():
		return
	var size_px := Vector2(236, 10 + 29 * result.size())
	var margin := 19.0
	for marker in _markers:
		margin = maxf(margin, absf(marker[0].x - _pixel.x) + marker[3] + 6.0)
	var p := _pixel + Vector2(margin,19)
	if p.x + size_px.x > bounds.x - 4:
		p.x = _pixel.x - size_px.x - margin
	if p.y + size_px.y > bounds.y - 58:
		p.y = _pixel.y - size_px.y - 10
	p = p.clamp(Vector2(4,4), (bounds - size_px - Vector2(4,4)).max(Vector2(4,4)))
	if commands_rect.has_area() and commands_rect.intersects(Rect2(p, size_px)):
		var left := _pixel.x - size_px.x - margin
		if left >= 4 and left + size_px.x < commands_rect.position.x:
			p.x = left
		else:
			p.y = maxf(4, commands_rect.position.y - size_px.y - 8)
	draw_circle(_pixel, 5, INK, false, 3, true)
	draw_circle(_pixel, 5, PALE, false, 1, true)
	_plate(Rect2(p, size_px), INK, Color("425966"))
	for i in result.size():
		var tall: bool = field.preview_units()[i] != field.actor
		var pos := p + Vector2(18, 19 + i * 29)
		_bust(pos, tall)
		_text(pos + Vector2(18,5), "Saputnik" if tall else "Kain", PALE)
		if _issues[i].is_empty():
			_eye(pos + Vector2(98,0), result[i])
			_text(pos + Vector2(115,5), "Izložen" if result[i] else "Skriven", GOLD if result[i] else JADE)
		else:
			_text(pos + Vector2(96,5), "×  " + _issues[i], REJECTED)
