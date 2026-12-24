extends RefCounted
## One stationary observer and one upright, opaque box. All coordinates
## are ground-plane offsets from the apex. Positive distances mean open.
var planes := PackedVector3Array()
var rays := PackedVector2Array()

func _init(observer: Vector3, wall: CollisionShape3D) -> void:
	var box := wall.shape as BoxShape3D
	var delta := wall.global_position - observer
	var center := Vector2(delta.x, delta.z)
	var x := wall.global_basis.x * (0.5 * box.size.x)
	var z := wall.global_basis.z * (0.5 * box.size.z)
	var u := Vector2(x.x, x.z)
	var v := Vector2(z.x, z.z)
	# The two extreme corner rays bound the angular shadow.
	var lo := center
	var hi := center
	for corner: Vector2 in [center - u - v, center - u + v, center + u - v, center + u + v]:
		if lo.cross(corner) < 0.0:
			lo = corner
		if hi.cross(corner) > 0.0:
			hi = corner
	lo = lo.normalized()
	hi = hi.normalized()
	rays.append(lo)
	rays.append(hi)
	planes.append(Vector3(lo.y, -lo.x, 0.0))
	planes.append(Vector3(-hi.y, hi.x, 0.0))
	# Stop the shadow at the one or two faces visible from the apex.
	for axis: Vector2 in [u, v]:
		var outward := -signf(center.dot(axis)) * axis.normalized()
		var gap := -center.dot(outward) - axis.length()
		if gap > 0.0:
			planes.append(Vector3(outward.x, outward.y, gap))
	assert(planes.size() > 2, "The observer must be outside the wall.")
	if planes.size() == 3:
		planes.append(planes[2])

func covers(offset: Vector2, margin: float) -> bool:
	var sample := Vector3(offset.x, offset.y, 1.0)
	for boundary in planes:
		if boundary.dot(sample) > margin:
			return false
	return true

## The ordinary closest point is hidden. For a disk outside the solid,
## the next possible contact is the chord at an exposed silhouette ray.
func exposed_touch(center: Vector2, radius: float, forward: Vector2, edge: Vector2, margin: float) -> float:
	var nearest := INF
	for ray in rays:
		var along := ray.dot(center)
		var side := ray.cross(center)
		# Neither an internal tangency nor coincident cone and shadow
		# edges expose any area. Measure the clearance in metres.
		if along <= 0.0 or absf(side) >= radius - margin:
			continue
		var clearance := ray.dot(forward) * edge.y - absf(ray.cross(forward)) * edge.x
		if along * clearance > margin:
			nearest = minf(nearest, along - sqrt(radius * radius - side * side))
	return nearest
