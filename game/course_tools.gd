extends Node2D
## F3 owns only terrain edits. The same obstacle setters are used by the
## inspector and a drop. World geometry stays unchanged during the preview.
const NAMES := ["Zid", "Stub", "Stena", "Litica"]
const ON := ["wall_on", "column_on", "rock_on"]
const HALF := 31.5
const ACCENT := Color("80edc6")
const INK := Color("11232d")
var ui
var field
var wall
var cover
var view
var tab: Button
var tools: VBoxContainer
var inspector: VBoxContainer
var pages: Array[VBoxContainer] = []
var tabs: Array[Button] = []
var action: Button
var remove: Button
var selected := 0
var placing := false
var _press: PhysicsRayQueryParameters3D
var _start: Vector3
var _press_pixel: Vector2
var _cursor := Vector2(-1,-1)
var _drop: Vector3
var _drag := false
var _down := false
var _released := false
var _release_point: Vector3
var _release_dir: Vector3
var _inside := false
var _offset: Vector3
var _origin: Vector3

func build(panel) -> void:
	ui = panel
	field = ui.get_parent()
	wall = ui.wall
	cover = ui.cover
	view = ui.camera
	tab = ui._button(ui, "  Poligon    F3  ", ACCENT, 15)
	tab.custom_minimum_size = Vector2(128,38)
	tab.pressed.connect(ui.toggle_course)
	tools = VBoxContainer.new()
	var layout_node: Control = ui.scroll.get_parent()
	layout_node.add_child(tools)
	layout_node.move_child(tools, ui.scroll.get_index())
	tools.add_theme_constant_override("separation", 7)
	var row: HBoxContainer = ui._row(tools)
	for i in NAMES.size():
		var button: Button = ui._button(row, NAMES[i], ui.LABEL, 14)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 34
		button.pressed.connect(choose.bind(i))
		tabs.append(button)
	var actions: HBoxContainer = ui._row(tools)
	action = ui._button(actions, "", ACCENT, 14)
	action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action.pressed.connect(_toggle_placement)
	remove = ui._button(actions, " Ukloni   Del ", Color("ffa88a"), 14)
	remove.pressed.connect(remove_selected)
	tools.add_child(HSeparator.new())
	inspector = VBoxContainer.new()
	ui.groups.get_parent().add_child(inspector)
	var start: int = ui.entries.size()
	_controls()
	for i in range(start, ui.entries.size()):
		ui.entries[i].terrain = true
	ui.screen.drag_started.connect(cancel)
	get_window().focus_exited.connect(cancel)
	get_window().size_changed.connect(cancel)
	set_active(false)

func _page() -> void:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 5)
	pages.append(page)
	inspector.add_child(page)
	ui.current = page

func _controls() -> void:
	_page()
	ui.wall_controls()
	ui.current.add_child(HSeparator.new())
	ui._label(ui.current, "Prolaz", ui.GOLD, 16)
	ui.passage_controls()
	_page()
	ui.column_controls()
	_page()
	ui.rock_controls()
	_page()
	ui.ledge_controls()
	ui._label(ui.current, "Ivica se pomera po osi X.", ui.MUTED, 13)

func layout() -> void:
	var width := get_viewport_rect().size.x
	tab.visible = not ui.menu.visible and not ui.drawer.visible and width >= 476
	tab.position = Vector2(width - 298,14)
	if width < 650:
		ui.passage_button.visible = false

func set_active(active: bool) -> void:
	cancel()
	field.editing = active
	visible = active
	_cursor = Vector2(-1,-1)
	tools.visible = active
	inspector.visible = active
	ui.groups.visible = not active
	ui.heading_label.text = "Poligon" if active else "Parametri"
	ui.close_button.text = " F3   × " if active else " F2   × "
	ui.reset_button.text = "Vrati početni poligon" if active else "Vrati početne vrednosti"
	ui._notice_until = 0
	ui.scroll.scroll_vertical = 0
	set_process_input(active)
	set_process_unhandled_input(active)
	set_physics_process(active)
	set_process(active)
	if active:
		field.get_node("Exposure")._begin_pan()
		choose(selected)
		queue_redraw()

func _present() -> bool:
	match selected:
		0: return wall.visible
		1: return cover.column_on
		2: return cover.rock_on
		_: return ui.ledge.height > 0

func _centre() -> Vector3:
	match selected:
		0: return Vector3(wall.wall_x,0,wall.wall_z)
		1: return Vector3(cover.column_x,0,cover.column_z)
		2: return Vector3(cover.rock_x,0,cover.rock_z)
		_: return Vector3(ui.ledge.edge,0,0)

func choose(index: int) -> void:
	cancel()
	selected = index
	for i in pages.size():
		pages[i].visible = i == selected
		var active := i == selected
		tabs[i].add_theme_color_override("font_color", INK if active else ui.LABEL)
		tabs[i].add_theme_color_override("font_hover_color", INK if active else Color.WHITE)
		tabs[i].add_theme_stylebox_override("normal", ui._box(ACCENT if active else ui.CARD,6,6))
		tabs[i].add_theme_stylebox_override("hover", ui._box(ACCENT if active else ui.RAIL,6,6))
	ui.scroll.scroll_vertical = 0
	ui._notice_until = 0
	ui._refresh()
	queue_redraw()

func readout() -> void:
	var exists := _present()
	action.text = "Otkaži    Esc" if placing else ("Premesti na klik" if exists else "Postavi na mapu")
	remove.disabled = not exists
	if busy() and _inside:
		ui.status.text = ("%s     ·     X %.2f     Z %.2f" % [NAMES[selected], _drop.x, _drop.z]).replace(".",",")
	else:
		ui.status.text = "Klikni na tlo za položaj." if placing else "Izaberi prepreku ili je prevuci na mapi."
	if Time.get_ticks_msec() >= ui._notice_until:
		ui.footer.text = "Desni klik ili Esc otkazuje pomeranje." if busy() else "Desni klik šalje izabrane likove."

func _toggle_placement() -> void:
	var begin := not placing
	cancel()
	placing = begin
	ui._refresh()

func remove_selected() -> void:
	cancel()
	if selected == 3:
		ui.ledge.height = 0
	else:
		var obj = wall if selected == 0 else cover
		obj.set(ON[selected], false)
	ui._refresh()

func restore() -> void:
	cancel()
	for key in ON:
		var obj = wall if key == "wall_on" else cover
		obj.set(key, false)
	ui.ledge.height = 0
	wall.passage_open = false
	wall.span_map = false
	for e in ui.entries:
		if e.has("terrain") and e.key not in ON:
			e.obj.set(e.key,e.initial)
	for e in ui.entries:
		if e.key in ON:
			e.obj.set(e.key,e.initial)
	if not wall.visible or not cover.column_on or not cover.rock_on:
		ui.notice("Pomeri lika sa početnog mesta prepreke.")

func busy() -> bool:
	return placing or _drag or _down or _press != null

func cancel() -> void:
	placing = false
	_press = null
	_drag = false
	_down = false
	_released = false
	_inside = false
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if ui.screen.dragging or not event is InputEventMouseButton:
		return
	if event.button_index == MOUSE_BUTTON_RIGHT and busy():
		if event.pressed:
			cancel()
		get_viewport().set_input_as_handled()
	elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed and not event.canceled:
		_cursor = event.position
		_press_pixel = _cursor
		_start = view._anchor(_cursor)
		_down = true
		_inside = true
		_released = false
		if not placing:
			_press = view.ray_at(_cursor, 1 | 4)
		get_viewport().set_input_as_handled()

func _input(event: InputEvent) -> void:
	if ui.screen.dragging:
		return
	if _released:
		return
	if event is InputEventMouseMotion:
		_cursor = event.position
		if _down:
			get_viewport().set_input_as_handled()
	elif _down and event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			_cursor = event.position
			_release_point = view._anchor(_cursor)
			_release_dir = view.project_ray_normal(_cursor)
			_released = true
			if event.canceled:
				cancel()
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			cancel()
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			return
		get_viewport().set_input_as_handled()

func _pick() -> int:
	var hit: Dictionary = field.get_world_3d().direct_space_state.intersect_ray(_press)
	if hit.is_empty():
		return -1
	if hit.collider == wall:
		return 0
	if hit.collider == cover.get_node("Column"):
		return 1
	if hit.collider == cover.get_node("Boulder"):
		return 2
	if hit.collider == ui.ledge and selected == 3:
		return 3
	return -1

func _over_field() -> bool:
	if not get_viewport_rect().has_point(_cursor):
		return false
	if ui.drawer.get_global_rect().has_point(_cursor):
		return false
	return not ui.menu_tab.visible or not ui.menu_tab.get_global_rect().has_point(_cursor)

func _physics_process(_dt: float) -> void:
	if ui.screen.dragging:
		return
	if _press:
		var index := _pick()
		if index < 0:
			cancel()
			return
		var released := _released
		choose(index)
		_down = true
		_drag = true
		_released = released
		_origin = _centre()
		var foot := _origin
		if selected != 3:
			foot.y = field.ground_height(foot.x)
		_offset = view._anchor(view.unproject_position(foot)) - _start
	if not (placing or _drag):
		return
	_inside = _over_field()
	if _inside:
		_drop = _release_point if _released else view._anchor(_cursor)
		if _drag:
			_drop += _offset
		_drop.y = 0
		if selected == 3:
			_drop.x = clampf(_drop.x, 1, 14.5)
		else:
			# Intersect the shifted ray with the plateau before the base.
			var direction: Vector3 = _release_dir if _released else view.project_ray_normal(_cursor)
			var top := _drop + direction * (float(ui.ledge.height) / direction.y)
			if field.ground_height(top.x) > 0:
				_drop = top
			elif field.ground_height(_drop.x) > 0:
				_inside = false
			_inside = _inside and maxf(absf(_drop.x),absf(_drop.z)) <= HALF
	if not _released:
		return
	if _inside and (placing or (_cursor.distance_to(_press_pixel) >= 4 and _origin.distance_squared_to(_drop) > 0.0001)):
		_apply()
	elif not _inside:
		ui.notice("Pusti iznad poligona.")
	cancel()
	ui._refresh()

func _apply() -> void:
	match selected:
		0:
			wall.place(_drop)
		1,2:
			cover.place(selected-1,_drop)
		3:
			if ui.ledge.height == 0:
				if not ui.ledge.safe_edge(_drop.x,field.actor.footprint_radius):
					return
				ui.ledge.edge = _drop.x
				ui.ledge.height = 1.5
			else:
				ui.ledge.edge = _drop.x

func _process(_dt: float) -> void:
	queue_redraw()

func _outline(points: PackedVector3Array, color: Color) -> void:
	var path := PackedVector2Array()
	for p in points:
		path.append(view.unproject_position(p))
	draw_polyline(path, INK, 4.5, true)
	draw_polyline(path, color, 2, true)

func _draw_at(p: Vector3, color: Color) -> void:
	if selected == 3:
		_outline(PackedVector3Array([Vector3(p.x,0,-32),Vector3(p.x,0,32)]),color)
		return
	if selected == 0:
		var ends: Vector2 = wall.extents_at(p)
		var pieces := [ends]
		if wall.passage_open:
			pieces = [Vector2(ends.x, -wall.passage_width/2),Vector2(wall.passage_width/2,ends.y)]
		var w: float = wall.width_m * 0.5
		for segment: Vector2 in pieces:
			var points := PackedVector3Array()
			for corner in [Vector3(-w,0,segment.x),Vector3(w,0,segment.x),Vector3(w,0,segment.y),Vector3(-w,0,segment.y),Vector3(-w,0,segment.x)]:
				points.append(p+wall.basis*corner)
			_outline(points,color)
	else:
		var points := PackedVector3Array()
		for v in cover.footprint(selected-1):
			points.append(p+v)
		_outline(points,color)
	var centre: Vector2 = view.unproject_position(p)
	draw_circle(centre,6,INK,true,-1,true)
	draw_circle(centre,4,color,false,2,true)
	draw_circle(centre,1.5,color,true,-1,true)

func _draw() -> void:
	if ui.screen.dragging:
		return
	if _present():
		var foot := _centre()
		foot.y = field.ground_height(foot.x)
		_draw_at(foot,ui.GOLD if busy() else ACCENT)
	if (_drag or placing) and _inside:
		_draw_at(_drop,ACCENT)
