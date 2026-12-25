extends Node3D
## Sensor-local -Z follows the gaze. The horizontal radial front belongs to
## the observer, so a brief exit retains exactly the distance not yet lost.
const Unit = preload("res://unit.gd")
const WallShadow = preload("res://wall_shadow.gd")
const Field = preload("res://field.gd")
const GuardPose = preload("res://idle.gd")
const SightBody = preload("res://sight_body.gd")
const TERRAIN := 8
const MARGIN := Unit.ARRIVAL_EPSILON
const GOLD := Color("ffc465")
const EMBER := Color("ff9556")
const RED := Color("ff5047")
enum State { IDLE, ACQUIRING, DETECTED, DECAYING }

@export var target: Unit
## Only the observer owns contact. Field selection is read by the preview.
var tracked: Unit
var contact_parts := {}
var _confirmed := {}
var arc_spacing := 0.40
var arc_width := 0.095
var partial_dots := true
var stable_preview := true
var show_low_cover := true
var neutral_height := 1.734
## At full influence, a 20% taller silhouette extends only the distance
## at which crouching is unsafe by 20%. Never use animated pose or floor Y.
@export_range(0.8, 3.0, 0.001, "suffix:m") var reference_height := 1.734
@export_range(0.0, 1.0, 0.01) var height_weight := 1.0
const HIGH_POSE := Vector3(1.614, 1.24, 0.48)
const LOW_POSE := Vector3(1.335, 0.97, 0.36)
const CROWN := 0.12
var dot_pitch := 0.22
@export var wall: CollisionShape3D
@export var second_wall: CollisionShape3D
@export_range(0.1, 32.0, 0.1, "suffix:m") var reach := 15.0:
	set(value):
		reach = value
		if is_node_ready():
			_sync_sector()
@export_range(1.0, 180.0, 0.1, "degrees") var angle_degrees := 44.0:
	set(value):
		angle_degrees = value
		if is_node_ready():
			_sync_sector()
@export_range(0.1, 20.0, 0.1, "suffix:s") var expansion_time := 3.0
@export_range(0.1, 20.0, 0.1, "suffix:m/s") var decay_speed := 1.5

@export_range(0.05, 0.95, 0.01) var near_ratio := 0.5:
	set(value):
		near_ratio = value
		if is_node_ready():
			_sync_sector()
@export var sensing := true
@export var upward_deg := 50.0
@export var downward_deg := 65.0
var eye: Vector3:
	get: return global_position + Vector3.UP * profile.eye_height()
var draw_rays := false:
	set(value):
		draw_rays = value
		if _lines:
			_lines.visible = value
var _lines: MeshInstance3D
var _ink: StandardMaterial3D
var _ray := PhysicsRayQueryParameters3D.new()
var _contact := Vector2.ZERO
var _terrain_blocked := false
var _last_touch := INF
var _slopes := Vector2.ZERO
var _wall_height := -1.0
var _upper: MeshInstance3D
var _shelf := Vector3.ZERO
var visible_parts := 0
var ray_count := 0
var cone_visible: bool:
	get: return is_instance_valid(_cone) and _cone.visible
	set(value):
		if is_instance_valid(_cone):
			_cone.visible = value
var cone_opacity := 1.0:
	set(value):
		cone_opacity = value
		if _material:
			_material.set_shader_parameter("strength", value)
@export var track_target := true
@export var show_alert := true:
	set(value):
		show_alert = value
		if is_node_ready():
			_show_state(_displayed)

## Baseline for a target of reference_height.
var near_reach: float:
	get:
		return reach * near_ratio
var expansion_speed: float:
	get:
		return reach / expansion_time
var front := 0.0
var state := State.IDLE
var detected: bool:
	get:
		return state == State.DETECTED
var _previous_front := 0.0
var _before_contact := 0.0
var _was_detected := false
var _edge: Vector2
var _shadow: WallShadow
var _second_shadow: WallShadow
var _wall_origin: Vector2
var _paint_origin: Vector2
var _local_sight := Basis.IDENTITY
var _previous_sight := Basis.IDENTITY
## World-space bearing. The optional decal only receives a copy of this pose.
var sight_basis: Basis:
	get:
		return global_basis * _local_sight

var _displayed := -1
@onready var _field := get_parent() as Field
@onready var _guard := $Guard as GuardPose
@onready var profile := SightBody.new(self, _guard._rig)
var reduced := false
@onready var _cone := get_node_or_null("Cone") as MeshInstance3D
@onready var _material: ShaderMaterial = _cone.material_override if _cone else null
@onready var _marker: MeshInstance3D = $Direction
@onready var _marker_rest := _marker.transform
@onready var _arrow: StandardMaterial3D = $Direction.material_override
@onready var _alert: Label3D = $Alert

func _ready() -> void:
	process_physics_priority = 1  # After both locomotion and the guard's pose.
	refresh_wall()
	_aim()
	_previous_sight = sight_basis
	_update_angles()
	_sync_sector()
	_show_state(State.IDLE)

func refresh_wall(visual_height := -1.0) -> void:
	if visual_height >= 0.0:
		_wall_height = visual_height
	_wall_origin = Vector2(global_position.x, global_position.z)
	_shadow = WallShadow.new(global_position, wall) if wall and not wall.disabled else null
	_second_shadow = WallShadow.new(global_position, second_wall) if is_instance_valid(second_wall) and not second_wall.disabled else null
	if _shadow and _wall_height >= 0.0:
		_shadow.top = _shadow.bottom + _wall_height
		if _second_shadow:
			_second_shadow.top = _shadow.top
	if _material:
		if _shadow:
			_paint_wall(_wall_origin, _shadow, _second_shadow)
			_material.set_shader_parameter("wall_top", _shadow.top)
		_material.set_shader_parameter("wall_count", int(_shadow != null) + int(_second_shadow != null))

func _sync_wall_origin() -> void:
	# Height is sliced separately per ray. Rotation alone changes no wall plane.
	if _shadow and _wall_origin != Vector2(global_position.x, global_position.z):
		refresh_wall()

func _paint_wall(origin: Vector2, first: WallShadow, second: WallShadow) -> void:
	_paint_origin = origin
	var planes := first.planes.duplicate()
	var back := first.back.duplicate()
	if second:
		planes.append_array(second.planes)
		back.append_array(second.back)
	planes.resize(8)
	back.resize(8)
	_material.set_shader_parameter("wall_planes", planes)
	_material.set_shader_parameter("wall_back", back)

func _interpolate_wall() -> void:
	# A frame between ticks has its own cone apex. Keep this projection
	# separate from the two shadows used by the simulation and cursor.
	var pos := get_global_transform_interpolated().origin
	var origin := Vector2(pos.x, pos.z)
	if origin == _paint_origin:
		return
	if origin == _wall_origin:
		_paint_wall(origin, _shadow, _second_shadow)
	else:
		_paint_wall(origin, WallShadow.new(pos, wall),
			WallShadow.new(pos, second_wall) if _second_shadow else null)

# Both jambs share their base and top but each has a separate silhouette.
func _covered_by_wall(start_y: float, end_y: float, point: Vector2) -> bool:
	if not _shadow or not _shadow.slice(start_y, end_y):
		return false
	if _second_shadow:
		_second_shadow.slice(start_y, end_y)
	return _shadow.covers(point, MARGIN) or (_second_shadow != null and _second_shadow.covers(point, MARGIN))

func set_cover(column: PackedVector4Array, rock: PackedVector4Array) -> void:
	if not _material:
		return
	const BUDGET := 48  # faces[] in sight.gdshader
	var planes := column + rock
	assert(planes.size() <= BUDGET)
	planes.resize(BUDGET)
	_material.set_shader_parameter("column_faces", column.size())
	_material.set_shader_parameter("rock_faces", rock.size())
	_material.set_shader_parameter("faces", planes)

func set_shelf(height: float, edge_x: float, side: float) -> void:
	_shelf = Vector3(height, edge_x, side)
	if not is_instance_valid(_cone):
		return
	_cone.position.y = 0.001 - global_position.y
	if not is_instance_valid(_upper) and height > 0.0:
		_upper = MeshInstance3D.new()
		_upper.mesh = _cone.mesh
		_upper.material_override = _material
		_upper.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_cone.add_child(_upper)
	if is_instance_valid(_upper):
		_upper.position.y = height
		_upper.visible = height > 0.0
	_material.set_shader_parameter("shelf", _shelf)
	_cone.reset_physics_interpolation()

func _update_angles() -> void:
	_slopes = Vector2(tan(deg_to_rad(upward_deg)), tan(deg_to_rad(downward_deg)))

func _update_height() -> void:
	if _material and cone_visible and is_instance_valid(target):
		_material.set_shader_parameter("eye_y", eye.y)
		var selection := _field.preview_units()
		# A neutral observer view never borrows a team member's pose.
		# The projection asks where standing up is risky, even while
		# everyone is crouched. Only the dots need current posture.
		var first: Unit = null if selection.is_empty() else selection[0]
		var other: Unit = selection[1] if selection.size() > 1 else null
		var high := reference_levels(first, false)
		var second := reference_levels(other, false) if other else high
		_material.set_shader_parameter("near_limits", Vector2(_reach_at_height(high.x), _reach_at_height(second.x)))
		_material.set_shader_parameter("levels", high)
		_material.set_shader_parameter("low_levels", reference_levels(first, true))
		_material.set_shader_parameter("paired", other != null)
		_material.set_shader_parameter("show_low_cover", show_low_cover)
		if other:
			_material.set_shader_parameter("other_levels", second)
			_material.set_shader_parameter("other_low_levels", reference_levels(other, true))
			_material.set_shader_parameter("low", Vector2(float(first.sneaking), float(other.sneaking)))
			_material.set_shader_parameter("limited", Vector2(float(_limited(first)), float(_limited(other))))
		_material.set_shader_parameter("arc_spacing", arc_spacing)
		_material.set_shader_parameter("arc_width", arc_width)
		_material.set_shader_parameter("dot_pitch", dot_pitch)
		_material.set_shader_parameter("partial_dots", partial_dots)
		_material.set_shader_parameter("slopes", _slopes)

## Project the face onto the ground without swinging the body or moving
## the apex. At a vertical gaze keep the last defined horizontal bearing.
func _aim() -> void:
	var look: Vector3 = global_basis.inverse() * _guard.gaze()
	if is_zero_approx(look.x) and is_zero_approx(look.z):
		return
	var yaw := atan2(-look.x, -look.z)
	_local_sight = Basis.from_euler(Vector3(0.0, yaw, 0.0))
	if is_instance_valid(_cone):
		_cone.basis = _local_sight
	_marker.transform = _marker_rest.rotated(Vector3.UP, yaw)

func _sync_sector() -> void:
	_edge = Vector2.from_angle(deg_to_rad(angle_degrees) * 0.5)
	front = minf(front, reach)
	_previous_front = minf(_previous_front, reach)
	if not is_instance_valid(_cone):
		return
	_cone.mesh.size = Vector2.ONE * (2.0 * reach + 0.1)
	_material.set_shader_parameter("reach", reach)
	_material.set_shader_parameter("edge", _edge)
	_material.set_shader_parameter("margin", MARGIN)
	_update_height()

## Smallest sector radius that touches the circular footprint, in metres.
## Infinity means no amount of radial growth could reach it at this bearing.
func first_touch(point: Vector3, radius: float) -> float:
	_sync_wall_origin()
	return _touch(point, radius, sight_basis)

func _touch(point: Vector3, radius: float, facing: Basis, use_wall := true) -> float:
	var p := facing.inverse() * (point - global_position)
	var offset := Vector2(absf(p.x), -p.z)
	var distance := offset.length()
	if distance <= radius + MARGIN:
		_contact = Vector2.ZERO
		return 0.0
	# Fold left and right together. If the centre is within the angle,
	# the nearest point is directly on the line from observer to centre.
	var outside := offset.x * _edge.x - offset.y * _edge.y
	if outside > radius + MARGIN:
		return INF
	var touch := distance - radius
	if outside > 0.0:
		# The nearest point is on the chord cut by the closer sector edge.
		var along := offset.x * _edge.y + offset.y * _edge.x
		if along <= 0.0:
			return INF
		touch = along - sqrt(maxf(0.0, radius * radius - outside * outside))
	var delta := point - global_position
	var center := Vector2(delta.x, delta.z)
	var forward := Vector2(-facing.z.x, -facing.z.z)
	var ray := center.normalized()
	if outside > 0.0:
		ray = forward * _edge.x + Vector2(facing.x.x, facing.x.z) * (signf(p.x) * _edge.y)
	_contact = ray * touch
	if not use_wall or not _shadow or not _covered_by_wall(eye.y, point.y, _contact):
		return touch
	var exposed := _shadow.exposed_touch(center, radius, forward, _edge, MARGIN, _second_shadow)
	if _second_shadow:
		var other := _second_shadow.exposed_touch(center, radius, forward, _edge, MARGIN, _shadow)
		if other < exposed:
			_contact = _second_shadow.exposed
			return other
	if is_finite(exposed):
		_contact = _shadow.exposed
	return exposed

func contains(point: Vector3) -> bool:
	return first_touch(point, 0.0) <= reach + MARGIN

## Crouching in the stripes breaks suspicion, but cannot hide a confirmed
## target. Leaving the finite sector always ends this exception.
func _visible_touch(point: Vector3, facing: Basis, confirmed: bool, physics := true, show := false, subject: Unit = null) -> float:
	if not subject:
		subject = target
	if not sensing or not is_instance_valid(subject):
		return INF
	var radius := subject.footprint_radius
	var limit := crouch_reach(subject) if subject.sneaking and not confirmed else reach
	var gap := point - global_position
	if gap.x * gap.x + gap.z * gap.z > pow(limit + radius + MARGIN, 2):
		return INF
	var first := _touch(point, radius, facing, false)
	if first > limit + MARGIN:
		return INF
	var levels := subject.profile.levels()
	var torso := point + Vector3.UP * levels.y
	var best := _part(torso, radius, facing, limit, physics, show, 2)
	# The chest disk fills the footprint. When its nearest point is visible,
	# no smaller sample can reach the front earlier.
	if best <= first + MARGIN and not (show and draw_rays):
		return best
	var head := point + Vector3.UP * levels.x + subject.profile.head_shift(radius)
	var legs := point + Vector3.UP * levels.z
	if best <= first + MARGIN:
		# Diagnostic-only rays must not alter interpolation of the alert.
		var blocked := _terrain_blocked
		_part(head, 0.0, facing, limit, physics, true, 1)
		_part(legs, 0.0, facing, limit, physics, true, 4)
		_terrain_blocked = blocked
		return best
	best = minf(best, _part(head, 0.0, facing, limit, physics, show, 1))
	return minf(best, _part(legs, 0.0, facing, limit, physics, show, 4))

func _part(point: Vector3, radius: float, facing: Basis, limit: float, physics: bool, show: bool, bit: int) -> float:
	var distance := _touch(point, radius, facing)
	var start := eye
	var dy := point.y - start.y
	var minimum := absf(dy) / (_slopes.x if dy > 0.0 else _slopes.y)
	# The near half of the disk can lie in a vertical blind spot. Advance
	# along the same ray to the first height-compatible horizontal range.
	if radius > 0.0 and distance < minimum and minimum <= limit + MARGIN:
		var ray := _contact.normalized() if distance > MARGIN else Vector2(-facing.z.x, -facing.z.z)
		var candidate := ray * minimum
		var center := Vector2(point.x - start.x, point.z - start.z)
		if candidate.distance_to(center) <= radius + MARGIN:
			if not _covered_by_wall(start.y, point.y, candidate):
				distance = minimum
				_contact = candidate
	var endpoint := Vector3(global_position.x + _contact.x, point.y, global_position.z + _contact.y)
	var clear := distance <= limit + MARGIN and distance + MARGIN >= minimum
	if physics and clear and start.distance_squared_to(endpoint) > MARGIN * MARGIN:
		# Projected boxes already account for grazing the wall. Layer 4
		# (mask 8) accepts arbitrary opaque terrain, including the ledge.
		_ray.from = start
		_ray.to = endpoint
		_ray.collision_mask = TERRAIN
		_ray.hit_from_inside = true
		ray_count += 1
		var hit := get_world_3d().direct_space_state.intersect_ray(_ray)
		if not hit.is_empty():
			_terrain_blocked = true
			endpoint = hit.position
			clear = false
	if show:
		if clear:
			visible_parts |= bit
		if draw_rays:
			_draw_segment(start, endpoint if is_finite(distance) else point, clear)
	return distance if clear else INF

func _draw_segment(start: Vector3, end: Vector3, clear: bool) -> void:
	if not _lines:
		_lines = MeshInstance3D.new()
		_lines.mesh = ImmediateMesh.new()
		_lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_lines.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_ink = StandardMaterial3D.new()
		_ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ink.vertex_color_use_as_albedo = true
		_ink.no_depth_test = true
		_ink.render_priority = 8
		add_child(_lines)
	var lines := _lines.mesh as ImmediateMesh
	lines.surface_begin(Mesh.PRIMITIVE_LINES, _ink)
	lines.surface_set_color(Color("58f5ae") if clear else Color("ff5544"))
	lines.surface_add_vertex(to_local(start))
	lines.surface_add_vertex(to_local(end))
	lines.surface_end()

func _limited(member: Unit) -> bool:
	return member.sneaking and not _confirmed.has(member)

func reference_levels(member: Unit, crouched: bool) -> Vector3:
	var pose := LOW_POSE if crouched else HIGH_POSE
	if member == null:
		pose.x += CROWN
		return pose * (neutral_height / (HIGH_POSE.x + CROWN))
	pose *= member.model.scale.y
	pose.x += member.profile.crown_offset
	return pose * member.profile.scale_y

func _reach_at_height(height: float) -> float:
	var ratio := height / maxf(reference_height, 0.001)
	return clampf(near_reach * lerpf(1.0, ratio, height_weight), 0.0, reach)

func crouch_reach(member: Unit) -> float:
	return _reach_at_height(reference_levels(member, false).x)

func preview_levels(member: Unit) -> Vector3:
	if not stable_preview:
		return member.profile.levels()
	return reference_levels(member, member.sneaking)

## The cursor estimates risk at the current stance. It may legitimately
## say "Skriven" on a painted arc where standing would expose the unit.
func preview_at(point: Vector3, member: Unit) -> bool:
	_sync_wall_origin()
	var offset := sight_basis.inverse() * (point - global_position)
	var distance := Vector2(offset.x, offset.z).length()
	if distance > (crouch_reach(member) if _limited(member) else reach) + MARGIN or absf(offset.x) * _edge.x + offset.z * _edge.y > MARGIN:
		return false
	var start := eye
	var direction := Vector2(point.x - start.x, point.z - start.z)
	var levels := preview_levels(member)
	for i in 3:
		var end := point + Vector3.UP * levels[i]
		var dy := end.y - start.y
		if dy > _slopes.x * distance or -dy > _slopes.y * distance:
			continue
		if _covered_by_wall(start.y, end.y, direction):
			continue
		_ray.from = start
		_ray.to = end
		_ray.collision_mask = TERRAIN
		_ray.hit_from_inside = true
		if get_world_3d().direct_space_state.intersect_ray(_ray).is_empty():
			return true
	return false

func _bearing() -> Vector3:
	if not track_target or not is_instance_valid(target) or state not in [State.ACQUIRING, State.DETECTED]:
		return Vector3.ZERO
	# Reject a lost target BEFORE steering, so someone behind the guard
	# cannot pull the field of view around to reveal their own position.
	var subject := tracked if _field.partner_on and tracked in _field.members else target
	if _visible_touch(subject.global_position, sight_basis, _confirmed.has(subject), true, false, subject) > reach + MARGIN:
		return Vector3.ZERO
	var local := global_basis.inverse() * (subject.global_position - global_position)
	local.y = 0.0
	return local if local.length_squared() > MARGIN * MARGIN else -_local_sight.z

func _classify(touch: float, extent: float) -> State:
	if touch > reach + MARGIN:
		return State.DECAYING if extent > 0.0 else State.IDLE
	return State.DETECTED if extent + MARGIN >= touch else State.ACQUIRING

## A visible cone, a possible contact or a returning pose always gets a
## full update. The radius test precedes the camera test even off screen.
func _distant_idle() -> bool:
	if draw_rays or not _field or not _field.reduce_distant_idle or _field.idle_interval <= 1:
		return false
	if state != State.IDLE or _displayed != State.IDLE or not is_instance_valid(target):
		return false
	if _field.partner_on:
		var extra := _field.partner
		var other := extra.global_position - global_position
		var radius2 := reach + extra.footprint_radius + MARGIN + _field.wake_margin
		if other.x * other.x + other.z * other.z <= radius2 * radius2:
			return false
	var diff := target.global_position - global_position
	var wake := reach + target.footprint_radius + MARGIN + _field.wake_margin
	if diff.x * diff.x + diff.z * diff.z <= wake * wake:
		return false
	if not _guard.steady_idle():
		return false
	var view := get_viewport().get_camera_3d()
	if not view or view.projection != Camera3D.PROJECTION_ORTHOGONAL:
		return false
	# Reserve space for the wings, head, shadow and any visible part of the cone.
	var radius := maxf(4.0, Vector2(reach + 0.1, _shelf.x).length() if cone_visible else 0.0)
	var rect := get_viewport().get_visible_rect()
	var span := rect.size.y if view.keep_aspect == Camera3D.KEEP_HEIGHT else rect.size.x
	return not rect.grow(radius * span / view.size).has_point(view.unproject_position(global_position))

func _physics_process(delta: float) -> void:
	_sync_wall_origin()
	ray_count = 0
	visible_parts = 0
	if _lines and draw_rays:
		_lines.mesh.clear_surfaces()
	var was_reduced := reduced
	reduced = _distant_idle()
	if was_reduced != reduced:
		_guard.set_process(not reduced)
		set_process(not reduced)
	# Stagger samples among siblings. Only the idle scan may accumulate time.
	if reduced and (Engine.get_physics_frames() + get_index()) % _field.idle_interval != 0:
		_guard.defer_scan(delta)
		return
	_update_angles()
	_was_detected = detected and _confirmed.has(target)
	_previous_sight = sight_basis
	_guard.watch(delta, _bearing())
	_aim()
	profile.sample()
	if was_reduced and not reduced:
		_previous_sight = sight_basis
		_guard.match_previous_pose()
		reset_physics_interpolation()
	if reduced:
		return
	var touch := INF
	_terrain_blocked = false
	contact_parts.clear()
	tracked = null
	if _field.partner_on:
		for member in _field.members:
			visible_parts = 0
			var hit := _visible_touch(member.global_position, sight_basis, _confirmed.has(member), true, true, member)
			contact_parts[member] = visible_parts
			if hit < touch:
				tracked = member
				touch = hit
		visible_parts = contact_parts.get(tracked, 0)
	elif is_instance_valid(target):
		touch = _visible_touch(target.global_position, sight_basis, _was_detected, true, true)
		if is_finite(touch):
			tracked = target
	_last_touch = touch
	var inside := touch <= reach + MARGIN
	var limit := reach if inside else 0.0
	var speed := expansion_speed if inside else decay_speed
	_previous_front = front
	front = move_toward(front, limit, speed * delta)
	# A sub-micrometre remainder must not keep DECAYING alive an extra tick.
	if absf(front - limit) <= MARGIN:
		front = limit
	_before_contact = front
	state = _classify(touch, front)
	_confirmed.clear()
	if detected:
		front = reach
		_confirmed[tracked] = true
		for member in contact_parts:
			if contact_parts[member]:
				_confirmed[member] = true
	_update_height()

func _process(_delta: float) -> void:
	# Interpolate the signal even when the decal is absent.
	var extent := front
	var touch := INF
	if is_instance_valid(target):
		var alpha := Engine.get_physics_interpolation_fraction()
		var facing := sight_basis
		if is_physics_interpolated_and_enabled():
			facing = _previous_sight.slerp(facing, alpha)
		touch = _last_touch if _terrain_blocked or _field.partner_on else _visible_touch(target.get_global_transform_interpolated().origin, facing, _was_detected, false)
		if target.is_physics_interpolated_and_enabled():
			# Hold the previous radius until the visible body crosses too.
			# Otherwise the first hint of growth can appear before entry.
			var inside := state == State.ACQUIRING or state == State.DETECTED
			if inside == (touch <= reach + MARGIN):
				# Interpolate the advancing edge, never the instant jump to full red.
				extent = lerpf(_previous_front, _before_contact, alpha)
			else:
				extent = _previous_front
	var next := _classify(touch, extent)
	if _material and cone_visible:
		if _shadow:
			_interpolate_wall()
		_material.set_shader_parameter("front", reach if next == State.DETECTED else extent)
	if next != _displayed:
		_show_state(next)

func _show_state(next: State) -> void:
	_displayed = next
	var seen := next == State.DETECTED
	_arrow.albedo_color = RED if seen else (EMBER if next == State.ACQUIRING else GOLD)
	_alert.visible = show_alert and (seen or next == State.ACQUIRING)
	_alert.text = "!" if seen else "?"
	_alert.modulate = RED if seen else GOLD
	if _material:
		_material.set_shader_parameter("detected", seen)

func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(_cone) and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_V or event.physical_keycode == KEY_V:
			cone_visible = not cone_visible
			get_viewport().set_input_as_handled()
