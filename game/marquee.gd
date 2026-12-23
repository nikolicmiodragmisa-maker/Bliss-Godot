extends RefCounted
## A drag selects the projected triangles of a model, including a posed
## skeleton and equipment. No screen readback or per-frame mesh scan.
## The roster owns these caches. Rebuild them when replacing a costume.
var _models := {}
var _surfaces := {}

func register(actor: Node3D, pieces: Array) -> void:
	var shapes := []
	for piece: MeshInstance3D in pieces:
		if not piece.mesh: continue
		var mesh := piece.mesh
		if not _surfaces.has(mesh):
			var surfaces := []
			for index in mesh.get_surface_count():
				var data := mesh.surface_get_arrays(index)
				var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
				var faces: PackedInt32Array
				if data[Mesh.ARRAY_INDEX] != null:
					faces = data[Mesh.ARRAY_INDEX]
				else:
					faces = PackedInt32Array(range(points.size()))
				surfaces.append([points,faces,data[Mesh.ARRAY_BONES],data[Mesh.ARRAY_WEIGHTS]])
			_surfaces[mesh] = surfaces
		var rig := piece.get_node_or_null(piece.skeleton) as Skeleton3D
		var binds := []
		if rig and piece.skin:
			for i in piece.skin.get_bind_count():
				var key := piece.skin.get_bind_name(i)
				var b := rig.find_bone(key) if key else piece.skin.get_bind_bone(i)
				binds.append([b,piece.skin.get_bind_pose(i)])
		shapes.append([piece,rig,binds,_surfaces[mesh]])
	_models[actor] = shapes

# Separating axis of a triangle edge against a screen-aligned rectangle.
# All coordinates are relative to the rectangle centre.
static func _outside(a: Vector2, b: Vector2, c: Vector2, half: Vector2) -> bool:
	var axis := (b-a).orthogonal()
	var limit := axis.abs().dot(half)
	var edge := axis.dot(a)
	var far := axis.dot(c)
	return minf(edge,far)>limit or maxf(edge,far)<-limit

static func _touches(a: Vector2, b: Vector2, c: Vector2, half: Vector2) -> bool:
	if minf(a.x,minf(b.x,c.x))>half.x or maxf(a.x,maxf(b.x,c.x))< -half.x: return false
	if minf(a.y,minf(b.y,c.y))>half.y or maxf(a.y,maxf(b.y,c.y))< -half.y: return false
	return not (_outside(a,b,c,half) or _outside(b,c,a,half) or _outside(c,a,b,half))

static func _surface(view: Camera3D, center: Vector2, half: Vector2, surface: Array,
		model: Transform3D, joints: Array[Transform3D]) -> bool:
	var vertices: PackedVector3Array = surface[0]
	var faces: PackedInt32Array = surface[1]
	var indices: PackedInt32Array
	var weights: PackedFloat32Array
	var stride := 0
	if not joints.is_empty() and surface[2] != null:
		indices = surface[2]
		weights = surface[3]
		stride = roundi(float(indices.size())/vertices.size())
	var pixels := PackedVector2Array()
	pixels.resize(vertices.size())
	for i in vertices.size():
		var pos := vertices[i]
		if stride:
			var skin := Vector3.ZERO
			for k in range(i*stride,(i+1)*stride):
				if weights[k]>0:
					skin += (joints[indices[k]]*pos)*weights[k]
			pos = skin
		var point := view.unproject_position(model*pos)-center
		if absf(point.x)<=half.x and absf(point.y)<=half.y:
			return true
		pixels[i] = point
	for i in range(0,faces.size(),3):
		if _touches(pixels[faces[i]],pixels[faces[i+1]],pixels[faces[i+2]],half):
			return true
	return false

func touches(actor: Node3D, view: Camera3D, box: Rect2) -> bool:
	for shape in _models[actor]:
		var piece: MeshInstance3D = shape[0]
		if not piece.is_visible_in_tree() or not (piece.layers & view.cull_mask):
			continue
		var rig: Skeleton3D = shape[1]
		var model := piece.get_global_transform_interpolated()
		var joints: Array[Transform3D] = []
		if not shape[2].is_empty():
			model = rig.get_global_transform_interpolated()
			for bind in shape[2]:
				joints.append(rig.get_bone_global_pose(bind[0])*bind[1])
		else:
			# Only rigid bounds are conservative. A moving sword can leave
			# its bind-pose box entirely.
			var bounds := piece.get_aabb()
			var screen := Rect2(view.unproject_position(model*bounds.position),Vector2.ZERO)
			for i in range(1,8):
				screen = screen.expand(view.unproject_position(model*bounds.get_endpoint(i)))
			if not screen.intersects(box,true): continue
			if box.encloses(screen): return true
		for surface in shape[3]:
			if _surface(view,box.get_center(),box.size*0.5,surface,model,joints):
				return true
	return false
