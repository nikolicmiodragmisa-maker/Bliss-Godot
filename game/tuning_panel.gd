extends "res://tuning_ui.gd"
## Tuning for the single-observer wall trial. All changes are scene-local.
@onready var unit = $"../Unit"
@onready var body: CollisionShape3D = $"../Unit/Collision"
@onready var observer = $"../Sentry"
@onready var guard = $"../Sentry/Guard"
@onready var camera = $"../View"
@onready var wall: StaticBody3D = $"../Wall"
@onready var solid: CollisionShape3D = $"../Wall/Collision"
@onready var masonry: MeshInstance3D = $"../Wall/Masonry"

func _ready() -> void:
	build()
	group("Kretanje", true)
	slider(unit, "speed", "Osnovna brzina", 0.5, 6, 0.01, "%.2f m/s")
	slider(unit, "sprint_speed_ratio", "Sprint", 100, 200, 1, "%.0f %%", 100.0)
	slider(unit, "sneak_speed_ratio", "Šunjanje", 10, 100, 1, "%.0f %%", 100.0)
	slider(unit, "turn_half_life", "Poluvreme okreta", 1, 1000, 1, "%.0f ms", 1000.0)
	switch(get_parent(), "allow_sprint", "Sprint na dvoklik")

	group("Percepcija")
	slider(observer, "reach", "Domet vida", 0.1, 32, 0.1, "%.1f m")
	slider(observer, "angle_degrees", "Ugao vida", 1, 180, 0.1, "%.1f°")
	slider(observer, "near_ratio", "Puna zona", 5, 95, 1, "%.0f %%", 100.0)
	slider(observer, "expansion_time", "Vreme širenja", 0.1, 20, 0.1, "%.1f s")
	slider(observer, "decay_speed", "Povlačenje fronta", 0.1, 20, 0.1, "%.1f m/s")
	switch(observer, "sensing", "Otkrivanje mete")
	switch(observer, "track_target", "Praćenje pogledom")
	switch(observer, "cone_visible", "Prikaz konusa   ·   V")
	slider(observer, "cone_opacity", "Jačina prikaza", 0, 100, 1, "%.0f %%", 100.0)
	switch(observer, "show_alert", "Oznake  ?  i  !")

	group("Jedinice  ·  Kain")
	switch(unit, "sneaking", "Čučanj   ·   Space")
	slider(self, "radius_m", "Poluprečnik otiska", 0.2, 0.65, 0.01, "%.2f m")
	slider(unit.get_node("Kain"), "stance_seconds", "Promena stava u mestu", 0.05, 1, 0.01, "%.2f s")
	slider(self, "ring_size", "Krug selekcije", 60, 165, 1, "%.0f %%", 100.0)
	switch(self, "show_footprint", "Prikaži fizički otisak")

	group("Jedinice  ·  Raziel")
	slider(guard, "scan_rate", "Ritam osmatranja", 0, 2.5, 0.05, "%.2f ×")
	slider(guard, "aim_deg_per_sec", "Brzina pogleda", 20, 360, 1, "%.0f°/s")
	slider(guard, "head_limit_deg", "Okret glave", 30, 90, 1, "%.0f°")
	slider(guard, "last_look", "Zadržavanje pogleda", 0, 3, 0.01, "%.2f s")
	slider(guard.pivot, "stride_deg", "Ugao koraka", 20, 55, 1, "%.0f°")
	slider(guard.pivot, "pair_seconds", "Trajanje dva koraka", 0.25, 1, 0.01, "%.2f s")
	slider(guard.pivot, "fast_rate_deg", "Brzi okret", 90, 270, 1, "%.0f°/s")
	slider(guard.pivot, "turn_threshold_deg", "Prag okreta", 5, 40, 0.1, "%.1f°")

	group("Komande")
	var field := get_parent()
	slider(field, "double_click_ms", "Razmak klikova", 100, 650, 5, "%.0f ms")
	slider(field, "double_click_pixels", "Pomeraj kursora", 1, 64, 1, "%.0f px")
	slider(field, "double_click_metres", "Razmak na tlu", 0.05, 2, 0.05, "%.2f m")
	slider($"../Destination", "duration", "Trajanje oznake", 0.1, 1.5, 0.05, "%.2f s")

	group("Visoki zid")
	switch(self, "wall_on", "Zid i zaklon")
	slider(self, "length_m", "Dužina", 0.5, 8, 0.05, "%.2f m")
	slider(self, "width_m", "Debljina", 0.1, 2, 0.01, "%.2f m")
	slider(self, "height_m", "Visina prikaza", 2, 5, 0.1, "%.1f m")
	slider(self, "wall_x", "Položaj X", 3, 13, 0.05, "%.2f m")
	slider(self, "wall_z", "Položaj Z", -5, 5, 0.05, "%.2f m")

	group("Kamera i svetlo")
	slider(camera, "zoom", "Zum", 50, 200, 1, "%.0f %%", 100.0)
	slider(camera, "zoom_step", "Korak točkića", 1.02, 1.5, 0.01, "%.2f ×")
	slider($"../Sun", "light_energy", "Sunčeva svetlost", 0, 2, 0.01, "%.2f")
	slider(camera.environment, "ambient_light_energy", "Ambijentalno svetlo", 0, 2, 0.01, "%.2f")
	slider(camera.environment, "tonemap_exposure", "Ekspozicija", 0.2, 2, 0.01, "%.2f")
	switch($"../Sun", "shadow_enabled", "Senke na tlu")

func _readout() -> void:
	var fps := "%d FPS" % Engine.get_frames_per_second() if Engine.get_process_frames() > 60 else "BLISS"
	status.text = ("%s     ·     %s" % [fps,
		["Osmatranje", "Uočavanje", "Otkriven", "Gubitak kontakta"][observer.state]])
	for e in entries:
		if e.key == "sprint_speed_ratio":
			e.label.text = ("Sprint   ·   %.2f m/s" % (unit.speed * unit.sprint_speed_ratio)).replace(".", ",")
		elif e.key == "sneak_speed_ratio":
			e.label.text = ("Šunjanje   ·   %.2f m/s" % (unit.speed * unit.sneak_speed_ratio)).replace(".", ",")
		elif e.key == "near_ratio":
			e.label.text = ("Puna zona   ·   %.2f m" % observer.near_reach).replace(".", ",")

func restore_defaults() -> void:
	# Restore the whole box before checking whether it can be enabled.
	# Never move the actor to resolve an overlap.
	wall_on = false
	for e in entries:
		if e.key != "wall_on":
			e.obj.set(e.key, e.initial)
	wall_on = true
	_refresh()

var radius_m: float:
	get: return unit.footprint_radius
	set(value):
		if not solid.disabled and _overlaps(wall.position, solid.shape.size, value):
			notice("Pomeri Kaina dalje od zida.")
			return
		body.shape.radius = value
		unit.footprint_radius = body.shape.radius
		_resize_disk()

var ring_size: float:
	get: return unit.get_node("Selection").scale.x
	set(value): unit.get_node("Selection").scale = Vector3(value, 1, value)

var _disk: MeshInstance3D
var show_footprint: bool:
	get: return is_instance_valid(_disk) and _disk.visible
	set(value):
		if value and not is_instance_valid(_disk):
			_disk = MeshInstance3D.new()
			_disk.mesh = TorusMesh.new()
			var ink := StandardMaterial3D.new()
			ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			ink.albedo_color = GOLD
			_disk.material_override = ink
			_disk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_disk.position.y = 0.025
			unit.add_child(_disk)
			_resize_disk()
		if is_instance_valid(_disk):
			_disk.visible = value

func _resize_disk() -> void:
	if is_instance_valid(_disk):
		_disk.mesh.inner_radius = radius_m - 0.015
		_disk.mesh.outer_radius = radius_m + 0.015

var wall_on: bool:
	get: return not solid.disabled
	set(value):
		if value and _overlaps(wall.position, solid.shape.size, radius_m):
			notice("Pomeri Kaina van mesta za zid.")
			return
		solid.disabled = not value
		wall.visible = value
		observer.refresh_wall()

var length_m: float:
	get: return solid.shape.size.z
	set(value): _resize_wall(Vector3(width_m, height_m, value), wall.position)
var width_m: float:
	get: return solid.shape.size.x
	set(value): _resize_wall(Vector3(value, height_m, length_m), wall.position)
var height_m: float:
	get: return solid.shape.size.y
	set(value): _resize_wall(Vector3(width_m, value, length_m), wall.position)
var wall_x: float:
	get: return wall.position.x
	set(value): _resize_wall(solid.shape.size, Vector3(value, height_m / 2, wall_z))
var wall_z: float:
	get: return wall.position.z
	set(value): _resize_wall(solid.shape.size, Vector3(wall_x, height_m / 2, value))

func _overlaps(center: Vector3, size: Vector3, radius: float) -> bool:
	var distance: Vector3 = (center - unit.position).abs() - size * 0.5
	return Vector2(maxf(0, distance.x), maxf(0, distance.z)).length() < radius - 0.001

func _resize_wall(size: Vector3, center: Vector3) -> void:
	if wall_on and _overlaps(center, size, radius_m):
		notice("Zid ne može preko Kaina.")
		return
	center.y = size.y * 0.5
	wall.position = center
	masonry.mesh.size = size
	solid.shape.size = size
	wall.reset_physics_interpolation()
	observer.refresh_wall()
