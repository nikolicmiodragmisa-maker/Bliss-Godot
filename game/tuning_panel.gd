extends "res://tuning_ui.gd"
## Tuning for the single-observer wall trial. All changes are scene-local.
@onready var unit = $"../Unit"
@onready var observer = $"../Sentry"
@onready var guard = $"../Sentry/Guard"
@onready var camera = $"../View"
@onready var screen = $"../View/Screen"
@onready var wall: StaticBody3D = $"../Wall"
@onready var cover = $"../Cover"
@onready var ledge = $"../Ledge"
@onready var solid: CollisionShape3D = $"../Wall/Collision"
@onready var walk_base: CollisionShape3D = $"../Wall/WalkBase/Collision"
@onready var masonry: MeshInstance3D = $"../Wall/Masonry"
@onready var _height: float = masonry.mesh.size.y
@onready var _enabled := not solid.disabled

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
	slider(observer, "near_ratio", "Osnovna puna zona", 5, 95, 1, "%.0f %%", 100.0)
	slider(observer, "reference_height", "Referentna visina", 0.8, 3.0, 0.001, "%.3f m")
	slider(observer, "height_weight", "Uticaj visine", 0, 100, 1, "%.0f %%", 100.0)
	slider(observer, "expansion_time", "Vreme širenja", 0.1, 20, 0.1, "%.1f s")
	slider(observer, "decay_speed", "Povlačenje fronta", 0.1, 20, 0.1, "%.1f m/s")
	switch(observer, "sensing", "Otkrivanje mete")
	switch(observer, "track_target", "Praćenje pogledom")
	switch(observer, "cone_visible", "Prikaz konusa   ·   V")
	slider(observer, "cone_opacity", "Jačina prikaza", 0, 100, 1, "%.0f %%", 100.0)
	switch(observer, "show_alert", "Oznake  ?  i  !")

	group("Lukovi i izloženost")
	slider(observer, "arc_spacing", "Razmak lukova", 0.2, 1.2, 0.01, "%.2f m")
	slider(observer, "arc_width", "Debljina luka", 0.03, 0.25, 0.005, "%.3f m")
	switch(observer, "partial_dots", "Tačke za deo grupe")
	slider(observer, "dot_pitch", "Razmak tačaka", 0.1, 0.5, 0.01, "%.2f m")
	switch(observer, "show_low_cover", "Lukovi iza niskog zaklona")
	slider(observer, "neutral_height", "Visina bez selekcije", 0.8, 3.0, 0.001, "%.3f m")
	switch(observer, "stable_preview", "Stabilne visine uz kursor")
	switch(get_parent(), "show_pointer", "Izloženost uz kursor")

	group("Družina")
	switch(get_parent(), "show_party", "Prikaži izbor   ·   1 / 2 / 3")
	switch(get_parent(), "partner_on", "Visoki saputnik")
	slider(get_parent(), "partner_size", "Visina saputnika", 80, 160, 1, "%.0f %%", 100.0)
	switch(get_parent(), "partner_low", "Saputnik u čučnju")
	slider(get_parent(), "spacing", "Razmak u grupi", 1.3, 3, 0.05, "%.2f m")

	group("Krugovi na tlu")
	switch(get_parent(), "show_slots", "Oznake odredišta")
	switch(get_parent(), "show_initials", "Slova K i S")
	slider(get_parent(), "ring_width", "Debljina linije", 1, 4, 0.1, "%.1f px")
	slider(get_parent(), "preview_fill", "Ispuna odredišta", 0, 50, 1, "%.0f %%", 100.0)
	switch(get_parent(), "show_footprint", "Ispuna selekcije")
	slider(self, "radius_m", "Kain · poluprečnik", 0.2, 0.65, 0.01, "%.2f m")
	slider(get_parent(), "partner_radius", "Saputnik · poluprečnik", 0.2, 0.65, 0.01, "%.2f m")

	group("Navigacija")
	if get_parent().routed:
		var nav = get_parent().navigation
		switch(nav, "diagonal_group", "Raspored prati ugao zida")
		switch(nav, "snap", "Najbliže slobodno mesto")
		switch(get_parent(), "pick_solids", "Klik na lice prepreke")
		switch(nav, "detour", "Obilazak prepreka")
		slider(nav, "clearance", "Rezerva uz prepreku", 0.5, 10, 0.5, "%.1f cm", 100.0)
	switch(get_parent().navigation, "rotate_group", "Okreni raspored uz prepreku")
	switch(get_parent(), "show_failures", "Prikaži razlog prekida")
	slider(get_parent(), "failure_seconds", "Trajanje poruke", 0.5, 5, 0.1, "%.1f s")
	switch(unit, "can_walk", "Kain može da hoda")
	switch(get_parent(), "partner_walk", "Saputnik može da hoda")
	slider(self, "body_height", "Kain · visina tela", 1.3, 3.0, 0.01, "%.2f m")
	slider(get_parent(), "low_ratio", "Visina tela u čučnju", 40, 100, 1, "%.0f %%", 100.0)

	group("Jedinice  ·  Kain")
	switch(unit, "sneaking", "Čučanj   ·   Space")
	slider(unit.get_node("Kain"), "stance_seconds", "Promena stava u mestu", 0.05, 1, 0.01, "%.2f s")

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
	if get_parent().routed:
		slider(self, "wall_angle", "Ugao zida", -90, 90, 0.1, "%.1f°")
	slider(self, "length_m", "Dužina", 0.5, 8, 0.05, "%.2f m")
	slider(self, "width_m", "Debljina", 0.1, 2, 0.01, "%.2f m")
	slider(self, "height_m", "Visina zida", 0, 12, 0.05, "%.2f m")
	slider(self, "wall_x", "Položaj X", 3, 14.5, 0.05, "%.2f m")
	slider(self, "wall_z", "Položaj Z", -5, 5, 0.05, "%.2f m")

	group("Stub i stena")
	switch(cover, "column_on", "Stub")
	slider(cover, "column_x", "Stub · X", 3, 14, 0.05, "%.2f m")
	slider(cover, "column_z", "Stub · Z", -6, 6, 0.05, "%.2f m")
	slider(cover, "column_height", "Visina stuba", 0.3, 6, 0.05, "%.2f m")
	slider(cover, "column_radius", "Poluprečnik stuba", 0.2, 1.2, 0.01, "%.2f m")
	switch(cover, "rock_on", "Stena")
	slider(cover, "rock_x", "Stena · X", 3, 13, 0.05, "%.2f m")
	slider(cover, "rock_z", "Stena · Z", -6, 6, 0.05, "%.2f m")
	slider(cover, "rock_height", "Visina stene", 0.3, 6, 0.05, "%.2f m")
	slider(cover, "rock_radius", "Veličina osnove", 0.4, 2, 0.01, "%.2f m")

	group("Visina i pogled")
	switch(observer, "draw_rays", "Prikaži zrake do tela")
	slider(self, "target_scale", "Kain · visina za vid", 60, 160, 1, "%.0f %%", 100.0)
	slider(unit.profile, "crown_offset", "Od glave do temena", 0, 0.3, 0.01, "%.2f m")
	slider(self, "guard_scale", "Raziel · visina za vid", 60, 160, 1, "%.0f %%", 100.0)
	slider(observer.profile, "eye_offset", "Oči iznad zgloba glave", -0.1, 0.3, 0.01, "%.2f m")
	slider(observer, "upward_deg", "Pogled nagore", 1, 89, 1, "%.0f°")
	slider(observer, "downward_deg", "Pogled nadole", 1, 89, 1, "%.0f°")
	slider(ledge, "height", "Visina litice", 0, 6, 0.05, "%.2f m")
	switch(ledge, "right_high", "Izdigni desnu stranu")
	slider(ledge, "edge", "Ivica litice X", 1, 14.5, 0.05, "%.2f m")

	group("Ekran i ivice")
	switch(screen, "fullscreen", "Ceo ekran   ·   F11")
	switch(screen, "confine", "Zadrži kursor   ·   F10")
	switch(screen, "edge_scroll", "Pomeranje uz ivice")
	slider(screen, "edge_pixels", "Širina ivice", 1, 64, 1, "%.0f px")
	slider(screen, "pan_speed", "Brzina na 100% zuma", 1, 40, 0.5, "%.1f m/s")
	slider(screen, "ramp_up", "Ubrzavanje", 0, 600, 10, "%.0f ms", 1000.0)
	slider(screen, "ramp_down", "Usporavanje", 0, 600, 10, "%.0f ms", 1000.0)
	switch(screen, "scale_with_zoom", "Prilagodi brzinu zumu")
	switch(camera, "limit_to_ground", "Zadrži centar na mapi")

	group("Kamera · pogled")
	_button(current, "Vrati pogled   ·   Home", MINT).pressed.connect(camera.return_home)
	slider(camera, "yaw_deg", "Rotacija   ·   Q / E", -180, 180, 0.1, "%.1f°")
	slider(camera, "tilt_deg", "Nagib   ·   PgUp / PgDn", camera.MIN_TILT, camera.MAX_TILT, 0.1, "%.1f°")
	slider(camera, "zoom", "Zum", 50, 200, 1, "%.0f %%", 100.0)
	group("Kamera · miš")
	_label(current, "Srednji taster   ·   pomeranje", MUTED)
	_label(current, "Alt + srednji   ·   rotacija i nagib", MUTED)
	switch(screen, "capture_drag", "Prevlačenje bez ivice")
	switch(screen, "grab_with_g", "Drži G umesto srednjeg")
	slider(screen, "release_ms", "Spoji kratke prekide", 0, 250, 5, "%.0f ms")
	switch(screen, "show_mouse", "Prati srednji taster   ·   F3")
	slider(screen, "drag_gain", "Brzina prevlačenja", 10, 250, 5, "%.0f %%", 100.0)
	slider(screen, "orbit_gain", "Osetljivost okreta", 0.05, 1, 0.01, "%.2f °/px")
	switch(screen, "invert_tilt", "Obrni smer nagiba")
	slider(camera, "zoom_step", "Korak točkića", 1.02, 1.5, 0.01, "%.2f ×")
	group("Kamera · tastatura")
	slider(screen, "key_speed", "Strelice", 1, 40, 0.5, "%.1f m/s")
	slider(screen, "yaw_speed", "Rotacija   ·   Q / E", 10, 300, 5, "%.0f °/s")
	slider(screen, "tilt_speed", "Nagib   ·   PgUp / PgDn", 5, 150, 5, "%.0f °/s")
	slider(screen, "zoom_speed", "Zum   ·   + / −", 0.1, 4, 0.1, "%.1f kor/s")
	group("Svetlo")
	slider($"../Sun", "light_energy", "Sunčeva svetlost", 0, 2, 0.01, "%.2f")
	slider(camera.environment, "ambient_light_energy", "Ambijentalno svetlo", 0, 2, 0.01, "%.2f")
	slider(camera.environment, "tonemap_exposure", "Ekspozicija", 0.2, 2, 0.01, "%.2f")
	switch($"../Sun", "shadow_enabled", "Senke na tlu")

	group("Performanse")
	switch(field, "reduce_distant_idle", "Ređe udaljeno osmatranje")
	slider(field, "idle_interval", "Razmak provera poze", 1, 30, 1, "%.0f kor.")
	slider(field, "wake_margin", "Rezerva uz domet", 0, 12, 0.1, "%.1f m")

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
			e.label.text = ("Osnova   ·   %.2f m" % observer.near_reach).replace(".", ",")
		elif e.key == "height_weight" and e.row.is_visible_in_tree():
			var pick: Array = get_parent().preview_units()
			var distances := PackedStringArray()
			if pick.is_empty():
				distances.append("%.2f" % observer.crouch_reach(null))
			for member in pick:
				distances.append("%.2f" % observer.crouch_reach(member))
			e.label.text = ("Uticaj visine  ·  " + " / ".join(distances) + " m").replace(".", ",")
		elif e.key == "wall_on":
			e.label.text = "Zid i zaklon" if _height > 0 else "Zid   ·   nema ga na 0 m"
		elif e.key == "target_scale":
			e.label.text = ("Kain · teme na %.2f m" % (unit.global_position.y + unit.profile.top_height())).replace(".", ",")
		elif e.key == "guard_scale":
			e.label.text = ("Raziel · oči na %.2f m" % observer.eye.y).replace(".", ",")
		elif e.key == "idle_interval":
			e.label.text = "Poza na %.1f Hz" % (float(Engine.physics_ticks_per_second) / e.obj.idle_interval)
	if observer.draw_rays and Time.get_ticks_msec() >= _notice_until:
		var parts: Array[String] = []
		for i in 3:
			if observer.visible_parts & (1 << i):
				parts.append(["glava", "grudi", "noge"][i])
		footer.text = "Vidi  ·  " + " + ".join(parts) if parts else "Nijedan deo tela nije vidljiv."

var target_scale: float:
	get: return unit.profile.scale_y
	set(value): unit.profile.scale_y = value
var guard_scale: float:
	get: return observer.profile.scale_y
	set(value): observer.profile.scale_y = value

func restore_defaults() -> void:
	# Restore the whole box before checking whether it can be enabled.
	# Never move the actor to resolve an overlap.
	wall_on = false
	cover.column_on = false
	cover.rock_on = false
	get_parent().partner_on = false
	ledge.height = 0.0
	for e in entries:
		if e.key != "wall_on":
			e.obj.set(e.key, e.initial)
	wall_on = true
	camera.return_home()
	_refresh()

var body_height: float:
	get: return unit.standing_height
	set(value): unit.resize_body(radius_m, value, get_parent().low_ratio)

func radius_fits(member, value: float) -> bool:
	if not get_parent().navigation.fits_box($"../Ground/Collision", member.global_position, value):
		notice("Pomeri lika dalje od kraja mape.")
		return false
	if ledge.height > 0.0 and absf(member.position.x - ledge.edge) < value + 0.02:
		notice("Pomeri lika dalje od ivice.")
		return false
	if cover.overlaps(member.position, value) or (not solid.disabled and _inside_wall(wall.to_local(member.global_position), solid.shape.size, value)):
		notice("Pomeri lika dalje od prepreke.")
		return false
	return true

var radius_m: float:
	get: return unit.footprint_radius
	set(value):
		if not radius_fits(unit, value):
			return
		unit.resize_body(value, body_height, get_parent().low_ratio)

var wall_on: bool:
	get: return _enabled
	set(value):
		if value and height_m > 0 and _overlaps(wall.position, solid.shape.size, radius_m):
			notice("Pomeri lika van mesta za zid.")
			return
		_enabled = value
		_apply_wall()

func _apply_wall() -> void:
	solid.disabled = not _enabled or _height == 0.0
	walk_base.disabled = solid.disabled or _height >= 0.65
	# A physics-frame edit can be followed by a query in this same tick.
	wall.force_update_transform()
	walk_base.get_parent().force_update_transform()
	walk_base.force_update_transform()
	get_parent().navigation.changed()
	wall.visible = not solid.disabled
	observer.refresh_wall(_height)

var length_m: float:
	get: return solid.shape.size.z
	set(value): _resize_wall(Vector3(width_m, height_m, value), wall.position)
var width_m: float:
	get: return solid.shape.size.x
	set(value): _resize_wall(Vector3(value, height_m, length_m), wall.position)
var height_m: float:
	get: return _height
	set(value): _resize_wall(Vector3(width_m, value, length_m), wall.position)
var wall_x: float:
	get: return wall.position.x
	set(value): _resize_wall(Vector3(width_m, height_m, length_m), Vector3(value, 0, wall_z))
var wall_z: float:
	get: return wall.position.z
	set(value): _resize_wall(Vector3(width_m, height_m, length_m), Vector3(wall_x, 0, value))

var wall_angle: float:
	get: return wall.rotation_degrees.y
	set(value):
		var yaw := deg_to_rad(value)
		if wall_on and _height > 0 and _overlaps(wall.position, solid.shape.size, radius_m, yaw):
			notice("Zid ne može preko lika.")
			return
		wall.rotation.y = yaw
		get_parent().navigation.formation_axis = wall.global_basis.z.normalized()
		wall.reset_physics_interpolation()
		_apply_wall()

func _overlaps(center: Vector3, size: Vector3, radius: float, yaw := wall.rotation.y) -> bool:
	var local := Transform3D(Basis(Vector3.UP, yaw), center).inverse()
	for member in get_parent().members:
		var r: float = radius if member == unit else member.footprint_radius
		if _inside_wall(local * member.position, size, r):
			return true
	return _inside_wall(local * observer.position, size, 0.4)

func _inside_wall(point: Vector3, size: Vector3, radius: float) -> bool:
	var distance := point.abs() - size * 0.5
	return Vector2(maxf(0, distance.x), maxf(0, distance.z)).length() < radius - 0.001

func _resize_wall(size: Vector3, center: Vector3) -> void:
	if wall_on and size.y > 0 and _overlaps(center, size, radius_m):
		notice("Zid ne može preko lika.")
		return
	_height = size.y
	# At zero disable the wall entirely, never create a degenerate box.
	# Keep the actual solid at its visible height. Layer 16 only prevents
	# walking through a low wall under the capsule's rounded base.
	size.y = maxf(_height, 0.05)
	center.y = size.y * 0.5
	wall.position = center
	masonry.mesh.size = size
	solid.shape.size = size
	walk_base.shape.size = Vector3(size.x, 0.65, size.z)
	walk_base.position.y = 0.325 - center.y
	wall.reset_physics_interpolation()
	_apply_wall()
