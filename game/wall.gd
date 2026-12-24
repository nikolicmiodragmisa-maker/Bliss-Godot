extends StaticBody3D
## One editable box. Rendering, walking, sight and formation use the same pose.
@onready var solid: CollisionShape3D = $Collision
@onready var walk_base: CollisionShape3D = $WalkBase/Collision
@onready var masonry: MeshInstance3D = $Masonry
@onready var _height: float = masonry.mesh.size.y
@onready var _enabled := not solid.disabled

func _ready() -> void:
	get_parent().navigation.formation_axis = global_basis.z.normalized()

func overlaps(point: Vector3, radius: float) -> bool:
	return not solid.disabled and _inside_wall(transform.affine_inverse() * point, solid.shape.size, radius)

var wall_on: bool:
	get: return _enabled
	set(value):
		if value and height_m > 0 and _overlaps(position, solid.shape.size):
			get_parent().edit_rejected.emit("Pomeri lika van mesta za zid.")
			return
		_enabled = value
		_apply_wall()

func _apply_wall() -> void:
	solid.disabled = not _enabled or _height == 0.0
	walk_base.disabled = solid.disabled or _height >= walk_base.shape.size.y
	# A physics-frame edit can be followed by a query in this same tick.
	force_update_transform()
	walk_base.get_parent().force_update_transform()
	walk_base.force_update_transform()
	get_parent().navigation.changed()
	visible = not solid.disabled
	get_node("../Sentry").refresh_wall(_height)

var length_m: float:
	get: return solid.shape.size.z
	set(value): _resize_wall(Vector3(width_m, height_m, value), position)
var width_m: float:
	get: return solid.shape.size.x
	set(value): _resize_wall(Vector3(value, height_m, length_m), position)
var height_m: float:
	get: return _height
	set(value): _resize_wall(Vector3(width_m, value, length_m), position)
var wall_x: float:
	get: return position.x
	set(value): _resize_wall(Vector3(width_m, height_m, length_m), Vector3(value, 0, wall_z))
var wall_z: float:
	get: return position.z
	set(value): _resize_wall(Vector3(width_m, height_m, length_m), Vector3(wall_x, 0, value))

var wall_angle: float:
	get: return rotation_degrees.y
	set(value):
		var yaw := deg_to_rad(value)
		if wall_on and _height > 0 and _overlaps(position, solid.shape.size, yaw):
			get_parent().edit_rejected.emit("Zid ne može preko lika.")
			return
		rotation.y = yaw
		get_parent().navigation.formation_axis = global_basis.z.normalized()
		reset_physics_interpolation()
		_apply_wall()

func _overlaps(center: Vector3, size: Vector3, yaw := rotation.y) -> bool:
	var local := Transform3D(Basis(Vector3.UP, yaw), center).inverse()
	for member in get_parent().members:
		if _inside_wall(local * member.position, size, member.footprint_radius):
			return true
	return _inside_wall(local * get_node("../Sentry").position, size, 0.4)

func _inside_wall(point: Vector3, size: Vector3, radius: float) -> bool:
	var distance := point.abs() - size * 0.5
	return Vector2(maxf(0, distance.x), maxf(0, distance.z)).length() < radius - 0.001

func _resize_wall(size: Vector3, center: Vector3) -> void:
	if wall_on and size.y > 0 and _overlaps(center, size):
		get_parent().edit_rejected.emit("Zid ne može preko lika.")
		return
	_height = size.y
	# At zero disable the wall entirely, never create a degenerate box.
	# Keep the actual solid at its visible height. Layer 16 only prevents
	# walking through a low wall under the capsule's rounded base.
	size.y = maxf(_height, 0.05)
	center.y = size.y * 0.5
	position = center
	masonry.mesh.size = size
	solid.shape.size = size
	var base_height: float = walk_base.shape.size.y
	walk_base.shape.size = Vector3(size.x, base_height, size.z)
	walk_base.position.y = base_height * 0.5 - center.y
	reset_physics_interpolation()
	_apply_wall()
