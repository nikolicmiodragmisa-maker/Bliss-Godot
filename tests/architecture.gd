extends SceneTree
## Exercise the same public controls with and without the tuning drawer.
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", detail)

func run() -> void:
	var scene: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	var field = scene.instantiate()
	root.add_child(field)
	current_scene = field
	var panel = field.get_node("Parameters")
	var other = scene.instantiate()
	var daylight: float = other.get_node("View").environment.tonemap_exposure
	field.view.environment.tonemap_exposure = daylight + 0.3
	check(is_equal_approx(other.get_node("View").environment.tonemap_exposure, daylight), "Independent light")
	other.free()
	field.view.environment.tonemap_exposure = daylight
	var seen := {}
	for e in panel.entries:
		check(not seen.has(e.key), "Duplicate key " + e.key)
		seen[e.key] = true
		if e.control is HSlider:
			var v: float = e.initial * e.factor
			e.control.set_value_no_signal(v)
			check(absf(e.control.value - v) < 0.001, "Slider " + str([e.key,v,e.control.value]))
		else:
			check(e.initial is bool, "Switch " + e.key)
	print("Controls ",seen.size())
	panel.wall_angle = 40
	panel.wall_z = 4.4
	panel.length_m = 8
	panel.width_m = 2
	panel.wall_x = 3
	field.select_slot(2)
	check(field.partner_on and field.partner.position.z < 0 and field.selected == [field.partner], "Avoid occupied spawn")
	field.partner_on = false
	field.actor.position = Vector3(0,0,-2.1)
	var pixel: Vector2 = field.view.unproject_position(Vector3(2,0,-2))
	var ray = field.view.ray_at(pixel, field.FLOOR)
	field._move(ray, false, pixel, 1000)
	var first: int = field.actor.active_order
	field.select_slot(2)
	var hud = field.get_node("Exposure")
	hud._physics_process(1.0/60)
	check(not panel.drawer.visible and hud._lines.has("Nema mesta za saputnika."), "Visible refusal with F2 closed")
	field._move(ray, false, pixel, 1100)
	check(first > 0 and field.actor.active_order > first and not field.actor.sprinting, "Refusal interrupts sprint pair")
	field._stop()
	field.select_slot(3)
	check(not field.partner_on and field.selected == [field.actor], "Both occupied")
	field.partner_low = true
	check(not field.partner_low and not field.partner_on, "Cannot bypass blocked spawn")
	field.actor.position = Vector3.ZERO
	panel.restore_defaults()
	for e in panel.entries:
		check(is_equal_approx(float(e.initial),float(e.obj.get(e.key))), "Reset " + e.key)
	check(absf(panel.wall_angle-40) < 0.001, "Restore angle")
	panel.wall_on = false
	field.actor.position = panel.wall.position * Vector3(1,0,1)
	panel.restore_defaults()
	check(not panel.wall_on and panel.solid.disabled, "No wall through actor on reset")
	field.actor.position = Vector3.ZERO
	panel.restore_defaults()
	check(panel.wall_on and not panel.solid.disabled, "Restore when clear")
	var guard = panel.guard
	guard.last_look = 0
	guard.scan_rate = 0
	var dt := 1.0/60
	for i in 40:
		guard.watch(dt, Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(5)))
		check(not guard.pivot.stepping() and guard._player.current_animation == &"Focus", "Focus without linger")
	for i in 120:
		guard.watch(dt, Vector3.ZERO)
	check(guard.steady_idle(), "Finish crossfade with paused scan")
	var frozen: float = guard._player.current_animation_position
	guard.watch(dt, Vector3.ZERO)
	check(is_equal_approx(frozen, guard._player.current_animation_position), "Paused scan")
	field.free()
	for factor in [0.8,1.0,1.38,1.6]:
		stride(scene, factor)
	if not OS.get_cmdline_user_args().has("baseline"):
		without_ui(scene)
	print("Architecture checks=",checks," failures=",failures)
	quit(int(failures != 0))

func stride(scene: PackedScene, factor: float) -> void:
	var field = scene.instantiate()
	root.add_child(field)
	field.partner_size = factor
	field.partner_on = true
	var unit = field.partner
	var model = unit.model
	var dt := 1.0 / 60
	var worst := 0.0
	for low in [true,false]:
		unit.sneaking = low
		for i in 35:
			model._physics_process(dt)
			var sole: float = model.position.y - model._ground_blend() * factor
			worst = minf(worst, sole)
	for i in 60:
		unit.position.x += 2.56 * dt
		model._physics_process(dt)
	var distance: float = model.player.speed_scale * 2.56 * factor
	print("Scale ",factor," min sole mm ",worst*1000," stride m/s ",distance)
	check(worst >= -0.001, "Boot penetration " + str(factor))
	check(absf(distance - 2.56) < 0.001, "Stride speed " + str(factor))
	field.free()

func without_ui(scene: PackedScene) -> void:
	var field = scene.instantiate()
	field.get_node("Parameters").free()
	root.add_child(field)
	var wall = field.get_node("Wall")
	var actor = field.actor
	check(field.navigation.formation_axis.is_equal_approx(wall.global_basis.z.normalized()), "Initial axis")
	wall.wall_angle = -27.0
	check(field.navigation.formation_axis.is_equal_approx(wall.global_basis.z.normalized()), "Live axis")
	wall.height_m = 0.0
	wall.length_m = 3
	check(wall.solid.disabled and not wall.visible and wall.walk_base.disabled, "No residual base")
	wall.height_m = 0.1
	check(not wall.solid.disabled and not wall.walk_base.disabled, "Low wall")
	actor.speed = 3.75
	field.select_slot(3)
	check(field.partner.speed == actor.speed, "Copy tuning on activation")
	actor.speed = 1.5
	check(field.partner.speed == actor.speed, "Live tuning")
	field.partner.speed = 2.0
	field._physics_process(1.0/60)
	check(field.partner.speed == 2.0, "No frame overwrite")
	var pt: Vector3 = wall.to_global(Vector3(0.86,0,0))
	pt.y = 0
	field.partner.position = pt
	field.partner_radius = 0.65
	check(field.partner_radius == 0.55, "Reject radius through wall")
	wall.width_m = 2.0
	check(absf(wall.width_m - 0.56) < 0.001, "Reject wall through partner")
	field.free()
