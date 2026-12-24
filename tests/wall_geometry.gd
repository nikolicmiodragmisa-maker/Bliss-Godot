extends SceneTree
## Independent physics rays, exact grazing cases and one physical collision.
var sentry
var origin: Vector3
var failures := 0
var checks := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		if failures <= 10:
			printerr(message)

func _run() -> void:
	# Test the opening scene against physics before the fixed-coordinate
	# grazing fixture. Its exact millimetre offsets require the original box.
	await _rotated()
	var world = load("res://wall.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	await physics_frame
	sentry = world.get_node("Sentry")
	origin = sentry.global_position
	var mesh: MeshInstance3D = world.get_node("Wall/Masonry")
	_check(mesh.mesh.size == sentry.wall.shape.size and mesh.global_transform == sentry.wall.global_transform,
		"Solid and rendered box differ")
	_check(is_equal_approx(world.actor.footprint_radius, 0.4), "Unexpected actor radius")
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var fwd: Vector3 = -sentry.sight_basis.z
	var blocked := 0
	var clear := 0
	for i in range(-43, 44):
		var ray := fwd.rotated(Vector3.UP, deg_to_rad(i * 0.5))
		for j in range(1, 150):
			var p := origin + ray * (j * 0.1)
			var query := PhysicsRayQueryParameters3D.create(origin + Vector3.UP, p + Vector3.UP, 4)
			var hit := not space.intersect_ray(query).is_empty()
			blocked += int(hit)
			clear += int(not hit)
			_check(sentry.contains(p) == (not hit), "Ray disagrees at %s" % p)
	print("Physics rays blocked=", blocked, " clear=", clear)
	_check(blocked > 1000 and clear > 1000, "Insufficient coverage")
	var home := Vector3(5.4, 0, -0.87)
	_check(not sentry.contains(home) and is_inf(sentry.first_touch(home, 0.4)), "Hidden target")
	_check(sentry.contains(Vector3(10.281, 0, -1.55)), "Just before front face")
	_check(not sentry.contains(Vector3(10.279, 0, -1.55)), "Just behind front face")
	for end: float in [-2.8, -0.3]:
		_probe_edge(end)
	sentry.get_node("Cone").free()
	_check(is_inf(sentry.first_touch(home, 0.4)), "Removing the decal removed the shadow")

	# Put a crouched target just in front of the wall, then in the
	# distant stripes and behind cover. No command or navigation timing.
	world.actor.sneaking = true
	world.actor.global_position = Vector3(11.5, 0, -1.8)
	await physics_frame
	_check(sentry.state == 1, "Near crouch should be visible")
	for i in 60:
		await physics_frame
	_check(sentry.detected, "Near crouch was not confirmed")
	world.actor.global_position = Vector3(5.4, 0, 2.7)
	await physics_frame
	_check(sentry.detected, "Confirmed crouch lost in open stripes")
	world.actor.global_position = Vector3(9.0, 0, -1.4)
	await physics_frame
	_check(sentry.state == 3, "Wall did not break confirmed crouch at close range")
	world.actor.global_position = Vector3(5.4, 0, 2.7)
	await physics_frame
	_check(sentry.state == 3, "Stale confirmation after loss of sight")
	world.actor.sneaking = false
	await physics_frame
	_check(sentry.detected, "Residual front did not reacquire standing target")

	# No navigation here. A direct order must not carry the body through.
	world.actor.global_position = Vector3(8.0, 0, -1.55)
	world.actor.move_to(Vector3(12.0, 0, -1.55))
	for i in 120:
		await physics_frame
	_check(absf(world.actor.global_position.x - 9.32) < 0.005, "Collision at wrong position")
	world.actor.stop()
	_check(world.actor.active_order == 0, "Cannot stop a blocked order")
	print("Wall geometry checks=", checks, " failures=", failures)
	quit(int(failures > 0))

func _rotated() -> void:
	var world = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(world)
	current_scene = world
	await physics_frame
	sentry = world.get_node("Sentry")
	origin = sentry.global_position
	var mesh: MeshInstance3D = world.get_node("Wall/Masonry")
	_check(mesh.mesh.size == sentry.wall.shape.size and mesh.global_transform == sentry.wall.global_transform, "Rotated mesh")
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var blocked := 0
	for i in range(-43, 44):
		var ray: Vector3 = (-sentry.sight_basis.z).rotated(Vector3.UP, deg_to_rad(i * 0.5))
		for j in range(1, 150):
			var p := origin + ray * (j * 0.1)
			var query := PhysicsRayQueryParameters3D.create(origin + Vector3.UP, p + Vector3.UP, 4)
			var hit := not space.intersect_ray(query).is_empty()
			blocked += int(hit)
			_check(sentry.contains(p) == (not hit), "Rotated ray disagrees at %s" % p)
	_check(blocked > 1000 and blocked < 11963, "Insufficient rotated coverage")
	print("Opening physics rays blocked=",blocked," clear=",12963-blocked," failures=",failures)
	root.remove_child(world)
	world.free()

func _probe_edge(end: float) -> void:
	var ray := (Vector3(10.28, 0, end) - origin).normalized()
	var outward := Vector3(ray.z, 0, -ray.x) * signf(end + 2.65)
	var border := origin + ray * 10.0
	_check(sentry.contains(border + outward * 0.001), "Visible millimetre")
	_check(not sentry.contains(border), "Exact shadow boundary")
	_check(not sentry.contains(border - outward * 0.001), "Hidden millimetre")
	_check(is_inf(sentry.first_touch(border - outward * 0.4, 0.4)), "Tangent from inside")
	_check(is_inf(sentry.first_touch(border - outward * 0.401, 0.4)), "Fully hidden disk")
	for inset: float in [0.0, 0.2, 0.399]:
		var center := border - outward * inset
		var expected := 10.0 - sqrt(0.16 - inset * inset)
		_check(absf(sentry.first_touch(center, 0.4) - expected) < 0.00005, "Chord at %s / %s" % [end, inset])
	# Aim a narrow sector into the shadow. Only a widening slit can
	# reach the protruding part of this disk.
	var base: Basis = sentry.global_basis
	var angle: float = sentry.angle_degrees
	sentry.angle_degrees = 10.0
	for turn: float in [-0.01, 0.0, 0.01]:
		var aim := ray.rotated(Vector3.UP, -signf(end + 2.65) * deg_to_rad(5.0 + turn))
		sentry.rotate_y((-sentry.sight_basis.z).signed_angle_to(aim, Vector3.UP))
		var touch: float = sentry.first_touch(border - outward * 0.2, 0.4)
		_check(is_finite(touch) == (turn < 0.0), "Sector alignment %s / %s" % [end, turn])
	sentry.global_basis = base
	sentry.angle_degrees = angle
