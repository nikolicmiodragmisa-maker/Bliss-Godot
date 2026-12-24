extends Node3D
## A small set of convex solids. Mesh triangles define both the physics
## hull and the half-spaces of the projection. Rebuild only on edits.
const BUDGET := 48
@onready var field = get_parent()
@onready var observer = $"../Sentry"
var _shapes: Array[StaticBody3D] = []
var _centres := [Vector3(11.8, 0, -0.60), Vector3(8.25, 0, -3.5)]
var _heights := [2.6, 2.0]
var _widths := [0.46, 1.22]
var _active := [false, false]
var _surfaces: Array[PackedVector3Array] = []

var column_on: bool:
	get: return _active[0]
	set(value): _edit(0, value, _centres[0], column_height, column_radius)
var column_x: float:
	get: return _centres[0].x
	set(value): _edit(0, column_on, Vector3(value, 0, column_z), column_height, column_radius)
var column_z: float:
	get: return _centres[0].z
	set(value): _edit(0, column_on, Vector3(column_x, 0, value), column_height, column_radius)
var column_height: float:
	get: return _heights[0]
	set(value): _edit(0, column_on, _centres[0], value, column_radius)
var column_radius: float:
	get: return _widths[0]
	set(value): _edit(0, column_on, _centres[0], column_height, value)
var rock_on: bool:
	get: return _active[1]
	set(value): _edit(1, value, _centres[1], rock_height, rock_radius)
var rock_x: float:
	get: return _centres[1].x
	set(value): _edit(1, rock_on, Vector3(value, 0, rock_z), rock_height, rock_radius)
var rock_z: float:
	get: return _centres[1].z
	set(value): _edit(1, rock_on, Vector3(rock_x, 0, value), rock_height, rock_radius)
var rock_height: float:
	get: return _heights[1]
	set(value): _edit(1, rock_on, _centres[1], value, rock_radius)
var rock_radius: float:
	get: return _widths[1]
	set(value): _edit(1, rock_on, _centres[1], rock_height, value)

func _ready() -> void:
	var column := CylinderMesh.new()
	column.radial_segments = 16
	column.rings = 0
	column.height = 1.0
	column.top_radius = 1
	column.bottom_radius = 1
	var points := column.get_faces()
	for i in points.size():
		points[i].y += 0.5
	_surfaces.append(points)
	_surfaces.append(_boulder())
	for k in 2:
		var node := StaticBody3D.new()
		node.name = ["Column", "Boulder"][k]
		node.collision_layer = 12
		node.collision_mask = 0
		var solid := CollisionShape3D.new()
		solid.name = "Solid"
		var convex := ConvexPolygonShape3D.new()
		convex.points = _surfaces[k]
		convex.margin = 0.001
		solid.shape = convex
		solid.disabled = true
		node.add_child(solid)
		var art := MeshInstance3D.new()
		art.name = "Stone"
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.roughness = 0.95
		art.material_override = material
		node.add_child(art)
		node.hide()
		add_child(node)
		_shapes.append(node)

# Asymmetric, sloping top. Bottom vertices slightly staggered to keep
# supporting triangles unambiguous, below grade at every corner.
func _boulder() -> PackedVector3Array:
	var v := PackedVector3Array([Vector3(-0.94,-0.05,-0.25),Vector3(-0.36,-0.02,-0.91),
		Vector3(0.58,-0.06,-0.71),Vector3(0.94,-0.04,0.27),Vector3(0.02,-0.03,0.98),
		Vector3(-0.74,-0.07,0.61),Vector3(-0.60,0.49,-0.5),Vector3(0.42,0.65,-0.60),
		Vector3(0.55,0.79,0.22),Vector3(-0.27,1.0,0.32),Vector3(-0.72,0.52,0.53),
		Vector3(0.14,0.47,0.81)])
	var out := PackedVector3Array()
	for i in v.size():
		for j in range(i+1, v.size()):
			for k in range(j+1, v.size()):
				var plane := Plane(v[i],v[j],v[k])
				if plane.is_point_over(Vector3(0, 0.3, 0)):
					plane = -plane
				var face := true
				for p in v:
					if plane.distance_to(p) > 0.00001:
						face = false
						break
				if face:
					out.append_array(PackedVector3Array([v[i],v[j],v[k]]))
	return out

func overlaps(point: Vector3, radius: float) -> bool:
	for i in 2:
		if _active[i] and _near(_centres[i], point, _widths[i] + radius):
			return true
	return false

func _near(a: Vector3, b: Vector3, distance: float) -> bool:
	return Vector2(a.x - b.x, a.z - b.z).length() < distance

func _edit(k: int, enabled: bool, centre: Vector3, height: float, width: float) -> void:
	if enabled:
		if _near(centre, observer.position, width + 0.4):
			$"../Parameters".notice("Prepreka je preblizu Razielu.")
			return
		for unit in field.members:
			if _near(centre, unit.position, width + unit.footprint_radius):
				$"../Parameters".notice("Pomeri lika dalje od prepreke.")
				return
	_active[k] = enabled
	_centres[k] = centre
	_heights[k] = height
	_widths[k] = width
	var node := _shapes[k]
	node.visible = enabled
	node.get_node("Solid").disabled = not enabled
	if enabled:
		node.position = centre
		node.reset_physics_interpolation()
		var points := _surfaces[k].duplicate()
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var planes := PackedVector4Array()
		var inside := Vector3(0, height * 0.3, 0)
		for j in range(0, points.size(), 3):
			for n in 3:
				points[j+n] *= Vector3(width, height, width)
			var face := Plane(points[j], points[j+1], points[j+2])
			if face.is_point_over(inside):
				face = -face
			var normal := face.normal
			var coeff := Vector4(normal.x, normal.y, normal.z, face.d + normal.dot(centre))
			var unique := true
			for other in planes:
				if coeff.distance_squared_to(other) < 0.000001:
					unique = false
					break
			if unique:
				planes.append(coeff)
			var colour := Color("93816c") if k == 0 else Color("798997").lightened(0.035 * ((j / 3) % 4))
			for n in 3:
				st.set_color(colour)
				st.set_normal(normal)
				st.add_vertex(points[j+n])
		node.get_node("Stone").mesh = st.commit()
		node.get_node("Solid").shape.points = points
		node.set_meta("planes", planes)
	node.force_update_transform()
	field.navigation.changed()
	_upload()

func _upload() -> void:
	if not observer._material:
		return
	var all := PackedVector4Array()
	for i in 2:
		var planes := PackedVector4Array()
		if _active[i]:
			planes = _shapes[i].get_meta("planes")
		observer._material.set_shader_parameter(["column_faces", "rock_faces"][i], planes.size())
		all.append_array(planes)
	assert(all.size() <= BUDGET)
	all.resize(BUDGET)
	observer._material.set_shader_parameter("faces", all)
