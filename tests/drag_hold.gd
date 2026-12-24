extends SceneTree
## Replay through the actual viewport. A scripted SceneTree never captures
## the desktop. Only emulate the stationary OS pointer inside this process.
var world
var view
var screen
var hud
var centre: Vector2
var checks := 0
var errors := 0
var folder := ""

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		if errors <= 12:
			printerr("FAIL ", label)

func frames(count := 3) -> void:
	for i in count:
		await physics_frame

func button(p: Vector2, down: bool, index := MOUSE_BUTTON_MIDDLE, alt := false, canceled := false) -> void:
	var e := InputEventMouseButton.new()
	e.position = p
	e.button_index = index
	e.pressed = down
	e.alt_pressed = alt
	e.canceled = canceled
	e.button_mask = (1 << (int(index)-1)) if down else 0
	root.push_input(e, true)

func motion(p: Vector2, travel := Vector2.ZERO, mask := 0) -> void:
	var e := InputEventMouseMotion.new()
	e.position = p
	e.relative = travel
	e.screen_relative = travel
	e.button_mask = mask
	root.push_input(e, true)

func tap(key: Key) -> void:
	for down in [true,false]:
		var e := InputEventKey.new()
		e.keycode = key
		e.pressed = down
		root.push_input(e, true)

func grab(pixel: Vector2) -> void:
	motion(pixel)
	button(pixel, true)
	check(screen.dragging and not screen._native, "Grab starts in the field")
	screen._captured = true

func no_hover() -> bool:
	for ring in hud._rings.values():
		if ring.visible:
			return false
	return hud.result.is_empty() and hud.targets.is_empty() and hud._markers.is_empty()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		folder = args[0]
		if DirAccess.dir_exists_absolute(folder) or DirAccess.make_dir_recursive_absolute(folder) != OK:
			quit(2)
			return
	world = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(world)
	current_scene = world
	view = world.view
	screen = view.get_node("Screen")
	hud = world.get_node("Exposure")
	world.get_node("Parameters").guard.scan_rate = 0
	world.get_node("Parameters").observer.track_target = false
	centre = root.get_visible_rect().size * 0.5
	await frames()
	screen._focus(true)
	world.select_slot(3)
	await frames()
	var start: Vector2 = view.unproject_position(world.actor.position + Vector3.UP)
	grab(start)
	motion(centre, Vector2(3, 0))
	await frames()
	check(no_hover(), "No targets over Kain during grab")
	screen._focus(true)
	check(screen.dragging, "Duplicate focus notification")
	tap(KEY_F3)
	var expected: Vector3 = view._anchor(start)
	var movement := Vector2.ZERO
	for i in 120:
		var step := Vector2(1, 0.5) * minf(1.0, centre.y / 360.0)
		motion(centre, step, 0 if i % 2 else MOUSE_BUTTON_MASK_MIDDLE)
		movement += step
		if i % 10 == 0:
			button(centre, false)
			var stopped: Transform3D = view.global_transform
			motion(centre, step)
			check(screen.dragging and screen._captured and stopped == view.global_transform, "Tentative up freezes camera")
			button(centre, true)
			movement += step
		await frames(1)
		check(view.unproject_position(expected).distance_to(start + movement) < 0.1, "Every delta exactly once")
		check(screen.dragging and screen._captured and not screen._armed, "Uninterrupted capture")
		check(no_hover(), "Hidden preview stays hidden")
	check(screen._bridged == 12 and screen._presses == 13 and screen._releases == 12, "Button counts")
	check(screen.show_mouse and hud._mouse_info.contains("Spojeno 12"), "Diagnostic display")
	check(world.selected.size() == 2 and not world.actor.active_order and not world.partner.active_order, "Orders unchanged")
	if not folder.is_empty():
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(folder.path_join("held.png")) == OK, "Held preview")
	await frames(12)
	check(screen.dragging, "No timeout while motionless")
	var stopped: Transform3D = view.global_transform
	button(centre, false)
	motion(centre, Vector2(2, 3))
	screen._reconcile(false, screen._up_at + screen.release_ms)
	await frames()
	check(not screen.dragging and stopped == view.global_transform, "Real release, no drift")
	check(hud._returned.is_equal_approx(start + Vector2(2, 3)) and no_hover(), "Return does not inspect the ground")
	tap(KEY_HOME)
	await interruptions()
	await selection_overlap()
	await hover()
	await window_state()
	await alternate()
	await next_click()
	await input_stream()
	print("Middle hold ",root.size," checks=",checks," failures=",errors)
	quit(int(errors > 0))

func interruptions() -> void:
	var p: Vector2 = view.unproject_position(world.partner.position + Vector3.UP)
	grab(p)
	screen._reconcile(false, 1000)
	screen._reconcile(true, 1099)
	check(screen.dragging and screen._up_at == -1, "Recovered by button state")
	screen._reconcile(false, 1100)
	screen._reconcile(false, 1200)
	check(not screen.dragging, "Missed release recovered by polling")
	grab(p)
	button(centre, false)
	screen._up_at -= screen.release_ms
	button(centre, true)
	check(screen.dragging and screen._last.is_equal_approx(p), "New press on deadline between frames")
	screen._captured = true
	button(centre, false)
	button(centre, true, MOUSE_BUTTON_MIDDLE, true)
	check(screen.dragging and screen._orbiting and screen._last.is_equal_approx(p), "Immediate switch to Alt")
	screen._captured = true
	motion(centre, Vector2(10,10))
	check(absf(view.yaw_deg + 3.2) < 0.01, "Alt survives capture")
	button(centre, false, MOUSE_BUTTON_MIDDLE, false, true)
	check(not screen.dragging, "Canceled gesture")
	tap(KEY_HOME)
	grab(p)
	button(centre, false)
	screen._focus(false)
	check(not screen.dragging and not screen._captured and screen._up_at < 0, "Focus loss while pending")
	screen._focus(true)
	motion(centre, Vector2.ONE, MOUSE_BUTTON_MASK_MIDDLE)
	check(not screen.dragging and not screen.mouse_readout().contains("Bez fokusa"), "No ghost grab")
	grab(p)
	tap(KEY_F1)
	check(not screen.dragging and screen.menu_open, "Menu interrupts")
	tap(KEY_ESCAPE)
	grab(p)
	tap(KEY_HOME)
	check(not screen.dragging, "Home interrupts")
	screen.release_ms = 0
	grab(p)
	button(centre, false)
	check(not screen.dragging, "Zero wait")
	screen.release_ms = 100
	tap(KEY_F3)
	check(not screen.show_mouse, "Diagnostics off")

func selection_overlap() -> void:
	var p: Vector2 = view.unproject_position(world.actor.position + Vector3.UP)
	button(p, true, MOUSE_BUTTON_LEFT)
	motion(p + Vector2(8, 8), Vector2(8, 8), MOUSE_BUTTON_MASK_LEFT)
	check(world._dragging and world.box.visible, "Marquee before grab")
	grab(p)
	button(centre, false, MOUSE_BUTTON_LEFT)
	motion(centre, Vector2.ONE)
	await frames()
	check(not world._dragging and not world.box.visible, "Grab cancels selection box")
	check(screen.dragging and world.selected.size() == 2 and no_hover(), "Selection retained")
	tap(KEY_HOME)

func hover() -> void:
	var p: Vector2 = view.unproject_position(Vector3(7,0,0.9))
	motion(p)
	await frames()
	check(hud.result.size() == 2 and hud._markers.size() == 2, "Card and two previews before grab")
	await photo("before")
	grab(p)
	check(no_hover(), "Hide on press even before physics")
	motion(centre, Vector2(2, 0))
	await frames()
	check(no_hover(), "No card in a live cone")
	await photo("during")
	button(centre, false)
	check(no_hover(), "No hover on tentative up")
	button(centre, true)
	await frames()
	check(screen.dragging and no_hover(), "Rejoined without a flash")
	button(centre, false)
	screen._reconcile(false, screen._up_at + screen.release_ms)
	motion(p.round())
	await frames()
	check(no_hover(), "Warp on release stays quiet")
	motion(p + Vector2(2,0))
	await frames()
	check(hud.result.size() == 2 and hud._markers.size() == 2, "Intentional move restores preview")
	await photo("after")
	button(p, true, MOUSE_BUTTON_MIDDLE, true)
	motion(p + Vector2(3,0))
	await frames()
	check(screen._orbiting and no_hover(), "Alt and visible pointer")
	button(p, false)
	tap(KEY_HOME)

func photo(name: String) -> void:
	if folder.is_empty():
		return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(folder.path_join(name + ".png")) == OK, name)

func hold_key(down: bool, alt := false) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = KEY_G
	e.pressed = down
	e.alt_pressed = alt
	root.push_input(e, true)

func window_state() -> void:
	# Simulate disagreement without capturing or querying the user's mouse.
	var window := {"down": true}
	screen._middle_state = func(): return window.down
	grab(centre)
	var initial: Vector3 = view._anchor(centre)
	var old_count: int = screen._releases
	for i in 29:
		button(centre, false)
		motion(centre, Vector2(1,0))
		await frames(1)
		check(screen.dragging and screen._up_at == -1 and no_hover(), "Held window state wins over event")
		check(view.unproject_position(initial).distance_to(centre + Vector2(i+1,0)) < 0.1, "No one-frame stall")
		button(centre, true)
	check(screen._releases == old_count + 29, "Count received events even if ignored")
	window.down = false
	button(centre, false)
	check(screen._up_at >= 0, "Both sources agree on release")
	var deadline := Time.get_ticks_msec() + 500
	while screen.dragging and Time.get_ticks_msec() < deadline:
		await process_frame
	check(not screen.dragging and no_hover(), "Real release ends without a hover flash")
	screen._middle_state = Callable()
	tap(KEY_HOME)

func alternate() -> void:
	motion(centre)
	hold_key(true)
	check(screen.dragging and screen._key_drag, "G starts independent drag")
	screen._captured = true
	var initial: Vector3 = view._anchor(centre)
	var old_count: int = screen._presses
	for i in 29:
		button(centre, true)
		motion(centre, Vector2(1,0))
		button(centre, false)
		await frames(1)
		check(screen.dragging and screen._up_at == -1 and no_hover(), "G survives button noise")
	check(screen._presses - old_count == 29, "MMB events still observable")
	check(view.unproject_position(initial).distance_to(centre + Vector2(29,0)) < 0.1, "Independent movement")
	hold_key(false)
	check(not screen.dragging and not screen._captured, "G releases immediately")
	hold_key(true, true)
	check(screen._orbiting and screen._key_drag, "Alt G rotates")
	screen._focus(false)
	check(not screen.dragging, "G focus loss")
	screen._focus(true)
	hold_key(false)
	screen.grab_with_g = false
	hold_key(true)
	check(not screen.dragging, "G disabled")
	hold_key(false)
	screen.grab_with_g = true
	tap(KEY_HOME)

func next_click() -> void:
	var p := centre * Vector2(1.19, 1.14)
	var travel := centre * Vector2(0.03, -0.03)
	grab(p)
	button(centre, true, MOUSE_BUTTON_RIGHT)
	button(centre, false, MOUSE_BUTTON_RIGHT)
	await frames()
	check(not world.actor.active_order and screen.dragging, "No order at hidden cursor")
	button(centre, false)
	motion(centre, travel)
	var goal: Vector3 = view._anchor(p + travel)
	world.select_slot(1)
	button(centre, true, MOUSE_BUTTON_RIGHT)
	button(p, false, MOUSE_BUTTON_RIGHT)
	await frames()
	check(not screen.dragging and world.actor.destination.distance_to(goal) < 0.01, "Immediate order uses restored pixel")
	world.actor.stop()
	if not folder.is_empty():
		var portrait: Vector2 = hud._slots[1].get_center()
		grab(p)
		button(centre, false)
		motion(centre, portrait - p)
		button(centre, true, MOUSE_BUTTON_LEFT)
		button(portrait, false, MOUSE_BUTTON_LEFT)
		await frames()
		check(not screen.dragging and world.selected == [world.partner], "Immediate portrait click")

func input_stream() -> void:
	# Exercise Godot's button state too. Viewport.push_input alone does not
	# update Input. None of these events are sent to Windows.
	tap(KEY_HOME)
	var e := InputEventMouseButton.new()
	e.position = centre
	e.button_index = MOUSE_BUTTON_MIDDLE
	e.button_mask = MOUSE_BUTTON_MASK_MIDDLE
	e.pressed = true
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	check(screen.dragging and Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE), "Godot receives middle down")
	screen._captured = true
	var start: Vector3 = view._anchor(centre)
	for i in 12:
		var move := InputEventMouseMotion.new()
		move.position = centre
		move.relative = Vector2(1, 0)
		move.screen_relative = move.relative
		Input.parse_input_event(move)
	Input.flush_buffered_events()
	check(Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE), "Empty motion masks preserve button state")
	check(view.unproject_position(start).distance_to(centre + Vector2(12,0)) < 0.1, "Accumulated motion")
	e = e.duplicate()
	e.pressed = false
	e.button_mask = 0
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	check(not Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE) and screen._up_at >= 0, "Godot receives middle up")
	var deadline := Time.get_ticks_msec() + 500
	while screen.dragging and Time.get_ticks_msec() < deadline:
		await process_frame
	check(not screen.dragging and not screen._captured, "Real clock settles release")
