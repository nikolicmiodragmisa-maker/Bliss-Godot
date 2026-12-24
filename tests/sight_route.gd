extends SceneTree
## External Sight 06 replay. No test code or archived assets enter the game pack.
const EXPECTED := "a20bd4f14e13228c242b44446f7b3c233a36e61b883f08985eeff99597f6d58a"
const TICKS := 1440
var mode: String
var world
var guard
var actor
var rig: Skeleton3D
var head: int
var bind: Basis
var home: Vector3
var moves := 0
var stances := 0

func _initialize() -> void:
	_run.call_deferred()

func _fail(message: String) -> void:
	printerr(message)
	quit(1)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0].is_empty() or args[1] not in ["control", "visible", "hidden", "absent"]:
		_fail("Expected a fresh output directory and control, visible, hidden or absent.")
		return
	var folder := args[0]
	mode = args[1]
	if DirAccess.dir_exists_absolute(folder) or DirAccess.make_dir_recursive_absolute(folder) != OK:
		_fail("Use a new output directory.")
		return
	var path := folder.path_join("simulation.csv")
	var trace := FileAccess.open(path, FileAccess.WRITE)
	var sensor := FileAccess.open(folder.path_join("sensor.csv"), FileAccess.WRITE)
	if not trace or not sensor:
		_fail("Cannot write traces.")
		return
	trace.store_line("tick,x,z,low,head_deg,body_deg,front_m,state")
	sensor.store_line("tick,axis_x,axis_z,order,input")
	world = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	guard = world.get_node("Sentry")
	# Exercise startup without a node, including all @onready initializers.
	if mode == "absent":
		guard.get_node("Cone").free()
	root.add_child(world)
	current_scene = world
	actor = world.actor
	if mode == "hidden":
		_key(KEY_V)
	if mode == "absent":
		_key(KEY_V)
	if not _mode_matches() or not _find_head() or Engine.physics_ticks_per_second != 60:
		_fail("Unexpected initial scene, physics rate or display mode.")
		return
	home = -guard.global_basis.z
	var previous := Engine.get_physics_frames()
	var tick := 0
	while tick < TICKS:
		await process_frame
		var now := Engine.get_physics_frames()
		if now == previous:
			continue
		if now != previous + 1 or not _mode_matches():
			_fail("Skipped physics step or changed display after %d" % tick)
			return
		previous = now
		tick += 1
		var face := _sample(trace, tick)
		# The legacy pack has no sensor getter. Its independent face is the control.
		var axis := face
		if mode != "control":
			axis = -guard.sight_basis.z
			if absf(_degrees(face, axis)) >= 0.001:
				_fail("Sensor and head disagree at %d" % tick)
				return
		var order: int = actor.active_order
		var command := _command(tick)
		sensor.store_line("%d,%.12f,%.12f,%d,%s" % [tick, axis.x, axis.z, order, command])
	trace.close()
	sensor.close()
	var digest := FileAccess.get_sha256(path)
	print(mode, " ticks=", tick, " moves=", moves, " stances=", stances, " sha256=", digest)
	if digest != EXPECTED or moves != 15 or stances != 4:
		_fail("Sight 06 replay mismatch. Compare simulation.csv with the control.")
		return
	quit(0)

func _mode_matches() -> bool:
	var cone := guard.get_node_or_null("Cone") as MeshInstance3D
	if mode == "absent":
		return cone == null
	return cone != null and cone.is_visible_in_tree() == (mode != "hidden")

func _find_head() -> bool:
	rig = guard.get_node("Guard").find_children("*", "Skeleton3D", true, false)[0]
	head = rig.find_bone("Head")
	for piece: MeshInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
		if piece.skin:
			for i in piece.skin.get_bind_count():
				if piece.skin.get_bind_name(i) == &"Head":
					bind = piece.skin.get_bind_pose(i).basis
					return head >= 0
	return false

func _degrees(a: Vector3, b: Vector3) -> float:
	return rad_to_deg(a.signed_angle_to(b, Vector3.UP))

func _sample(trace: FileAccess, tick: int) -> Vector3:
	# Derive the face from the skin, independently of Guard.gaze() and Cone.
	var skin := rig.global_basis * rig.get_bone_global_pose(head).basis * bind
	var face := skin.x.cross(skin.y)
	face.y = 0
	face = face.normalized()
	var p: Vector3 = actor.global_position
	trace.store_line("%d,%.6f,%.6f,%d,%.6f,%.6f,%.7f,%d" % [tick, p.x, p.z,
		int(actor.sneaking), _degrees(home, face), _degrees(home, guard.get_node("Guard").global_basis.z),
		guard.front, guard.state])
	return face

func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event, true)
	event.pressed = false
	root.push_input(event, true)

func _command(tick: int) -> String:
	# Inputs arrive after sampling the tick, and are consumed by the next step.
	var point: Vector3
	match tick:
		15: point = Vector3(5.4, 0, -0.87)
		102, 180, 316, 372:
			_key(KEY_SPACE)
			stances += 1
			return "space"
		386: point = guard.position + home * 2.0
		948: point = Vector3(-1.0, 0, 0)
		_:
			if tick < 594 or tick >= 918 or (tick - 594) % 27 != 0:
				return ""
			var leg := 1 + int((tick - 594) / 27)
			point = guard.position + home.rotated(Vector3.UP, deg_to_rad(30.0 * leg)) * 2.0
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.button_mask = MOUSE_BUTTON_MASK_RIGHT
	event.position = world.view.unproject_position(point)
	event.pressed = true
	root.push_input(event, true)
	event.pressed = false
	event.button_mask = 0
	root.push_input(event, true)
	moves += 1
	return "move %.6f %.6f" % [point.x, point.z]
