extends Camera3D

## Area in metres that must fit in the camera plane at the default zoom.
@export var frame_size := Vector2(19.2, 10.8)
## Home restores the opening framing around the actor wherever he stopped.
@export var focus: Node3D

@export var zoom_step := 1.2
@export var limit_to_ground := true:
	set(value):
		limit_to_ground = value
		if value and is_node_ready():
			pan(Vector3.ZERO)
@onready var _ground: CollisionShape3D = $"../Ground/Collision"
const MIN_ZOOM := 0.5
const MAX_ZOOM := 2.0

@onready var _home := global_transform
@onready var _eye_level := global_position.y
const MIN_TILT := 15.0
const MAX_TILT := 89.0
var yaw_deg: float:
	get: return rotation_degrees.y
	set(value): orbit(value, tilt_deg)
var tilt_deg: float:
	get: return -rotation_degrees.x
	set(value): orbit(yaw_deg, value)

## Rotate about the playable centre, before the drawer's optical offset.
## Keep the eye high enough for the tallest trial wall at shallow pitches.
func orbit(yaw: float, pitch: float) -> void:
	var centre := global_position - global_basis.z * (global_position.y / global_basis.z.y)
	var angles := Vector3(-deg_to_rad(clampf(pitch, MIN_TILT, MAX_TILT)), deg_to_rad(wrapf(yaw, -180, 180)), 0)
	var facing := Basis.from_euler(angles)
	global_transform = Transform3D(facing, centre + facing.z * (_height_for(facing) / facing.z.y))

func _height_for(facing: Basis) -> float:
	# At maximum zoom-out in a narrow window the bottom rays can otherwise
	# start below the terrain. Back up along the optical axis, without zoom.
	return maxf(_eye_level, 12.0 + near + size * 0.5 * absf(facing.y.y))

func drag_floor(pixels: Vector2) -> void:
	# Ground-plane inverse of the current orthographic projection.
	var metres := size / maxf(1, get_viewport().get_visible_rect().size.y)
	var shift := Vector3(-pixels.x, 0, -pixels.y / global_basis.z.y)
	pan(shift.rotated(Vector3.UP, rotation.y) * metres)

var zoom := 1.0:
	set(value):
		zoom = clampf(value, MIN_ZOOM, MAX_ZOOM)
		if is_node_ready():
			_fit_view()
var right_inset := 0.0:
	set(value):
		right_inset = value
		_fit_view()

func _ready() -> void:
	get_viewport().size_changed.connect(_fit_view)
	_fit_view()

func _fit_view() -> void:
	var pixels := get_viewport().get_visible_rect().size
	if pixels.x > 0.0 and pixels.y > 0.0:
		# KEEP_HEIGHT uses the vertical span. Expand it for narrow windows.
		var width := maxf(1.0, pixels.x - right_inset)
		size = maxf(frame_size.y, frame_size.x * pixels.y / width) / zoom
		h_offset = size * right_inset * 0.5 / pixels.y
		var lift := _height_for(global_basis) - global_position.y
		if absf(lift) > 0.00001:
			global_position += global_basis.z * (lift / global_basis.z.y)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_MIDDLE:
		$Screen.begin_drag(event)
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var anchor := _anchor(event.position)
		var steps: float = event.factor if event.button_index == MOUSE_BUTTON_WHEEL_UP else -event.factor
		zoom *= pow(zoom_step, steps)
		pan(anchor - _anchor(event.position))
	elif event is InputEventKey and event.pressed and event.keycode == KEY_HOME:
		return_home()
	else:
		return
	get_viewport().set_input_as_handled()

func return_home() -> void:
	$Screen.cancel_controls()
	global_transform = _home
	if focus:
		global_position += focus.global_position
	_eye_level = global_position.y
	zoom = 1.0
	pan(Vector3.ZERO)

func pan(offset: Vector3) -> void:
	global_position += offset
	if limit_to_ground:
		# Keep the centre of the playable area on the floor, including zoom
		# levels where the entire trial map is smaller than the viewport.
		var pixel := (get_viewport().get_visible_rect().size - Vector2(right_inset, 0)) * 0.5
		var centre := _anchor(pixel)
		var half: Vector3 = _ground.shape.size * 0.5
		var clamped := centre.clamp(_ground.global_position - half, _ground.global_position + half)
		global_position += Vector3(clamped.x - centre.x, 0, clamped.z - centre.z)

func _anchor(pixel: Vector2) -> Vector3:
	# Parallel rays make the drag offset independent of the surface height.
	return Plane(Vector3.UP).intersects_ray(project_ray_origin(pixel), project_ray_normal(pixel))

## Freeze the ray while the click and the displayed camera still agree.
## Resolve it against the physics world on the next fixed step.
func ray_at(pixel: Vector2, layers: int) -> PhysicsRayQueryParameters3D:
	if not get_viewport().get_visible_rect().has_point(pixel):
		return null
	var origin := project_ray_origin(pixel)
	return PhysicsRayQueryParameters3D.create(origin, origin + project_ray_normal(pixel) * far, layers)

func surface_hit(ray: PhysicsRayQueryParameters3D) -> Dictionary:
	if not ray:
		return {}
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	# The slab's visible vertical face is not a floor.
	if not hit.is_empty() and hit.normal.y <= 0.0:
		return {}
	return hit
