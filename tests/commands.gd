extends "course.gd"
## Replay actual GUI and field events through the viewport, including same-tick orders.
var grid
var party
var actor
var point: Vector2

func keyboard(code: Key, down: bool, alt := false, physical := KEY_NONE) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = physical
	event.alt_pressed = alt
	event.pressed = down
	root.push_input(event, true)

func ground(pixel: Vector2, index := MOUSE_BUTTON_LEFT, append := false) -> void:
	move(pixel)
	var e := InputEventMouseButton.new()
	e.position = pixel
	e.button_index = index
	e.shift_pressed = append
	e.pressed = true
	root.push_input(e, true)
	e.pressed = false
	root.push_input(e, true)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		folder = args[0]
		if DirAccess.dir_exists_absolute(folder) or DirAccess.make_dir_recursive_absolute(folder) != OK:
			quit(2)
			return
	else:
		root.size = Vector2i(1280,720)
	field = load("res://course.tscn").instantiate()
	root.add_child(field)
	current_scene = field
	ui = field.get_node("Parameters")
	hud = field.get_node("Exposure")
	camera = field.view
	actor = field.actor
	screen = ui.screen
	grid = ui.commands
	await ticks(6)
	screen._focus(true)
	point = camera.unproject_position(Vector3(3,0,-2))
	check(grid.visible and grid.buttons.size() == 12, "4 x 3")
	check(grid.get_global_rect().end == Vector2(root.size) - Vector2(14,14)
		or grid.position.y + grid.size.y <= root.size.y - 54, "Corner or above portraits")
	for cell in grid.buttons.values():
		check(grid.get_global_rect().encloses(cell.get_global_rect()), "Cell bounds")
		for rect in hud._slots:
			check(not rect.intersects(cell.get_global_rect()), "Portrait overlap")
	await photo("commands")
	for k in grid.FUTURE:
		var b: Button = grid.buttons[k]
		check(b.disabled, "Reserved cell")
		await push(b)
		key(k)
		await ticks()
		check(field.selected == [actor] and actor.active_order == 0 and grid.reserved == k, "Reservation never orders")
	check(not screen._held.has(KEY_Q) and not screen._held.has(KEY_E), "Q / E free")
	keyboard(KEY_Q, true, true)
	check(screen._held.has(KEY_Q), "Alt + Q")
	keyboard(KEY_Q, false)
	check(not screen._held.has(KEY_Q), "Alt released first")
	await protect()
	await orders()
	await settings()
	print("Commands ", root.size, " checks=", checks, " failures=", errors)
	quit(int(errors > 0))

func protect() -> void:
	var cell: Vector2 = grid.buttons[KEY_D].get_global_rect().get_center()
	var zoom: float = camera.zoom
	for pos in [cell, grid.position + Vector2(2,2), grid.buttons[KEY_A].get_global_rect().get_center()]:
		ground(pos, MOUSE_BUTTON_RIGHT)
		ground(pos, MOUSE_BUTTON_WHEEL_UP)
		ground(pos, MOUSE_BUTTON_MIDDLE)
		await ticks()
		check(camera.zoom == zoom and not screen.dragging and not actor.active_order and hud.result.is_empty(),
			"No world input through GUI")
	move(point)
	button(point,true)
	move(cell)
	button(cell,false)
	await ticks()
	check(not field._dragging and not field.choosing_destination and field.selected == [actor], "Release over cell")
	move(point)
	button(point,true,MOUSE_BUTTON_MIDDLE)
	move(cell)
	check(screen.dragging, "Drag over commands")
	button(cell,false,MOUSE_BUTTON_MIDDLE)
	await ticks()
	check(not screen.dragging and not field.choosing_destination, "Camera owns matching release")
	camera.return_home()
	await ticks()
	point = camera.unproject_position(Vector3(3,0,-2))

func orders() -> void:
	await push(grid.buttons[KEY_D])
	check(field.choosing_destination, "Arm move")
	move(point)
	await ticks()
	check(grid.hint.visible and hud.commands_rect.encloses(grid.hint.get_global_rect()), "Allow room for aim hint")
	await photo("target")
	ground(point)
	key(KEY_D)
	ground(camera.unproject_position(Vector3(4,0,-2)), MOUSE_BUTTON_LEFT, true)
	await ticks()
	check(actor.active_order > 0 and actor.pending_count() == 1 and not actor.sprinting, "Shift move")
	for cancel in [KEY_ESCAPE, KEY_C, KEY_NONE]:
		var lock: bool = screen.confine
		key(KEY_D)
		if cancel == KEY_NONE:
			ground(point, MOUSE_BUTTON_RIGHT)
		else:
			key(cancel)
		await ticks()
		check(not field.choosing_destination and actor.pending_count() == 1 and screen.confine == lock, "Cancel aim only")
	await push(grid.buttons[KEY_C])
	check(not actor.active_order and not actor.pending_count(), "Cancel all orders")
	ground(point, MOUSE_BUTTON_RIGHT)
	key(KEY_C)
	await ticks()
	check(not actor.active_order, "C stops in same tick")
	key(KEY_3)
	ground(point, MOUSE_BUTTON_RIGHT)
	key(KEY_X)
	await ticks()
	party = field.partner
	check(actor.holding and party.holding and not actor.active_order and not party.active_order, "Hold both")
	key(KEY_1)
	ground(point, MOUSE_BUTTON_RIGHT)
	await ticks()
	check(not actor.holding and party.holding and actor.active_order > 0, "Explicit move releases only selected")
	await push(grid.buttons[KEY_S])
	check(not actor.active_order, "Stop button")
	await push(grid.buttons[KEY_X])
	check(actor.holding, "Hold button")
	await push(grid.buttons[KEY_Z])
	key(KEY_3)
	await ticks(5)
	check(actor.sneaking and not party.sneaking and grid.highlighted[KEY_Z], "Mixed posture")
	key(KEY_Z)
	await ticks()
	check(not actor.sneaking and not party.sneaking, "Toggle both")
	key(KEY_SPACE)
	key(KEY_S)
	await ticks()
	check(actor.sneaking and party.sneaking and not party.holding and not actor.holding, "Legacy keys")
	ground(point)
	key(KEY_D)
	await ticks()
	check(field.selected.is_empty() and not field.choosing_destination, "Deselect")
	await push(grid.buttons[KEY_V])
	check(not ui.observer.cone_visible, "Cone without selection")
	key(KEY_V)
	check(ui.observer.cone_visible, "V")
	key(KEY_1)
	keyboard(KEY_NONE, true, false, KEY_D)
	ground(point)
	await ticks()
	check(field.selected == [actor] and actor.active_order > 0, "Select, physical D, click in one tick")
	key(KEY_S)

func settings() -> void:
	for k in [KEY_F1,KEY_F2,KEY_F3]:
		key(KEY_D)
		key(k)
		await ticks()
		check(not field.choosing_destination and not grid.visible, "Opening panel cancels")
		key(k)
		await ticks()
		check(grid.visible, "Restore panel")
	key(KEY_F2)
	ui.sections["Komande"].pressed.emit()
	ui.sections["Svetlo"].pressed.emit()
	await ticks()
	var controls := {}
	for e in ui.entries:
		controls[e.key] = e.control
	var revision: int = field.navigation.revision
	check(field.graybox and controls.graybox.button_pressed and
		ui.wall.masonry.material_override.get_shader_parameter("graybox") and
		not field.get_node("Cover/Column/Stone").material_override.vertex_color_use_as_albedo, "Graybox default")
	controls.graybox.button_pressed = false
	check(not field.graybox and field.navigation.revision == revision, "Material only")
	check(field.get_node("Cover/Column/Stone").material_override.vertex_color_use_as_albedo, "Column original")
	check(not ui.wall.second_mesh.material_override.get_shader_parameter("graybox"), "Second wall original")
	controls.enabled.button_pressed = false
	controls.cell_size.value = 40
	key(KEY_F2)
	check(not grid.visible and not hud.commands_rect.has_area(), "Hide grid")
	key(KEY_F2)
	await ticks()
	controls.enabled.button_pressed = true
	key(KEY_F2)
	check(grid.visible and grid.buttons[KEY_A].size.x <= 40, "Resize")
	key(KEY_F2)
	ui.restore_defaults()
	key(KEY_F2)
	check(grid.enabled and grid.cell_size == 54 and grid.visible, "Reset commands")
	check(field.graybox and ui.wall.masonry.material_override.get_shader_parameter("graybox") and
		ui.ledge.stone.material_override.get_shader_parameter("graybox") and
		not field.get_node("Cover/Boulder/Stone").material_override.vertex_color_use_as_albedo, "Reset materials")
