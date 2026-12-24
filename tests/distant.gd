extends SceneTree
## Compare an on-screen reference with camera changes, a return from
## distant idle, sudden contact off screen and a second loss of contact.
var failures := 0
var first := Vector3.ZERO
var checks := 0
var reference: Array = []
var peak_error := 0.0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		if failures < 10:
			printerr("FAIL ", message)
		failures += 1

func _run() -> void:
	await replay(0)
	await replay(6)
	await replay(30)
	await edge_contact()
	print("Distant checks=", checks, " failures=", failures, " max axis error=", peak_error)
	quit(int(failures > 0))

func replay(period: int) -> void:
	# Instantiate every run on the same boundary, including the first run.
	await physics_frame
	var world = load("res://wall.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	world.reduce_distant_idle = period > 0
	world.idle_interval = maxi(1, period)
	var observer = world.get_node("Sentry")
	var pose = observer.get_node("Guard")
	var home: Vector3 = world.view.position
	var away := home - Vector3(37, 0, 0)
	var far_target := Vector3(-25, 0, 0)
	var changes := []
	var reduced_ticks := 0
	var previous_state := -1
	await physics_frame
	world.actor.global_position = far_target
	for i in 1500:
		match i:
			0, 200, 660:
				world.view.position = away if period else home
			112:
				pose.scan_rate = 1.25
			140, 644:
				world.view.position = home
			160:
				# Guard off screen but part of its cone still on screen.
				if period:
					world.view.position = home - Vector3(10, 0, 0)
			250:
				pose.scan_rate = 0.85
			599:
				if not period:
					first = observer.global_position - observer.sight_basis.z * 3.1
				world.actor.global_position = first
			765:
				world.actor.global_position = far_target
			1410:
				world.view.position = home
			1430:
				world.reduce_distant_idle = false
				if period:
					world.view.position = away
		await physics_frame
		var axis: Vector3 = -observer.sight_basis.z
		if previous_state != observer.state:
			changes.append([i, observer.state])
			previous_state = observer.state
		if observer.reduced:
			reduced_ticks += 1
			check(period != 0 and observer.state == 0 and world.actor.position == far_target, "Invalid deferral %d" % i)
		if not period:
			reference.append([observer.state, observer.front, axis])
		else:
			check(observer.state == reference[i][0] and observer.front == reference[i][1], "Detection at %d" % i)
			if not observer.reduced:
				var error := axis.distance_to(reference[i][2])
				peak_error = maxf(peak_error, error)
				check(error < 0.00001, "Axis at %d by %f" % [i, error])
			if i in [0, 138, 205, 590, 1409]:
				check(observer.reduced, "Should defer %d" % i)
			if i in [140, 160, 599, 644, 660, 765, 1410, 1450]:
				check(not observer.reduced, "Missed wake %d" % i)
		if i == 599:
			check(observer.state == 1, "Immediate suspicion")
			if period:
				check(not world.view.is_position_in_frustum(observer.global_position), "Guard should be off screen")
		if i in [642, 644, 720]:
			check(observer.detected, "Confirmed contact %d" % i)
		if i == 765:
			check(observer.state == 3, "Lost contact")
	check(reduced_ticks > 550 if period else reduced_ticks == 0, "Coverage")
	print("interval=", period, " reduced=", reduced_ticks, " transitions=", changes)
	world.free()

func edge_contact() -> void:
	await physics_frame
	var world = load("res://watch.tscn").instantiate()
	world.wake_margin = 0.0
	world.idle_interval = 30
	root.add_child(world)
	current_scene = world
	var observer = world.get_node("Sentry")
	world.view.position.x -= 37
	observer.get_node("Guard").scan_rate = 0.0
	var origin: Vector3 = observer.global_position
	var axis: Vector3 = -observer.sight_basis.z
	world.actor.global_position = origin + axis * (observer.reach + world.actor.footprint_radius + 0.01)
	await physics_frame
	check(observer.reduced, "Just outside wake radius")
	world.actor.global_position -= axis * 0.02
	await physics_frame
	check(not observer.reduced and observer.state == 1, "Rim enters before centre, zero margin")
	world.free()
