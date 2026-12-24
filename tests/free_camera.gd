extends SceneTree
## Real viewport input without taking control of the user's desktop.
var world
var cam
var screen
var panel
var hud
var checks := 0
var errors := 0
var folder := ""
var size: Vector2
var middle: Vector2
var home: Transform3D
var rims := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		if errors < 16:
			printerr("FAIL ",label)
		errors += 1

func frames(count := 3) -> void:
	for i in count:
		await physics_frame

func button(p: Vector2, pressed: bool, alt := false, index := MOUSE_BUTTON_MIDDLE) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = index
	e.position = p
	e.pressed = pressed
	e.alt_pressed = alt
	e.button_mask = (1 << (int(index)-1)) if pressed else 0
	root.push_input(e, true)

func motion(p: Vector2, mask := 0, relative := Vector2.ZERO) -> void:
	var e := InputEventMouseMotion.new()
	e.position = p
	e.button_mask = mask
	e.relative = relative
	root.push_input(e, true)

func key(code: Key, pressed: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = pressed
	root.push_input(e, true)

func tap(code: Key) -> void:
	key(code,true)
	key(code,false)

func shot(label: String) -> void:
	if folder.is_empty():
		return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(folder.path_join(label+".png")) == OK, label)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		folder = args[0]
		if DirAccess.dir_exists_absolute(folder) or DirAccess.make_dir_recursive_absolute(folder) != OK:
			quit(2)
			return
	world = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(world)
	current_scene = world
	cam = world.view
	screen = cam.get_node("Screen")
	panel = world.get_node("Parameters")
	hud = world.get_node("Exposure")
	await frames()
	screen.set_process(false)
	screen._focus(true)
	size = root.get_visible_rect().size
	middle = size * 0.5
	home = cam.global_transform
	check(not screen._native and screen.capture_drag, "External test is isolated")
	check(absf(cam.yaw_deg) < 0.001 and absf(cam.tilt_deg - 56) < 0.001 and absf(panel.wall_angle - 40) < 0.001, "Default camera and building angles")
	await drag()
	await rotate()
	await rings()
	print("Free camera ",size," rim samples=",rims," checks=",checks," failures=",errors)
	quit(int(errors > 0))

func drag() -> void:
	# A release may be the only event reporting the new position.
	var start := middle * 0.77
	var anchor: Vector3 = cam._anchor(start)
	button(start,true)
	button(middle,false)
	check(anchor.distance_to(cam._anchor(middle)) < 0.001 and not screen.dragging, "Fast drag")
	tap(KEY_HOME)
	# Simulate a captured stream with a stationary absolute cursor and
	# intermittent empty masks. Do not change the real mouse mode.
	anchor = cam._anchor(middle)
	button(middle,true)
	screen._captured = true
	for i in 20:
		motion(middle,0 if i%2 else MOUSE_BUTTON_MASK_MIDDLE, Vector2(1,0.5))
	screen._captured = false
	button(middle,false)
	check(cam.unproject_position(anchor).distance_to(middle+Vector2(20,10)) < 0.1, "Relative stream")
	check(root.has_method("warp_mouse"), "Restore captured cursor")
	tap(KEY_HOME)
	button(start,true)
	screen._focus(false)
	motion(middle,MOUSE_BUTTON_MASK_MIDDLE)
	check(not screen.dragging and cam.global_transform.is_equal_approx(home), "Focus loss releases capture")
	screen._focus(true)
	button(start,true)
	tap(KEY_F1)
	check(not screen.dragging and panel.menu.visible, "Menu cancels")
	tap(KEY_ESCAPE)
	if folder.is_empty():
		return
	tap(KEY_F2)
	await frames(5)
	var gui: Vector2 = panel.drawer.get_global_rect().get_center()
	motion(gui)
	button(gui,true)
	check(not screen.dragging, "No gesture starts inside drawer")
	button(gui,false)
	for i in 3:
		cam.return_home()
		motion(start)
		var from: Vector3 = cam._anchor(start)
		button(start,true)
		for t in range(1,25):
			var pixel := start.lerp(gui, t / 24.0)
			motion(pixel, MOUSE_BUTTON_MASK_MIDDLE if t%3 else 0)
			check(screen.dragging and not screen._armed, "Own gesture over drawer")
			check(cam._anchor(pixel).distance_to(from) < 0.002, "Continuous drag at %s" % pixel)
		button(gui,false)
		var after: Vector3 = cam.position
		motion(middle)
		check(not screen.dragging and after == cam.position, "Release above GUI")
	tap(KEY_F2)
	tap(KEY_HOME)
	await frames()

func rotate() -> void:
	var anchor: Vector3 = cam._anchor(middle)
	button(middle,true,true)
	motion(middle+Vector2(30,10))
	button(middle+Vector2(30,10),false)
	check(absf(cam.yaw_deg+9.6) < 0.001 and absf(cam.tilt_deg-59.2) < 0.001, "Alt drag owns both axes")
	check(anchor.distance_to(cam._anchor(middle)) < 0.001, "Orbit stays centred")
	for code in [KEY_Q,KEY_E,KEY_PAGEUP,KEY_PAGEDOWN,KEY_RIGHT,KEY_LEFT,KEY_DOWN,KEY_UP,KEY_MINUS,KEY_EQUAL]:
		tap(KEY_HOME)
		key(code,true)
		screen._process(0.15)
		key(code,false)
		check(not home.is_equal_approx(cam.global_transform) or cam.zoom != 1, "Keyboard movement " + str(code))
		var t: Transform3D = cam.global_transform
		var zoom: float = cam.zoom
		screen._process(0.15)
		check(t.is_equal_approx(cam.global_transform) and zoom == cam.zoom, "Key released")
	tap(KEY_HOME)
	for pitch in [15.0,34.0,56.0,80.0,89.0]:
		for yaw in [-170,-90,-42,0,45,90,179,532]:
			cam.orbit(yaw,pitch)
			check(absf(cam.tilt_deg-pitch) < 0.001 and absf(angle_difference(cam.rotation.y,deg_to_rad(yaw))) < 0.0001,"Free yaw/tilt")
			check(anchor.distance_to(cam._anchor(middle)) < 0.004,"Stable centre")
			var delta := Vector2(1.5,-0.75)
			button(middle,true)
			motion(middle+delta,0)
			button(middle+delta,false)
			check(cam._anchor(middle+delta).distance_to(anchor) < 0.004, "Drag at %d/%d" % [yaw,pitch])
			cam.drag_floor(-delta)
	cam.orbit(35,37)
	cam.zoom = 1.25
	if not folder.is_empty():
		tap(KEY_F2)
		panel.sections["Kamera · pogled"].pressed.emit()
		await frames(6)
		var visible := middle - Vector2(cam.right_inset * 0.5,0)
		var locked: Vector3 = cam._anchor(visible)
		cam.orbit(-33,49)
		check(locked.distance_to(cam._anchor(visible)) < 0.002, "Orbit centre with drawer")
		await frames(16)
		await shot("camera-panel")
		cam.tilt_deg = 15
		cam.zoom = 0.5
		var bottom := Vector2(visible.x, size.y - 1)
		check(cam.project_ray_origin(bottom).y > 0 and cam._anchor(bottom).is_finite(), "Low angle keeps bottom rays above ground")
		cam.orbit(-33,49)
		cam.zoom = 1.25
		tap(KEY_F2)
		check(absf(cam.yaw_deg + 33) < 0.001 and absf(cam.tilt_deg - 49) < 0.001, "Drawer keeps orbit")
	tap(KEY_HOME)
	check(cam.global_transform.is_equal_approx(home) and cam.zoom == 1.0, "Home reset")
	var point := Vector3(6,0,-1)
	cam.orbit(-47,35)
	var pixel: Vector2 = cam.unproject_position(point)
	button(pixel,true,false,MOUSE_BUTTON_RIGHT)
	button(pixel,false,false,MOUSE_BUTTON_RIGHT)
	cam.orbit(170,70)
	await frames()
	check(world.actor.destination.distance_to(point) < 0.002, "Click before camera turns")
	world.actor.stop()
	world.get_node("Destination").hide()
	world.actor.position = Vector3.ZERO
	world.actor.model.last = Vector3.ZERO
	world.actor.reset_physics_interpolation()
	tap(KEY_HOME)

func rings() -> void:
	world.select_slot(3)
	panel.observer.cone_visible = false
	world._choose([world.partner,world.actor])
	var cursor: Vector2 = cam.unproject_position(Vector3(6.4,0,0))
	motion(cursor)
	await frames()
	check(absf(world.actor.footprint_radius-0.4) < 0.001 and absf(world.partner.footprint_radius-0.55) < 0.001, "Per-unit defaults")
	if not folder.is_empty():
		await shot("default-rings")
		for pair in [[-28,32,1.0],[55,72,1.4],[123,48,0.7]]:
			cam.orbit(pair[0],pair[1])
			cam.zoom = pair[2]
			await frames()
			check(hud._markers.size()==2,"Two preview rings")
			await shot("tilt-"+str(pair[1]))
			var picture := root.get_texture().get_image()
			for member in world.members:
				var goal = hud._rings[member]
				var selection = member.get_node("Selection")
				check(goal.visible and selection.visible and absf(goal.scale.x-member.footprint_radius) < 0.0001 and absf(selection.scale.z-member.footprint_radius) < 0.0001, "Same physical radius")
				check(hud.targets[world.selected.find(member)].distance_to(goal.global_position - Vector3.UP * goal.LIFT) < 0.001, "Ground centre")
				for j in 16:
					var point: Vector3 = goal.global_position + Vector3.RIGHT.rotated(Vector3.UP,TAU*j/16) * member.footprint_radius
					var sample: Vector2 = cam.unproject_position(point)
					check(colour_near(picture, sample, member == world.partner), "Missing rim " + str([pair,j,sample]))
					rims += 1
	tap(KEY_HOME)
	panel.radius_m = 0.2
	world.partner_radius = 0.65
	await frames()
	for member in world.members:
		check(absf(member.get_node("Selection").scale.x - member.footprint_radius) < 0.0001, "Live width")
		if not folder.is_empty():
			check(absf(hud._rings[member].scale.x-member.footprint_radius) < 0.0001,"Preview resizes with stationary cursor")
	world.show_slots = false
	await frames()
	check(not hud._rings[world.actor].visible and not hud._rings[world.partner].visible,"Hide previews")
	panel.restore_defaults()
	await frames()
	check(cam.global_transform.is_equal_approx(home) and absf(world.actor.footprint_radius-0.4)<0.0001 and absf(world.partner_radius-0.55)<0.0001, "Restore camera and radii")

func colour_near(img: Image, pixel: Vector2, blue: bool) -> bool:
	for x in range(-2,3):
		for y in range(-2,3):
			var coord := Vector2i(pixel) + Vector2i(x,y)
			if not Rect2i(Vector2i.ZERO,img.get_size()).has_point(coord):
				continue
			var c := img.get_pixelv(coord)
			if (c.b > 0.65 and c.b > c.g + 0.07) if blue else (c.g > 0.65 and c.g > c.b + 0.1):
				return true
	return false
