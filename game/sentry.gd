extends Node3D
## Flat-ground sight. Sensor-local -Z follows the gaze. The radial front belongs to
## the observer, so a brief exit retains exactly the distance not yet lost.
const Unit = preload("res://unit.gd")
const WallShadow = preload("res://wall_shadow.gd")
const Field = preload("res://field.gd")
const GuardPose = preload("res://idle.gd")
const MARGIN := Unit.ARRIVAL_EPSILON
const GOLD := Color("ffc465")
const EMBER := Color("ff9556")
const RED := Color("ff5047")
enum State { IDLE, ACQUIRING, DETECTED, DECAYING }

@export var target: Unit
@export var wall: CollisionShape3D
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

## Both shader and sensor use this exact boundary.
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
var _local_sight := Basis.IDENTITY
var _previous_sight := Basis.IDENTITY
## World-space bearing. The optional decal only receives a copy of this pose.
var sight_basis: Basis:
	get:
		return global_basis * _local_sight

var _displayed := -1
@onready var _field := get_parent() as Field
@onready var _guard := $Guard as GuardPose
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
	_sync_sector()
	_show_state(State.IDLE)

func refresh_wall() -> void:
	_shadow = WallShadow.new(global_position, wall) if wall and not wall.disabled else null
	if _material:
		if _shadow:
			_material.set_shader_parameter("wall_planes", _shadow.planes)
		_material.set_shader_parameter("has_wall", _shadow != null)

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
	_material.set_shader_parameter("near_reach", near_reach)
	_material.set_shader_parameter("edge", _edge)
	_material.set_shader_parameter("margin", MARGIN)

## Smallest sector radius that touches the circular footprint, in metres.
## Infinity means no amount of radial growth could reach it at this bearing.
func first_touch(point: Vector3, radius: float) -> float:
	return _touch(point, radius, sight_basis)

func _touch(point: Vector3, radius: float, facing: Basis) -> float:
	var p := facing.inverse() * (point - global_position)
	var offset := Vector2(absf(p.x), -p.z)
	var distance := offset.length()
	if distance <= radius + MARGIN:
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
	if not _shadow:
		return touch
	var delta := point - global_position
	var center := Vector2(delta.x, delta.z)
	var forward := Vector2(-facing.z.x, -facing.z.z)
	var ray := center.normalized()
	if outside > 0.0:
		ray = forward * _edge.x + Vector2(facing.x.x, facing.x.z) * (signf(p.x) * _edge.y)
	if not _shadow.covers(ray * touch, MARGIN):
		return touch
	return _shadow.exposed_touch(center, radius, forward, _edge, MARGIN)

func contains(point: Vector3) -> bool:
	return first_touch(point, 0.0) <= reach + MARGIN

## Crouching in the stripes breaks suspicion, but cannot hide a confirmed
## target. Leaving the finite sector always ends this exception.
func _visible_touch(point: Vector3, facing: Basis, confirmed: bool) -> float:
	if not sensing:
		return INF
	var touch := _touch(point, target.footprint_radius, facing)
	return INF if not confirmed and target.sneaking and touch > near_reach + MARGIN else touch

func _bearing() -> Vector3:
	if not track_target or not is_instance_valid(target) or state not in [State.ACQUIRING, State.DETECTED]:
		return Vector3.ZERO
	# Reject a lost target BEFORE steering, so someone behind the guard
	# cannot pull the field of view around to reveal their own position.
	if _visible_touch(target.global_position, sight_basis, detected) > reach + MARGIN:
		return Vector3.ZERO
	var local := global_basis.inverse() * (target.global_position - global_position)
	local.y = 0.0
	return local if local.length_squared() > MARGIN * MARGIN else -_local_sight.z

func _classify(touch: float, extent: float) -> State:
	if touch > reach + MARGIN:
		return State.DECAYING if extent > 0.0 else State.IDLE
	return State.DETECTED if extent + MARGIN >= touch else State.ACQUIRING

## A visible cone, a possible contact or a returning pose always gets a
## full update. The radius test precedes the camera test even off screen.
func _distant_idle() -> bool:
	if not _field or not _field.reduce_distant_idle or _field.idle_interval <= 1:
		return false
	if state != State.IDLE or _displayed != State.IDLE or not is_instance_valid(target):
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
	var radius := maxf(4.0, reach + 0.1 if cone_visible else 0.0)
	var rect := get_viewport().get_visible_rect()
	var span := rect.size.y if view.keep_aspect == Camera3D.KEEP_HEIGHT else rect.size.x
	return not rect.grow(radius * span / view.size).has_point(view.unproject_position(global_position))

func _physics_process(delta: float) -> void:
	var was_reduced := reduced
	reduced = _distant_idle()
	if was_reduced != reduced:
		_guard.set_process(not reduced)
		set_process(not reduced)
	# Stagger samples among siblings. Only the idle scan may accumulate time.
	if reduced and (Engine.get_physics_frames() + get_index()) % _field.idle_interval != 0:
		_guard.defer_scan(delta)
		return
	_was_detected = detected
	_previous_sight = sight_basis
	_guard.watch(delta, _bearing())
	_aim()
	if was_reduced and not reduced:
		_previous_sight = sight_basis
		_guard.match_previous_pose()
		reset_physics_interpolation()
	if reduced:
		return
	var touch := INF
	if is_instance_valid(target):
		touch = _visible_touch(target.global_position, sight_basis, _was_detected)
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
	if detected:
		front = reach

func _process(_delta: float) -> void:
	# Interpolate the signal even when the decal is absent.
	var extent := front
	var touch := INF
	if is_instance_valid(target):
		var alpha := Engine.get_physics_interpolation_fraction()
		var facing := sight_basis
		if is_physics_interpolated_and_enabled():
			facing = _previous_sight.slerp(facing, alpha)
		touch = _visible_touch(target.get_global_transform_interpolated().origin, facing, _was_detected)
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
	if _material:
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
