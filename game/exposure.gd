extends Node2D
## The cursor asks a hypothetical question on the actual clicked floor.
## Neither hovering nor changing selection gives an order to the sentry.
const INK := Color("0d171eec")
const GOLD := Color("f5ca86")
const JADE := Color("85efbe")
const BLUE := Color("91cfff")
const PALE := Color("ecedef")
const DIM := Color("a1b0bb")
@onready var field = get_parent()
@onready var sentry = $"../Sentry"
@onready var font := ThemeDB.fallback_font
var result: Array[bool] = []
var pointer := Vector2(-1, -1)
var _pixel := Vector2(-1, -1)
var _slots: Array[Rect2] = []
var _pressed := -1
var _paint := []

func _ready() -> void:
	process_physics_priority = 2
	get_window().mouse_exited.connect(_leave)
	get_window().focus_exited.connect(_leave)

func _leave() -> void:
	pointer = Vector2(-1, -1)
	_pressed = -1

func set_menu_open(active: bool) -> void:
	# These hot spots usually see the click before GUI controls do.
	_leave()
	set_process_input(not active)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		pointer = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and field.show_party:
			for i in _slots.size():
				if _slots[i].has_point(event.position):
					_pressed = i
		if _pressed >= 0:
			if not event.pressed:
				if _pressed < _slots.size() and _slots[_pressed].has_point(event.position):
					field.request_slot(_pressed + 1)
				_pressed = -1
			get_viewport().set_input_as_handled()

func _physics_process(_dt: float) -> void:
	result.clear()
	_inspect()
	var paint := [field.show_party, field.actor in field.selected, field.partner in field.selected,
		get_viewport_rect().size, field.view.right_inset, _pixel, result.duplicate()]
	if paint != _paint:
		_paint = paint
		queue_redraw()

func _inspect() -> void:
	if field.selected.is_empty() or not field.show_pointer or not sentry.cone_visible or sentry.cone_opacity <= 0 or field._dragging:
		return
	if pointer.x < 0 or get_viewport().gui_get_hovered_control():
		return
	for slot in _slots:
		if slot.has_point(pointer):
			return
	var view: Camera3D = field.view
	var hit: Dictionary = view.surface_hit(view.ray_at(pointer, 1 | 4 | 8))
	if hit.is_empty() or (hit.collider.collision_layer & 1) == 0:
		return
	var delta: Vector3 = sentry.sight_basis.inverse() * (hit.position - sentry.global_position)
	if Vector2(delta.x, delta.z).length() > sentry.reach or absf(delta.x) * sentry._edge.x + delta.z * sentry._edge.y > 0:
		return
	_pixel = pointer
	for member in field.preview_units():
		result.append(sentry.preview_at(hit.position, member))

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
	_slots.clear()
	if field.show_party and bounds.x >= 362:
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
	var size_px := Vector2(207, 10 + 29 * result.size())
	var p := _pixel + Vector2(19,19)
	if p.x + size_px.x > bounds.x - 4:
		p.x = _pixel.x - size_px.x - 9
	if p.y + size_px.y > bounds.y - 58:
		p.y = _pixel.y - size_px.y - 10
	p = p.clamp(Vector2(4,4), (bounds - size_px - Vector2(4,4)).max(Vector2(4,4)))
	draw_circle(_pixel, 5, INK, false, 3, true)
	draw_circle(_pixel, 5, PALE, false, 1, true)
	_plate(Rect2(p, size_px), INK, Color("425966"))
	for i in result.size():
		var tall: bool = field.preview_units()[i] != field.actor
		var pos := p + Vector2(18, 19 + i * 29)
		_bust(pos, tall)
		_text(pos + Vector2(18,5), "Saputnik" if tall else "Kain", PALE)
		_eye(pos + Vector2(98,0), result[i])
		_text(pos + Vector2(115,5), "Izložen" if result[i] else "Skriven", GOLD if result[i] else JADE)
