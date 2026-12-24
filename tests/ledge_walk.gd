extends SceneTree
## Walk, click, and stop on the raised walkable surface. Prove that
## neither the visible cone nor the optional rays can change detection.
var failures := 0
var checks := 0
var world
var panel
var actor
var shelf
var s
var observations := []

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		if failures < 10:
			printerr("FAIL ", label)
		failures += 1

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	for mode in 3:
		await walk(mode)
	print("Ledge motion checks=", checks, " failures=", failures)
	quit(int(failures > 0))

func click(x: float, y: float, z: float) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.position = world.view.unproject_position(Vector3(x, y, z))
	event.pressed = true
	root.push_input(event, true)
	event.pressed = false
	root.push_input(event, true)

func walk(mode: int) -> void:
	await physics_frame
	world = load("res://wall.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	panel = world.get_node("Parameters")
	actor = world.actor
	shelf = panel.ledge
	s = panel.observer
	panel.height_m = 0.0
	panel.guard.scan_rate = 0.0
	s.draw_rays = mode == 1
	if mode == 2:
		s.get_node("Cone").free()
	actor.position = Vector3(7.5, 0, -1.15)
	shelf.edge = 12.0
	shelf.height = 4.0
	var seen := false
	var hidden := false
	var stopped := false
	for tick in 375:
		match tick:
			3: click(11.3, 4, -1.15)
			105: click(14.0, 0, -1.15)
			148:
				stopped = actor.blocked
				click(7.5, 4, -1.15)
		await physics_frame
		var sample := [actor.position, s.state, s.front, s.sight_basis]
		if mode == 0:
			observations.append(sample)
		else:
			check(observations[tick] == sample, "Changed by drawing at %s mode %s" % [tick, mode])
		if tick == 5:
			check(actor.destination.distance_to(Vector3(11.3, 4, -1.15)) < 0.002, "Pick upper floor")
		check(absf(actor.position.y - 4.0) < 0.00001 and actor.position.x < 11.62, "Stay on shelf")
		seen = seen or s.detected
		if tick > 200 and s.state == 3:
			hidden = true
	check(seen and hidden, "Approach and retreat")
	check(stopped, "Stop at edge before crossing")
	check(absf(actor.position.x - 7.5) < 0.002, "Returned")
	shelf.edge = actor.position.x
	check(shelf.edge == 12, "Prevent lip through actor")
	panel.restore_defaults()
	await physics_frame
	check(actor.position.y == 0 and s.position.y == 0 and shelf.height == 0, "Reset floor")
	world.free()
