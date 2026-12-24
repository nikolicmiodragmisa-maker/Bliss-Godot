extends RefCounted
## Flat walking surfaces in the current field. Keep the clicked support and its
## shape separate from the point in space, e.g. a deck above a path.
const FLOOR := 1
const SOLID := 4
const WALK_BARRIER := 16
const LEVEL_EPS := 0.002

class Goal:
	var point: Vector3
	var surface_id: int
	var shape: int
	var problem: StringName

	func _init(p: Vector3, hit: Dictionary) -> void:
		point = p
		surface_id = hit.get("collider_id", 0)
		shape = hit.get("shape", -1)

	func same_surface(other: Goal) -> bool:
		return surface_id != 0 and surface_id == other.surface_id and shape == other.shape

var revision := 0
var _edited_frame := -1
var rotate_group := true
var _query := PhysicsShapeQueryParameters3D.new()

func changed() -> void:
	revision += 1
	_edited_frame = Engine.get_physics_frames()

func settling() -> bool:
	# Newly enabled shapes can join the physics space one tick after a
	# live edit. Don't cache a false "unsupported" or use an outdated path.
	return _edited_frame == Engine.get_physics_frames()

func _below(space: PhysicsDirectSpaceState3D, p: Vector3) -> Dictionary:
	var dy := Vector3.UP * 0.02
	var ray := PhysicsRayQueryParameters3D.create(p + dy, p - dy, FLOOR)
	var hit := space.intersect_ray(ray)
	if hit.is_empty() or hit.normal.y < 0.9999 or absf(hit.position.y - p.y) > LEVEL_EPS:
		return {}
	return hit

func support(unit) -> Goal:
	var p: Vector3 = unit.global_position
	return Goal.new(p, _below(unit.get_world_3d().direct_space_state, p))

func _fits(hit: Dictionary, p: Vector3, radius: float) -> bool:
	# Both walkable surfaces in this trial are boxes. Check the whole disk
	# in surface coordinates, including map borders and rotated platforms.
	var floor_body: CollisionObject3D = hit.collider
	var owner := floor_body.shape_find_owner(hit.shape)
	var node := floor_body.shape_owner_get_owner(owner) as CollisionShape3D
	return fits_box(node, p, radius)

func fits_box(node: CollisionShape3D, p: Vector3, radius: float) -> bool:
	if not node or not node.shape is BoxShape3D:
		return false
	var local := node.to_local(p).abs()
	var half: Vector3 = node.shape.size * 0.5
	var scale := node.global_basis.get_scale().abs()
	return (half.x - local.x) * scale.x >= radius and (half.z - local.z) * scale.z >= radius

func check(unit, goal: Goal) -> StringName:
	if not unit.can_walk:
		return &"immobile"
	if absf(unit.global_position.y - goal.point.y) > LEVEL_EPS:
		return &"level"
	if unit.support and unit.support.surface_id != 0 and unit.support.surface_id != goal.surface_id:
		return &"surface"
	var space: PhysicsDirectSpaceState3D = unit.get_world_3d().direct_space_state
	var hit := _below(space, goal.point)
	if not goal.same_surface(Goal.new(goal.point, hit)):
		return &"surface"
	if not _fits(hit, goal.point, unit.footprint_radius):
		return &"edge"
	# Test the actual capsule against physical solids and walking-only limits.
	_query.shape = unit.body.shape
	_query.transform = Transform3D(Basis.IDENTITY, goal.point + unit.body.position)
	_query.collision_mask = SOLID | WALK_BARRIER
	if not space.intersect_shape(_query, 1).is_empty():
		return &"occupied"
	return &""

## A stable party order keeps the same slots when selection order changes.
## Equal scores prefer the original layout. Never score by observer visibility.
func arrange(hit: Dictionary, party: Array, spacing: float) -> Dictionary:
	var best := {}
	var most := -1
	var axes := [Vector3.BACK]
	if rotate_group and party.size() > 1:
		axes.append_array([Vector3.RIGHT, Vector3(1,0,1).normalized(), Vector3(-1,0,1).normalized()])
	for axis: Vector3 in axes:
		var plan := {}
		var valid := 0
		for i in party.size():
			var unit = party[i]
			var offset := axis * ((i - (party.size() - 1) * 0.5) * spacing)
			var goal := Goal.new(hit.position + offset, hit)
			goal.problem = check(unit, goal)
			if goal.problem == &"":
				for other in plan:
					if plan[other].problem == &"" and goal.point.distance_to(plan[other].point) + 0.00001 < unit.footprint_radius + other.footprint_radius:
						goal.problem = &"occupied"
						break
			if goal.problem == &"":
				valid += 1
			plan[unit] = goal
		if valid > most:
			best = plan
			most = valid
		if valid == party.size():
			break
	return best

static func reason(code: StringName) -> String:
	match code:
		&"level": return "Drugi nivo"
		&"surface": return "Nema podloge"
		&"edge": return "Uz ivicu"
		&"immobile": return "Hod isključen"
		&"occupied": return "Nema mesta"
		&"blocked": return "Prepreka"
	return ""
