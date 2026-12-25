extends SceneTree
## External Navigation 02 replay. The same targets exercise the motor,
## the live F2 controls and the F4 shortcut, with or without a display.
var field
var panel
var wall
var hero
var guard
var events := []
var checks := 0
var failures := 0
var folder := ""
var minimum := INF
var samples := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		if failures <= 15:
			printerr("FAIL ", label)

func ticks(count := 3) -> void:
	for i in count:
		await physics_frame

func photo(label: String) -> void:
	if folder.is_empty():
		return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(folder.path_join(label + ".png")) == OK, "Photo " + label)

func at(x: float, z := 0.0) -> Vector3:
	var pos: Vector3 = wall.to_global(Vector3(x, 0, z))
	pos.y = 0
	return pos

func place(unit, pos: Vector3) -> void:
	unit.stop()
	unit.position = pos
	unit.model.last = pos
	unit.reset_physics_interpolation()

func toggle() -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_F4
	key.pressed = true
	root.push_input(key, true)
	key.pressed = false
	root.push_input(key, true)

func click(pixel: Vector2, button: MouseButton) -> void:
	var move := InputEventMouseMotion.new()
	move.position = pixel
	root.push_input(move, true)
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.position = pixel
		event.pressed = down
		event.button_mask = 1 << (int(button)-1) if down else 0
		root.push_input(event, true)

func finish(unit, name: String, success := true) -> void:
	var destination: Vector3 = unit.waypoint_at(unit.pending_count())
	for i in 900:
		await physics_frame
		for part in [wall.solid,wall.second]:
			if part.disabled:
				continue
			var d: Vector3 = part.to_local(unit.position).abs() - part.shape.size * 0.5
			minimum = minf(minimum, Vector2(maxf(0,d.x),maxf(0,d.z)).length() - unit.footprint_radius)
		if not unit.active_order:
			break
	check(not unit.active_order, "Timeout " + name)
	check(minimum > -0.001, "Penetration " + name)
	if success:
		check(not unit.blocked and unit.position.distance_to(destination) < 0.0001, name + str([unit.position,destination,unit.failure]))
	else:
		check(unit.blocked and unit.failure == &"blocked", name + " blocked " + str(unit.failure))

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		folder = args[0]
		if DirAccess.dir_exists_absolute(folder) or DirAccess.make_dir_recursive_absolute(folder) != OK:
			quit(2)
			return
	else:
		root.size = Vector2i(1280,720)
	field = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(field)
	current_scene = field
	panel = field.get_node("Parameters")
	wall = panel.wall
	hero = field.actor
	guard = panel.observer
	panel.guard.scan_rate = 0
	guard.track_target = false
	hero.order_ended.connect(func(id, why): events.append([id,why]))
	await ticks()
	check(absf(wall.wall_angle-40) < 0.001 and not wall.passage_open and not wall.span_map, "Default wall")
	await photo("closed")
	click(panel.passage_button.get_global_rect().get_center(), MOUSE_BUTTON_LEFT)
	await ticks()
	check(wall.passage_open and not wall.second.disabled and not hero.active_order, "Open by button")
	await photo("open")
	panel.toggle_menu()
	toggle()
	check(wall.passage_open, "Menu consumes F4")
	panel.toggle_menu()
	panel.toggle_panel()
	panel.sections["Prolaz"].pressed.emit()
	await ticks(6)
	var controls := {}
	for e in panel.entries:
		controls[e.key] = e.control
	controls.passage_width.value = 0.95
	controls.span_map.button_pressed = true
	await ticks()
	check(wall.span_map and absf(wall.passage_width-0.95)<0.001, "Live width and span")
	await photo("parameters")
	controls.passage_open.button_pressed = false
	check(not wall.passage_open and wall.second.disabled, "Closed by switch")
	panel.restore_defaults()
	panel.toggle_panel()
	check(not wall.passage_open and not wall.span_map and is_equal_approx(wall.passage_width,1.4), "Reset")
	panel.guard.scan_rate = 0
	guard.track_target = false
	await ticks()
	await sight()
	await reroute()
	await widths()
	await queue()
	await edits_between_clicks()
	await silhouette()
	await sweep()
	print("Min gap ", minimum," m, visibility rays=",samples," checks=",checks," failures=",failures)
	quit(int(failures > 0))

func sight() -> void:
	wall.length_m = 5.0
	var centre := at(0)
	var feet: Vector3 = guard.position.lerp(centre,1.55)
	feet.y = 0
	place(hero,feet)
	await ticks()
	check(guard.state == 0 and not guard.preview_at(feet,hero), "Closed centre")
	toggle()
	check(guard.preview_at(feet,hero), "Immediate preview on open")
	await ticks(6)
	check(guard.state == 1 and guard.front > 0, "Observer starts acquisition")
	await photo("acquiring")
	toggle()
	check(not guard.preview_at(feet,hero), "Immediate preview on close")
	await ticks(2)
	check(guard.state == 3 and guard.visible_parts == 0, "Lose contact behind closure")
	await photo("lost")
	place(hero, Vector3.ZERO)
	for angle in [0,40,-35,82]:
		wall.wall_angle = angle
		check(absf(wall.wall_angle-angle)<0.001, "Sight angle")
		for opened in [true,false]:
			wall.passage_open = opened
			await ticks()
			for x in range(3,15):
				for z in range(-16,17):
					var point := Vector3(x, 1.6, z * 0.25)
					var ray := PhysicsRayQueryParameters3D.create(guard.eye,point,4)
					var occluded: bool = not field.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
					var offset := Vector2(point.x-guard.eye.x,point.z-guard.eye.z)
					var dark: bool = guard._covered_by_wall(guard.eye.y,point.y,offset)
					check(dark == occluded, "Physical sight " + str([angle,opened,x,z]))
					samples += 1
	wall.wall_angle = 40
	wall.length_m = 4.0
	wall.passage_open = true
	await ticks()

func reroute() -> void:
	place(hero,at(-3.5))
	await ticks()
	var target := at(2.6)
	var pixel: Vector2 = field.view.unproject_position(target)
	var hud = field.get_node("Exposure")
	hud.pointer = pixel
	await ticks()
	check(hud.targets.size()==1 and hud.targets[0].distance_to(target)<0.001, "Preview through passage")
	events.clear()
	click(pixel,MOUSE_BUTTON_RIGHT)
	click(pixel,MOUSE_BUTTON_RIGHT)
	await ticks(12)
	var id: int = hero.active_order
	check(id > 0 and hero.sprinting and hero._corners.is_empty(), "Direct sprint")
	hero.move_to(at(3,0.8),true)
	toggle()
	await ticks()
	check(hero.active_order==id and hero.sprinting and not hero._corners.is_empty() and hero.pending_count()==1, "Detour without replacing Shift")
	await photo("detour")
	await finish(hero,"Detour and queued order")
	check(events == [[id,&"arrived"],[id+1,&"arrived"]], "Each order once " + str(events))
	place(hero,at(-3))
	hero.move_to(target)
	await ticks()
	check(not hero._corners.is_empty(),"Closed detour")
	toggle()
	await ticks()
	check(hero._corners.is_empty() and hero.active_order>0,"Open removes detour")
	await finish(hero,"Reopened")
	place(hero,at(0))
	var revision: int = field.navigation.revision
	toggle()
	wall.passage_width = 0.5
	check(wall.passage_open and wall.passage_width > 1.3 and field.navigation.revision==revision, "Reject closure or narrowing on actor")
	check(not wall.overlaps(hero.position,hero.footprint_radius), "Safe jambs")
	place(hero,at(-3))
	wall.height_m = 0.1
	check(not wall.walk_base.disabled and not wall.second_base.disabled, "Low wall skirts")
	wall.height_m = 0
	check(wall.solid.disabled and wall.second.disabled and wall.walk_base.disabled and wall.second_base.disabled, "Zero removes both")
	wall.height_m = 2.8
	await ticks()

func widths() -> void:
	field.select_slot(3)
	var partner = field.partner
	var target := at(2.8)
	wall.passage_width = 0.95
	wall.span_map = true
	place(hero,at(-3))
	place(partner, at(-4))
	await ticks()
	check(wall.span_map, "Extend both ends")
	var hit: Dictionary = field.view.surface_hit(field.view.ray_at(field.view.unproject_position(target),1))
	var plan: Dictionary = field.plan_at(hit)
	check(plan[hero].problem==&"" and plan[partner].problem==&"blocked","Group preview by radius")
	await photo("narrow")
	hero.move_to(target)
	partner.move_to(target)
	await ticks()
	check(hero.active_order and partner.blocked, "Narrow aperture separates party")
	await finish(hero, "Small through narrow")
	await finish(partner, "Large refused",false)
	place(hero, Vector3.ZERO)
	wall.span_map = false
	await ticks()
	partner.move_to(target)
	await ticks()
	check(not partner._corners.is_empty(),"Wide actor takes outer end")
	await finish(partner,"Large detour")
	place(partner,at(-3))
	wall.span_map = true
	wall.passage_width = 1.4
	await ticks()
	partner.move_to(target)
	await finish(partner,"Large after widening")
	field.partner_on = false
	wall.passage_width = 0.85
	field.navigation.clearance = 0.10
	for sign_x: float in [-1,1]:
		place(hero,at(sign_x * 3,1.5))
		hero.move_to(at(-sign_x * 3,-0.5))
		await finish(hero,"Angled entry " + str(sign_x))
	field.navigation.clearance = 0.015

func _close_after_arrival(_id: int, why: StringName) -> void:
	if why == &"arrived":
		wall.passage_open = false

func queue() -> void:
	wall.passage_width = 1.4
	wall.span_map = true
	place(hero,at(-3))
	await ticks()
	events.clear()
	var id: int = hero.move_to(at(3))
	hero.move_to(at(4), true)
	await ticks(15)
	var position: Vector3 = hero.position
	toggle()
	await finish(hero,"Sealed during walk",false)
	check(hero.position.distance_to(position)<0.001 and events == [[id,&"blocked"],[id+1,&"cancelled"]],"Stop and cancel once " + str(events))
	await photo("blocked")
	toggle()
	await ticks()
	check(not hero.active_order,"No resurrection on reopen")
	place(hero,at(-3))
	events.clear()
	id = hero.move_to(at(-2))
	hero.move_to(at(3),true)
	hero.move_to(at(4),true)
	hero.order_ended.connect(_close_after_arrival,CONNECT_ONE_SHOT)
	await finish(hero,"Edit from arrival callback",false)
	check(events == [[id,&"arrived"],[id+1,&"blocked"],[id+2,&"cancelled"]], "Shift transition " + str(events))
	check(hero.position.distance_to(at(-2))<0.001,"No stale step")
	wall.passage_open = true
	await ticks()
	hero.move_to(at(0))
	await ticks()
	wall.passage_open = false
	await ticks()
	check(hero.failure==&"occupied" and not hero.active_order, "Closed over pending destination")

func silhouette() -> void:
	var max_gap := 0.0
	var partial := 0
	var overlap := 0
	guard.angle_degrees = 160
	for angle in [40,82]:
		wall.wall_angle = angle
		wall.passage_open = true
		await ticks()
		var side := signf(wall.to_local(guard.position).x)
		for index in range(-40,41):
			var target := at(-side * 1.6,index * 0.055)
			target.y = 1.6
			var local: Vector3 = guard.sight_basis.inverse() * (target-guard.position)
			if absf(local.x)*guard._edge.x + local.z*guard._edge.y >= -0.5:
				continue
			var disk: float = guard.first_touch(target,0.4)
			var centre: float = guard.first_touch(target,0)
			var best := INF
			var visible := 0
			# Reference only the actual collision boxes, never the shadow planes.
			for j in 360:
				var p := target + Vector3(0.4,0,0).rotated(Vector3.UP,deg_to_rad(j))
				var ray := PhysicsRayQueryParameters3D.create(guard.eye,p,4)
				if field.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
					visible += 1
					best = minf(best,Vector2(p.x-guard.eye.x,p.z-guard.eye.z).length())
			if visible in [1,2]:
				continue
			if angle==40 and not is_finite(centre) and visible>3:
				partial += 1
			if angle==82 and visible==0:
				overlap += 1
			if visible:
				max_gap = maxf(max_gap, absf(disk-best))
			check(is_finite(disk)==(visible>0) and (not visible or absf(disk-best)<0.01),"Body disk " + str([angle,index,disk,best,visible]))
	print("Silhouette partial=",partial," occluded=",overlap," max delta=",max_gap)
	check(partial>0 and overlap>0, "Silhouette coverage")
	wall.wall_angle = 40
	guard.angle_degrees = 44

func sweep() -> void:
	# Exhaust both approach directions, two offsets and two end constraints.
	# Advance the actual motor synchronously once the scene has settled.
	var attempts := 0
	var first_fail := failures
	place(hero, Vector3.ZERO)
	wall.passage_open = true
	for angle in [-48,0,40,55.8,90]:
		wall.span_map = false
		wall.wall_angle = angle
		for span in [false,true]:
			wall.span_map = span
			check(wall.span_map == span and absf(wall.wall_angle-angle)<0.001, "Sweep setting")
			for radius: float in [0.2,0.4,0.55,0.65]:
				panel.radius_m = radius
				for gap: float in [radius*2-0.05,radius*2+0.05,0.95,1.4]:
					wall.passage_width = gap
					await ticks(2)
					check(is_equal_approx(wall.passage_width,gap) and is_equal_approx(hero.footprint_radius,radius),"Sweep dimensions")
					for direction: float in [-1,1]:
						for offset: float in [0,1.5]:
							place(hero,at(3*direction,offset))
							var destination := at(-3*direction,-offset/3)
							hero.move_to(destination)
							for i in 150:
								hero._physics_process(0.08)
								if not hero.active_order:
									break
							var fits: bool = gap>2*radius or not span
							var arrived: bool = not hero.blocked and hero.position.distance_to(destination)<0.0001
							check(not hero.active_order and (arrived if fits else hero.failure==&"blocked"),"Sweep " + str([angle,span,radius,gap,direction,offset,hero.failure,hero.position]))
							attempts += 1
					place(hero,Vector3.ZERO)
	print("Passage routes=",attempts," errors=",failures-first_fail)

func edits_between_clicks() -> void:
	place(hero,at(-3))
	field.pick_solids = false
	wall.span_map = true
	wall.passage_open = false
	await ticks()
	var pixel: Vector2 = field.view.unproject_position(at(0.1))
	var hit: Dictionary = field.view.surface_hit(field.view.ray_at(pixel,1))
	var plan: Dictionary = field.plan_at(hit)
	check(plan[hero].problem==&"" and plan[hero].point.distance_to(at(-0.695))<0.001, "Snap to reachable side " + str(plan[hero].point))
	for tick_between in [true,false]:
		wall.passage_open = false
		await ticks()
		click(pixel,MOUSE_BUTTON_RIGHT)
		if tick_between:
			await ticks(2)
		toggle()
		click(pixel,MOUSE_BUTTON_RIGHT)
		await ticks()
		check(not hero.sprinting and hero.destination.distance_to(at(0.1))<0.001,"Separate clicks across F4 " + str(tick_between))
		hero.stop()
	field.pick_solids = true
	wall.span_map = false
	wall.length_m = 5.0
	wall.passage_width = 1.4
	for angle in [40,82]:
		wall.wall_angle = angle
		guard.refresh_wall()
		await ticks()
		check(guard._second_shadow != null, "Retain second jamb after refresh")
		var p: Vector3 = guard.position.lerp(at(-0.28,-0.7),1.4) - wall.global_basis.z * 0.12
		p.y = 1.24
		check(is_inf(guard.first_touch(p,0.0)), "Centre in shadow " + str(angle))
		check(is_finite(guard.first_touch(p,0.4)) == (angle==40), "Second jamb clips partial chest " + str(angle))
	wall.wall_angle = 40
	wall.height_m = 1.45
	await ticks()
	var visible := 0
	var blocked := 0
	for k in [-1.5,1.5]:
		for i in range(1,31):
			var p: Vector3 = guard.position.lerp(at(0,k),1.18)
			p.y = i * 0.075
			var ray := PhysicsRayQueryParameters3D.create(guard.eye,p,4)
			var hidden: bool = not field.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
			var offset := Vector2(p.x-guard.eye.x,p.z-guard.eye.z)
			check(guard._covered_by_wall(guard.eye.y,p.y,offset)==hidden, "Low jamb " + str([k,i]))
			samples += 1
			visible += int(not hidden)
			blocked += int(hidden)
	check(visible>10 and blocked>10,"Both vertical outcomes")
	wall.height_m = 2.8
	wall.length_m = 4.0
	wall.span_map = true
	await ticks()
