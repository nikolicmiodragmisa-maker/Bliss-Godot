extends Node3D
## Left click and drag hit the posed model. Move orders keep a floor support.
const Marquee = preload("res://marquee.gd")
const Unit = preload("res://unit.gd")
const Camera = preload("res://camera.gd")
const WalkSpace = preload("res://walk_space.gd")
const FLOOR := WalkSpace.FLOOR
signal edit_rejected(message: String)

var navigation := WalkSpace.new()
@export var routed := false
@export var course := false
@export var graybox := false:
	set(value):
		graybox = value
		if not is_node_ready() or not course:
			return
		for piece in [$Wall/Masonry, $Wall/SecondMasonry, $Ledge/Rock]:
			piece.material_override.set_shader_parameter("graybox", value)
		for prop in [$Cover/Column/Stone, $Cover/Boulder/Stone]:
			var surface: StandardMaterial3D = prop.material_override
			surface.vertex_color_use_as_albedo = not value
			surface.albedo_color = Color("9da3a9") if value else Color.WHITE
var editing := false
var choosing_destination := false
var pick_solids := true
var _last_marker: Vector3
var show_slots := true
var show_initials := true
var preview_fill := 0.14
var ring_width := 1.8:
	set(value):
		ring_width = value
		for member in members:
			member.ring_width = value
			member.refresh_ring()
var show_footprint := false:
	set(value):
		show_footprint = value
		for member in members:
			member.show_footprint = value
			member.refresh_ring()
var show_failures := true
var failure_seconds := 1.6
var low_ratio := 0.65:
	set(value):
		low_ratio = value
		for member in members:
			member.resize_body(member.footprint_radius, member.standing_height, value)
var partner_walk := true:
	set(value):
		partner_walk = value
		if partner:
			partner.can_walk = value
@export var partner_radius := 0.4:
	set(value):
		if partner_on and not radius_fits(partner.position, value):
			return
		partner_radius = value
		if partner:
			partner.resize_body(value, 1.8 * partner_size, low_ratio)
@export var double_click_ms := 350
@export var double_click_pixels := 18.0
@export var double_click_metres := 0.75
@export var allow_sprint := true
## One policy shared by all observers in this field. Physics still checks
## the player and the camera on every tick, including during a sprint.
@export var reduce_distant_idle := true
@export_range(1, 30) var idle_interval := 6
@export_range(0, 12, 0.1) var wake_margin := 2.0

@onready var actor: Unit = $Unit
@onready var view: Camera = $View
@onready var box: Panel = $Marquee
var _pick := Marquee.new()
const HERO = preload("res://hero.tscn")
var members: Array[Unit] = []
var selected: Array[Unit] = []
var partner: Unit
var _partner_flags: Node2D
var _moves := {}
var _last_point: Vector3
var spacing := 1.45
var partner_size := 1.38:
	set(value):
		partner_size = value
		if partner:
			partner.model.scale = Vector3.ONE * value
			partner.profile.crown_offset = 0.12 * value
			partner.resize_body(partner_radius, 1.8 * value, low_ratio)
var partner_on := false:
	set(value):
		if value == partner_on:
			return
		if value:
			var start := _partner_start()
			if not start.is_finite():
				_break_pair()
				edit_rejected.emit("Nema mesta za saputnika.")
				return
			partner_on = true
			_add_partner(start)
		else:
			partner_on = false
			partner.stop()
			partner.hide()
			partner.process_mode = Node.PROCESS_MODE_DISABLED
			partner.get_node("Collision").disabled = true
			members.erase(partner)
			_partner_flags.hide()
			_select(true)
var partner_low: bool:
	get: return partner_on and partner.sneaking
	set(value):
		if value:
			partner_on = true
		if partner_on:
			partner.sneaking = value
var show_pointer := true
var show_party := true
var _dragging := false
var _start: Vector2
var _requests: Array[Callable] = []
var _last_move := 0
var _last_time := 0
var _last_pixel: Vector2
var _last_append := false

func _ready() -> void:
	actor.navigation = navigation
	actor.movement_changed.connect(_sync_movement)
	if routed:
		$Wall.layout_changed.connect(_wall_changed)
		$Cover.layout_changed.connect(_wall_changed)
		navigation.configure([$Wall/Collision, $Wall/Second, $Cover/Column/Solid,
			$Cover/Boulder/Solid, $Ledge/Lip/Collision], [$Wall])
	if course:
		graybox = graybox
		$Ledge.terrain_changed.connect(_resettle)
	if has_node("Exposure"):
		$Exposure.watch(actor)
	members.append(actor)
	_pick.register(actor, $Unit/Kain.find_children("*", "MeshInstance3D", true, false))
	_select(true)
	$View/Screen.drag_started.connect(cancel_drag)
	get_window().focus_exited.connect(cancel_drag)

func ground_height(x: float) -> float:
	return $Ledge.height_at(x) if course else 0.0

func _resettle() -> void:
	# The centre of the footprint determines the support of each rigid prop.
	if $Wall.visible:
		$Wall.place($Wall.position)
	$Cover.resettle()
	_wall_changed()

func radius_fits(point: Vector3, radius: float, report := true) -> bool:
	var message := ""
	if not navigation.fits_box($Ground/Collision, to_global(point), radius):
		message = "Pomeri lika dalje od kraja mape."
	elif has_node("Ledge") and $Ledge.height > 0.0 and absf(point.x - $Ledge.edge) < radius + 0.02:
		message = "Pomeri lika dalje od ivice."
	elif (has_node("Cover") and $Cover.overlaps(point, radius)) or (has_node("Wall") and $Wall.overlaps(point, radius)):
		message = "Pomeri lika dalje od prepreke."
	if report and not message.is_empty():
		edit_rejected.emit(message)
	return message.is_empty()

func _partner_start() -> Vector3:
	var z := -2.1 if course or actor.position.z >= 1.0 else 2.1
	for point in [Vector3(0,0,z), Vector3(0,0,-z)]:
		if radius_fits(point, partner_radius, false) and Vector2(actor.position.x, actor.position.z - point.z).length() >= partner_radius + actor.footprint_radius:
			return point
	return Vector3.INF

func _add_partner(start: Vector3) -> void:
	if not partner:
		partner = HERO.instantiate()
		partner.name = "Companion"
		partner.navigation = navigation
		if has_node("Exposure"):
			$Exposure.watch(partner)
		partner.collision_mask = actor.collision_mask
		partner.position = start
		add_child(partner)
		partner.ring_color = Unit.Footprint.SKY
		var pieces := partner.get_node("Kain").find_children("*", "MeshInstance3D", true, false)
		var tint := StandardMaterial3D.new()
		tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tint.albedo_color = Color("368ce149")
		for piece in pieces:
			piece.material_overlay = tint
		_pick.register(partner, pieces)
		_partner_flags = preload("res://pennants.gd").new()
		_partner_flags.actor = partner
		add_child(_partner_flags)
	partner.position = start
	_sync_movement()
	if has_node("Ledge") and not $Ledge.right_high:
		partner.position.y = $Ledge.height
	partner.get_node("Kain").last = partner.global_position
	partner.sneaking = false
	partner.ring_width = ring_width
	partner.show_footprint = show_footprint
	partner.can_walk = partner_walk
	partner_size = partner_size
	partner.process_mode = Node.PROCESS_MODE_INHERIT
	partner.get_node("Collision").disabled = false
	partner.show()
	partner.reset_physics_interpolation()
	members.append(partner)
	_choose(members)

func _select(active: bool) -> void:
	_choose([actor] if active else [])

func _choose(hits: Array, additive := false) -> void:
	_last_move = 0
	if not additive:
		selected.clear()
	for unit in hits:
		if unit in members and unit not in selected:
			selected.append(unit)
	for unit in members:
		unit.set_selected(unit in selected)
	$Pennants.visible = actor in selected
	if partner:
		_partner_flags.visible = partner in selected

func select_slot(slot: int) -> void:
	if slot == 1:
		_select(true)
	else:
		partner_on = true
		if not partner_on:
			return
		_choose([partner] if slot == 2 else members)

func preview_units() -> Array[Unit]:
	return selected

func request_slot(slot: int) -> void:
	choosing_destination = false
	_requests.append(select_slot.bind(slot))

func cancel_drag() -> void:
	choosing_destination = false
	# Clear the click pair in input order, including moves still waiting
	# for the next physics tick when the window loses focus.
	_requests.append(_break_pair)
	_dragging = false
	box.hide()

func _wall_changed() -> void:
	# A click before the edit may still be queued. Never upgrade it after
	# the surface under the cursor changed. Preserve a sprint in progress.
	_break_pair()
	if not _requests.is_empty():
		_requests.append(_break_pair)

func _break_pair() -> void:
	_last_move = 0

# GUI controls can consume the release after a press on the field.
func _input(event: InputEvent) -> void:
	if _dragging and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.canceled or (not event.pressed and get_viewport().gui_get_hovered_control() != null):
			cancel_drag()

func _unhandled_input(event: InputEvent) -> void:
	if editing and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		return
	if choosing_destination and event is InputEventMouseButton and event.pressed \
			and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		choosing_destination = false
		if event.button_index == MOUSE_BUTTON_LEFT and not event.canceled:
			# A targeted order must never turn an earlier right click into a sprint.
			_requests.append(_break_pair)
			_request_move(event)
			_requests.append(_break_pair)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion and _dragging:
		var rect := Rect2(_start, event.position - _start).abs()
		box.position = rect.position
		box.size = rect.size
		box.visible = rect.size.length() >= 4.0
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.canceled:
			cancel_drag()
		elif event.pressed:
			_start = event.position
			_dragging = true
		elif _dragging:
			cancel_drag()
			var rect := Rect2(_start, event.position - _start).abs()
			if rect.size.length() < 4.0:
				rect = Rect2(event.position, Vector2.ZERO).grow(2.0)
			# Sample the pose on release, before a turn can move the silhouette.
			var hits: Array[Unit] = []
			for unit in members:
				if _pick.touches(unit, view, rect):
					hits.append(unit)
			if hits.size() > 1 and rect.size.length() <= 6.0:
				hits.sort_custom(func(a, b): return view.to_local(a.position).z > view.to_local(b.position).z)
				hits.resize(1)
			if not hits.is_empty() or not event.shift_pressed:
				_requests.append(_choose.bind(hits, event.shift_pressed))
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		_request_move(event)
	elif event is InputEventKey and event.pressed and not event.echo:
		# Dispatch in the same order as clicks, including on non-Latin layouts.
		var code: Key = event.physical_keycode if event.physical_keycode else event.keycode
		if routed and event.keycode == KEY_F4:
			$Wall.toggle_passage()
		elif event.keycode in [KEY_1, KEY_2, KEY_3]:
			request_slot(event.keycode - KEY_1 + 1)
		elif code in [KEY_S, KEY_SPACE]:
			command(code)
		elif course and code in [KEY_C, KEY_D, KEY_X, KEY_Z] and not (event.alt_pressed or event.ctrl_pressed or event.meta_pressed):
			if editing and code != KEY_C:
				return
			command(code)
		else:
			return
	else:
		return
	get_viewport().set_input_as_handled()

func _request_move(event: InputEventMouseButton) -> void:
	var ray := view.ray_at(event.position, FLOOR)
	if ray:
		_requests.append(_move.bind(ray, event.shift_pressed, event.position, Time.get_ticks_msec()))

func command(code: Key) -> void:
	var aiming := choosing_destination
	choosing_destination = false
	match code:
		KEY_D:
			# A portrait or number key may have queued a selection this frame.
			if not _dragging and not $View/Screen.dragging and not $View/Screen.panel_open \
					and (not selected.is_empty() or not _requests.is_empty()):
				choosing_destination = not aiming
		KEY_C:
			if not aiming:
				_requests.append(_stop)
		KEY_S:
			_requests.append(_stop)
		KEY_X:
			_requests.append(_hold)
		KEY_Z, KEY_SPACE:
			_requests.append(_toggle_sneak)

func _hold() -> void:
	_stop()
	for unit in selected:
		unit.holding = true

func _physics_process(_delta: float) -> void:
	# A click, a shift-click and Stop can all arrive before the next fixed step.
	for request in _requests:
		request.call()
	_requests.clear()
	if selected.is_empty():
		choosing_destination = false

func _sync_movement() -> void:
	if partner_on:
		partner.speed = actor.speed
		partner.sneak_speed_ratio = actor.sneak_speed_ratio
		partner.sprint_speed_ratio = actor.sprint_speed_ratio
		partner.turn_half_life = actor.turn_half_life

func plan_at(hit: Dictionary) -> Dictionary:
	var party := []
	for unit in members:
		if unit in selected:
			party.append(unit)
	return navigation.arrange(hit, party, spacing)

func walk_hit(ray: PhysicsRayQueryParameters3D) -> Dictionary:
	if not routed or not pick_solids or not ray:
		return view.surface_hit(ray)
	# A click on masonry refers to the foot of the visible face, even
	# when the camera ray would continue far behind it. Keep the input ray.
	var space := get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(ray.from, ray.to, FLOOR | WalkSpace.SOLID))
	if hit.is_empty():
		return {}
	if hit.collider.collision_layer & FLOOR:
		return hit if hit.normal.y > 0 else {}
	var p: Vector3 = hit.position
	var base := view.surface_hit(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.01, p + Vector3.DOWN * view.far, FLOOR))
	if not base.is_empty():
		base["face"] = true
	return base

func _move(ray: PhysicsRayQueryParameters3D, append: bool, pixel: Vector2, at: int) -> void:
	var previous := _last_move
	_last_move = 0
	if selected.is_empty():
		return
	var hit := walk_hit(ray)
	if hit.is_empty():
		return
	var point: Vector3 = hit.position
	if allow_sprint and previous and append == _last_append and at - _last_time <= double_click_ms \
			and pixel.distance_to(_last_pixel) <= double_click_pixels:
		if _last_point.distance_to(point) <= double_click_metres:
			var upgraded := false
			for unit in selected:
				if unit.sprint_last_order(_moves.get(unit, 0)):
					upgraded = true
			if upgraded:
				$Destination.show_at(_last_marker, true)
				return
	_moves.clear()
	var plan := plan_at(hit)
	for unit in selected:
		_last_move = unit.move_on(plan[unit], append)
		_moves[unit] = _last_move
		if unit == actor:
			$Pennants.track(append)
		else:
			_partner_flags.track(append)
	_last_point = point
	_last_marker = point
	if routed:
		var total := Vector3.ZERO
		var count := 0
		for unit in plan:
			if plan[unit].problem == &"":
				total += plan[unit].point
				count += 1
		if count:
			_last_marker = total / count
	_last_time = at
	_last_pixel = pixel
	_last_append = append
	$Destination.show_at(_last_marker)

func _stop() -> void:
	_last_move = 0
	for unit in selected:
		unit.stop()
	if not selected.is_empty():
		$Destination.hide()

func _toggle_sneak() -> void:
	_last_move = 0
	if not selected.is_empty():
		var low := not selected[0].sneaking
		for unit in selected:
			unit.sneaking = low
