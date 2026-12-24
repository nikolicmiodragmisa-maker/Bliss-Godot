extends SceneTree
## Fixed gaze. Compare the live target, projected profiles and cursor as
## selection changes. Capture real GPU frames only when a folder is given.
var scene
var guard
var hero
var tall
var panel
var cover
var hud
var folder := ""
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		if failures < 15:
			printerr("FAIL ", label)

func wait(n := 3) -> void:
	for i in n:
		await physics_frame

func photo(name: String) -> void:
	if folder.is_empty():
		return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(folder.path_join(name + ".png")) == OK, name)

func key(k: Key) -> void:
	var input := InputEventKey.new()
	input.keycode = k
	input.pressed = true
	root.push_input(input, true)
	input.pressed = false
	root.push_input(input, true)

func click(p: Vector2, button := MOUSE_BUTTON_LEFT, shift := false, end := Vector2.INF) -> void:
	var input := InputEventMouseButton.new()
	input.button_index = button
	input.position = p
	input.shift_pressed = shift
	input.pressed = true
	root.push_input(input, true)
	if end != Vector2.INF:
		input.position = end
	input.pressed = false
	root.push_input(input, true)

func place(member, x: float, z: float) -> void:
	member.stop()
	member.position = Vector3(x,0,z)
	member.get_node("Kain").last = member.global_position
	member.reset_physics_interpolation()

func aim(x: float) -> Vector3:
	return Vector3(x, 0, -2.65 + (15.65 - x) * 0.23)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		folder = args[0]
		if DirAccess.dir_exists_absolute(folder) or DirAccess.make_dir_recursive_absolute(folder) != OK:
			quit(2)
			return
	scene = load("res://wall.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	panel = scene.get_node("Parameters")
	guard = panel.observer
	cover = panel.cover
	hud = scene.get_node("Exposure")
	hero = scene.actor
	panel.guard.scan_rate = 0
	guard.track_target = false
	var cam = scene.view
	await wait()
	check(scene.selected == [hero] and not scene.partner_on, "Solo startup")
	panel.height_m = 0
	await wait()
	await photo("arcs")
	panel.height_m = 2.05
	key(KEY_3)
	await wait()
	tall = scene.partner
	check(scene.selected == [hero,tall], "Spawn both")
	check(tall.profile.top_height() > 2.25 and hero.profile.top_height() < 1.8, "Different heights")
	var px: Vector2 = cam.unproject_position(aim(7.65))
	hud.pointer = px
	await wait()
	check(hud.result == [false,true], "Cursor shows mixed cover")
	await photo("group")
	key(KEY_1)
	await wait()
	check(hud.result == [false] and scene.selected == [hero], "Short preview")
	await photo("short")
	if folder.is_empty():
		key(KEY_2)
	else:
		click(Vector2(159, root.size.y - 33))
	await wait()
	check(hud.result == [true] and scene.selected == [tall], "Tall preview")
	await photo("tall")
	click(cam.unproject_position(hero.position + Vector3.UP), MOUSE_BUTTON_LEFT)
	await wait()
	check(scene.selected == [hero], "Click short")
	click(cam.unproject_position(tall.position + Vector3.UP), MOUSE_BUTTON_LEFT, true)
	await wait()
	check(scene.selected.size() == 2, "Add by shift click")
	click(Vector2(5,5))
	await wait()
	check(scene.selected.is_empty(), "Empty selection")
	click(cam.unproject_position(hero.position + Vector3.UP) - Vector2(7,7), MOUSE_BUTTON_LEFT, false, cam.unproject_position(tall.position) + Vector2(7,7))
	await wait()
	check(scene.selected.size() == 2, "Select by drag")
	var move: Vector2 = cam.unproject_position(Vector3(4,0,0))
	click(move, MOUSE_BUTTON_RIGHT)
	click(move, MOUSE_BUTTON_RIGHT)
	await wait()
	check(tall.sprinting and hero.sprinting and tall.destination.z > hero.destination.z, "Two sprint orders")
	key(KEY_S)
	key(KEY_SPACE)
	await wait(30)
	check(not hero.active_order and not tall.active_order and tall.sneaking and hero.sneaking, "Stop and crouch")
	check(not guard.preview_at(aim(7.6), tall), "Wall covers even the taller croucher")
	panel.height_m = 0
	check(guard.preview_at(aim(7.6), tall) and not guard.preview_at(aim(7.6), hero), "Only taller croucher exposed in open")
	check(not guard.preview_at(aim(4.0), tall), "Far crouch")
	panel.height_m = 2.05
	key(KEY_SPACE)
	await wait(30)
	place(hero, 8.85, -1.63)
	place(tall, 8.85, -0.63)
	hud.pointer = Vector2(-1,-1)
	await wait(5)
	check(guard.contact_parts[hero] == 0 and guard.contact_parts[tall] != 0, "Only tall visible")
	check(guard.tracked == tall and guard.state == 1, "Target acquired")
	await photo("acquiring")
	var old: float = guard.front
	for choice in [KEY_2, KEY_1, KEY_3, KEY_1]:
		key(choice)
		await wait(3)
		check(guard.front > old and guard.tracked == tall, "Selection independent")
		old = guard.front
	await wait(105)
	check(guard.detected and guard.tracked == tall and scene.selected == [hero], "Unselected unit confirmed")
	key(KEY_3)
	await wait()
	await photo("red")
	panel.height_m = 2.8
	await wait()
	check(not guard.detected and guard.tracked == null, "High wall breaks contact")
	place(tall, 0, 2.1)
	place(hero, 0, 0)
	panel.height_m = 0
	guard.front = 0
	await wait(4)
	await solids()
	await complementary()
	await blind_spot()
	panel.restore_defaults()
	await wait()
	check(not scene.partner_on and not cover.rock_on and not cover.column_on and scene.selected == [hero], "Defaults")
	check(not tall.visible and tall.get_node("Collision").disabled and not tall.active_order, "Partner retired")
	guard.get_node("Cone").free()
	key(KEY_3)
	await wait()
	place(tall, 12, -1.8)
	await wait(70)
	check(guard.detected and guard.tracked == tall, "Detection without drawing")
	place(hero, 4.0, aim(4.0).z)
	hero.sneaking = true
	panel.height_m = 0
	await wait(30)
	check(guard.detected and guard.contact_parts[hero] == 0, "Far crouch remains unconfirmed")
	scene.partner_on = false
	await wait()
	check(not guard.detected, "No confirmation transfer")
	print("Selection checks=", checks, " failures=", failures)
	quit(int(failures > 0))

func solids() -> void:
	cover.column_on = true
	cover.rock_on = true
	await wait()
	var mat: ShaderMaterial = guard._material
	var count := int(mat.get_shader_parameter("column_faces")) + int(mat.get_shader_parameter("rock_faces"))
	check(count <= 48 and count >= 30, "Complete convex planes")
	print("Convex planes=", count)
	await photo("obstacles")
	key(KEY_1)
	cover.column_z = aim(cover.column_x).z
	cover.rock_z = aim(cover.rock_x).z
	cover.rock_height = 3.7
	await wait()
	var point := aim(6.2)
	check(not guard.preview_at(point, hero), "Joint cover")
	await photo("overlap")
	cover.column_on = false
	await wait()
	check(not guard.preview_at(point, hero), "Boulder alone")
	await photo("rock")
	cover.column_on = true
	cover.rock_on = false
	await wait()
	check(not guard.preview_at(point, hero), "Column alone")
	place(hero, point.x, point.z)
	await wait()
	check(not guard.contact_parts[hero], "Physical occlusion")
	await photo("column")
	cover.column_on = false
	await wait()
	check(guard.preview_at(point, hero) and guard.contact_parts[hero] != 0, "No stale cover")
	place(hero, 0, 0)
	await wait()

func complementary() -> void:
	# Chest disk peeks around a tall wall. A short column in front of
	# that opening obscures chest and knees, leaving the head clear.
	guard.draw_rays = true
	place(hero, 6.2, aim(6.2).z)
	panel.wall_z = aim(10.28).z + 1.14
	panel.height_m = 2.8
	await wait()
	var box: int = guard.contact_parts[hero]
	panel.height_m = 0.0
	cover.column_height = 1.61
	cover.column_on = true
	await wait()
	var low: int = guard.contact_parts[hero]
	panel.height_m = 2.8
	await wait()
	var both: int = guard.contact_parts[hero]
	print("Separate parts wall=",box," low=", low," together=",both)
	check(box == 2 and low == 1 and both == 0, "Different parts obscured by different solids")
	await photo("combined")
	guard.draw_rays = false
	cover.column_on = false
	panel.height_m = 0.0
	place(hero,0,0)
	await wait()

func blind_spot() -> void:
	# An elevated eye looking over a wall. Near target below the ray,
	# far target exposed, both on the same bearing and within range.
	panel.guard_scale = 1.32
	panel.target_scale = 0.8
	panel.wall_x = 13
	panel.wall_z = aim(13).z
	panel.height_m = 1.95
	await wait()
	check(not guard.preview_at(aim(11.9), hero) and guard.preview_at(aim(2.5), hero), "Finite shadow")
	place(hero,11.9,aim(11.9).z)
	await wait()
	check(guard.contact_parts[hero] == 0, "Blind spot")
	await photo("gap")
	place(hero,2.5,aim(2.5).z)
	await wait()
	check(guard.contact_parts[hero] != 0, "Visible again in the back")
	place(hero,0,0)
