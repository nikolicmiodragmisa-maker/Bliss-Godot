extends SceneTree
## Window-level events against the exported main scene. The last click must
## terminate this process before the watchdog at the end of the test.
var world
var ui
var menu
var screen
var view
var folder: String
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)

func key(code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	root.push_input(e, true)
	e.pressed = false
	root.push_input(e, true)

func move_pixel(p: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = p
	root.push_input(e, true)

func mouse(p: Vector2, button: MouseButton, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.position = p
	e.pressed = down
	e.button_index = button
	e.button_mask = 1 << (int(button) - 1) if down else 0
	root.push_input(e, true)

func click(p: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	move_pixel(p)
	mouse(p, button, true)
	mouse(p, button, false)

func press(b: Button) -> void:
	check(b.is_visible_in_tree() and root.get_visible_rect().encloses(b.get_global_rect()), b.text)
	click(b.get_global_rect().get_center())

func settle() -> void:
	for i in 6:
		await RenderingServer.frame_post_draw

func photo(label: String) -> void:
	await settle()
	var image := root.get_texture().get_image()
	check(image.save_png(folder.path_join(label + ".png")) == OK, label)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DirAccess.dir_exists_absolute(args[0]) or DirAccess.make_dir_recursive_absolute(args[0]) != OK:
		quit(2)
		return
	folder = args[0]
	world = load("res://wall.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	view = world.view
	ui = world.get_node("Parameters")
	menu = ui.menu
	screen = view.get_node("Screen")
	screen._focus(true)
	var hud = world.get_node("Exposure")
	var guard = world.get_node("Sentry")
	var size := root.get_visible_rect().size
	var centre := size * 0.5
	var camera_home: Vector3 = view.position
	await photo("field")
	check(not screen._native and not menu.visible and ui.opener.visible, "Open field")
	check(not ui.menu_tab.get_global_rect().intersects(ui.opener.get_global_rect()), "Clear of F2")
	press(ui.menu_tab)
	await photo("menu")
	check(menu.visible and menu.actions.visible and not menu.confirm.visible and screen.panel_open, "Open by click")
	var panel_width: float = menu.panel.size.x
	check(root.get_visible_rect().encloses(menu.panel.get_global_rect()), "List inside window")
	check(menu.panel.get_global_rect().end.y <= hud._slots[0].position.y, "Clear of party bar")
	check(not ui.drawer.visible and not ui.opener.visible and view.right_inset == 0, "No camera offset")
	check(not paused and not hud.is_processing_input(), "Live game, no party hit testing")
	move_pixel(Vector2(size.x - 1, 4))
	await settle()
	check(not screen._armed and camera_home.is_equal_approx(view.position), "No edge panning")
	key(KEY_SPACE)
	key(KEY_2)
	key(KEY_V)
	click(centre, MOUSE_BUTTON_WHEEL_UP)
	click(menu.settings.get_global_rect().get_center(), MOUSE_BUTTON_RIGHT)
	await settle()
	check(not world.actor.sneaking and not world.partner_on and guard.cone_visible, "Gameplay keys blocked")
	check(not world.actor.active_order and view.zoom == 1.0 and menu.visible, "Mouse does not reach the ground")
	press(menu.leave)
	await photo("confirm")
	check(menu.confirm.visible and not menu.actions.visible and menu.cancel.has_focus(), "Cancel by default")
	check(menu.panel.size.x == panel_width and root.get_visible_rect().encloses(menu.panel.get_global_rect()), "Stable confirmation width")
	key(KEY_ENTER)
	await settle()
	check(menu.actions.visible and menu.visible and not menu.confirm.visible, "Enter cancels by default")
	press(menu.leave)
	await settle()
	key(KEY_ESCAPE)
	await settle()
	check(menu.actions.visible and menu.visible and screen.confine, "Esc returns to list")
	press(menu.leave)
	await settle()
	press(menu.cancel)
	await settle()
	check(menu.visible and menu.actions.visible and not menu.confirm.visible, "Cancel by click")
	key(KEY_ESCAPE)
	check(not menu.visible and not screen.panel_open and screen.confine, "Esc closes menu first")
	key(KEY_ESCAPE)
	check(not screen.confine, "Esc releases pointer")
	key(KEY_F10)
	for mode in ["F2","cancel","over button"]:
		move_pixel(centre)
		mouse(centre, MOUSE_BUTTON_LEFT, true)
		move_pixel(centre + Vector2(90, 50))
		check(world._dragging and world.box.visible, "Begin marquee " + mode)
		if mode == "F2":
			key(KEY_F2)
			mouse(centre, MOUSE_BUTTON_LEFT, false)
			key(KEY_F2)
		elif mode == "cancel":
			var release := InputEventMouseButton.new()
			release.button_index = MOUSE_BUTTON_LEFT
			release.canceled = true
			release.position = centre
			root.push_input(release, true)
		else:
			var pos: Vector2 = ui.opener.get_global_rect().get_center()
			move_pixel(pos)
			mouse(pos, MOUSE_BUTTON_LEFT, false)
		await settle()
		check(not world._dragging and not world.box.visible and world.actor in world.selected, "Abort marquee " + mode)
	move_pixel(centre)
	mouse(centre, MOUSE_BUTTON_LEFT, true)
	move_pixel(centre + Vector2(90, 50))
	check(world._dragging and world.box.visible, "Marquee active")
	key(KEY_F1)
	mouse(centre, MOUSE_BUTTON_LEFT, false)
	await settle()
	check(menu.visible and not world._dragging and not world.box.visible, "F1 clears marquee")
	click(hud._slots[1].get_center())
	await settle()
	check(not menu.visible and not world.partner_on and hud.is_processing_input(), "Outside closes without changing party")
	key(KEY_F1)
	await settle()
	click(centre, MOUSE_BUTTON_RIGHT)
	await settle()
	check(not menu.visible and not world.actor.active_order, "Outside right click consumed")
	key(KEY_F1)
	await settle()
	press(menu.settings)
	await settle()
	check(ui.drawer.visible and not menu.visible and screen.panel_open, "Open parameters")
	key(KEY_F1)
	await settle()
	check(not ui.drawer.visible and menu.visible and screen.panel_open and view.right_inset == 0, "Switch back")
	key(KEY_F2)
	check(ui.drawer.visible and not menu.visible, "F2 switches to drawer")
	key(KEY_ESCAPE)
	view.zoom = 1.3
	view.pan(Vector3(4, 0, -2))
	press(ui.menu_tab)
	await settle()
	press(menu.home)
	check(not menu.visible and view.zoom == 1.0 and view.position.is_equal_approx(camera_home), "Home from menu")
	key(KEY_F1)
	await settle()
	press(menu.cursor)
	check(not menu.visible and not screen.confine, "Release through menu")
	key(KEY_F1)
	await settle()
	check(menu.cursor.text == "Zadrži kursor", "Updated mouse label")
	key(KEY_F10)
	check(screen.confine and not menu.visible, "F10 through menu")
	var full: bool = screen.fullscreen
	key(KEY_F1)
	await settle()
	press(menu.display)
	check(not menu.visible and screen.fullscreen != full, "Display through menu")
	key(KEY_F1)
	key(KEY_F11)
	check(not menu.visible and screen.fullscreen == full, "F11 through menu")
	click(centre, MOUSE_BUTTON_RIGHT)
	key(KEY_F1)
	await settle()
	check(world._last_move == 0, "Break click pair")
	press(ui.menu_tab)
	await settle()
	check(not menu.visible and not screen.panel_open, "Close by tab")
	key(KEY_S)
	key(KEY_SPACE)
	await settle()
	check(world.actor.sneaking, "Input restored")
	key(KEY_F1)
	await settle()
	press(menu.leave)
	await settle()
	check(menu.confirm.visible and root.get_visible_rect().encloses(menu.exit_game.get_global_rect()), "Exit reachable")
	print("Menu ", size, " checks=", checks, " failures=", failures)
	if failures:
		quit(1)
		return
	print("Confirming exit")
	click(menu.exit_game.get_global_rect().get_center())
	await settle()
	printerr("FAIL quit was ignored")
	quit(3)
