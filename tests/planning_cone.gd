extends SceneTree
## Inspect the real rendered field, away from actors, the cursor and HUD.
## Two probes inside the cone: beyond 7.5 m, and close behind a low wall.
var world
var guard
var hud
var panel
var cam
var folder: String
var far_box: Rect2i
var near_box: Rect2i
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",message)

func wait(frames := 4) -> void:
	for i in frames:
		await RenderingServer.frame_post_draw

func snap(label: String, frames := 5) -> Image:
	await wait(frames)
	var img := root.get_texture().get_image()
	check(img.save_png(folder.path_join(label + ".png")) == OK,label)
	return img

func press(code: Key) -> void:
	var key := InputEventKey.new()
	key.keycode = code
	key.pressed = true
	root.push_input(key,true)
	key.pressed = false
	root.push_input(key,true)

func deselect() -> void:
	var event := InputEventMouseButton.new()
	event.position = Vector2(12,12)
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	root.push_input(event,true)
	event.pressed = false
	root.push_input(event,true)

func region(a: Vector3,b: Vector3) -> Rect2i:
	var start: Vector2i = cam.unproject_position(a)
	var end: Vector2i = cam.unproject_position(b)
	return Rect2i(start,end-start)

func mask(a: Image, b: Image, box: Rect2i) -> PackedByteArray:
	var data := PackedByteArray()
	for y in range(box.position.y,box.end.y):
		for x in range(box.position.x,box.end.x):
			data.append(int(a.get_pixel(x,y) != b.get_pixel(x,y)))
	return data

func run() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	if DirAccess.dir_exists_absolute(folder) or DirAccess.make_dir_recursive_absolute(folder) != OK:
		quit(2)
		return
	world = load("res://wall.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	cam = world.view
	hud = world.get_node("Exposure")
	panel = world.get_node("Parameters")
	guard = panel.observer
	panel.guard.scan_rate = 0
	guard.track_target = false
	panel.height_m = 0.0
	var point := Vector3(5,0,-0.2)
	far_box = region(Vector3(3,0,-1.6), Vector3(7,0,0.5))
	near_box = region(Vector3(9,0,-1.8), Vector3(11.5,0,-1.2))
	guard.cone_visible = false
	var blank := await snap("off")
	guard.cone_visible = true
	var standing := await snap("standing")
	var open := mask(standing,blank,far_box)
	check(open.count(1) > open.size()/6 and open.count(0) > open.size()/2, "Arc and clear gap")
	check(guard.preview_at(point,world.actor), "Standing at 10 m is risky")
	press(KEY_SPACE)
	var low := await snap("crouched",60)
	var crouched := mask(low,blank,far_box)
	print("Far pixels=",open.size()," standing=",open.count(1)," crouched=",crouched.count(1))
	check(world.actor.sneaking and not guard.preview_at(point,world.actor), "Crouch avoids notice")
	if args.size() > 1 and args[1] == "baseline":
		print("Control mask equal=",open == crouched)
		quit(int(failures > 0))
		return
	check(crouched == open, "Crouching preserves every open arc")
	hud.pointer = cam.unproject_position(point)
	await snap("crouch-indicator")
	check(hud.result == [false],"Cursor reports current crouch")
	hud.pointer = Vector2(-1,-1)
	press(KEY_3)
	var mixed := await snap("mixed")
	var group := mask(mixed,blank,far_box)
	check(group.count(1) > open.count(1) and group.count(0) > 500,"Taller member extends solid zone and leaves arcs")
	world.partner.sneaking = true
	var both := await snap("both-low",60)
	check(mask(mixed,both,far_box).count(1) > 100, "Risk dots over arcs")
	check(mask(both,blank,far_box) == group,"Two crouchers, full range")
	press(KEY_2)
	var single := await snap("only-tall")
	check(mask(single,blank,far_box) == group,"Only the tall croucher")
	panel.height_m = 2.05
	press(KEY_3)
	var pair := await snap("pair-shadow")
	check(mask(pair,blank,far_box).count(1) > 500, "Tall profile sees over middle wall")
	deselect()
	hud.pointer = cam.unproject_position(point)
	var neutral := await snap("no-selection")
	check(world.selected.is_empty() and hud.result.is_empty(), "No selection or cards")
	check(not guard._material.get_shader_parameter("paired"), "No group dots")
	hud.pointer = Vector2(-1,-1)
	guard.cone_visible = false
	var shaded := await snap("wall-off")
	guard.cone_visible = true
	check(mask(neutral,shaded,far_box).count(1) == 0, "Neutral shadow closes")
	world.partner_size = 1.6
	world.partner.sneaking = false
	panel.target_scale = 1.6
	world.actor.sneaking = false
	var resized := await snap("no-selection-resized",60)
	# Anchor to terrain, so a larger screen never includes the resized actor.
	var empty_floor := region(Vector3(2,0,-4), Vector3(13,0,5.6))
	check(mask(resized,neutral,empty_floor).count(1) == 0, "Team cannot move observer shadow")
	guard.neutral_height = 2.60
	var taller := await snap("neutral-slider")
	check(mask(taller,shaded,far_box).count(1) > 500, "Independent reference height")
	panel.restore_defaults()
	panel.guard.scan_rate = 0
	guard.track_target = false
	panel.height_m = 0
	panel.cover.column_z = -1.77
	panel.cover.column_on = true
	panel.cover.rock_on = true
	deselect()
	var irregular := await snap("neutral-obstacles")
	check(world.selected.is_empty() and not guard._material.get_shader_parameter("paired"), "Unselected geometry")
	press(KEY_1)
	var regular := await snap("reference-obstacles")
	check(mask(regular,irregular,empty_floor).count(1) == 0,"Same reference height, same shadow")
	check(mask(regular,standing,far_box).count(1) > 300, "Physical shadow of added obstacles")
	panel.restore_defaults()
	panel.guard.scan_rate = 0
	guard.track_target = false
	panel.wall_x = 12.5
	panel.wall_z = -1.95
	panel.height_m = 1.6
	press(KEY_1)
	guard.cone_visible = false
	var bare := await snap("low-off")
	guard.cone_visible = true
	var cover := await snap("low-wall")
	var bars := mask(cover,bare,near_box)
	print("Near pixels=", bars.size(), " behind low cover=",bars.count(1))
	check(bars.count(1) > bars.size()/10 and bars.count(0) > bars.size()/3, "Near crouch passage is striped")
	check(guard.preview_at(Vector3(10,0,-1.5), world.actor), "Standing behind low wall")
	press(KEY_SPACE)
	var tucked := await snap("low-wall-crouch",60)
	check(not guard.preview_at(Vector3(10,0,-1.5), world.actor), "Crouch behind low wall")
	check(mask(tucked,bare,near_box) == bars, "Cover arcs persist")
	guard.show_low_cover = false
	var solid := await snap("solid")
	check(mask(solid,bare,near_box).count(0) == 0, "Optional solid near shading")
	panel.height_m = 0
	world.actor.position = point
	world.actor.reset_physics_interpolation()
	await wait(12)
	check(not guard.detected and guard.state == 0,"Pre-alert crouch still safe")
	press(KEY_SPACE)
	await wait(330)
	check(guard.detected, "Standing acquired")
	press(KEY_SPACE)
	await wait(65)
	check(guard.detected and guard.preview_at(point,world.actor), "Confirmed crouch stays tracked")
	await snap("confirmed")
	panel.height_m = 2.8
	await wait()
	check(not guard.detected,"Real wall breaks confirmation")
	await size_sweep()
	print("Planning checks=",checks," failures=",failures)
	quit(int(failures > 0))

func size_sweep() -> void:
	# Keep both real units outside the cone until the last placement test.
	var hero = world.actor
	hero.position = Vector3.ZERO
	hero.reset_physics_interpolation()
	panel.height_m = 0
	press(KEY_3)
	await wait()
	var partner = world.partner
	hero.sneaking = true
	partner.sneaking = true
	guard.front = 0
	await wait(60)
	var dir: Vector3 = -guard.sight_basis.z
	var origin: Vector3 = guard.global_position
	var point := origin + dir * 9.0
	for percent in range(60,161):
		panel.target_scale = percent * 0.01
		var cutoff := 7.5 * percent * 0.01
		check(absf(guard.crouch_reach(hero) - cutoff) < 0.00001, "Linear at %d" % percent)
		check(guard.preview_at(origin + dir * (cutoff - 0.02),hero), "Inside personal limit")
		check(not guard.preview_at(origin + dir * (cutoff + 0.02),hero), "Outside personal limit")
		var edge: Vector3 = origin + dir * (cutoff + hero.footprint_radius)
		check(is_finite(guard._visible_touch(edge - dir * 0.02,guard.sight_basis,false)), "Chest just inside")
		check(not is_finite(guard._visible_touch(edge + dir * 0.02,guard.sight_basis,false)), "Chest just outside")
	panel.target_scale = 1
	check(is_equal_approx(guard.crouch_reach(partner),10.35), "Model scale counted once")
	guard.height_weight = 0.5
	check(is_equal_approx(guard.crouch_reach(partner),8.925), "Half influence")
	guard.height_weight = 0
	check(is_equal_approx(guard.crouch_reach(partner),7.5), "Original behavior")
	guard.height_weight = 1
	hud.pointer = cam.unproject_position(point)
	await snap("size-pair")
	check(hud.result == [false,true], "At nine metres only the taller croucher is exposed")
	world._choose([partner,hero])
	await wait()
	check(hud.result == [true,false], "Reversed order")
	hud.pointer = Vector2(-1,-1)
	press(KEY_F2)
	panel.sections["Percepcija"].pressed.emit()
	await snap("size-settings",14)
	press(KEY_F2)
	press(KEY_3)
	await wait()
	var sample := region(Vector3(6.3,0,-1.0),Vector3(7.5,0,-0.2))
	guard.cone_visible = false
	var base := await snap("size-off")
	guard.cone_visible = true
	var pair := await snap("size-both")
	press(KEY_1)
	var small := await snap("size-solo")
	press(KEY_2)
	var tall := await snap("size-tall")
	check(mask(pair,base,sample).count(0) == 0 and mask(small,base,sample).count(0) > 100, "Solid group, striped solo")
	check(mask(pair,tall,sample).count(1) == 0, "No extra dots between limits")
	guard.near_ratio = 0.95
	check(is_equal_approx(guard.crouch_reach(partner),15.0), "Saturate at outer edge")
	check(not guard.preview_at(origin + dir * 15.1,partner), "No extension beyond reach")
	var full := await snap("size-full")
	check(mask(full,base,far_box).count(0) == 0, "Full cone renders at saturation")
	guard.near_ratio = 0.5
	press(KEY_1)
	partner.position = point
	partner.reset_physics_interpolation()
	await wait(10)
	check(guard.tracked == partner and guard.contact_parts[partner] != 0, "Unselected large target acquired")
	world.partner_size = 0.93
	await wait()
	check(guard.contact_parts[partner] == 0 and not guard.preview_at(point,partner), "Live size stops acquisition")
	world.partner_size = 1.38
	await wait(300)
	check(guard.detected and guard.tracked == partner, "Large croucher confirmed")
	world.partner_size = 0.8
	await wait()
	check(guard.detected and guard.preview_at(point,partner), "Confirmation overrides new size")
	panel.height_m = 2.8
	await wait()
	check(not guard.detected, "Full cover breaks confirmation")
	print("Size sweep 60..160, nine metres, reversed group, saturation, live resizing")
