extends SceneTree
## Navigation 00. Run against the exported pack. Optional -- <new directory>
## for captures, with a real renderer. No driver is shipped in the game.
var world
var panel
var hud
var actor
var other
var events := []
var checks := 0
var failures := 0
var folder := ""

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		printerr("FAIL ", detail)
		failures += 1

func wait(ticks := 2) -> void:
	for i in ticks:
		await physics_frame

func photo(label: String) -> void:
	if not folder.is_empty():
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(folder.path_join(label + ".png")) == OK, label)

func click(point: Vector3, shift := false) -> void:
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_RIGHT
	mouse.position = world.view.unproject_position(point)
	mouse.shift_pressed = shift
	mouse.pressed = true
	root.push_input(mouse, true)
	mouse.pressed = false
	root.push_input(mouse, true)

func hit(point: Vector3) -> Dictionary:
	return world.view.surface_hit(world.view.ray_at(world.view.unproject_position(point), 1))

func place(unit, point: Vector3) -> void:
	unit.stop()
	unit.position = point
	unit.model.last = point
	unit.reset_physics_interpolation()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		folder = args[0]
		if DirAccess.dir_exists_absolute(folder) or DirAccess.make_dir_recursive_absolute(folder) != OK:
			quit(2)
			return
	world = load("res://wall.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	hud = world.get_node("Exposure")
	panel = world.get_node("Parameters")
	actor = world.actor
	actor.order_ended.connect(func(id, why): events.append([id, why]))
	panel.guard.scan_rate = 0
	panel.observer.track_target = false
	world.select_slot(3)
	other = world.partner
	await wait()
	await group_click()
	await failures_and_edits()
	await surfaces()
	await orders()
	await rejection()
	print("Navigation checks=",checks," failures=",failures)
	quit(int(failures != 0))

func group_click() -> void:
	var point := Vector3(10, 0, 0.4)
	hud.pointer = world.view.unproject_position(point)
	world.navigation.rotate_group = false
	await wait()
	check(hud.targets.size() == 2 and absf(hud.targets[0].z + 0.325) < 0.001, "Baseline centre inside wall")
	check(hud._issues == ["Nema mesta",""], "Reject blocked slot only")
	await photo("blocked-slot")
	world.navigation.rotate_group = true
	await wait()
	var a := Vector3(9.275, 0, 0.4)
	var b := Vector3(10.725, 0, 0.4)
	check(hud.targets[0].distance_to(a) < 0.001 and hud.targets[1].distance_to(b) < 0.001, "Turn pair")
	check(hud._issues == ["",""] and hud._markers.size() == 2, "Both slots fit")
	await photo("pair")
	# This centre lies in shadow. The southern slot sticks out into view.
	var middle := Vector3(7,0,0.9)
	hud.pointer = world.view.unproject_position(middle)
	await wait()
	check(not panel.observer.preview_at(middle,other) and hud.result == [false,true], "Target risk differs from centre")
	await photo("different-risk")
	hud.pointer = world.view.unproject_position(point)
	world._choose([other,actor])
	await wait()
	check(hud.targets[0].distance_to(b) < 0.001 and hud.targets[1].distance_to(a) < 0.001, "Stable on reversal")
	check(hud.result == [panel.observer.preview_at(b,other),panel.observer.preview_at(a,actor)],"Exposure follows slots")
	panel.observer.cone_visible = false
	await wait()
	check(hud._markers.size() == 2 and hud.result.is_empty(), "Independent of cone")
	world.show_slots = false
	await wait()
	check(hud._markers.is_empty(), "Disable markers")
	world.show_slots = true
	panel.observer.cone_visible = true
	click(point)
	click(point)
	await wait()
	check(actor.sprinting and other.sprinting, "Double click pair")
	check(actor.destination.distance_to(a) < 0.001 and other.destination.distance_to(b) < 0.001,"Commands match")
	await wait(215)
	print("Corner pair arrived ", actor.position, " ", other.position)
	check(actor.position.distance_to(a) < 0.001 and other.position.distance_to(b) < 0.001, "Arrivals match")
	check(events == [[1,&"arrived"]], "One order for double-click")
	hud.pointer = Vector2(-1,-1)
	await wait()
	await photo("arrival")
	place(actor,Vector3.ZERO)
	place(other,Vector3(0,0,2.1))
	world.select_slot(3)
	world.partner_walk = false
	click(Vector3(4,0,0))
	await wait(5)
	check(actor.active_order != 0 and other.blocked and other.failure == &"immobile", "One can move")
	check(other.position == Vector3(0,0,2.1) and not hud._lines.is_empty(), "One stayed, report")
	await photo("immobile")
	world.partner_walk = true
	world.show_failures = false
	await wait()
	check(hud._lines.is_empty(),"Hide reason")
	world.show_failures = true
	var menu := InputEventKey.new()
	menu.keycode = KEY_F2
	menu.pressed = true
	root.push_input(menu,true)
	panel.sections["Navigacija"].pressed.emit()
	await wait(12)
	await photo("settings")
	panel.toggle_panel()
	world.select_slot(1)

func failures_and_edits() -> void:
	place(actor, Vector3(8,0,-1.55))
	events.clear()
	var id: int = actor.move_to(Vector3(12,0,-1.55))
	var queued: int = actor.move_to(Vector3(13,0,0),true)
	await wait(85)
	check(events == [[id,&"blocked"],[queued,&"cancelled"]], "One impact and cancellation")
	check(not actor.active_order and not actor.pending_count() and actor.blocked, "Blocked order stopped")
	var stop_at: Vector3 = actor.position
	panel.height_m = 0
	await wait(5)
	check(actor.position == stop_at and events.size() == 2, "Removing obstacle cannot revive command")
	place(actor,Vector3.ZERO)
	panel.height_m = 2.8
	var start_revision: int = world.navigation.revision
	panel.wall_x = 0.0
	check(world.navigation.revision == start_revision, "Rejected edit")
	panel.wall_z = -1.55
	panel.wall_x = 10
	events.clear()
	id = actor.move_to(Vector3(7,0,-1.55))
	await wait(4)
	panel.wall_x = 7
	await wait()
	print("Edit ",panel.wall.position," order ",id," ", events," checked ",actor._checked,"/",world.navigation.revision," test ",world.navigation.check(actor,actor.goal))
	check(events == [[id,&"occupied"]] and actor.position.x < 1, "Revalidate live destination")
	panel.wall_x = 10
	panel.height_m = 0.10
	await wait()
	check(is_equal_approx(panel.solid.shape.size.y,0.1) and not panel.walk_base.disabled, "Real low solid and walking limit")
	var space = world.get_world_3d().direct_space_state
	for mask in [4,16]:
		var ray := PhysicsRayQueryParameters3D.create(Vector3(9,0.3,-1.55),Vector3(11,0.3,-1.55),mask)
		check(space.intersect_ray(ray).is_empty() == (mask == 4),"Separate masks")
	panel.height_m = 0
	panel.cover.column_on = true
	panel.cover.rock_on = true
	await wait()
	for p in [Vector3(11.8,0,-0.6),Vector3(8.25,0,-3.5)]:
		check(world.plan_at(hit(p))[actor].problem == &"occupied", "Solid at " + str(p))
	panel.restore_defaults()
	await wait()
	actor.move_to(Vector3(7,0,0))
	await wait(3)
	actor.can_walk = false
	await wait()
	check(actor.failure == &"immobile" and not actor.active_order, "Changed capability")
	actor.can_walk = true

func surfaces() -> void:
	place(actor,Vector3(7,0,0))
	panel.height_m = 0.0
	panel.ledge.edge = 11.0
	panel.ledge.height = 2.5
	await wait()
	print("Support ",actor.position, " checked ",actor._checked,"/",world.navigation.revision," sampled ",actor.support.surface_id," current ",world.navigation.support(actor).surface_id," expected ",panel.ledge.get_instance_id())
	check(actor.support.surface_id == panel.ledge.get_instance_id(), "Support changes at rest")
	events.clear()
	var id: int = actor.move_to(Vector3(7,0,0))
	await wait()
	check(events == [[id,&"level"]] and actor.position.y == 2.5, "Same XZ is not arrival")
	click(Vector3(8,2.5,0))
	await wait()
	check(actor.goal.surface_id == panel.ledge.get_instance_id() and actor.goal.shape == 0, "Retain clicked shelf")
	await wait(55)
	check(actor.position.distance_to(Vector3(8,2.5,0)) < 0.001,"Reach upper point")
	var before: Vector3 = actor.position
	click(Vector3(12,0,0))
	await wait()
	check(actor.position == before and actor.failure == &"level","No link down")
	panel.ledge.height = 0
	await wait()
	check(actor.support.surface_id == world.get_node("Ground").get_instance_id(), "Support back on ground")
	var edge := Vector3(31.65,0,1)
	actor.move_to(edge)
	await wait()
	check(actor.failure == &"edge","Disk needs full support")
	panel.radius_m = 0.25
	actor.move_to(edge)
	await wait()
	check(actor.active_order != 0,"Smaller footprint fits")
	actor.stop()
	world.select_slot(3)
	world.partner_radius = 0.55
	panel.body_height = 2.2
	world.low_ratio = 0.6
	actor.sneaking = true
	other.sneaking = true
	check(absf(actor.body.shape.height-1.32)<0.001 and absf(actor.body.position.y-0.66)<0.001,"Crouch keeps feet grounded")
	check(absf(other.body.shape.height-1.4904)<0.001 and absf(other.footprint_radius-0.55)<0.001,"Independent body")
	panel.restore_defaults()
	await wait()
	check(is_equal_approx(actor.body.shape.height,1.8) and is_equal_approx(actor.footprint_radius,0.4),"Reset body")

func orders() -> void:
	place(actor, Vector3.ZERO)
	events.clear()
	var id: int = actor.move_to(Vector3(2,0,1))
	actor.sprint_last_order(id)
	var next: int = actor.move_to(Vector3(3,0,1),true)
	var path := PackedVector3Array([Vector3(1,0,0), Vector3(1,0,1)])
	check(actor.replace_path(id,path) and actor.sprinting and actor.pending_count() == 1, "Corners preserve sprint and queue")
	check(actor.waypoint_at(0) == Vector3(2,0,1) and actor.waypoint_at(1) == Vector3(3,0,1), "Flags only logical goals")
	check(not actor.replace_path(id,PackedVector3Array([Vector3.UP])), "Reject airborne corner")
	await wait(24)
	check(actor.position.z > 0 and actor.position.x < 1.001 and actor.active_order == id, "Moving on internal segment")
	await wait(165)
	check(events == [[id,&"arrived"],[next,&"arrived"]] and actor.position == Vector3(3,0,1), "Two completions only")
	events.clear()
	id = actor.move_to(Vector3(1,0,1))
	actor.replace_path(id,path)
	await wait(4)
	next = actor.move_to(Vector3(4,0,1))
	check(not actor.replace_path(id,path), "Stale path rejected")
	actor.stop()
	await wait(5)
	check(events == [[id,&"replaced"],[next,&"stopped"]], "Stop and replace")

func rejection() -> void:
	place(actor,Vector3.ZERO)
	actor.sneaking = true
	click(Vector3(1,0,0))
	var blocked := Vector3(10,0,-1.55)
	click(blocked,true)
	click(blocked,true)
	await wait(95)
	check(actor.failure == &"occupied" and actor.sneaking and not actor.sprinting, "Rejected Shift sprint must keep crouch")
	actor.stop()
	actor.sneaking = true
	click(blocked)
	click(blocked)
	await wait()
	check(actor.failure == &"occupied" and actor.sneaking, "Rejected double click must keep crouch")
	actor.stop()
	panel.radius_m = 0.25
	place(actor,Vector3(31.65,0,0))
	await wait()
	panel.radius_m = 0.65
	check(absf(actor.footprint_radius-0.25)<0.001, "Keep disk on map while resizing at rest")
