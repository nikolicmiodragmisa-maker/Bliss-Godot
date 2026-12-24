extends SceneTree
## Replay the same orders on open ground and at either end of the wall.
## Usage after -- : new_folder open|visible|hidden|absent|stop north|south early|late [frames]
const HOME := Vector3(5.4, 0, -0.87)
const TICKS := 1000
var world
var actor
var sentry
var mode: String
var folder: String
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		if failures <= 8:
			printerr(message)

func _key(code: Key) -> void:
	var key := InputEventKey.new()
	key.keycode = code
	key.pressed = true
	root.push_input(key, true)
	key.pressed = false
	root.push_input(key, true)

func _move(point: Vector3) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.position = world.view.unproject_position(point)
	click.button_mask = MOUSE_BUTTON_MASK_RIGHT
	click.pressed = true
	root.push_input(click, true)
	click.button_mask = 0
	click.pressed = false
	root.push_input(click, true)

## Independent construction for this fixture. The guard faces the long
## side at X=10.28. Compare the disk with both tangent lines in metres.
func _covered(p: Vector3) -> bool:
	var d := 15.65 - p.x
	var across := p.z + 2.65
	var top := -0.15 / 5.37
	var bottom := 2.35 / 5.37
	return d > 5.37 and across - d * top >= 0.4 * sqrt(1.0 + top * top) \
		and d * bottom - across >= 0.4 * sqrt(1.0 + bottom * bottom)

func _run() -> void:
	# The headless display can report 64 x 64 despite --resolution.
	# Use the projection of the reference captures for subpixel orders.
	if DisplayServer.get_name() == "headless":
		root.size = Vector2i(1280, 720)
	_check(root.get_visible_rect().size == Vector2(1280, 720), "Unexpected fixture size " + str(root.get_visible_rect().size))
	var args := OS.get_cmdline_user_args()
	if args.size() < 4 or args[1] not in ["open", "visible", "hidden", "absent", "stop"] \
			or (args[1] == "absent" and args.has("frames")) \
			or args[2] not in ["north", "south"] or args[3] not in ["early", "late"] \
			or DirAccess.dir_exists_absolute(args[0]) or DirAccess.make_dir_recursive_absolute(args[0]) != OK:
		quit(2)
		return
	folder = args[0]
	mode = args[1]
	var edge := Vector3(5.4, 0, -3.8 if args[2] == "north" else 2.7)
	var hide_at := 490 if args[3] == "early" else 625
	# _covered and the reference CSV describe the north/south control wall.
	var scene := "res://wall.tscn"
	world = load("res://watch.tscn" if mode == "open" else scene).instantiate()
	sentry = world.get_node("Sentry")
	actor = world.get_node("Unit")
	var cone := sentry.get_node("Cone") as MeshInstance3D
	if mode == "absent":
		cone.free()
	root.add_child(world)
	current_scene = world
	if mode in ["hidden", "absent"]:
		_key(KEY_V)
	_check(is_instance_valid(sentry.wall) == (mode != "open"), "Wrong fixture")
	var trace := FileAccess.open(folder.path_join("route.csv"), FileAccess.WRITE)
	trace.store_line("tick,x,z,low,covered,front,state,axis_x,axis_z,body,linger,order")
	var marks := [9, 460, 485, 620, 735, 930] if args.has("frames") else []
	var tick := 0
	var lost := 0
	var seen_again := 0
	var previous := Engine.get_physics_frames()
	var front := 0.0
	var changes := []
	var state := -1
	while tick < TICKS:
		await process_frame
		var now := Engine.get_physics_frames()
		if now == previous:
			continue
		_check(now == previous + 1, "Skipped tick %d" % tick)
		previous = now
		tick += 1
		var p: Vector3 = actor.global_position
		var axis: Vector3 = -sentry.sight_basis.z
		var pose = sentry.get_node("Guard")
		var covered := _covered(p)
		if state != sentry.state:
			state = sentry.state
			changes.append([tick, state])
		trace.store_line("%d,%.7f,%.7f,%d,%d,%.7f,%d,%.10f,%.10f,%.10f,%.7f,%d" % [
			tick, p.x, p.z, int(actor.sneaking), int(covered), sentry.front, state,
			axis.x, axis.z, pose.rotation.y, pose._linger, actor.active_order])
		_check(is_instance_valid(cone) == (mode != "absent"), "Missing decal")
		if is_instance_valid(cone):
			_check(cone.visible == (mode != "hidden"), "Wrong display mode")
		if tick <= 465:
			_check(state == 0, "Unexpected detection before standing at %d" % tick)
		if tick == 10 or tick == 465:
			if tick == 465:
				_check(p.distance_to(edge) < 0.001 and actor.sneaking, "Missed approach")
			_key(KEY_SPACE)
		if tick == 15:
			_move(edge)
		if tick == 466:
			_check(state == 1, "No suspicion after standing")
		if tick == hide_at:
			_check(state == (1 if args[3] == "early" else 2), "Incorrect state at retreat")
			_move(HOME)
		if tick > hide_at and not lost and not covered:
			_check(state == (1 if args[3] == "early" else 2), "Lost contact too soon at %d" % tick)
		if tick > hide_at and covered:
			if not lost:
				lost = tick
				_check(mode == "open" or state == 3, "Expected immediate decay")
				if mode == "stop":
					_key(KEY_S)
				if args.has("frames"):
					marks.append(tick + 2)
			if mode == "open":
				_check(state in [1, 2], "Open control lost contact at %d" % tick)
			else:
				_check(state in [0, 3], "Tracking through wall at %d" % tick)
				_check(absf(sentry.front - maxf(0.0, front - 0.025)) < 0.00001, "Wrong decay at %d" % tick)
				_check(pose._linger < 0.48, "Retained steering at %d" % tick)
		if tick == 770:
			_check(lost > hide_at and covered, "Could not reach cover")
			if mode != "stop":
				_check(p.distance_to(HOME) < 0.001, "Missed centre of cover")
			_move(edge)
		if tick > 770 and not covered and state in [1, 2] and not seen_again:
			seen_again = tick
		front = sentry.front
		if args.has("frames"):
			await RenderingServer.frame_post_draw
			var displayed: Vector3 = actor.get_global_transform_interpolated().origin
			var light: ShaderMaterial = cone.material_override
			var alert: Label3D = sentry.get_node("Alert")
			if _covered(displayed) and mode != "open":
				_check(not alert.visible and not light.get_shader_parameter("detected"), "Alert behind cover at %d" % tick)
			if tick == 485 or (tick == 620 and args[3] == "late"):
				_check(alert.visible and alert.text == ("?" if tick == 485 else "!"), "Missing visible alert")
		if tick in marks:
			var path := folder.path_join("%04d.png" % tick)
			_check(root.get_texture().get_image().save_png(path) == OK, "Capture failed")
			marks.erase(tick)
	_check(seen_again > 770 and actor.global_position.distance_to(edge) < 0.001, "No return to view")
	_check(marks.is_empty(), "Missing screenshots")
	trace.close()
	print(args, " loss boundary=", lost, " return=", seen_again, " changes=", changes, " failures=", failures)
	quit(int(failures > 0))
