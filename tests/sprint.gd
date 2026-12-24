extends SceneTree
## External checks for Sprint 01. Use a new output folder and optional "frames".
const GOAL := Vector3(7.68, 0, 0)
var world
var unit
var player: AnimationPlayer
var folder: String
var frames := false
var checks := 0
var failures := 0
var trace: FileAccess

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", message)

func _spawn() -> void:
	world = load("res://wall.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	unit = world.actor
	player = unit.get_node("Kain").player

func _right(p: Vector3, shift := false, jitter := Vector2.ZERO) -> void:
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_RIGHT
	mouse.shift_pressed = shift
	mouse.position = world.view.unproject_position(p) + jitter
	mouse.pressed = true
	mouse.button_mask = MOUSE_BUTTON_MASK_RIGHT
	root.push_input(mouse, true)
	mouse.pressed = false
	mouse.button_mask = 0
	root.push_input(mouse, true)

func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event, true)
	event.pressed = false
	root.push_input(event, true)

func _photo(name: String) -> void:
	if frames:
		await RenderingServer.frame_post_draw
		_check(root.get_texture().get_image().save_png(folder.path_join(name + ".png")) == OK, name)

func _place(p := Vector3.ZERO) -> void:
	_key(KEY_S)
	await physics_frame
	unit.sneaking = false
	unit.position = p
	unit.rotation.y = -PI / 2.0
	unit.reset_physics_interpolation()
	await physics_frame

func _straight(fast: bool) -> void:
	await _place()
	_right(GOAL)
	if fast:
		_right(GOAL, false, Vector2(4, -3))
	var tick := 0
	var name := "sprint" if fast else "normal"
	while tick < 200:
		await physics_frame
		tick += 1
		trace.store_line("%s,%d,%.7f,%d,%s,%.7f" % [name, tick, unit.position.x, unit.active_order,
			player.current_animation, player.speed_scale])
		if tick == 1:
			_check(unit.position.x > 0.04 and unit.sprinting == fast, name + " first tick")
			_check(unit.destination.distance_to(GOAL) < 0.001, "First point retained")
			_check(world.get_node("Destination/SprintPulse").is_visible_in_tree() == fast, "Pulse count")
		if tick == 60:
			_check(absf(unit.position.x - (3.84 if fast else 2.56)) < 0.0001, name + " speed")
			_check(player.current_animation == &"Run", name + " clip")
			_check(absf(player.speed_scale - (1.5 if fast else 1.0)) < 0.0001, name + " cadence")
		# Rendering can advance the actor. Sample all motion before yielding.
		if tick == 5 or tick == 60:
			await _photo("%s-%d" % [name, tick])
		if not unit.active_order:
			break
	print(name, " ticks=", tick, " x=", unit.position.x)
	_check(tick == (120 if fast else 180), name + " arrival")
	_check(unit.position.distance_to(GOAL) < 0.001 and not unit.sprinting, name + " finish")

func _clicks() -> void:
	await _place()
	_right(GOAL)
	await physics_frame
	var id: int = unit.active_order
	_check(not unit.sprinting and unit.position.x > 0.04, "No click delay")
	OS.delay_msec(100)
	_right(GOAL)
	await physics_frame
	_check(unit.sprinting and unit.active_order == id and not unit.pending_count(), "Upgrade in place")
	_right(Vector3(4, 0, 0))
	await physics_frame
	_check(not unit.sprinting, "New single click")
	OS.delay_msec(380)
	_right(Vector3(4, 0, 0))
	await physics_frame
	_check(not unit.sprinting, "Expired pair")
	_key(KEY_S)
	_right(GOAL)
	_right(GOAL, false, Vector2(22, 0))
	await physics_frame
	_check(not unit.sprinting, "Distant pixel")
	_right(GOAL)
	world.get_window().focus_exited.emit()
	_right(GOAL)
	await physics_frame
	_check(not unit.sprinting, "Focus break")
	_key(KEY_S)
	_right(Vector3(5, 0, 0))
	world.view.position.x += 2.0
	_right(Vector3(7, 0, 0))
	world.view.position.x -= 2.0
	await physics_frame
	_check(not unit.sprinting and absf(unit.destination.x - 7.0) < 0.001, "Pan between clicks")
	_key(KEY_S)
	_right(GOAL)
	_right(GOAL, true)
	await physics_frame
	_check(not unit.sprinting and unit.pending_count() == 1, "Shift mismatch")
	_key(KEY_S)
	await physics_frame
	_check(not unit.sprinting and not unit.active_order and not unit.pending_count(), "Stop")

func _stance_and_queue() -> void:
	await _place()
	_key(KEY_SPACE)
	_right(GOAL)
	await physics_frame
	_check(unit.sneaking and absf(unit.position.x * 60 - 1.28) < 0.001, "Sneak")
	_right(GOAL)
	await physics_frame
	_check(not unit.sneaking and unit.sprinting, "Sprint stands up")
	_key(KEY_SPACE)
	await physics_frame
	_check(unit.sneaking and not unit.sprinting, "Space cancels sprint")
	_key(KEY_SPACE)
	await physics_frame
	_check(not unit.sneaking and not unit.sprinting, "No latched sprint")
	await _place()
	_key(KEY_SPACE)
	_right(Vector3(1, 0, 0))
	_right(Vector3(3, 0, 0), true)
	_right(Vector3(3, 0, 0), true)
	_right(GOAL, true)
	await physics_frame
	_check(unit.pending_count() == 2 and unit.sneaking, "One flag, stance preserved")
	for i in 50:
		await physics_frame
	_check(unit.pending_count() == 1 and unit.sprinting and not unit.sneaking, "Queued sprint")
	for i in 40:
		await physics_frame
	_check(not unit.pending_count() and not unit.sprinting and unit.active_order != 0, "Normal tail")
	# Half a tick at each speed. The second leg uses only the time left.
	await _place()
	unit.move_to(Vector3(2.56 / 120.0, 0, 0))
	_right(GOAL, true)
	_right(GOAL, true)
	await physics_frame
	_check(absf(unit.position.x - (2.56 + 3.84) / 120.0) < 0.00001, "Mixed tick")
	_key(KEY_S)
	await physics_frame
	_check(not unit.sprinting and not unit.active_order, "Stop sprint")

func _turn_and_wall() -> void:
	await _place()
	unit.rotation.y = PI / 2.0
	_right(GOAL)
	_right(GOAL)
	await physics_frame
	_check(unit.position.length() < 0.001 and unit.sprinting, "Pivot before moving")
	for i in 60:
		await physics_frame
	_check(unit.position.x > 2.5 and unit.position.x < 3.84, "Turn cost")
	for z: float in [-1.55, -1.0]:
		await _place(Vector3(8, 0, z))
		for i in 2:
			_right(Vector3(12, 0, z))
		for i in 70:
			await physics_frame
		_check(absf(unit.position.x - 9.32) < 0.005 and unit.blocked, "No crossing")
		_check(player.current_animation == &"Idle", "No running in place")
	world.free()
	_spawn()
	unit.position = Vector3(5.4, 0, 2.7)
	for i in 160:
		await physics_frame
	var guard = world.get_node("Sentry")
	_check(guard.detected, "Confirmed before sprint")
	for i in 2:
		_right(Vector3(5.4, 0, -0.87))
	for i in 30:
		await physics_frame
	_check(unit.sprinting, "Moving to cover")
	for i in 65:
		await physics_frame
	_check(not guard.detected and guard.front < 15.0 and not unit.active_order, "Full cover at sprint speed")
	await _photo("covered")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DirAccess.dir_exists_absolute(args[0]) or DirAccess.make_dir_recursive_absolute(args[0]) != OK:
		quit(2)
		return
	folder = args[0]
	frames = args.has("frames")
	if DisplayServer.get_name() == "headless":
		# The dummy display starts at 64x64 despite --resolution.
		root.content_scale_size = Vector2i(1280, 720)
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	_check(root.get_visible_rect().size == Vector2(1280, 720), "Expected 1280x720 viewport")
	trace = FileAccess.open(folder.path_join("pace.csv"), FileAccess.WRITE)
	trace.store_line("mode,tick,x,order,clip,rate")
	_spawn()
	await physics_frame
	await _straight(false)
	await _straight(true)
	trace.close()
	await _clicks()
	await _stance_and_queue()
	await _turn_and_wall()
	print("Sprint checks=", checks, " failures=", failures)
	quit(int(failures > 0))
