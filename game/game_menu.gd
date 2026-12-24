extends Control
## A live dropdown. The full-size Control catches mouse events outside the
## card too. The parent owns transitions to and from the parameter drawer.
@onready var ui = get_parent()
@onready var screen = $"../../View/Screen"
var panel := PanelContainer.new()
var actions := VBoxContainer.new()
var confirm := VBoxContainer.new()
var settings: Button
var home: Button
var display: Button
var cursor: Button
var leave: Button
var cancel: Button
var exit_game: Button

func _ready() -> void:
	hide()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_force_pass_scroll_events = false
	add_child(panel)
	panel.position = Vector2(14, 60)
	panel.custom_minimum_size.x = 262
	panel.mouse_force_pass_scroll_events = false
	var frame: StyleBoxFlat = ui._box(ui.INK, 10, 12)
	frame.border_color = ui.RAIL
	frame.set_border_width_all(1)
	panel.add_theme_stylebox_override("panel", frame)
	panel.add_child(actions)
	panel.add_child(confirm)
	actions.add_theme_constant_override("separation", 4)
	confirm.add_theme_constant_override("separation", 10)
	var header: HBoxContainer = ui._row(actions)
	ui._label(header, "Bliss", ui.GOLD, 19).size_flags_horizontal = SIZE_EXPAND_FILL
	ui._label(header, "Igra je u toku", ui.MUTED, 12)
	settings = _item("Parametri", "F2", ui.toggle_panel)
	home = _item("Vrati kameru", "Home", _home)
	display = _item("", "F11", _display)
	cursor = _item("", "F10", _cursor)
	actions.add_child(HSeparator.new())
	leave = _item("Izađi iz igre", "", _ask)
	leave.add_theme_color_override("font_color", ui.GOLD)
	ui._label(confirm, "Izaći iz igre?", ui.GOLD, 18)
	ui._label(confirm, "Izmene parametara važe samo\ndok traje ova proba.", ui.LABEL)
	var row: HBoxContainer = ui._row(confirm)
	cancel = ui._button(row, "Otkaži", ui.LABEL)
	exit_game = ui._button(row, "Izađi", ui.GOLD)
	for b in [cancel, exit_game]:
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 36
	var ring: StyleBoxFlat = ui._box(Color.TRANSPARENT)
	ring.border_color = ui.GOLD
	ring.set_border_width_all(1)
	for b in [settings, home, display, cursor, leave, cancel, exit_game]:
		b.focus_mode = FOCUS_ALL
		b.add_theme_stylebox_override("focus", ring)
	cancel.pressed.connect(open_list)
	exit_game.pressed.connect(_quit)

func _item(title: String, shortcut: String, action: Callable) -> Button:
	var b: Button = ui._button(actions, title, ui.LABEL)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size.y = 32
	b.pressed.connect(action)
	if not shortcut.is_empty():
		var hint: Label = ui._label(b, shortcut, ui.MUTED, 12)
		hint.set_anchors_and_offsets_preset(PRESET_CENTER_RIGHT)
		hint.offset_right = -10
		hint.offset_left = -58
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return b

func open_list() -> void:
	display.text = "Pređi u prozor" if screen.fullscreen else "Ceo ekran"
	cursor.text = "Oslobodi kursor" if screen.confine else "Zadrži kursor"
	confirm.hide()
	actions.show()
	panel.reset_size()
	settings.grab_focus()

func _ask() -> void:
	actions.hide()
	confirm.show()
	panel.reset_size()
	cancel.grab_focus()

func _quit() -> void:
	if is_visible_in_tree() and confirm.visible:
		get_tree().quit()

func _home() -> void:
	ui.toggle_menu()
	screen.get_parent().return_home()

func _display() -> void:
	ui.toggle_menu()
	screen.fullscreen = not screen.fullscreen

func _cursor() -> void:
	ui.toggle_menu()
	screen.confine = not screen.confine

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		accept_event()
		ui.toggle_menu()

func handle_key(event: InputEventKey) -> bool:
	# Leave focus traversal and activation to Godot. The confirm view
	# starts on Cancel so Enter cannot accidentally quit the game.
	if event.keycode in [KEY_TAB, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_ENTER, KEY_KP_ENTER]:
		return false
	if event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if confirm.visible:
				open_list()
			else:
				ui.toggle_menu()
		elif not confirm.visible:
			match event.keycode:
				KEY_F2: ui.toggle_panel()
				KEY_HOME: _home()
				KEY_F11: _display()
				KEY_F10: _cursor()
	return true
