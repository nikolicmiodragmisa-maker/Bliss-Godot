extends Control
## Course only. Each cell accepts GUI input including the gaps around icons.
## Orders go through the same queue and selection as keyboard / ground clicks.
const KEYS := [KEY_Q, KEY_W, KEY_E, KEY_R, KEY_A, KEY_S, KEY_D, KEY_F,
	KEY_Z, KEY_X, KEY_C, KEY_V]
const TITLES := ["Magija 1", "Magija 2", "Magija 3", "Magija 4",
	"Napad", "Stani", "Kretanje", "Patrola", "Čučanj", "Drži položaj",
	"Prekini nalog", "Vidno polje"]
const FUTURE := [KEY_Q, KEY_W, KEY_E, KEY_R, KEY_A, KEY_F]
const GAP := 3
const PAD := 5
var buttons := {}
var highlighted := {}
var hint := Label.new()
var hovered := KEY_NONE
var reserved := KEY_NONE
var _until := 0
var enabled := true:
	set(value):
		enabled = value
		layout()
var cell_size := 54:
	set(value):
		cell_size = value
		layout()
@onready var ui = get_parent()
@onready var field = ui.get_parent()
@onready var hud = field.get_node("Exposure")

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events = false
	for i in KEYS.size():
		var key: Key = KEYS[i]
		var b := Button.new()
		add_child(b)
		buttons[key] = b
		b.name = OS.get_keycode_string(key)
		b.accessibility_name = TITLES[i]
		b.focus_mode = FOCUS_NONE
		b.mouse_force_pass_scroll_events = false
		b.mouse_filter = MOUSE_FILTER_STOP
		b.disabled = key in FUTURE
		for state in ["normal", "disabled", "hover", "pressed"]:
			var color: Color = {"normal":ui.CARD, "disabled":Color("15212a"),
				"hover":Color("304453"), "pressed":ui.RAIL}[state]
			b.add_theme_stylebox_override(state, ui._box(color, 2))
		b.mouse_entered.connect(_hover.bind(key))
		b.mouse_exited.connect(_leave.bind(key))
		b.pressed.connect(_press.bind(key))
		b.draw.connect(_icon.bind(b, key))
	add_child(hint)
	hint.add_theme_stylebox_override("normal", ui._box(ui.INK, 3, 6))
	hint.add_theme_color_override("font_color", ui.LABEL)
	hint.add_theme_font_size_override("font_size", 13)
	hint.mouse_filter = MOUSE_FILTER_IGNORE
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.hide()
	layout()

func _hover(key: Key) -> void:
	hovered = key
	reserved = KEY_NONE
	_hint()

func _leave(key: Key) -> void:
	if hovered == key:
		_hover(KEY_NONE)

func _unhandled_input(event: InputEvent) -> void:
	if not visible or ui.screen.dragging or not event is InputEventKey or not event.pressed or event.echo:
		return
	var code: Key = event.physical_keycode if event.physical_keycode else event.keycode
	if code in FUTURE and not (event.alt_pressed or event.ctrl_pressed or event.meta_pressed):
		reserved = code
		_until = Time.get_ticks_msec() + 1200
		get_viewport().set_input_as_handled()

func _hint() -> void:
	var message := ""
	if reserved != KEY_NONE and Time.get_ticks_msec() < _until:
		message = TITLES[KEYS.find(reserved)] + "  ·  rezervisano"
	elif hovered != KEY_NONE:
		message = TITLES[KEYS.find(hovered)]
		if hovered in FUTURE:
			message += "  ·  rezervisano"
		elif buttons[hovered].disabled:
			message += "  ·  izaberi lika"
		elif hovered == KEY_C and field.choosing_destination:
			message = "Otkaži izbor cilja"
		elif hovered == KEY_Z:
			message += "  ·  Space"
	elif field.choosing_destination:
		message = "Klikni na tlo  ·  Esc odustaje"
	hint.visible = not message.is_empty()
	if hint.text != message:
		hint.text = message
		hint.reset_size()
		hint.position = Vector2(size.x - hint.size.x, -hint.size.y - 4)
		_reserve()

func _reserve() -> void:
	hud.commands_rect = get_global_rect() if visible else Rect2()
	if hint.is_visible_in_tree():
		hud.commands_rect = hud.commands_rect.merge(hint.get_global_rect())
	hud.queue_redraw()

func layout() -> void:
	if not is_node_ready():
		return
	var view := get_viewport_rect().size
	var side := mini(cell_size, clampi(int(view.y / 9), 36, 72))
	size = Vector2(4 * side + 3 * GAP + 2 * PAD, 3 * side + 2 * GAP + 2 * PAD)
	position = view - size - Vector2(14, 14)
	if position.x < 364 and field.show_party:
		position.y -= 46
	visible = enabled and not ui.drawer.visible and not ui.menu.visible and position.x >= 0 and position.y >= 56
	if not visible:
		hovered = KEY_NONE
		reserved = KEY_NONE
	for i in KEYS.size():
		var b: Button = buttons[KEYS[i]]
		b.size = Vector2.ONE * side
		b.position = Vector2.ONE * PAD + Vector2(i % 4, floori(i / 4.0)) * (side + GAP)
		b.queue_redraw()
	hint.position.x = size.x - hint.size.x
	_reserve()
	queue_redraw()

func _press(key: Key) -> void:
	if ui.screen.dragging or not visible or buttons[key].disabled:
		return
	reserved = KEY_NONE
	if key == KEY_V:
		ui.observer.cone_visible = not ui.observer.cone_visible
	else:
		field.command(key)

func _process(_dt: float) -> void:
	if not visible:
		return
	var empty: bool = field.selected.is_empty()
	var holding := not empty
	# With a mixed selection the existing toggle follows the first member.
	var low: bool = not empty and field.selected[0].sneaking
	for member in field.selected:
		holding = holding and member.holding
	for key in [KEY_S, KEY_D, KEY_Z, KEY_X, KEY_C, KEY_V]:
		var b: Button = buttons[key]
		b.disabled = empty and key != KEY_V
		b.mouse_default_cursor_shape = CURSOR_ARROW if b.disabled else CURSOR_POINTING_HAND
		var active: bool = (key == KEY_D and field.choosing_destination) or (key == KEY_Z and low) \
			or (key == KEY_X and holding) or (key == KEY_V and ui.observer.cone_visible)
		if highlighted.get(key, false) != active:
			highlighted[key] = active
			b.queue_redraw()
	_hint()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), ui.INK)

# Simple vector symbols on a 24-unit canvas. Keep the key visible at all sizes.
func _icon(b: Button, key: Key) -> void:
	var side := b.size.x
	var active: bool = highlighted.get(key, false)
	var ink: Color = Color("81919c") if b.disabled else (ui.MINT if active else ui.LABEL)
	var font_size := clampi(roundi(side * 0.25), 11, 15)
	b.draw_string(ThemeDB.fallback_font, Vector2(4, font_size + 1), b.name,
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ink if b.disabled else ui.GOLD)
	if active:
		b.draw_rect(Rect2(1, 1, side - 2, side - 2), ui.MINT, false, 1.5)
	b.draw_set_transform(Vector2.ONE * roundf(side * 0.56), 0, Vector2.ONE * (side / 48.0))
	match key:
		KEY_A:
			b.draw_colored_polygon(PackedVector2Array([Vector2(-6,3),Vector2(5,-9),
				Vector2(10,-10),Vector2(9,-5),Vector2(-3,6)]), ink)
			b.draw_line(Vector2(-9,0), Vector2(0,9), ink, 2.5, true)
			b.draw_line(Vector2(-4,4), Vector2(-10,10), ink, 3, true)
		KEY_S:
			b.draw_rect(Rect2(-7,-7,14,14), ink)
		KEY_D:
			b.draw_line(Vector2(-9,9), Vector2(8,-8), ink, 3, true)
			b.draw_polyline(PackedVector2Array([Vector2(-5,-8),Vector2(8,-8),Vector2(8,5)]), ink, 3, true)
		KEY_F:
			for sign_x in [-1,1]:
				b.draw_set_transform(Vector2.ONE * roundf(side * 0.56), 0 if sign_x > 0 else PI, Vector2.ONE * (side / 48.0))
				b.draw_polyline(PackedVector2Array([Vector2(-9,-5),Vector2(8,-5),Vector2(3,-10)]), ink, 2.5, true)
		KEY_Z:
			b.draw_circle(Vector2(5,-8), 3, ink)
			b.draw_polyline(PackedVector2Array([Vector2(10,0),Vector2(4,0),Vector2(1,-3),
				Vector2(-6,3),Vector2(5,3),Vector2(7,10)]), ink, 2.6, true)
			b.draw_line(Vector2(-6,3), Vector2(-10,10), ink, 2.6, true)
		KEY_X:
			b.draw_polyline(PackedVector2Array([Vector2(0,-10),Vector2(8,-7),Vector2(7,3),
				Vector2(0,10),Vector2(-7,3),Vector2(-8,-7),Vector2(0,-10)]), ink, 2.4, true)
			b.draw_line(Vector2(0,-5), Vector2(0,5), ink, 2.4, true)
		KEY_C:
			b.draw_line(Vector2(-7,-7), Vector2(7,7), ink, 3, true)
			b.draw_line(Vector2(-7,7), Vector2(7,-7), ink, 3, true)
		KEY_V:
			for sign_y in [-1,1]:
				b.draw_polyline(PackedVector2Array([Vector2(-11,0),Vector2(-5,5*sign_y),
					Vector2(0,6*sign_y),Vector2(5,5*sign_y),Vector2(11,0)]), ink, 2.1, true)
			b.draw_circle(Vector2.ZERO, 3, ink)
		_:
			b.draw_line(Vector2(-5,0), Vector2(5,0), ui.RAIL, 2.0, true)
			b.draw_line(Vector2(0,-5), Vector2(0,5), ui.RAIL, 2.0, true)
	b.draw_set_transform(Vector2.ZERO)
