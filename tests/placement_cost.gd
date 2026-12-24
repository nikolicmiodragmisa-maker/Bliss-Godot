extends SceneTree
## Same input rays and replacement orders on each package's starting scene.
## Times dispatch only. No movement ticks, drawing or route search in a batch.
const BATCH := 100
const SAMPLES := 120

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() not in [1, 2] or FileAccess.file_exists(args[0]):
		quit(2)
		return
	var out := FileAccess.open(args[0],FileAccess.WRITE)
	if not out:
		quit(2)
		return
	out.store_line("case,batch,sample,usec")
	var world = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(world)
	current_scene = world
	if args.size() == 2:
		world.get_node("Parameters").wall_angle = float(args[1])
	await physics_frame
	await physics_frame
	var angle: float = world.get_node("Parameters").wall_angle
	if args.size() == 2 and absf(angle - float(args[1])) > 0.001:
		quit(3)
		return
	print("Wall angle ", angle)
	var clock := 0
	for label in ["solo","pair","corner"]:
		world.select_slot(1 if label == "solo" else 3)
		var point := Vector3(10,0,0.4) if label == "corner" else Vector3(6,0,-1)
		var pixel: Vector2 = world.view.unproject_position(point)
		var ray = world.view.ray_at(pixel,1)
		for i in range(-20,SAMPLES):
			await physics_frame
			var start: int = world.actor._sequence
			var stamp := Time.get_ticks_usec()
			for j in BATCH:
				clock += 1000
				world._move(ray, false, pixel, clock)
			var elapsed := Time.get_ticks_usec() - stamp
			if world.actor._sequence != start + BATCH or world.actor.sprinting or (label != "solo" and not world.partner.active_order):
				printerr("Rejected batch ",label)
				quit(1)
				return
			if i >= 0:
				out.store_line("%s,%d,%d,%d" % [label,BATCH,i,elapsed])
			world._stop()
	out.close()
	print("Placement batches=",3*SAMPLES," failures=0")
	quit()
