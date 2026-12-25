extends StaticBody3D
## A raised part of the test field. The terrain is a real physics body.
## A separate movement-only lip prevents crossing it before climbing exists.
@onready var actor = $"../Unit"
@onready var observer = $"../Sentry"
@onready var collider: CollisionShape3D = $Collision
@onready var stone: MeshInstance3D = $Rock
@onready var lip: StaticBody3D = $Lip
signal terrain_changed

func height_at(x: float) -> float:
	return height if (x > edge if right_high else x < edge) else 0.0

var height := 0.0:
	set(value):
		if value > 0 and not safe_edge(edge, actor.footprint_radius):
			return
		height = value
		_rebuild()
var right_high := false:
	set(value):
		right_high = value
		if height > 0:
			_rebuild()
var edge := 7.0:
	set(value):
		if height > 0 and not safe_edge(value, actor.footprint_radius):
			return
		edge = value
		if height > 0:
			_rebuild()

func safe_edge(x: float, radius: float) -> bool:
	for member in get_parent().members:
		var r: float = radius if member == actor else member.footprint_radius
		if absf(member.position.x - x) < r + 0.02:
			get_parent().edit_rejected.emit("Pomeri lika dalje od ivice.")
			return false
	return true

func _rebuild() -> void:
	var side := 1.0 if right_high else -1.0
	var active := height > 0
	collider.disabled = not active
	$Lip/Collision.disabled = not active
	stone.visible = active
	if active:
		var dims := Vector3(absf(side * 32.0 - edge), height, 64.0)
		stone.mesh.size = dims
		collider.shape.size = dims
		stone.position = Vector3((edge + side * 32.0) * 0.5, height * 0.5, 0)
		collider.position = stone.position
		lip.position = Vector3(edge, height * 0.5, 0)
		$Lip/Collision.shape.size.y = height + 3
		stone.material_override.set_shader_parameter("edge_x", edge)
	collider.force_update_transform()
	lip.force_update_transform()
	get_parent().navigation.changed()
	for member in get_parent().members:
		var y := height if side * (member.position.x - edge) > 0 else 0.0
		if not is_equal_approx(member.position.y, y):
			if member.active_order:
				member._fail(&"surface")
			$"../Destination".hide()
			member.position.y = y
			member.get_node("Kain").last = member.global_position
			member.reset_physics_interpolation()
	observer.position.y = height if side * (observer.position.x - edge) > 0 else 0.0
	observer.set_shelf(height, edge, side)
	observer.reset_physics_interpolation()
	reset_physics_interpolation()
	terrain_changed.emit()
