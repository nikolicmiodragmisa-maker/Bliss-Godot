extends SceneTree
## One fixed body, one tall wall. Nothing in this fixture refreshes the shadow.
## Physics rays use the actual solid, independent of the projected box planes.
const TARGET := Vector3(5.4, 0, -0.87)
const START := Vector3(15.65, 0, -2.65)
const STEPS := 94
const DT := 1.0 / 60.0
var world
var sentry
var space: PhysicsDirectSpaceState3D
var failures := 0
var folder: String
var trace: FileAccess
var rays := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		if failures < 6:
			printerr("FAIL ", message)
		failures += 1

func setup(shown: bool, diagnostic: bool) -> void:
	if world:
		world.free()
	world = load("res://wall.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	world.actor.position = TARGET
	world.actor.reset_physics_interpolation()
	sentry = world.get_node("Sentry")
	sentry.get_node("Guard").scan_rate = 0
	sentry.track_target = false
	sentry.angle_degrees = 110
	sentry.near_ratio = 0.95
	sentry.expansion_time = 0.85
	sentry.draw_rays = diagnostic
	sentry.cone_visible = shown
	space = world.get_world_3d().direct_space_state
	# Time the same tick directly, excluding the test's own casts.
	sentry.set_physics_process(false)

func clear(eye: Vector3, end: Vector3) -> bool:
	rays += 1
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, end, 4)).is_empty()

func body(eye: Vector3) -> int:
	var actor = world.actor
	var levels: Vector3 = actor.profile.levels()
	var radius: float = actor.footprint_radius
	var head: Vector3 = TARGET + Vector3.UP * levels.x + actor.profile.head_shift(radius)
	var mask := int(clear(eye, head)) + 4 * int(clear(eye, TARGET + Vector3.UP * levels.z))
	# The chest is a horizontal disk. A single ray to its centre misses
	# the first contact when only a sliver is exposed.
	for i in 128:
		var rim := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 128.0) * radius
		if clear(eye, TARGET + Vector3.UP * levels.y + rim):
			mask |= 2
			break
	return mask

func sweep(shown: bool, diagnostic: bool, fixed: bool) -> Array:
	setup(shown, diagnostic)
	await physics_frame
	var result := []
	var costs := PackedInt64Array()
	var changes := []
	var confirmation := -1
	var label := "fixed" if fixed else ("shown" if shown else "hidden")
	if not diagnostic:
		label += "-normal"
	var contact := false
	for step in range(2 * STEPS + 1):
		var index := 0 if fixed else STEPS - absi(STEPS - step)
		sentry.position = START + Vector3.BACK * (index * 0.05)
		var start := Time.get_ticks_usec()
		sentry._physics_process(DT)
		costs.append(Time.get_ticks_usec() - start)
		var eye: Vector3 = sentry.eye
		var expected := body(eye)
		var actual: bool = is_finite(sentry._last_touch)
		var reference := clear(eye, TARGET + Vector3.UP * sentry.preview_levels(world.actor).y)
		var preview: bool = sentry.preview_at(TARGET, world.actor)
		var parts: int = sentry.visible_parts
		if actual != contact:
			changes.append(step)
			contact = actual
		if sentry.detected and confirmation < 0:
			confirmation = step
		var row := [step, eye.x, eye.y, eye.z, expected, parts, reference, preview,
			sentry._last_touch, sentry.front, sentry.state]
		trace.store_csv_line(PackedStringArray([label] + row))
		check(actual == (expected != 0) and (not diagnostic or parts == expected)
			and preview == reference, str([label, row]))
		check(world.actor.position.is_equal_approx(TARGET), "Target moved")
		result.append([actual, sentry._last_touch, sentry.front, sentry.state, preview])
		await physics_frame
	costs.sort()
	print(label," steps=", result.size(), " changes=", changes," first !=", confirmation,
		" median_us=",costs[94]," p95_us=",costs[179])
	if fixed:
		check(changes.is_empty() and confirmation < 0, "Stationary control")
	else:
		check(changes.size() == 2 and changes[0] < confirmation and confirmation < changes[1]
			and changes[1] > STEPS and not contact, "Contact, confirmation, loss")
	return result

func projection() -> void:
	setup(false, false)
	world.show_pointer = false
	var camera = world.view
	for i in 5:
		await RenderingServer.frame_post_draw
	var blank := root.get_texture().get_image()
	sentry.cone_visible = true
	var samples := 0
	var between := 0
	var frames := 0
	# Capture during movement in both directions. Sample the solid portion
	# behind the wall away from characters, arcs and the antialiased rim.
	for step in range(2 * STEPS + 1):
		await physics_frame
		var index := STEPS - absi(STEPS - step)
		sentry.position = START + Vector3.BACK * (index * 0.05)
		sentry._physics_process(DT)
		if step % 8 != 0:
			continue
		await RenderingServer.frame_post_draw
		if Engine.get_physics_interpolation_fraction() < 0.01:
			await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		var eye: Vector3 = sentry.get_global_transform_interpolated().origin
		if absf(eye.z - sentry.position.z) > 0.001 and absf(eye.z - sentry.position.z) < 0.049:
			between += 1
			# Both angular boundaries must pass through a physical corner.
			# This catches a one-frame lag inside the pixel test's AA tolerance.
			var planes: PackedVector3Array = sentry._material.get_shader_parameter("wall_planes")
			var half: Vector3 = sentry.wall.shape.size * 0.5
			for i in 2:
				var extreme := -INF
				for x in [-half.x, half.x]:
					for z in [-half.z, half.z]:
						var delta: Vector3 = sentry.wall.to_global(Vector3(x,0,z)) - eye
						extreme = maxf(extreme, planes[i].dot(Vector3(delta.x,delta.z,1)))
				check(absf(extreme) < 0.00001, str(["interpolated edge", step, i, extreme]))
		eye.y = sentry.eye.y
		if step in [0, 64, 96, 136]:
			check(frame.save_png(folder.path_join("view-%03d.png" % step)) == OK, "Capture")
		var visible := 0
		var hidden := 0
		var plane := Plane(Vector3.UP, 0.001)
		var a: Vector2 = camera.unproject_position(Vector3(6.5, 0, -3.7))
		var b: Vector2 = camera.unproject_position(Vector3(8.25, 0, 2.3))
		for y in range(ceili(a.y), floori(b.y), 4):
			for x in range(ceili(a.x), floori(b.x), 5):
				var p := Vector2(x + 0.5, y + 0.5)
				var pos: Vector3 = plane.intersects_ray(camera.project_ray_origin(p), camera.project_ray_normal(p))
				pos.y = sentry.preview_levels(world.actor).y
				var expected := clear(eye, pos)
				if clear(eye, pos + Vector3.BACK * 0.045) != expected or clear(eye, pos - Vector3.BACK * 0.045) != expected:
					continue
				var painted := frame.get_pixel(x,y) != blank.get_pixel(x,y)
				check(painted == expected, str([step, eye, pos, painted, expected]))
				visible += int(expected)
				hidden += int(not expected)
		check(visible > 50 and hidden > 50, "Need both sides of wall edge")
		samples += visible + hidden
		frames += 1
	print("Projection frames=", frames, " intermediate=", between, " samples=", samples)
	if OS.get_cmdline_args().has("120"):
		check(between > 0, "No frames between ticks at 120 Hz")

func run() -> void:
	if OS.get_cmdline_user_args().is_empty():
		quit(2)
		return
	folder = OS.get_cmdline_user_args()[0]
	if DirAccess.dir_exists_absolute(folder) or DirAccess.make_dir_recursive_absolute(folder) != OK:
		quit(2)
		return
	trace = FileAccess.open(folder.path_join("contact.csv"), FileAccess.WRITE)
	trace.store_line("mode,step,x,y,z,expected_parts,parts,ray,preview,touch,front,state")
	await sweep(true, false, true)
	var shown := await sweep(true, false, false)
	var hidden := await sweep(false, false, false)
	var full := await sweep(true, true, false)
	check(shown == hidden and shown == full, "Rendering or diagnostic rays changed simulation")
	trace.close()
	if DisplayServer.get_name() != "headless":
		await projection()
	print("Moving sight rays=",rays," failures=",failures)
	quit(int(failures > 0))
