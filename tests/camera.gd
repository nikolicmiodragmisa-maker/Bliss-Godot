extends SceneTree
## Send Godot input events to the window without seizing the desktop.
var world
var view
var screen
var panel
var checks := 0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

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

func motion(point: Vector2, mask := 0) -> void:
	var e := InputEventMouseMotion.new()
	e.position = point
	e.button_mask = mask
	root.push_input(e, true)

func click(point: Vector2, button: MouseButton) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.position = point
	e.pressed = true
	root.push_input(e, true)
	e.pressed = false
	root.push_input(e, true)

func travel(point: Vector2, rate := 60) -> Vector3:
	screen.cancel_pan()
	var start: Vector3 = view.position
	motion(point)
	for i in rate:
		screen._process(1.0 / rate)
	return view.position - start

func _run() -> void:
	world = load("res://wall.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	await physics_frame
	view = world.view
	screen = view.get_node("Screen")
	panel = world.get_node("Parameters")
	screen.set_process(false)
	screen._focus(true)
	var size: Vector2 = root.get_visible_rect().size
	var centre := size * 0.5
	var right := Vector2(size.x - 1, centre.y)
	var home: Vector3 = view.position
	check(not screen._native and not screen._armed, "No window grab on test startup")
	check(screen.confine and screen.edge_scroll and view.limit_to_ground, "Default controls")
	check(travel(centre).is_zero_approx(), "Centre")
	check(travel(Vector2(size.x - 13, centre.y)).is_zero_approx(), "Outside band")
	screen.edge_pixels = 18
	var easing := travel(Vector2(size.x - 13, centre.y))
	check(easing.x > 11.2 and easing.x < 11.4, "Widen band and accelerate")
	motion(centre)
	screen._process(1.0/60)
	check(screen._velocity.length() > 0.0 and screen._velocity.length() < 1.0, "Brake")
	for i in 10:
		screen._process(1.0/60)
	check(screen._velocity.is_zero_approx(), "Brake complete")
	key(KEY_HOME)
	check(view.position.is_equal_approx(home) and not screen._armed, "Reset")
	motion(right)
	click(right, MOUSE_BUTTON_RIGHT)
	check(screen._armed, "Right click at edge keeps panning")
	key(KEY_S)
	screen.ramp_up = 0.0
	screen.ramp_down = 0.0
	for hz in [60, 120]:
		for x in [-1, 0, 1]:
			for y in [-1, 0, 1]:
				var point := centre + (centre - Vector2.ONE) * Vector2(x, y)
				var delta := travel(point, hz)
				var expected := Vector3(x, 0, y).normalized() * 12
				check(delta.distance_to(expected) < 0.001, "Direction %s at %d, got %s" % [expected, hz, delta])
				key(KEY_HOME)
	view.zoom = 2.0
	check(absf(travel(right).x - 6.0) < 0.001, "Zoom speed")
	screen.scale_with_zoom = false
	check(absf(travel(right).x - 12.0) < 0.001, "Fixed speed")
	key(KEY_HOME)
	screen.edge_scroll = false
	check(travel(right).is_zero_approx(), "Disabled")
	screen.edge_scroll = true
	key(KEY_F2)
	check(screen.panel_open and travel(right).is_zero_approx(), "Drawer blocks edges")
	key(KEY_ESCAPE)
	check(not screen.panel_open and screen.confine, "Esc closes drawer first")
	key(KEY_ESCAPE)
	check(not screen.confine, "Esc releases mouse")
	key(KEY_F10)
	check(screen.confine, "Confine again")
	var full: bool = screen.fullscreen
	key(KEY_F11)
	check(screen.fullscreen != full, "Fullscreen toggle")
	key(KEY_F11)
	check(screen.fullscreen == full, "Restore display")
	motion(right)
	screen._focus(false)
	check(not screen._armed and travel(right).is_zero_approx(), "Focus loss")
	screen._focus(true)
	screen._process(0.1)
	check(view.position.is_equal_approx(home), "No motion after refocus")
	motion(right, MOUSE_BUTTON_MASK_LEFT)
	check(not screen._armed, "Selection drag")
	motion(right, MOUSE_BUTTON_MASK_MIDDLE)
	check(not screen._armed, "Pan drag")
	motion(right)
	root.mouse_exited.emit()
	check(not screen._armed, "Mouse leaves")
	view.pan(Vector3(90, 0, -90))
	var limit: Vector3 = view._anchor(centre)
	check(limit.distance_to(Vector3(32, 0, -32)) < 0.002, "Map centre clamped")
	view.limit_to_ground = false
	view.pan(Vector3(90, 0, -90))
	check(view._anchor(centre).x > 100.0, "Free camera")
	view.limit_to_ground = true
	check(view._anchor(centre).distance_to(limit) < 0.002, "Restore clamping immediately")
	key(KEY_HOME)
	var p := Vector2(size.x * 0.4, size.y * 0.35)
	var anchor: Vector3 = view._anchor(p)
	click(p, MOUSE_BUTTON_WHEEL_UP)
	check(view.zoom > 1 and view._anchor(p).distance_to(anchor) < 0.001, "Wheel anchor")
	click(p, MOUSE_BUTTON_RIGHT)
	view.pan(Vector3(3, 0, -3))
	await physics_frame
	await physics_frame
	check(world.actor.destination.distance_to(anchor) < 0.001, "Click frozen before pan")
	print("Camera ", size, " checks=", checks, " failures=", failures)
	quit(int(failures > 0))
