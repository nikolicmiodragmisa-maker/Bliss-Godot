extends SceneTree
## Run from outside the Navigation 01 pack. Optional -- <new screenshot folder>.
var field
var panel
var actor
var wall
var hud
var nav
var cam
var folder := ""
var checks := 0
var failures := 0
var events := []
var minimum := INF

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", detail)

func ticks(n := 3) -> void:
	for i in n:
		await physics_frame

func photo(label: String) -> void:
	if not folder.is_empty():
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(folder.path_join(label + ".png")) == OK, label)

func at(x: float, z: float, y := 0.0) -> Vector3:
	var p: Vector3 = wall.to_global(Vector3(x, 0, z))
	p.y = y
	return p

func place(unit, point: Vector3) -> void:
	unit.stop()
	unit.position = point
	unit.model.last = point
	unit.reset_physics_interpolation()
	field._break_pair()

func click(point: Vector3, append := false) -> void:
	var mouse := InputEventMouseButton.new()
	mouse.position = cam.unproject_position(point)
	mouse.button_index = MOUSE_BUTTON_RIGHT
	mouse.shift_pressed = append
	mouse.pressed = true
	root.push_input(mouse, true)
	mouse.pressed = false
	root.push_input(mouse, true)

func on_floor(p: Vector3) -> Dictionary:
	return cam.surface_hit(cam.ray_at(cam.unproject_position(p), 1))

func gap(unit) -> float:
	var local: Vector3 = wall.to_local(unit.position).abs() - panel.solid.shape.size * 0.5
	return Vector2(maxf(local.x, 0), maxf(local.z, 0)).length() - unit.footprint_radius

func finish(label: String) -> void:
	var closest := INF
	for i in 600:
		var walking := false
		for unit in field.selected:
			closest = minf(closest, gap(unit))
			walking = walking or unit.active_order != 0
		if not walking:
			break
		await physics_frame
	minimum = minf(minimum, closest)
	check(closest >= -0.001, label + " wall overlap " + str(closest))
	for unit in field.selected:
		check(not unit.active_order and not unit.blocked and unit.global_position.distance_to(unit.destination) < 0.0001,
			label + " " + str([unit.name,unit.failure,unit.global_position,unit.destination]))

func alignment() -> void:
	var screen := root.get_visible_rect().size
	var a: Vector2 = cam.unproject_position(at(0,-1))
	var b: Vector2 = cam.unproject_position(at(0,1))
	print("Viewport ", screen, " wall ", rad_to_deg((b-a).angle()))
	var expected := atan2(cos(deg_to_rad(40)) * sin(deg_to_rad(56)), sin(deg_to_rad(40)))
	check(absf(panel.wall_angle - 40) < 0.001 and absf((b-a).angle() - expected) < 0.0001, "Building orientation")
	var plan: Dictionary = field.plan_at(on_floor(Vector3(4,0,-1)))
	var span: Vector2 = cam.unproject_position(plan[field.partner].point) - cam.unproject_position(plan[actor].point)
	check(not nav.diagonal_group and absf(span.angle() - PI/2) < 0.0001, "Original formation")
	nav.diagonal_group = true
	plan = field.plan_at(on_floor(Vector3(4,0,-1)))
	var party_axis: Vector3 = (plan[field.partner].point-plan[actor].point).normalized()
	check(party_axis.is_equal_approx(wall.global_basis.z.normalized()), "Follow wall before opening F2")
	nav.diagonal_group = false
	for unit in [actor, field.partner, panel.observer]:
		check(root.get_visible_rect().has_point(cam.unproject_position(unit.position)), "Opening frame " + str(unit.name))
	var start: Vector3 = cam.position
	var pan = cam.get_node("Screen")
	var focus: bool = pan._focused
	pan._focus(true)
	for axis in [Vector2.RIGHT,Vector2.DOWN]:
		pan._pointer = screen * 0.5 + (screen * 0.5 - Vector2.ONE) * axis
		pan._armed = true
		pan._process(0.1)
		var delta: Vector2 = a - cam.unproject_position(at(0,-1))
		check(delta.dot(axis) > 0 and absf(delta.cross(axis)) < 0.001, "Edge panning " + str(axis))
		pan.cancel_pan()
		cam.position = start
	pan._focus(focus)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		folder = args[0]
		if DirAccess.dir_exists_absolute(folder) or DirAccess.make_dir_recursive_absolute(folder) != OK:
			quit(2)
			return
	field = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(field)
	current_scene = field
	panel = field.get_node("Parameters")
	actor = field.actor
	wall = panel.wall
	hud = field.get_node("Exposure")
	cam = field.view
	nav = field.navigation
	actor.order_ended.connect(func(id, why): events.append([id,why]))
	await ticks()
	check(field.routed and nav.routes_enabled(), "Pack uses routed scene")
	await photo("opening")
	field.select_slot(3)
	await ticks()
	alignment()
	# Hit the visible long side in a deliberately rotated view.
	cam.yaw_deg = -12
	var center := at(-0.28,0,1.5)
	hud.pointer = cam.unproject_position(center)
	await ticks()
	await photo("pair")
	check(hud._markers.size() == 2 and hud._issues == ["",""], "Both slots on wall face")
	var marks = hud.targets.duplicate()
	check(marks.size() == 2 and marks[0].distance_to(marks[1]) > 1.4, "Separate slots")
	click(center)
	await ticks()
	check(actor.destination.distance_to(marks[0]) < 0.001 and field.partner.destination.distance_to(marks[1]) < 0.001, "Preview matches both orders")
	await finish("pair")
	await photo("arrived")
	if not folder.is_empty():
		var original := root.size
		var fixed: Transform3D = wall.global_transform
		root.size = Vector2i(1000,800)
		await ticks(8)
		check(absf(cam.yaw_deg + 12) < 0.001, "Resize retains manual angle")
		check(fixed.is_equal_approx(wall.global_transform), "Window resize leaves wall still")
		await photo("resized")
		root.size = original
		await ticks(8)
	field.select_slot(1)
	field.partner_on = false
	cam.yaw_deg = -12
	place(actor, at(-3,0))
	hud.pointer = cam.unproject_position(center)
	await ticks()
	check(hud._markers.size() == 1 and hud.targets[0].distance_to(at(-0.28-0.4-nav.clearance,0)) < 0.001, "Face click projects to nearest side")
	click(center)
	click(center)
	await ticks()
	check(actor.sprinting and actor.destination.distance_to(hud.targets[0]) < 0.001 and field.get_node("Destination").position.distance_to(actor.destination) < 0.001, "Sprint and marker at corrected point")
	await finish("face")
	field.pick_solids = false
	for radius in [0.2,0.4,0.65]:
		place(actor, at(-3,0))
		panel.radius_m = radius
		for side in [-1.0,1.0]:
			for end in [-1.0,1.0]:
				var aim := at(0.31 * side, 1.29 * end)
				var best := at((0.28 + 0.6 * (radius + nav.clearance)) * side, (1.25 + 0.8 * (radius + nav.clearance)) * end)
				var plan: Dictionary = field.plan_at(on_floor(aim))
				check(plan[actor].problem == &"" and best.distance_to(plan[actor].point) < 0.001, "Radial corner " + str([radius,side,end,plan[actor].point,best]))
				place(actor, at(-side * 2.4, end * 0.4))
				var target := at(side * 2.4, end * 0.4)
				click(target)
				await ticks()
				check(not actor._corners.is_empty() and wall.to_local(actor._corners[0]).z * end > 1.25, "Route uses nearer end " + str(actor._corners))
				await finish("crossing")
	place(actor, at(-2,0))
	panel.radius_m = 0.4
	panel.height_m = 0.1
	await ticks()
	events.clear()
	click(at(1,0))
	click(at(2,0), true)
	click(at(2,0), true)
	await ticks()
	check(actor.pending_count() == 1 and actor._corners.size() > 0, "Shift != internal bends")
	var id: int = actor.active_order
	await finish("Shift low wall")
	check(events == [[id,&"arrived"],[id+1,&"arrived"]], "Single completion per order " + str(events))
	place(actor, at(-3,0))
	click(at(2,0))
	await ticks()
	field._stop()
	var stopped: Vector3 = actor.position
	await ticks()
	check(not actor.active_order and stopped == actor.position and actor._corners.is_empty(), "Stop mid detour")
	click(at(2,0))
	await ticks()
	click(at(-2,1))
	await ticks()
	check(actor._corners.is_empty(), "Replace detour")
	await finish("replacement")
	click(at(2,0))
	await ticks()
	panel.height_m = 0
	await ticks()
	check(actor._corners.is_empty() and actor.active_order != 0, "Remove wall during order")
	actor.stop()
	panel.restore_defaults()
	await ticks()
	await settings()
	await boundaries()
	print("Min wall gap (m) ",minimum, " diagonal checks=",checks," failures=",failures)
	quit(int(failures != 0))

func settings() -> void:
	panel.toggle_panel()
	for section in ["Navigacija", "Visoki zid", "Kamera · pogled"]:
		panel.sections[section].pressed.emit()
	await ticks()
	var controls := {}
	for e in panel.entries:
		controls[e.key] = e.control
	check(panel.entries.size() == 121, "Controls " + str(panel.entries.size()))
	var first: float = panel.wall_angle
	place(actor, Vector3.ZERO)
	controls.wall_angle.value = -35
	controls.clearance.value = 6
	controls.diagonal_group.button_pressed = true
	for key in ["snap","pick_solids","detour"]:
		controls[key].button_pressed = false
	await ticks()
	check(absf(panel.wall_angle + 35) < 0.001 and absf(nav.clearance - 0.06) < 0.001, "Live angle and clearance")
	check(nav.diagonal_group and not nav.snap and not field.pick_solids and not nav.detour, "Toggles")
	check(field.plan_at(on_floor(at(0,0)))[actor].problem == &"occupied", "Snap disabled")
	panel.toggle_panel()
	panel.restore_defaults()
	await ticks()
	check(absf(panel.wall_angle - first) < 0.001 and absf(nav.clearance - 0.015) < 0.001 and not nav.diagonal_group and nav.snap and field.pick_solids and nav.detour and absf(cam.yaw_deg) < 0.001, "Defaults")
	place(actor, at(0.75,0))
	panel.radius_m = 0.65
	panel.wall_angle = first - 90
	check(absf(actor.footprint_radius - 0.4) < 0.001 and absf(panel.wall_angle - first) < 0.001, "No edits through actor")
	place(actor, Vector3.ZERO)
	panel.ledge.height = 2.0
	await ticks()
	check(field.plan_at(on_floor(at(0,0)))[actor].problem == &"level", "No snapping onto another level")

func boundaries() -> void:
	panel.restore_defaults()
	field.select_slot(3)
	panel.wall_angle = 90
	await ticks()
	for p in [Vector3(31.95,0,0), Vector3(31.99,0,31.99), Vector3(-31.99,0,-31.99)]:
		var hit: Dictionary = field.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP,p+Vector3.DOWN,1))
		var slots: Dictionary = field.plan_at(hit)
		for unit in field.selected:
			check(slots[unit].problem == &"" and slots[unit].point.distance_to(p) < 2.1, "Stay by map edge " + str(slots[unit].point))
		check(absf(slots[actor].point.distance_to(slots[field.partner].point) - field.spacing) < 0.001, "Preserve spacing at edge")
	panel.wall_angle = 0
	await ticks()
	var pair: Dictionary = field.plan_at(on_floor(Vector3(10,0,0.4)))
	check(pair[actor].point.distance_to(Vector3(9.275,0,0.4)) < 0.001, "Prefer exact rotation at open end")
	field.select_slot(1)
	panel.restore_defaults()
	await ticks()
	place(actor,at(-2,0))
	actor.move_to(at(2,0))
	await ticks()
	check(not actor._corners.is_empty(), "Automatic detour before switch")
	nav.detour = false
	await ticks()
	check(actor.active_order != 0 and actor._corners.is_empty(), "Disable detour live")
	actor.stop()
	nav.detour = true
	var observations := 0
	for angle in [-65,0,34,40,55.8,90]:
		place(actor,Vector3.ZERO)
		panel.wall_angle = angle
		check(absf(panel.wall_angle-angle) < 0.001 and nav.formation_axis.is_equal_approx(wall.global_basis.z.normalized()), "Angle and formation " + str(angle))
		await ticks()
		for x in range(3,15):
			for z in range(-6,6):
				var eye: Vector3 = panel.observer.eye
				var target := Vector3(x,1.6,z)
				var ray := PhysicsRayQueryParameters3D.create(eye,target,4)
				var blocked: bool = not field.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
				var shadow = panel.observer._shadow
				var offset := Vector2(target.x-eye.x, target.z-eye.z)
				var dark: bool = shadow.slice(eye.y, target.y) and shadow.covers(offset,0)
				check(dark == blocked, "Rotated shadow " + str([angle,x,z]))
				observations += 1
	print("Shadow samples ",observations)
