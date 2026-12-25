extends SceneTree
## External benchmark. One mixed batch of analytical queries, or one real
## physics step plus one displayed frame with independent stationary guards.
const WARMUP := 60
const SAMPLES := 180
var output: FileAccess

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() not in [2, 4] or FileAccess.file_exists(args[0]):
		quit(2)
		return
	output = FileAccess.open(args[0], FileAccess.WRITE)
	if not output:
		quit(2)
		return
	print("CPU ", OS.get_processor_name(), " GPU ", RenderingServer.get_video_adapter_name())
	if args.size() == 2 and args[1] == "queries":
		_queries()
	elif args.size() == 4 and args[3] in ["active", "sleep", "skin_off", "display_off", "frozen_pose", "passive", "hidden", "no_cone", "drawer", "navigation", "passage"]:
		await _scene(int(args[1]), int(args[2]), args[3])
	else:
		quit(2)
		return
	output.close()
	quit()

func _queries() -> void:
	output.store_line("scene,batch,sample,usec,hits")
	# Outside, visible, hidden centre, partially exposed. Freeze the pose.
	var cases := [Vector3(18, 0, 0), Vector3(5.4, 0, -3.8),
		Vector3(5.4, 0, -0.87), Vector3(5.4, 0, -2.75)]
	for scene in ["watch", "wall"]:
		var world = load("res://%s.tscn" % scene).instantiate()
		root.add_child(world)
		var guard = world.get_node("Sentry")
		var radius: float = world.actor.footprint_radius
		for count: int in [100, 250, 500]:
			var points := PackedVector3Array()
			for i in count:
				points.append(cases[i % 4])
			var total := 0
			for i in range(-120, 600):
				var hits := 0
				var start := Time.get_ticks_usec()
				for point in points:
					if guard.first_touch(point, radius) <= 15.0:
						hits += 1
				var micros := Time.get_ticks_usec() - start
				if i >= 0:
					total += micros
					output.store_line("%s,%d,%d,%d,%d" % [scene, count, i, micros, hits])
			print(scene, " queries=", count, " mean_us=", total / 600.0)
		world.free()

func _scene(nearby: int, distant: int, mode: String) -> void:
	# A single normal scene and only the observer subtree of each extra
	# instance. All guards share one target and wall, never a pose.
	var scene: PackedScene = load("res://navigation.tscn" if mode in ["navigation","passage"] else "res://wall.tscn")
	var world := scene.instantiate()
	var original = world.get_node("Sentry")
	var guards := [original]
	for i in range(1, nearby + distant):
		var far_away := i >= nearby
		var extra := scene.instantiate()
		var guard = extra.get_node("Sentry")
		extra.remove_child(guard)
		extra.free()
		guard.target = world.get_node("Unit")
		guard.wall = world.get_node("Wall/Collision")
		if "second_wall" in guard:
			guard.second_wall = world.get_node("Wall/Second")
		guard.get_node("Cone").hide()
		if far_away:
			guard.position = Vector3(48 + (i % 25) * 2, 0, floori(i / 25.0) * 2)
			if mode == "sleep":
				guard.hide()
				guard.process_mode = Node.PROCESS_MODE_DISABLED
		else:
			guard.position = Vector3(1.1 + (i % 10) * 1.62, 0, -4.35 + floori(i / 10.0) * 1.12)
			# Keep the grid clear of the box both before and after rotation.
			if mode in ["navigation","passage"] and absf(guard.position.x - 10.0) < 1.5 and absf(guard.position.z + 1.55) < 1.8:
				guard.position.x -= 0.8 if guard.position.x < 10.0 else -0.8
		guards.append(guard)
		world.add_child(guard)
	root.add_child(world)
	current_scene = world
	if mode in ["navigation","passage"]:
		var panel = world.get_node("Parameters")
		panel.wall_angle = 40
		if mode == "passage":
			panel.wall.passage_open = true
			assert(panel.wall.passage_open)
		assert(absf(panel.wall_angle - 40) < 0.001)
		for guard in guards:
			guard.refresh_wall()
			if mode == "passage" and not guard._second_shadow:
				push_error("Missing second wall shadow")
	elif mode == "no_cone":
		original.cone_visible = false
	elif mode == "drawer":
		world.get_node("Parameters").toggle_panel()
	# Diagnostic controls on the same pack. Only the extra actors change.
	# With a distant population, leave all ten nearby actors untouched.
	for i in range(nearby if distant else 1, guards.size()):
		var extra = guards[i]
		if mode == "hidden":
			extra.hide()
		if mode in ["skin_off", "display_off", "frozen_pose", "passive"]:
			extra.get_node("Guard").set_process(false)
		if mode in ["display_off", "frozen_pose", "passive"]:
			extra.set_process(false)
		if mode in ["frozen_pose", "passive"]:
			extra.get_node("Guard/AnimationPlayer").pause()
		if mode == "passive":
			extra.set_physics_process(false)
	for i in WARMUP:
		await RenderingServer.frame_post_draw
	var active := 0
	var on_screen := 0
	for guard in guards:
		active += int(guard.can_process() and guard.get_node("Guard").can_process())
		on_screen += int(world.get_node("View").is_position_in_frustum(guard.global_position))
	print("near=", nearby, " far=", distant, " active=", active, " in_view=", on_screen)
	var timings := PackedInt64Array()
	var physics := Engine.get_physics_frames()
	var previous := Time.get_ticks_usec()
	for i in SAMPLES:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		timings.append(now - previous)
		previous = now
	var steps := Engine.get_physics_frames() - physics
	if mode in ["active","navigation","passage"] and "reduced" in original:
		var reduced := 0
		for guard in guards:
			reduced += int(guard.reduced)
		print("reduced=", reduced, " full=", guards.size() - reduced)
		if reduced != distant:
			push_error("Wrong population of reduced observers")
	var calls := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	print("steps=", steps, " frames=", timings.size(), " last_draw_calls=", calls)
	if steps != SAMPLES or on_screen != nearby or active != nearby + (0 if mode == "sleep" else distant) or root.size != Vector2i(1280, 720):
		push_error("Invalid workload")
	output.store_line("near,far,active,sample,usec")
	for i in timings.size():
		output.store_line("%d,%d,%d,%d,%d" % [nearby, distant, active, i, timings[i]])
