extends CanvasLayer
## Runtime controls. Each row reads the live property, including changes
## from keyboard commands. Closing the drawer keeps the current settings.
const INK := Color("101a21")
const CARD := Color("192832")
const LABEL := Color("e7edf1")
const MUTED := Color("a1b4bf")
const GOLD := Color("efc47e")
const MINT := Color("7fe2bb")
const RAIL := Color("364954")
@onready var drawer := PanelContainer.new()
@onready var opener := Button.new()
@onready var menu := preload("res://game_menu.gd").new()
@onready var menu_tab := Button.new()
@onready var groups := VBoxContainer.new()
@onready var scroll := ScrollContainer.new()
var heading_label: Label
var close_button: Button
var reset_button: Button
var footer: Label
var status: Label
var entries: Array[Dictionary] = []
var sections := {}
var current: VBoxContainer
var _refresh_in := 0.0
var _notice_until := 0

func _box(color: Color, radius := 6, pad := 0) -> StyleBoxFlat:
	var shape := StyleBoxFlat.new()
	shape.bg_color = color
	shape.set_corner_radius_all(radius)
	shape.set_content_margin_all(pad)
	return shape

func _button(parent: Node, title: String, color: Color, size_px := 14) -> Button:
	var b := Button.new()
	parent.add_child(b)
	_style(b, title, color, size_px)
	return b

func _style(b: Button, title: String, color: Color, size_px: int) -> void:
	b.text = title
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", size_px)
	b.add_theme_color_override("font_color", color)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_stylebox_override("normal", _box(CARD, 6, 6))
	b.add_theme_stylebox_override("hover", _box(Color("293f4b"), 6, 6))
	b.add_theme_stylebox_override("pressed", _box(RAIL, 6, 6))
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func _label(parent: Control, title: String, color: Color, size_px := 14) -> Label:
	var label := Label.new()
	label.text = title
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", size_px)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func _row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	parent.add_child(row)
	return row

func build() -> void:
	add_child(opener)
	_style(opener, "  Parametri    F2  ", GOLD, 15)
	opener.tooltip_text = "F11   Ceo ekran / prozor\nF10   Zadrži / oslobodi kursor\nHome   Vrati kameru"
	opener.custom_minimum_size = Vector2(146, 38)
	opener.pressed.connect(toggle_panel)
	add_child(drawer)
	drawer.visible = false
	drawer.mouse_force_pass_scroll_events = false
	var frame := _box(INK, 12, 14)
	frame.border_color = RAIL
	frame.set_border_width_all(1)
	drawer.add_theme_stylebox_override("panel", frame)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 9)
	drawer.add_child(layout)
	var header := _row(layout)
	heading_label = _label(header, "Parametri", LABEL, 21)
	heading_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close_button = _button(header, " F2   × ", GOLD)
	close_button.pressed.connect(_close_drawer)
	status = _label(layout, "", MINT, 13)
	layout.add_child(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	groups.add_theme_constant_override("separation", 4)
	groups.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pages := VBoxContainer.new()
	pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(pages)
	pages.add_child(groups)
	footer = _label(layout, "", MUTED, 12)
	reset_button = _button(layout, "Vrati početne vrednosti", GOLD)
	reset_button.pressed.connect(restore_defaults)
	add_child(menu)
	add_child(menu_tab)
	_style(menu_tab, "  Meni    F1  ", GOLD, 15)
	menu_tab.custom_minimum_size = Vector2(116, 38)
	menu_tab.position = Vector2(14, 14)
	menu_tab.mouse_force_pass_scroll_events = false
	menu_tab.pressed.connect(toggle_menu)
	get_viewport().size_changed.connect(_layout)
	_layout()
	set_process(false)

func _layout() -> void:
	var view := get_viewport().get_visible_rect().size
	opener.position = Vector2(view.x - 160, 14)
	opener.visible = not drawer.visible and not menu.visible and view.x >= 300.0
	var width := clampf(view.x * 0.29, 310.0, 368.0)
	menu_tab.visible = view.x >= 300.0 and (not drawer.visible or view.x >= width + 150.0)
	drawer.position = Vector2(maxf(0.0, view.x - width - 10.0), 10)
	drawer.size = Vector2(width, maxf(200, view.y - 20.0))
	get_node("../View").right_inset = width + 16.0 if drawer.visible and view.x >= 640 else 0.0
	get_node("../View/Screen").menu_open = menu.visible
	get_node("../View/Screen").panel_open = drawer.visible or menu.visible

func toggle_menu() -> void:
	_show_panel(null if menu.visible else menu)

func _close_drawer() -> void:
	_show_panel(null)

func toggle_panel() -> void:
	_show_panel(null if drawer.visible else drawer)

func _show_panel(active: Control) -> void:
	if active:
		get_parent().cancel_drag()
	drawer.visible = active == drawer
	if menu.visible != (active == menu):
		menu.visible = active == menu
		if menu.visible:
			menu.open_list()
		get_node("../Exposure").set_menu_open(menu.visible)
		menu_tab.text = "  Zatvori    F1  " if menu.visible else "  Meni    F1  "
	set_process(drawer.visible)
	_layout()
	if drawer.visible:
		_refresh()

func _input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	if event.pressed and not event.echo and event.keycode == KEY_F1:
		toggle_menu()
	elif menu.visible:
		if not menu.handle_key(event):
			return
	elif event.pressed and not event.echo and (event.keycode == KEY_F2 or (drawer.visible and event.keycode == KEY_ESCAPE)):
		toggle_panel()
	else:
		return
	get_viewport().set_input_as_handled()

func group(title: String, expanded := false) -> void:
	var heading := _button(groups, "  " + title, GOLD, 15)
	heading.alignment = HORIZONTAL_ALIGNMENT_LEFT
	heading.custom_minimum_size.y = 35
	var mark := _label(heading, "−" if expanded else "+", GOLD, 19)
	mark.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	mark.offset_left = -30
	mark.offset_right = -6
	current = VBoxContainer.new()
	current.add_theme_constant_override("separation", 4)
	groups.add_child(current)
	current.visible = expanded
	sections[title] = heading
	heading.pressed.connect(_expand.bind(current, mark, heading))

func _expand(body: VBoxContainer, mark: Label, heading: Button) -> void:
	body.visible = not body.visible
	mark.text = "−" if body.visible else "+"
	if body.visible:
		_refresh()
		_scroll_to.call_deferred(heading)

func _scroll_to(heading: Button) -> void:
	await get_tree().process_frame
	if drawer.visible:
		scroll.scroll_vertical = int(heading.position.y)

func _entry(obj: Object, key: String, title: String) -> Dictionary:
	var row := _row(current)
	var name_label := _label(row, title, LABEL, 13)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var e := {"obj": obj, "key": key, "title": title, "initial": obj.get(key), "row": row, "label": name_label}
	entries.append(e)
	return e

func slider(obj: Object, key: String, title: String, lo: float, hi: float, step: float,
		format: String, factor := 1.0) -> void:
	var e := _entry(obj, key, title)
	var value := _button(e.row, "", MINT, 13)
	value.tooltip_text = "Vrati početnu vrednost"
	value.custom_minimum_size.x = 88
	value.pressed.connect(_restore.bind(e))
	var bar := HSlider.new()
	bar.custom_minimum_size.y = 18
	bar.focus_mode = Control.FOCUS_NONE
	bar.scrollable = false
	bar.min_value = lo
	bar.max_value = hi
	bar.step = step
	bar.add_theme_stylebox_override("slider", _box(RAIL, 2, 2))
	bar.add_theme_stylebox_override("grabber_area", _box(GOLD, 2, 2))
	bar.add_theme_stylebox_override("grabber_area_highlight", _box(MINT, 2, 2))
	current.add_child(bar)
	e.merge({"control": bar, "display": value, "format": format, "factor": factor})
	bar.value_changed.connect(_change.bind(e))

func switch(obj: Object, key: String, title: String) -> void:
	var e := _entry(obj, key, title)
	var button := CheckButton.new()
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	e.row.add_child(button)
	e.control = button
	button.toggled.connect(_change.bind(e))

func _change(value: Variant, e: Dictionary) -> void:
	if e.control is HSlider:
		value = float(value) / e.factor
		if e.initial is int:
			value = roundi(value)
	e.obj.set(e.key, value)
	_refresh()

func _restore(e: Dictionary) -> void:
	e.obj.set(e.key, e.initial)
	_refresh()

func restore_defaults() -> void:
	for e in entries:
		e.obj.set(e.key, e.initial)
	_refresh()

func notice(message: String) -> void:
	footer.text = message
	_notice_until = Time.get_ticks_msec() + 2700

func _refresh() -> void:
	for e in entries:
		if not e.row.is_visible_in_tree():
			continue
		var value: Variant = e.obj.get(e.key)
		if e.control is HSlider:
			var number: float = value * e.factor
			e.control.set_value_no_signal(number)
			e.display.text = (e.format % number).replace(".", ",")
		else:
			e.control.set_pressed_no_signal(value)
	if Time.get_ticks_msec() >= _notice_until:
		footer.text = "Klik na broj vraća početnu vrednost."
	_readout()

func _readout() -> void:
	pass

func _process(delta: float) -> void:
	_refresh_in -= delta
	if _refresh_in <= 0.0:
		_refresh_in = 0.10
		_refresh()
