extends SceneTree
## Verify the actually painted pixels against independent Godot raycasts.
## Sample empty floor behind the obstacles. Skip only silhouettes where
## the centre and corners of a small patch disagree about coverage.
var world
var guard
var camera
var panel
var folder: String
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	folder = OS.get_cmdline_user_args()[0]
	if DirAccess.dir_exists_absolute(folder) or DirAccess.make_dir_recursive_absolute(folder) != OK:
		quit(2)
		return
	world = load("res://wall.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	camera = world.view
	panel = world.get_node("Parameters")
	guard = panel.observer
	panel.guard.scan_rate = 0
	guard.track_target = false
	# Isolate the projection silhouette for this solid-pixel comparison.
	# planning_cone.gd checks the separate low-cover pattern with it on.
	guard.show_low_cover = false
	guard.near_ratio = 0.95
	panel.height_m = 0
	var shapes = panel.cover
	shapes.column_on = true
	shapes.rock_on = true
	shapes.rock_height = 2.3
	shapes.rock_z = -2.94
	world.select_slot(1)
	await compare("both", world.actor)
	world.select_slot(2)
	await compare("tall", world.partner)
	shapes.column_on = false
	await compare("rock", world.partner)
	shapes.column_on = true
	shapes.rock_on = false
	await compare("column", world.partner)
	shapes.rock_on = true
	world.select_slot(3)
	panel.height_m = 2.05
	guard.show_low_cover = true
	guard.near_ratio = 0.5
	world.get_node("Exposure").pointer = camera.unproject_position(Vector3(6.2,0,-1.0))
	await wait(60)
	var timings := PackedInt64Array()
	var previous := Time.get_ticks_usec()
	for i in 180:
		await RenderingServer.frame_post_draw
		var current := Time.get_ticks_usec()
		timings.append(current - previous)
		previous = current
	timings.sort()
	print("Two units, three obstacles, cursor. GPU frames=180 median_us=", timings[90], " p95_us=",timings[170])
	world.free()
	world = load("res://navigation.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	camera = world.view
	panel = world.get_node("Parameters")
	guard = panel.observer
	panel.guard.scan_rate = 0
	guard.track_target = false
	guard.show_low_cover = false
	guard.near_ratio = 0.95
	panel.length_m = 4
	panel.wall.passage_open = true
	var wide: int = await compare("passage", world.actor)
	panel.wall.passage_width = 0.95
	var narrow: int = await compare("narrow", world.actor)
	if not panel.wall.passage_open or absf(panel.wall.passage_width - 0.95) > 0.001:
		failures += 1
	panel.wall.passage_open = false
	var sealed: int = await compare("closed", world.actor)
	if panel.wall.passage_open or not (wide > narrow + 100 and narrow > sealed + 100):
		failures += 1
	print("Projection failures=",failures)
	quit(int(failures > 0))

func wait(count: int) -> void:
	for i in count:
		await RenderingServer.frame_post_draw

func image(label: String) -> Image:
	await wait(5)
	var img := root.get_texture().get_image()
	if img.save_png(folder.path_join(label + ".png")) != OK:
		failures += 1
	return img

func compare(label: String, member) -> int:
	guard.cone_visible = false
	var blank: Image = await image(label + "-off")
	guard.cone_visible = true
	var shown: Image = await image(label + "-on")
	var samples := 0
	var visible := 0
	var mismatch := 0
	var dx := Vector3(0.05,0,0)
	var dz := Vector3(0,0,0.05)
	var plane := Plane(Vector3.UP,0.001)
	for y in range(50,root.size.y-75,4):
		for x in range(230,535,4):
			var p := Vector2(x+0.5,y+0.5)
			var pos: Vector3 = plane.intersects_ray(camera.project_ray_origin(p), camera.project_ray_normal(p))
			if pos.x < 2.3 or pos.x > 6.1:
				continue
			pos.y = 0.0
			var look: Vector3 = guard.sight_basis.inverse() * (pos - guard.global_position)
			# Transparent arc gaps are verified by check_wall.py. This
			# pixel-presence assertion only applies in the solid zone.
			if Vector2(look.x, look.z).length() >= guard.near_reach - 0.08:
				continue
			if absf(look.x) * guard._edge.x + look.z * guard._edge.y > -0.08:
				continue
			var expected: bool = guard.preview_at(pos,member)
			if guard.preview_at(pos+dx,member) != expected or guard.preview_at(pos-dx,member) != expected or guard.preview_at(pos+dz,member) != expected or guard.preview_at(pos-dz,member) != expected:
				continue
			var shown_here := blank.get_pixel(x,y) != shown.get_pixel(x,y)
			samples += 1
			visible += int(expected)
			if expected != shown_here:
				if mismatch < 4:
					print(label, " mismatch at ", pos, " expected ", expected)
				mismatch += 1
	print(label, " samples=", samples, " visible=", visible, " hidden=",samples-visible," mismatch=",mismatch)
	if mismatch or visible < 100 or samples-visible < 100:
		failures += 1
	return visible
