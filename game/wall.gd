extends StaticBody3D
## One pose and one edit for both jambs. A closed wall is a single solid.
signal layout_changed

@onready var solid: CollisionShape3D = $Collision
@onready var walk_base: CollisionShape3D = $WalkBase/Collision
@onready var masonry: MeshInstance3D = $Masonry
@onready var second: CollisionShape3D = $Second
@onready var second_base: CollisionShape3D = $WalkBase/Second
@onready var second_mesh: MeshInstance3D = $SecondMasonry
@onready var _size: Vector3 = masonry.mesh.size
@onready var _enabled := not solid.disabled
var _open := false
var _gap := 1.4
var _span := false

func _ready() -> void:
	# The mesh, body and walking-only skirt must not share mutable sizes.
	second.shape = solid.shape.duplicate()
	second_base.shape = walk_base.shape.duplicate()
	second_mesh.mesh = masonry.mesh.duplicate()
	for piece: MeshInstance3D in [masonry, second_mesh]:
		piece.material_override = masonry.mesh.material.duplicate()
	get_parent().navigation.formation_axis = global_basis.z.normalized()

var wall_on: bool:
	get: return _enabled
	set(value): _edit(_size, position, rotation.y, value)
var length_m: float:
	get: return _size.z
	set(value): _edit(Vector3(width_m, height_m, value))
var width_m: float:
	get: return _size.x
	set(value): _edit(Vector3(value, height_m, length_m))
var height_m: float:
	get: return _size.y
	set(value): _edit(Vector3(width_m, value, length_m))
var wall_x: float:
	get: return position.x
	set(value): _edit(_size, Vector3(value, 0, wall_z))
var wall_z: float:
	get: return position.z
	set(value): _edit(_size, Vector3(wall_x, 0, value))
var wall_angle: float:
	get: return rotation_degrees.y
	set(value): _edit(_size, position, deg_to_rad(value))
var passage_open: bool:
	get: return _open
	set(value): _edit(_size, position, rotation.y, _enabled, value)
var passage_width: float:
	get: return _gap
	set(value):
		if not _open:
			_gap = value
			return
		_edit(_size, position, rotation.y, _enabled, true, value)
var span_map: bool:
	get: return _span
	set(value): _edit(_size, position, rotation.y, _enabled, _open, _gap, value)

func extents_at(p: Vector3) -> Vector2:
	if span_map:
		return Vector2(-_edge(p, -basis.z), _edge(p, basis.z))
	return Vector2(-length_m * 0.5, length_m * 0.5)

func place(point: Vector3) -> void:
	var size := _size
	if size.y <= 0:
		size.y = 2.8
	_edit(size, point, rotation.y, true)

func toggle_passage() -> void:
	if not visible:
		get_parent().edit_rejected.emit("Zid je isključen.")
		return
	passage_open = not _open

func overlaps(point: Vector3, radius: float) -> bool:
	var local := transform.affine_inverse() * point
	for part: CollisionShape3D in [solid, second]:
		if not part.disabled and _inside(local - part.position, part.shape.size, radius):
			return true
	return false

func _inside(p: Vector3, size: Vector3, radius: float) -> bool:
	var distance := p.abs() - size * 0.5
	return Vector2(maxf(0, distance.x), maxf(0, distance.z)).length() < radius - 0.001

func _occupied(pose: Transform3D, size: Vector3, offset: float) -> bool:
	var local := (pose.translated_local(Vector3(0,0,offset))).affine_inverse()
	for member in get_parent().members:
		if _inside(local * member.position, size, member.footprint_radius):
			return true
	return _inside(local * get_node("../Sentry").position, size, 0.4)

# Extend just beyond the two boundaries of the box floor in this direction.
func _edge(p: Vector3, direction: Vector3) -> float:
	var floor_shape: CollisionShape3D = $"../Ground/Collision"
	var half: Vector3 = floor_shape.shape.size * 0.5
	var local := floor_shape.to_local(get_parent().to_global(p))
	var axis: Vector3 = floor_shape.global_basis.inverse() * (get_parent().global_basis * direction)
	var extent := INF
	for i in [0,2]:
		if absf(axis[i]) > 0.00001:
			extent = minf(extent, (signf(axis[i]) * half[i] - local[i]) / axis[i])
	return extent + 0.05

func _edit(size: Vector3, center := position, yaw := rotation.y, enabled := _enabled,
		opened := _open, gap := _gap, span := _span) -> void:
	var active := enabled and size.y > 0
	center.y = get_parent().ground_height(center.x) + maxf(size.y, 0.05) * 0.5
	var pose := Transform3D(Basis(Vector3.UP, yaw), center)
	var lo := -_edge(center, -pose.basis.z) if span else -size.z * 0.5
	var hi := _edge(center, pose.basis.z) if span else size.z * 0.5
	var segments := [Vector2(lo,hi)]
	if opened:
		if minf(-lo, hi) < gap * 0.5 + 0.049:
			get_parent().edit_rejected.emit("Povećaj dužinu zida.")
			return
		segments = [Vector2(lo, -gap * 0.5), Vector2(gap * 0.5, hi)]
	# Validate the complete change before moving or disabling either body.
	if active:
		for segment: Vector2 in segments:
			var dims := Vector3(size.x, size.y, segment.y - segment.x)
			if _occupied(pose, dims, (segment.x + segment.y) * 0.5):
				get_parent().edit_rejected.emit("Zid ne može preko lika.")
				return
	_size = size
	_open = opened
	_gap = gap
	_span = span
	_enabled = enabled
	transform = pose
	visible = active
	_set_part(solid, walk_base, masonry, segments[0], active)
	_set_part(second, second_base, second_mesh, segments[-1], active and opened)
	reset_physics_interpolation()
	force_update_transform()
	$WalkBase.force_update_transform()
	get_parent().navigation.formation_axis = global_basis.z.normalized()
	get_parent().navigation.changed()
	get_node("../Sentry").refresh_wall(size.y)
	layout_changed.emit()

func _set_part(body: CollisionShape3D, skirt: CollisionShape3D, art: MeshInstance3D,
		segment: Vector2, active: bool) -> void:
	var size := Vector3(width_m, maxf(height_m, 0.05), segment.y - segment.x)
	body.position = Vector3(0,0,(segment.x + segment.y) * 0.5)
	body.shape.size = size
	body.disabled = not active
	art.position = body.position
	art.mesh.size = size
	art.visible = active
	art.material_override.set_shader_parameter("courses", maxf(1.0, roundf(size.z * 1.2)))
	var base_height: float = skirt.shape.size.y
	skirt.shape.size = Vector3(size.x, base_height, size.z)
	skirt.position = body.position + Vector3.UP * ((base_height - maxf(height_m,0.05)) * 0.5)
	skirt.disabled = not active or height_m >= base_height
	body.force_update_transform()
	skirt.force_update_transform()

# Centreline entries keep a narrow but passable throat connected even when
# both padded corner candidates would be inside the opposite jamb.
func approach_points(pad: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	if visible and _open:
		for sign_x: float in [-1.0, 1.0]:
			var p := to_global(Vector3(sign_x * (width_m * 0.5 + pad), 0, 0))
			points.append(Vector2(p.x, p.z))
	return points
