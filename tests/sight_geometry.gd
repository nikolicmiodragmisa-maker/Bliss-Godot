extends SceneTree
## Deliberately corrupt the drawing, then detach it during play.
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, description: String) -> void:
	if not ok:
		printerr(description)
		failures += 1

func _run() -> void:
	var world = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(world)
	current_scene = world
	var guard = world.get_node("Sentry")
	var cone: MeshInstance3D = guard.get_node("Cone")
	var origin: Vector3 = guard.global_position
	var ahead: Vector3 = -guard.sight_basis.z
	var point := origin + ahead * 10.0
	_check(guard.contains(point), "Initial bearing")
	cone.rotate_y(PI)
	_check(guard.contains(point) and not guard.contains(origin - ahead * 10.0), "Rotated decal")
	_check(absf(guard.first_touch(point, 0.4) - 9.6) < 0.00001, "Disk contact")
	cone.free()
	guard.front = 12.0
	guard.reach = 5.0
	guard.angle_degrees = 90.0
	_check(guard.front == 5.0 and not guard.contains(point), "Range clamp without decal")
	_check(guard.contains(origin + ahead.rotated(Vector3.UP, deg_to_rad(44.0)) * 4.0), "Widened sector")
	_check(not guard.contains(origin + ahead.rotated(Vector3.UP, deg_to_rad(46.0)) * 4.0), "Outside edge")
	guard.rotate_y(PI)
	_check(guard.contains(origin - ahead * 4.0) and not guard.contains(origin + ahead * 4.0), "Parent turn")
	world.actor.global_position = origin
	for i in 3:
		await physics_frame
	_check(guard.detected and guard.front == guard.reach, "Target at apex without decal")
	print("Sight geometry failures=", failures)
	quit(int(failures > 0))
