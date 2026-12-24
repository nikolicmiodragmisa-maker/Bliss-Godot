extends SceneTree
## Windowed integration test using the actual drawer, input events and game scene.
var world
var panel
var folder: String
var checks := 0
var failures := 0
var controls := {}

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", what)

func _wait_frames(count := 5) -> void:
	for i in count:
		await RenderingServer.frame_post_draw

func _photo(title: String) -> void:
	await _wait_frames()
	_check(root.get_texture().get_image().save_png(folder.path_join(title + ".png")) == OK, title)

func _click(pos: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.position = pos
	e.pressed = true
	e.button_mask = 1 << (int(button) - 1)
	root.push_input(e, true)
	e.pressed = false
	e.button_mask = 0
	root.push_input(e, true)

func _key(code: Key) -> void:
	var key := InputEventKey.new()
	key.keycode = code
	key.pressed = true
	root.push_input(key, true)
	key.pressed = false
	root.push_input(key, true)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DirAccess.dir_exists_absolute(args[0]) or DirAccess.make_dir_recursive_absolute(args[0]) != OK:
		quit(2)
		return
	folder = args[0]
	if args.size() > 1:
		_check("%dx%d" % [root.size.x, root.size.y] == args[1], "Requested resolution")
	world = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(world)
	current_scene = world
	panel = world.get_node("Parameters")
	var unit = world.actor
	var cam = world.view
	var observer = world.get_node("Sentry")
	var original_size: float = cam.size
	var target := Vector3(6, 0, 0)
	var home: Vector2 = cam.unproject_position(target)
	await _photo("closed")
	_check(panel.opener.visible and not panel.drawer.visible, "Initial state")
	_click(panel.opener.get_global_rect().get_center())
	await _photo("movement")
	_check(panel.drawer.visible and cam.size > original_size, "Open by mouse")
	_check(cam.unproject_position(observer.position).x < panel.drawer.position.x, "Full field visible")
	_check(panel.sections.size() == 18 and panel.entries.size() == 120, "All modules")
	for row in panel.entries:
		controls[row.key] = row.control
	var bar: HSlider = controls.speed
	var rect := bar.get_global_rect()
	_click(rect.position + rect.size * Vector2(0.8, 0.5))
	_check(unit.speed > 4, "Slider mouse input")
	_click(panel.entries[0].display.get_global_rect().get_center())
	_check(is_equal_approx(unit.speed, 2.56), "Individual reset")
	_click(rect.get_center(), MOUSE_BUTTON_RIGHT)
	await _wait_frames()
	_check(not unit.active_order, "Right click blocked in drawer")
	_click(controls.allow_sprint.get_global_rect().get_center())
	_check(not world.allow_sprint, "CheckButton input")
	_click(panel.sections["Percepcija"].get_global_rect().get_center())
	await _wait_frames()
	_check(controls.reach.is_visible_in_tree(), "Group expanded")
	controls.reach.value = 12.0
	controls.angle_degrees.value = 71.0
	controls.near_ratio.value = 60
	var material: ShaderMaterial = observer.get_node("Cone").material_override
	_check(is_equal_approx(observer.near_reach, 7.2) and is_equal_approx(observer.angle_degrees, 71.0), "Live sector")
	_check(is_equal_approx(material.get_shader_parameter("reach"), 12) and material.get_shader_parameter("near_limits").is_equal_approx(Vector2(7.2,7.2)), "Shader sync")
	controls.reference_height.value = 2.167
	await _wait_frames()
	_check(absf(observer.crouch_reach(unit) - 5.76) < 0.005, "Scale by reference height")
	controls.height_weight.value = 0
	await _wait_frames()
	_check(is_equal_approx(observer.crouch_reach(unit),7.2), "Disable height effect")
	controls.reference_height.value = 1.734
	controls.height_weight.value = 100
	await _photo("perception")
	_click(controls.reach.get_global_rect().get_center(), MOUSE_BUTTON_WHEEL_DOWN)
	await _wait_frames(10)
	_check(cam.zoom == 1.0 and observer.reach == 12.0, "Scroll never zooms or edits")
	_key(KEY_V)
	await _wait_frames(10)
	_check(not controls.cone_visible.button_pressed, "V synchronizes")
	_key(KEY_V)
	_key(KEY_SPACE)
	_check(panel.drawer.visible, "Keyboard controls available")
	await _wait_frames()
	_check(unit.sneaking, "Space during tuning")
	controls.sneaking.button_pressed = true
	controls.sneaking.button_pressed = false
	controls.speed.value = 3.0
	controls.sprint_speed_ratio.value = 140
	controls.allow_sprint.button_pressed = true
	_click(cam.unproject_position(target), MOUSE_BUTTON_RIGHT)
	_click(cam.unproject_position(target), MOUSE_BUTTON_RIGHT)
	await _wait_frames()
	_check(unit.destination.distance_to(target) < 0.001 and unit.sprinting, "Accurate floor click with drawer")
	var from: Vector3 = unit.position
	await _wait_frames(30)
	_check(unit.position.distance_to(from) > 1.7, "Live sprint")
	_key(KEY_S)
	_key(KEY_ESCAPE)
	_check(not panel.drawer.visible and cam.unproject_position(target).distance_to(home) < 0.001, "Close and restore framing")
	_key(KEY_F2)
	_check(panel.drawer.visible and unit.speed == 3.0, "Reopen retains tuning")
	# Collapsed groups synchronize their values when opened. Exercise
	# that real path before using their switches.
	for title in panel.sections:
		var heading: Button = panel.sections[title]
		if not panel.groups.get_child(heading.get_index() + 1).visible:
			heading.pressed.emit()
			await _wait_frames()
		_check(panel.groups.size.x <= panel.scroll.size.x + 1.0, "Fit " + title)
	_check(controls.wall_on.button_pressed and controls.shadow_enabled.button_pressed, "Current switches")
	controls.radius_m.value = 0.55
	controls.show_footprint.button_pressed = true
	_check(is_equal_approx(unit.footprint_radius, 0.55) and is_equal_approx(unit.get_node("Collision").shape.radius, 0.55), "Footprint and solid")
	panel.scroll.scroll_vertical = int(panel.sections["Visoki zid"].position.y)
	await _wait_frames()
	_click(controls.wall_on.get_global_rect().get_center())
	_check(observer._shadow == null and not world.get_node("Wall").visible, "Remove wall")
	controls.length_m.value = 4.0
	_click(controls.wall_on.get_global_rect().get_center())
	_check(observer._shadow != null and world.get_node("Wall/Collision").shape.size.z == 4.0, "Resize and restore wall")
	_check(world.get_node("Wall/Masonry").mesh.size == world.get_node("Wall/Collision").shape.size, "Matching wall extents")
	controls.height_m.value = 0.05
	_check(is_equal_approx(panel.height_m, 0.05) and observer._shadow != null, "Low display")
	controls.height_m.value = 0.0
	_check(observer._shadow == null and panel.solid.disabled and not panel.wall.visible, "Zero height removes wall")
	controls.wall_x.value = 8.0
	_check(panel.height_m == 0 and panel.solid.disabled, "Move zero wall")
	controls.height_m.value = 12.0
	_check(panel.height_m == 12 and not panel.solid.disabled and observer._shadow != null, "Restore from zero")
	for row in panel.entries:
		var desired: Variant
		if row.control is HSlider:
			var bar_control: HSlider = row.control
			bar_control.value = lerpf(bar_control.min_value, bar_control.max_value, 0.58)
			desired = bar_control.value / row.factor
			_check(absf(float(row.obj.get(row.key)) - desired) < 0.0001, "Slider " + row.key)
		else:
			desired = not row.obj.get(row.key)
			row.control.button_pressed = desired
			_check(row.obj.get(row.key) == desired, "Switch " + row.key)
	await _wait_frames()
	panel.restore_defaults()
	await _wait_frames()
	for row in panel.entries:
		var actual: Variant = row.obj.get(row.key)
		_check(actual == row.initial or (actual is float and is_equal_approx(actual, row.initial)), "Reset " + row.key)
	_check(is_equal_approx(cam.zoom, 1.0) and observer._shadow != null, "Restore world")
	panel.scroll.scroll_vertical = int(panel.sections["Kamera · pogled"].position.y)
	await _photo("display")
	panel.scroll.scroll_vertical = int(panel.sections["Ekran i ivice"].position.y)
	await _photo("edges")
	panel.scroll.scroll_vertical = int(panel.sections["Performanse"].position.y)
	await _photo("cost")
	panel.scroll.scroll_vertical = int(panel.sections["Visina i pogled"].position.y)
	controls.draw_rays.button_pressed = true
	controls.height_m.value = 1.6
	await _photo("height")
	controls.height.value = 3.0
	controls.right_high.button_pressed = true
	await _photo("ledge")
	panel.restore_defaults()
	_key(KEY_F2)
	_check(not panel.drawer.visible, "Close by hotkey")
	observer.get_node("Cone").free()
	_key(KEY_F2)
	panel.restore_defaults()
	await _wait_frames()
	_check(not observer.cone_visible and panel.drawer.visible, "Panel with detached cone")
	print("Tuning checks=", checks, " failures=", failures)
	quit(int(failures > 0))
