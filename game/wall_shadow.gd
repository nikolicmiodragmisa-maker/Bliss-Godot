extends RefCounted
## An upright box seen from outside its footprint. Project onto the
## horizontal slice at the requested height. Positive distances mean open.
var planes := PackedVector3Array()
var rays := PackedVector2Array()
var back := PackedVector3Array()
var top: float
var bottom: float
var _begin := 0.0
var _end := 1.0
var exposed := Vector2.ZERO

func _init(observer: Vector3, wall: CollisionShape3D) -> void:
	var box := wall.shape as BoxShape3D
	var half := absf(wall.global_basis.y.y) * box.size.y * 0.5
	top = wall.global_position.y + half
	bottom = wall.global_position.y - half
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
		for outward: Vector2 in [axis.normalized(), -axis.normalized()]:
			var gap := -center.dot(outward) - axis.length()
			if gap > 0.0:
				planes.append(Vector3(outward.x, outward.y, gap))
			else:
				back.append(Vector3(outward.x, outward.y, gap))
	assert(planes.size() > 2, "The observer must be outside the wall.")
	if planes.size() == 3:
		planes.append(planes[2])
	while back.size() < 4:
		back.append(back[0])

## Along a 3D segment E + t(P - E), only the interval inside the
## vertical slab can block sight. At the last such t the ray must have
## entered the near faces, and at the first t it must not have left.
func slice(eye_y: float, point_y: float) -> bool:
	_begin = 0.0
	_end = 1.0
	if minf(eye_y, point_y) > top or maxf(eye_y, point_y) < bottom:
		return false
	if eye_y != point_y:
		if eye_y > top:
			_begin = (eye_y - top) / (eye_y - point_y)
		elif eye_y < bottom:
			_begin = (bottom - eye_y) / (point_y - eye_y)
		if point_y > top:
			_end = (top - eye_y) / (point_y - eye_y)
		elif point_y < bottom:
			_end = (eye_y - bottom) / (eye_y - point_y)
	return _end > 0.0

func covers(offset: Vector2, margin: float) -> bool:
	var sample := Vector3(offset.x, offset.y, 1.0)
	for i in 4:
		var boundary := planes[i]
		if i == 2:
			sample.z = 1.0 / _end
		if boundary.dot(sample) > margin:
			return false
	if _begin > 0.0:
		sample.z = 1.0 / _begin
		for boundary in back:
			if boundary.dot(sample) > margin:
				return false
	return true

## The ordinary closest point is hidden. For a disk outside the solid,
## the next possible contact is the chord at an exposed silhouette ray.
func exposed_touch(center: Vector2, radius: float, forward: Vector2, edge: Vector2, margin: float, other = null) -> float:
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
			var candidate := along - sqrt(radius * radius - side * side)
			if candidate < nearest and (not other or not other.covers(ray * candidate, margin)):
				nearest = candidate
				exposed = ray * candidate
	if _begin > 0.0 or _end < 1.0:
		# Unlike an infinite shadow a height slice also has transverse
		# edges. The disk may emerge there without crossing either side.
		if _begin > 0.0:
			for plane in back:
				nearest = _crossing(plane, _begin, center, radius, forward, edge, margin, nearest, other)
		if _end < 1.0:
			for i in range(2, 4):
				nearest = _crossing(planes[i], _end, center, radius, forward, edge, margin, nearest, other)
	return nearest

func _crossing(plane: Vector3, t: float, center: Vector2, radius: float,
		forward: Vector2, edge: Vector2, margin: float, best: float, other) -> float:
	var normal := Vector2(plane.x, plane.y)
	var c := plane.z / t
	var distance := normal.dot(center) + c
	if absf(distance) >= radius - margin:
		return best
	var origin := -c * normal
	var u := normal.orthogonal()
	var half := sqrt(radius * radius - distance * distance)
	var lo := center.dot(u) - half
	var hi := center.dot(u) + half
	# Clip this chord against both sides of the angular sector.
	for side: float in [-1.0, 1.0]:
		var inside := forward * edge.y + forward.orthogonal() * side * edge.x
		var slope := inside.dot(u)
		var offset := inside.dot(origin)
		if absf(slope) < 0.000001:
			if offset <= margin:
				return best
		elif slope > 0.0:
			lo = maxf(lo, -offset / slope)
		else:
			hi = minf(hi, -offset / slope)
	if hi - lo <= margin:
		return best
	var point := origin + u * clampf(0.0, lo, hi)
	if point.length_squared() < best * best and (not other or not other.covers(point, margin)):
		exposed = point
		return point.length()
	return best
