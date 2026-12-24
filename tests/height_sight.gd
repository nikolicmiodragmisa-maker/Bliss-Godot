extends SceneTree
## Eye to three anatomical samples, two real floor levels, and a box
## independent of the built-in wall. The cone is optional throughout.
var world
var observer
var actor
var panel
var shelf
var checks := 0
var failures := 0
var folder := ""
var ray_pairs := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		if failures < 12:
			printerr("FAIL ", label)
		failures += 1

func ticks(n := 2) -> void:
	for i in n:
		await physics_frame

func place(x: float, y: float) -> void:
	actor.stop()
	actor.global_position = Vector3(x, y, -2.65 + (15.65 - x) * 0.23)
	actor.get_node("Kain").last = actor.global_position
	actor.reset_physics_interpolation()

func capture(label: String) -> void:
	print(label, " parts=", observer.visible_parts, " rays=", observer.ray_count,
		" eye=", snappedf(observer.eye.y, 0.001), " top=", snappedf(actor.position.y + actor.profile.top_height(), 0.001))
	if folder.is_empty():
		return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(folder.path_join(label + ".png")) == OK, label)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		folder = args[0]
		if DirAccess.dir_exists_absolute(folder) or DirAccess.make_dir_recursive_absolute(folder) != OK:
			quit(2)
			return
	world = load("res://wall.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	actor = world.actor
	panel = world.get_node("Parameters")
	observer = panel.observer
	shelf = panel.ledge
	panel.guard.scan_rate = 0
	observer.track_target = false
	observer.draw_rays = true
	await ticks()
	await compare_rays()
	await aperture()
	place(9, 0)
	panel.height_m = 0.05
	await ticks(25)
	check(observer.visible_parts == 7, "Ankle wall")
	await capture("ankle")
	panel.height_m = 1.6
	await ticks(75)
	check(observer.detected and observer.visible_parts == 1, "Only standing head")
	await capture("head")
	var standing: float = actor.profile.top_height()
	actor.sneaking = true
	await ticks(1)
	check(observer.detected, "Pose has not dropped yet")
	await ticks(30)
	check(observer.visible_parts == 0 and observer.state == 3, "Crouch breaks confirmed contact")
	check(standing - actor.profile.top_height() > 0.15, "Real change in pose")
	await capture("crouch")
	panel.height_m = 0.75
	await ticks()
	check(observer.visible_parts & 1 and observer.visible_parts & 2, "Crouch above low wall")
	panel.height_m = 1.6
	actor.move_to(Vector3(8.8, 0, -1.08))
	actor.sprint_last_order(actor.active_order)
	await ticks(45)
	check(not actor.sneaking and observer.visible_parts == 1, "Sprint raises head again")
	panel.height_m = 1.85
	await ticks()
	check(observer.visible_parts == 0, "Wall above standing head")
	actor.profile.scale_y = 1.35
	await ticks()
	check(observer.visible_parts & 1, "Tall actor")
	actor.profile.scale_y = 1.0
	observer.profile.scale_y = 1.65
	await ticks()
	check(observer.visible_parts & 1, "Taller observer can see over wall")
	observer.profile.scale_y = 1.0
	panel.height_m = 0.0
	place(9.45, 0)
	shelf.edge = 12
	shelf.height = 4
	await ticks(4)
	check(actor.position.y == 4 and observer.position.y == 0, "Observer below")
	check(observer.visible_parts == 1, "Head peeks over crest")
	await capture("up")
	observer.upward_deg = 12
	await ticks()
	check(observer.visible_parts == 0, "Outside upward aperture")
	observer.upward_deg = 50
	place(8.4, 4)
	await ticks()
	check(observer.visible_parts == 0, "Retreat from upper lip")
	await capture("back")
	place(10.9, 4)
	await ticks()
	check(observer.visible_parts & 1, "Approach rim")
	shelf.edge = 13.0
	shelf.right_high = true
	await ticks()
	check(actor.position.y == 0 and observer.position.y == 4, "Observer above")
	check(observer.visible_parts == 0, "Blind spot at base")
	await capture("base")
	place(8.5, 0)
	await ticks()
	check(observer.visible_parts & 1, "Looking down over lip")
	await capture("down")
	observer.downward_deg = 10
	await ticks()
	check(observer.visible_parts == 0, "Outside downward aperture")
	observer.downward_deg = 65
	shelf.height = 0
	await ticks()
	check(observer.position.y == 0 and not observer._upper.visible, "Return to ground")
	await other_shape()
	observer.draw_rays = false
	observer.get_node("Cone").free()
	panel.height_m = 1.6
	place(9, 0)
	await ticks(120)
	check(observer.detected and observer.ray_count <= 6, "Detached cone")
	panel.height_m = 3
	await ticks()
	check(not observer.detected and observer.ray_count == 0, "No terrain casts behind high wall")
	place(-15, 0)
	await ticks()
	check(observer.ray_count == 0, "No remote ray")
	print("Height sight pairs=", ray_pairs, " checks=", checks, " failures=", failures)
	quit(int(failures > 0))

func aperture() -> void:
	panel.height_m = 0.0
	observer.downward_deg = 45.0
	await ticks()
	var origin: Vector3 = observer.eye
	var forward: Vector3 = -observer.sight_basis.z
	var point := origin + forward * 1.0 - Vector3.UP * 1.1
	var touch: float = observer._part(point, 0.4, observer.sight_basis, 15.0, true, false, 2)
	check(absf(touch - 1.1) < 0.0001, "Chest straddling vertical limit")
	point.y -= 0.4
	check(is_inf(observer._part(point, 0.4, observer.sight_basis, 15.0, true, false, 2)), "Whole chest outside limit")
	observer.downward_deg = 65.0

func other_shape() -> void:
	# No wall reference, scripted shelf or special case for this solid.
	var body := StaticBody3D.new()
	body.collision_layer = 8
	var solid := CollisionShape3D.new()
	var rock := CylinderShape3D.new()
	rock.height = 4.0
	rock.radius = 0.8
	solid.shape = rock
	body.add_child(solid)
	body.position = Vector3(12.65, 2, -1.96)
	world.add_child(body)
	await ticks(3)
	check(observer.visible_parts == 0 and observer.ray_count == 3, "Independent opaque cylinder")
	body.position.z += 4.0
	await ticks()
	check(observer.visible_parts == 7, "No stale cylinder")
	body.free()

func compare_rays() -> void:
	# Independent Godot shape intersection versus projected 3D segments.
	# The built-in collision proxy and mesh agree for these heights.
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	for h in [0.8, 1.25, 1.6, 1.75, 2.8, 4.5]:
		panel.height_m = h
		await ticks()
		var start: Vector3 = observer.eye
		for y in [0.25, 0.95, 1.42, 1.72, 2.4, 3.75, 6.0]:
			for a in range(-18, 19, 2):
				var axis: Vector3 = -observer.sight_basis.z.rotated(Vector3.UP, deg_to_rad(a))
				for j in range(1, 61):
					var point: Vector3 = start + axis * (j * 0.2417)
					point.y = y
					var query := PhysicsRayQueryParameters3D.create(start, point, 4)
					var hit := not space.intersect_ray(query).is_empty()
					var blocked := is_inf(observer.first_touch(point, 0))
					check(hit == blocked, "3D box h=%s point=%s hit=%s" % [h, point, hit])
					ray_pairs += 1
	# Top-face tangency and a disk peeking beyond the finite far plane.
	var shadow = observer._shadow
	var far_x: float = observer.global_position.x - panel.wall_x + panel.width_m * 0.5
	check(shadow.slice(2.0, 1.0), "Original tall slice")
	shadow.top = 1.5
	check(shadow.slice(2.0, 1.0), "Finite slice")
	var end := far_x * 2
	check(shadow.covers(Vector2(-end + 0.001, 1.8), 0.00001), "Inside by one millimetre")
	check(not shadow.covers(Vector2(-end - 0.001, 1.8), 0.00001), "Outside by one millimetre")
	var disk := Vector2(-end + 0.20, 1.8)
	var nearest: float = shadow.exposed_touch(disk, 0.4, Vector2.LEFT, Vector2.from_angle(0.5), 0.00001)
	var expected := Vector2(-end, 1.8 - sqrt(0.12)).length()
	check(absf(nearest - expected) < 0.0001, "Disk crosses finite far edge")
	check(is_inf(shadow.exposed_touch(Vector2(-end + 0.40, 1.8), 0.4, Vector2.LEFT, Vector2.from_angle(0.5), 0.00001)), "Disk tangency")
