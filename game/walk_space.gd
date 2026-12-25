extends RefCounted
## Flat walking surfaces in the current field. Keep the clicked support and its
## shape separate from the point in space, e.g. a deck above a path.
const FLOOR := 1
const SOLID := 4
const WALK_BARRIER := 16
const LEVEL_EPS := 0.002
const Route = preload("res://walk_route.gd")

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
var _solids: Array = []
var _passages: Array = []
var _routes := {}
var formation_axis := Vector3.BACK
var diagonal_group := false
var snap := true
var detour := true:
	set(value):
		detour = value
		changed()
var clearance := 0.015:
	set(value):
		clearance = value
		changed()

func configure(solids: Array, passages: Array = []) -> void:
	_solids = solids
	_passages = passages
	changed()

func _route(unit) -> Route:
	var radius: float = unit.footprint_radius
	if not _routes.has(radius):
		var route := Route.new(_solids, radius + clearance)
		for passage in _passages:
			route.corners.append_array(passage.approach_points(radius + clearance))
		_routes[radius] = route
	return _routes[radius]

func routes_enabled() -> bool:
	return detour and not _solids.is_empty()

func path(unit, goal: Goal) -> Variant:
	return _route(unit).path(unit, goal, self)

func changed() -> void:
	_routes.clear()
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

func _available(unit, goal: Goal, plan: Dictionary) -> StringName:
	var problem := check(unit, goal)
	if problem != &"":
		return problem
	for other in plan:
		if plan[other].problem == &"" and goal.point.distance_to(plan[other].point) + 0.00001 < unit.footprint_radius + other.footprint_radius:
			return &"occupied"
	# A full partition can leave a valid floor point on an unreachable
	# island. Test each snap candidate before choosing the closest one.
	if routes_enabled() and not settling():
		for passage in _passages:
			if passage.span_map and passage.visible and path(unit, goal) == null:
				return &"blocked"
	return &""

func _floor_limit(unit, hit: Dictionary, wanted: Vector3) -> Vector3:
	var floor_body: CollisionObject3D = hit.collider
	var owner := floor_body.shape_find_owner(hit.shape)
	var box := floor_body.shape_owner_get_owner(owner) as CollisionShape3D
	if box and box.shape is BoxShape3D:
		var half: Vector3 = box.shape.size * 0.5
		var pad: float = unit.footprint_radius + clearance
		var edge := half - Vector3(pad, 0, pad) / box.global_basis.get_scale().abs()
		var p := box.to_global(box.to_local(wanted).clamp(-edge, edge))
		return Vector3(p.x, wanted.y, p.z)
	return wanted

func _nearest(unit, goal: Goal, hit: Dictionary, plan: Dictionary) -> void:
	var wanted := goal.point
	var points := _route(unit).nearby(wanted)
	points.append(Route.flat(_floor_limit(unit, hit, wanted)))
	var best := INF
	var travel := INF
	var chosen := wanted
	for point in points:
		var candidate := Vector3(point.x, wanted.y, point.y)
		var distance := candidate.distance_squared_to(wanted)
		var from_unit := candidate.distance_squared_to(unit.global_position)
		if distance > best + 0.00001 or (absf(distance - best) <= 0.00001 and from_unit >= travel):
			continue
		goal.point = candidate
		if _available(unit, goal, plan) == &"":
			best = distance
			travel = from_unit
			chosen = candidate
	goal.point = chosen
	if best < INF:
		goal.problem = &""

func _layout(hit: Dictionary, party: Array, step: Vector3, correct: bool) -> Dictionary:
	# Move the whole formation inward at the boundary before resolving
	# individual contacts. A far-away obstacle is never an edge fallback.
	var centre: Vector3 = hit.position
	if correct and party.size() > 1:
		for i in party.size():
			var p := centre + step * (i - (party.size() - 1) * 0.5)
			centre += _floor_limit(party[i], hit, p) - p
	var plan := {}
	for i in party.size():
		var unit = party[i]
		var goal := Goal.new(centre + step * (i - (party.size() - 1) * 0.5), hit)
		goal.problem = _available(unit, goal, plan)
		if correct and goal.problem in [&"occupied", &"edge", &"surface"]:
			_nearest(unit, goal, hit, plan)
		plan[unit] = goal
	return plan

## A stable party order keeps the same slots when selection order changes.
## Equal scores prefer the original layout. Never score by observer visibility.
func arrange(hit: Dictionary, party: Array, spacing: float) -> Dictionary:
	var best := {}
	var most := -1
	var routed := not _solids.is_empty()
	var first := formation_axis if routed and diagonal_group else Vector3.BACK
	var axes := [first]
	if rotate_group and party.size() > 1:
		if routed:
			for angle in [PI / 2, PI / 4, -PI / 4]:
				axes.append(first.rotated(Vector3.UP, angle))
		else:
			axes.append_array([Vector3.RIGHT, Vector3(1,0,1).normalized(), Vector3(-1,0,1).normalized()])
	if routed and snap and (party.size() == 1 or hit.has("face")):
		# Keep both slots along the clicked face instead of deliberately
		# putting one member behind the wall to obtain a centred pair.
		best = _layout(hit, party, first * spacing, true)
		if party.size() == 1 or best.values().all(func(g): return g.problem == &""):
			return best
	var cost := INF
	for attempt in (2 if routed and snap else 1):
		for axis: Vector3 in axes:
			var plan := _layout(hit, party, axis * spacing, attempt == 1)
			var valid := 0
			var shift := 0.0
			for i in party.size():
				var goal: Goal = plan[party[i]]
				if goal.problem == &"":
					valid += 1
					var offset := axis * ((i - (party.size() - 1) * 0.5) * spacing)
					shift += goal.point.distance_squared_to(hit.position + offset)
			if valid > most or (valid == most and shift < cost - 0.00001):
				best = plan
				most = valid
				cost = shift
			if valid == party.size() and attempt == 0:
				return plan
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
