extends SceneTree
## Isolated command and collision probes on the same single actor. They do
## not estimate a whole frame or simulate contacts among many characters.
const BATCH := 500
const SAMPLES := 180
const WARM_UP := 30

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or FileAccess.file_exists(args[0]):
		quit(2)
		return
	var output := FileAccess.open(args[0], FileAccess.WRITE)
	if not output:
		quit(2)
		return
	output.store_line("case,batch,sample,usec")
	var world = load("res://wall.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	var actor: CharacterBody3D = world.actor
	await physics_frame
	var pixel: Vector2 = world.view.unproject_position(Vector3(6, 0, -1))
	var ray: PhysicsRayQueryParameters3D = world.view.ray_at(pixel, 1)
	var step := Vector3(0.05, 0.0, 0.0)
	for label in ["free", "blocked", "floor", "order"]:
		actor.position = Vector3(9.31 if label == "blocked" else 8.0, 0, -1.55)
		await physics_frame
		for i in range(-WARM_UP, SAMPLES):
			var hits := 0
			var stamp := Time.get_ticks_usec()
			match label:
				"free", "blocked":
					for n in BATCH:
						if actor.move_and_collide(step, true):
							hits += 1
				"floor":
					for n in BATCH:
						if not world.view.surface_hit(ray).is_empty():
							hits += 1
				"order":
					# Repeated distinct orders, no sprint upgrade or queue growth.
					for n in BATCH:
						world._move(ray, false, pixel, 1000 * ((i + WARM_UP) * BATCH + n + 1))
					hits = BATCH if world.actor.active_order and not world.actor.sprinting else 0
			var elapsed := Time.get_ticks_usec() - stamp
			if hits != (0 if label == "free" else BATCH):
				printerr("Invalid batch ", label, " hits=", hits)
				quit(1)
				return
			if i >= 0:
				output.store_line("%s,%d,%d,%d" % [label, BATCH, i, elapsed])
		world.actor.stop()
	output.close()
	print("Field batches=", SAMPLES * 4, " failures=0")
	quit()
