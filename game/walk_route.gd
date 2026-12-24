extends RefCounted
## Local visibility graph for the small flat trial. The outlines supply
## candidates only. Every landing and capsule sweep uses the physics space.
var outlines: Array[PackedVector2Array] = []
var corners := PackedVector2Array()
var turns: Array[PackedVector2Array] = []
var padding: float

static func flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)

func _init(solids: Array, pad: float) -> void:
	padding = pad
	for shape: CollisionShape3D in solids:
		if shape.disabled:
			continue
		var points := PackedVector2Array()
		if shape.shape is BoxShape3D:
			var half: Vector3 = shape.shape.size * 0.5
			for x in [-half.x, half.x]:
				for z in [-half.z, half.z]:
					points.append(flat(shape.to_global(Vector3(x, 0, z))))
		elif shape.shape is ConvexPolygonShape3D:
			for p in shape.shape.points:
				points.append(flat(shape.to_global(p)))
		else:
			continue
		var hull := Geometry2D.convex_hull(points)
		if hull.size() < 4:
			continue
		hull.resize(hull.size() - 1)
		outlines.append(hull)
		# Mitered support lines keep a swept disk clear between bends.
		var bends := PackedVector2Array()
		for loop in Geometry2D.offset_polygon(hull, padding, Geometry2D.JOIN_MITER):
			bends.append_array(loop)
		turns.append(bends)
		corners.append_array(bends)

func nearby(p: Vector3) -> PackedVector2Array:
	var wanted := flat(p)
	var points := PackedVector2Array()
	for k in outlines.size():
		var hull := outlines[k]
		# For a rectangular wall this gives the perpendicular foot on each
		# face and the radial projection on a rounded corner, even on a tilt.
		var inside := Geometry2D.is_point_in_polygon(wanted, hull)
		var clockwise := Geometry2D.is_polygon_clockwise(hull)
		var near := inside
		var start := points.size()
		for i in hull.size():
			var a := hull[i - 1]
			var b := hull[i]
			var foot := Geometry2D.get_closest_point_to_segment(wanted, a, b)
			if foot.distance_squared_to(wanted) <= padding * padding:
				near = true
			var normal := (b - a).normalized().orthogonal()
			if clockwise:
				normal = -normal
			points.append(foot + normal * padding)
			if not inside and (foot == a or foot == b) and foot != wanted:
				points.append(foot + foot.direction_to(wanted) * padding)
		if near:
			points.append_array(turns[k])
		else:
			points.resize(start)
	return points

func _clear(space: PhysicsDirectSpaceState3D, query: PhysicsShapeQueryParameters3D,
		offset: Vector3, a: Vector3, b: Vector3) -> bool:
	query.transform = Transform3D(Basis.IDENTITY, a + offset)
	query.motion = b - a
	var fraction := space.cast_motion(query)
	return fraction.size() == 2 and fraction[0] >= 1.0

## Return null on failure. Empty list means a direct leg.
func path(unit, goal, navigation) -> Variant:
	var a: Vector3 = unit.global_position
	var b: Vector3 = goal.point
	b.y = a.y
	if a.distance_squared_to(b) < 0.0000000001:
		return PackedVector3Array()
	var space: PhysicsDirectSpaceState3D = unit.get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = unit.body.shape
	query.collision_mask = navigation.SOLID | navigation.WALK_BARRIER
	var offset: Vector3 = unit.body.position
	if _clear(space, query, offset, a, b):
		return PackedVector3Array()

	var graph := AStar3D.new()
	graph.add_point(0, a)
	graph.add_point(1, b)
	var probe = navigation.Goal.new(a, {})
	probe.surface_id = goal.surface_id
	probe.shape = goal.shape
	for corner in corners:
		var p := Vector3(corner.x, a.y, corner.y)
		probe.point = p
		if navigation.check(unit, probe) != &"":
			continue
		var id := graph.get_point_count()
		graph.add_point(id, p)
		for previous in id:
			if _clear(space, query, offset, graph.get_point_position(previous), p):
				graph.connect_points(previous, id)
	var route := graph.get_point_path(0, 1)
	if route.is_empty():
		return null
	return route.slice(1, route.size() - 1)
