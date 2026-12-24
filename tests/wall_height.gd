extends SceneTree
var checks := 0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		printerr("FAIL ", message)
		failures += 1

func _run() -> void:
	var world = load("res://wall.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	var panel = world.get_node("Parameters")
	var actor = world.actor
	var observer = panel.observer
	# Keep the sight bearing fixed for all wall heights.
	panel.guard.scan_rate = 0.0
	observer.track_target = false
	await physics_frame
	var hidden := Vector3(5.4, 0, -0.87)
	for height in [2.8, 0.05, 12.0, 0.0]:
		actor.position = Vector3(8, 0, -1.55)
		panel.height_m = height
		actor.move_to(Vector3(12, 0, -1.55))
		await physics_frame
		check(is_equal_approx(panel.height_m, height), "Height")
		check(panel.wall.visible == (height > 0) and panel.solid.disabled == (height == 0), "Geometry")
		check(is_inf(observer.first_touch(hidden + Vector3.UP * 1.5, 0.4)) == (height > 1.5), "Sensor at %s" % height)
		if height > 0:
			check(is_equal_approx(panel.masonry.mesh.size.y, height), "Visible height")
			check(is_zero_approx(panel.masonry.global_position.y - height * 0.5), "Sits on floor")
		for i in 125:
			await physics_frame
		check(absf(actor.position.x - (9.32 if height > 0 else 12.0)) < 0.005, "End at %s, got %s" % [height, actor.position.x])
		print("height=", height, " x=", actor.position.x)
		actor.stop()
	actor.position = panel.wall.position * Vector3(1, 0, 1)
	panel.height_m = 1.5
	check(panel.height_m == 0 and panel.solid.disabled, "No wall through actor on raise")
	panel.restore_defaults()
	check(not panel.wall_on and panel.solid.disabled, "No wall through actor on reset")
	actor.position = Vector3.ZERO
	panel.wall_on = true
	check(panel.wall_on and not panel.solid.disabled and observer._shadow != null, "Restore after leaving")
	print("Height checks=", checks, " failures=", failures)
	quit(int(failures > 0))
