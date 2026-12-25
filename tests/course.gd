extends SceneTree
## Input replay on the playable course. Synthetic events never move the OS mouse.
var field
var screen
var ui
var camera
var wall
var cover
var editor
var hud
var centre: Vector2
var folder := ""
var errors := 0
var checks := 0
var max_pixel_error := 0.0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, name: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		if errors < 16:
			printerr("FAIL ",name)

func ticks(n := 3) -> void:
	for i in n:
		await physics_frame

func photo(label: String) -> void:
	if not folder.is_empty():
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(folder.path_join(label+".png")) == OK,"Photo")

func key(code: Key, down := true) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = down
	root.push_input(e,true)
	if down:
		key(code,false)

func button(p: Vector2, down: bool, index := MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.position = p
	e.button_index = index
	e.pressed = down
	e.button_mask = (1 << (int(index)-1)) if down else 0
	root.push_input(e,true)

func move(p: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = p
	e.relative = Vector2(60,-150) # Absolute mode must ignore stale relative deltas.
	root.push_input(e,true)

func click(p: Vector2) -> void:
	move(p)
	button(p,true)
	button(p,false)
	await ticks()

func push(control: Control) -> void:
	check(control.is_visible_in_tree(), "Visible " + str(control))
	await click(control.get_global_rect().get_center())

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
	ui = field.get_node("Parameters")
	editor = ui.course
	wall = ui.wall
	cover = ui.cover
	hud = field.get_node("Exposure")
	camera = field.view
	screen = ui.screen
	centre = root.get_visible_rect().size * 0.5
	ui.guard.scan_rate = 0
	ui.observer.track_target = false
	await ticks(5)
	screen._focus(true)
	check(not screen._native and not screen.capture_drag and field.course,"Playable scene and bounded drag")
	check(cover.column_on and cover.rock_on and wall.visible,"Three active obstacles")
	check(absf(wall.wall_angle - 45) < 0.001,"Wall direction")
	for item in [[field.actor,40],[wall,45]]:
		var dir: Vector3 = item[0].position-ui.observer.position
		check(absf(rad_to_deg(atan2(dir.z,-dir.x))-item[1])<0.001,"Angle from observer")
	await photo("start")
	await inspect()
	await anchor_drag()
	await boundary()
	print("Course ", root.size," checks=",checks," failures=", errors," worst anchor error px=",max_pixel_error)
	quit(int(errors>0))

func inspect() -> void:
	await push(editor.tab)
	await ticks(6)
	check(field.editing and ui.drawer.visible and not ui.groups.visible,"F3 opens")
	var controls := {}
	for e in ui.entries:
		controls[e.key] = e.control
	check(ui.entries.size()==128 and controls.size()==128, "Unique controls " + str([controls.size(),ui.entries.size()]))
	controls.wall_angle.value = 13
	controls.passage_width.value = 0.95
	check(absf(wall.wall_angle-13)<0.01 and absf(wall.passage_width-0.95)<0.001,"F3 parameters live")
	await push(ui.reset_button)
	check(absf(wall.wall_angle-45)<0.01 and absf(wall.passage_width-1.4)<0.001,"F3 parameters restored")
	await photo("wall")
	key(KEY_F2)
	await ticks(4)
	check(not field.editing and ui.groups.visible and ui.drawer.visible,"F2 swaps")
	check(not ui.sections.has("Visoki zid") and not ui.sections.has("Prolaz") and not ui.sections.has("Stub i stena"),"Separate pages")
	controls.anchor_size.value = 130
	check(is_equal_approx(screen.anchor_size,1.3),"Grip size")
	controls.anchor_size.value = 100
	await photo("general")
	key(KEY_F3)
	await ticks(4)
	check(field.editing and not ui.groups.visible,"F3 switches directly")
	await push(editor.tabs[2])
	await photo("rock")
	check(editor.selected == 2,"Select rock")
	await push(editor.remove)
	check(not cover.rock_on and not cover.get_node("Boulder").visible,"Remove rock")
	await push(editor.action)
	check(editor.placing,"Await placement")
	var point := Vector3(9.3,0,-4.1)
	await click(camera.unproject_position(point))
	check(cover.rock_on and cover.get_node("Boulder").position.distance_to(point)<0.001,"Place at exact click")
	await push(editor.tabs[0])
	var p: Vector2 = camera.unproject_position(point + Vector3.UP)
	var dest := Vector3(4,0,-2)
	var end: Vector2 = camera.unproject_position(dest + Vector3.UP)
	var rev: int = field.navigation.revision
	move(p)
	button(p,true)
	move(end)
	await ticks()
	check(editor.selected==2 and editor.busy(),"Pick rock on field")
	check(field.navigation.revision==rev,"Preview does not change the game")
	await photo("drag")
	button(end,false)
	move(centre)
	await ticks()
	check(cover.get_node("Boulder").position.distance_to(dest)<0.001 and field.navigation.revision==rev+1, "One edit on release")
	check(field.selected == [field.actor] and not field.actor.active_order,"No orders leak")
	check(blocks(dest) and not blocks(point),"Physical blocker moved")
	await push(editor.action)
	rev = field.navigation.revision
	await click(camera.unproject_position(field.actor.position))
	check(field.navigation.revision==rev and cover.get_node("Boulder").position.distance_to(dest)<0.001, "Reject drop on actor")
	key(KEY_DELETE)
	await ticks()
	check(not cover.rock_on and not blocks(dest),"Del removes collider")
	await push(editor.tabs[0])
	await push(editor.remove)
	var a: Vector3 = ui.observer.position
	var target := a.lerp(Vector3.ZERO,0.72)
	check(ui.observer.preview_at(target,field.actor),"Unobstructed centre")
	await push(editor.tabs[2])
	await push(editor.action)
	await click(camera.unproject_position(a.lerp(target,0.52)))
	check(not ui.observer.preview_at(target,field.actor),"New rock blocks sight")
	await photo("cover")
	await push(editor.remove)
	check(ui.observer.preview_at(target,field.actor),"Restored sight")
	await push(ui.reset_button)
	await push(editor.tabs[1])
	await push(editor.action)
	await click(camera.unproject_position(Vector3(0,0,-3)))
	check(absf(cover.column_x)<0.001 and absf(cover.column_z+3)<0.001,"Move column in both axes")
	await push(editor.tabs[0])
	key(KEY_F4)
	await ticks()
	check(wall.passage_open,"F4 during editing")
	await push(editor.action)
	await click(camera.unproject_position(Vector3(6,0,-4)))
	check(absf(wall.wall_x-6)<0.001 and absf(wall.wall_z+4)<0.001,"Move wall")
	var part: Vector3 = wall.second.global_position
	move(camera.unproject_position(part))
	button(camera.unproject_position(part),true)
	await ticks()
	check(editor.selected==0 and editor.busy(),"Pick second wall piece")
	key(KEY_ESCAPE)
	button(centre,false)
	await ticks()
	check(field.editing and not editor.busy(),"Esc cancels edit")
	rev = field.navigation.revision
	var face: Vector2 = camera.unproject_position(part)
	button(face,true)
	button(face+Vector2(2,0),false)
	move(centre+Vector2(30,60))
	await ticks()
	check(field.navigation.revision == rev, "Post-release motion cannot drag")
	var goal := Vector3(2,0,-1)
	var dest_pixel: Vector2 = camera.unproject_position(goal)
	button(dest_pixel,true,MOUSE_BUTTON_RIGHT)
	button(dest_pixel,false,MOUSE_BUTTON_RIGHT)
	await ticks()
	check(field.actor.active_order > 0 and field.actor.destination.distance_to(goal)<0.001, "Right click during F3")
	key(KEY_S)
	await ticks()
	await push(editor.remove)
	check(not wall.visible and not blocks(part),"Remove wall")
	await push(editor.tabs[3])
	await push(editor.action)
	await click(camera.unproject_position(Vector3(6.6,0,-2)))
	check(absf(ui.ledge.edge-6.6)<0.001 and ui.ledge.height>0,"Cliff position")
	check(is_equal_approx(cover.get_node("Column").position.y,ui.ledge.height),"Lift existing column")
	var high := Vector3(3,ui.ledge.height,-4)
	await push(editor.tabs[2])
	await push(editor.action)
	await click(camera.unproject_position(high))
	check(cover.get_node("Boulder").position.distance_to(high)<0.001,"Place on raised terrain")
	var elevated := Vector3(4,ui.ledge.height,-7)
	await push(editor.tabs[0])
	await push(editor.action)
	await click(camera.unproject_position(elevated))
	check(wall.position.distance_to(elevated+Vector3.UP*wall.height_m/2.0)<0.001,"Wall on raised terrain")
	await photo("shelf")
	await push(ui.reset_button)
	check(wall.visible and cover.column_on and cover.rock_on and ui.ledge.height==0 and not wall.passage_open,"Restore course")
	check(ui.guard.scan_rate == 0,"F3 keeps general settings")
	await push(editor.tabs[2])
	await push(editor.remove)
	key(KEY_F2)
	await ticks(4)
	await push(ui.reset_button)
	check(not cover.rock_on and is_equal_approx(ui.guard.scan_rate,1.0),"F2 leaves course alone")
	key(KEY_F3)
	await ticks(5)
	await push(ui.reset_button)
	await push(ui.close_button)
	check(not field.editing and not ui.drawer.visible,"Close F3")
	key(KEY_F8)
	check(screen.show_mouse,"F8")
	key(KEY_F8)
	ui.guard.scan_rate = 0
	ui.observer.track_target = false
	await ticks()

func blocks(p: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x,14,p.z),Vector3(p.x,-1,p.z),4)
	return not field.get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func verify_at(p: Vector2, sample: Vector3) -> void:
	var actual: Vector2 = camera.unproject_position(sample)
	var err: float = actual.distance_to(p)
	max_pixel_error = maxf(max_pixel_error,err)
	check(err < 0.1,"Anchor " + str([p,actual]))
	check(screen.dragging and not screen._armed and not screen._captured and screen._grip.visible and screen._grip.position.distance_to(p)<0.1,"Grip")
	check(hud.targets.is_empty() and hud.result.is_empty(),"No hover")

func anchor_drag() -> void:
	var size: Vector2 = root.get_visible_rect().size
	for surface in [camera._anchor(centre), wall.position, cover.get_node("Column").position+Vector3.UP,cover.get_node("Boulder").position+Vector3.UP]:
		var p: Vector2 = camera.unproject_position(surface)
		var hit: Dictionary = field.get_world_3d().direct_space_state.intersect_ray(camera.ray_at(p,5))
		if hit.is_empty():
			check(false, "Expected a surface")
			continue
		move(p)
		button(p,true,MOUSE_BUTTON_MIDDLE)
		move(centre)
		await ticks()
		check(screen.anchor.distance_to(hit.position)<0.002,"Actual surface")
		verify_at(centre,hit.position)
		for edge in [Vector2(-20,centre.y),Vector2(size.x+50,centre.y),Vector2(centre.x,-45),Vector2(centre.x,size.y+24),Vector2(32,28),Vector2(68,size.y-25)]:
			move(edge)
			move(edge+Vector2.ZERO)
			await ticks()
			verify_at(edge.clamp(Vector2.ZERO,size-Vector2.ONE),hit.position)
		var end := centre + Vector2(75,120)
		move(end)
		await ticks()
		verify_at(end,hit.position)
		if hit.collider==wall:
			await photo("anchor")
		button(end,false,MOUSE_BUTTON_MIDDLE)
		check(not screen.dragging and not screen._grip.visible and screen._last.distance_to(end)<0.1,"Keep release pixel")
		camera.return_home()
		await ticks()
	move(centre)
	button(centre,true,MOUSE_BUTTON_MIDDLE)
	move(Vector2(0,centre.y))
	button(Vector2(0,centre.y),false,MOUSE_BUTTON_MIDDLE)
	move(Vector2(0,centre.y))
	var stopped: Vector3 = camera.position
	await ticks(5)
	check(camera.position.distance_to(stopped)<0.0001 and not screen._armed,"Edge scrolling stays off after release")
	camera.return_home()
	var mock := {"held":true}
	screen._middle_state = func(): return mock.held
	for config in [[0,56,1.0],[23,15,0.5],[-67,89,2.0],[145,63,1.35]]:
		camera.return_home()
		camera.orbit(config[0],config[1])
		camera.zoom = config[2]
		move(centre)
		button(centre,true,MOUSE_BUTTON_MIDDLE)
		await ticks()
		var point: Vector3 = screen.anchor
		for i in 18:
			var end := centre + Vector2(i*2,i)
			move(end)
			mock.held = false
			button(end,false,MOUSE_BUTTON_MIDDLE)
			var pos: Vector3 = camera.position
			move(end+Vector2.ONE)
			check(camera.position==pos and screen.dragging,"Hold motion until down")
			mock.held = true
			button(end+Vector2.ONE,true,MOUSE_BUTTON_MIDDLE)
			await ticks(1)
			verify_at(end+Vector2.ONE,point)
		mock.held = false
		var last: Vector2 = screen._last
		button(last,false,MOUSE_BUTTON_MIDDLE)
		screen._reconcile(false,screen._up_at+screen.release_ms)
		check(not screen.dragging and screen._last.is_equal_approx(last),"Finish bounded")
		mock.held = true
	camera.return_home()
	button(centre,true,MOUSE_BUTTON_MIDDLE)
	mock.held = false
	screen._process(0)
	check(screen._up_at >= 0 and screen.dragging,"First negative poll deferred")
	mock.held = true
	screen._process(0)
	check(screen._up_at < 0 and screen.dragging,"Transient negative poll")
	mock.held = false
	screen._process(0)
	screen._up_at -= screen.release_ms
	screen._process(0)
	check(not screen.dragging and not screen._grip.visible,"Missing release via polling")
	screen._middle_state = Callable()
	camera.return_home()
	key(KEY_F3)
	await ticks(4)
	var p := centre*Vector2(0.7,1)
	var over: Vector2 = ui.drawer.get_global_rect().get_center()
	move(p)
	button(p,true,MOUSE_BUTTON_MIDDLE)
	await ticks(2)
	var frozen: Vector3 = screen.anchor
	move(over)
	await ticks()
	verify_at(over,frozen)
	button(over,false,MOUSE_BUTTON_MIDDLE)
	check(not screen.dragging and field.editing,"Ends over panel")
	key(KEY_F3)
	camera.return_home()

func boundary() -> void:
	camera.pan(Vector3(40,0,0))
	move(centre)
	button(centre,true,MOUSE_BUTTON_MIDDLE)
	move(centre-Vector2(100,0))
	await ticks()
	var x: float = camera.position.x
	check(absf(x-32)<0.001 and screen._grip.position.distance_to(centre-Vector2(100,0))<0.1,"Stop at ground boundary")
	move(centre-Vector2(99,0))
	check(camera.position.x < x-0.001,"No dead movement on reversal")
	button(centre-Vector2(99,0),false,MOUSE_BUTTON_MIDDLE)
	camera.return_home()
	await ticks()
	field.select_slot(3)
	await ticks()
	var point: Vector2 = camera.unproject_position(field.partner.position)
	check(root.get_visible_rect().has_point(point) and point.y < root.size.y - 50,"Companion in view")
	await photo("both")
