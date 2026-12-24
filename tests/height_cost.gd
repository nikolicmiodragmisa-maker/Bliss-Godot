extends SceneTree
## Timed batches of actual visibility checks, one pose and no drawing.
## Run each package separately. The first three cases work on Camera 01.
const SAMPLES := 180
const BATCH := 500

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or FileAccess.file_exists(args[0]):
		quit(2)
		return
	var out := FileAccess.open(args[0], FileAccess.WRITE)
	if not out:
		quit(2)
		return
	out.store_line("case,batch,sample,usec,casts")
	var world = load("res://wall.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	var panel = world.get_node("Parameters")
	var s = panel.observer
	panel.guard.scan_rate = 0.0
	s.track_target = false
	var height_enabled: bool = "ray_count" in s
	var cases := ["outside", "clear", "high"]
	if height_enabled:
		cases.append_array(["peeking", "cliff"])
	for label in cases:
		var x := -20.0 if label == "outside" else 9.0
		if label == "cliff":
			x = 8.4
		world.actor.position = Vector3(x, 0, -2.65 + (15.65 - x) * 0.23)
		panel.height_m = 2.8 if label == "high" else (1.6 if label == "peeking" else 0.0)
		if label == "cliff":
			panel.ledge.edge = 12
			panel.ledge.height = 4
		for i in 30:
			await physics_frame
		var feet: Vector3 = world.actor.global_position
		var facing: Basis = s.sight_basis
		for j in range(-30, SAMPLES):
			var hits := 0
			if height_enabled:
				s.ray_count = 0
			var start := Time.get_ticks_usec()
			for i in BATCH:
				if s._visible_touch(feet, facing, false) <= 15.0:
					hits += 1
			var micros := Time.get_ticks_usec() - start
			var casts: int = s.ray_count if height_enabled else 0
			if hits != (BATCH if label in ["clear", "peeking"] else 0) or casts > 3 * BATCH:
				printerr("Invalid case ", label, " hits=", hits, " casts=", casts)
				quit(1)
				return
			if j >= 0:
				out.store_line("%s,%d,%d,%d,%d" % [label, BATCH, j, micros, casts])
	out.close()
	print("Visibility batches=", cases.size() * SAMPLES, " failures=0")
	quit()
