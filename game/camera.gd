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

@onready var _home := global_position
var align_diagonal := false:
	set(value):
		align_diagonal = value
		if is_node_ready():
			_fit_view()

## Orthographic ground Z is shortened by the pitch. Measure the diagonal
## from +Z so the projected line runs from top left to bottom right.
func diagonal_angle(span: Vector2) -> float:
	return atan2(span.x * absf(sin(rotation.x)), span.y)

func _frame_angle(pixels: Vector2) -> void:
	var yaw := diagonal_angle(frame_size) - diagonal_angle(pixels) if align_diagonal else 0.0
	var change := yaw - rotation.y
	if absf(change) < 0.000001:
		return
	# Orbit the floor focus. Resizing must never move a solid or a waypoint.
	var arm := global_basis.z * (global_position.y / global_basis.z.y)
	var shift := arm.rotated(Vector3.UP, change) - arm
	global_position += shift
	_home += shift
	rotation.y = yaw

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
		_frame_angle(pixels)
		# KEEP_HEIGHT uses the vertical span. Expand it for narrow windows.
		var width := maxf(1.0, pixels.x - right_inset)
		size = maxf(frame_size.y, frame_size.x * pixels.y / width) / zoom
		h_offset = size * right_inset * 0.5 / pixels.y

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
		pan(_anchor(event.position - event.relative) - _anchor(event.position))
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
	global_position = _home + (focus.global_position if focus else Vector3.ZERO)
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
