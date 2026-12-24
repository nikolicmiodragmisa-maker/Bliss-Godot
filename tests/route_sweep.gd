extends SceneTree
## Sample a dense set of start/goal pairs near the wall and sweep every leg
## with CharacterBody3D. Times isolate the search from movement and rendering.
var field
var wall
var actor
var panel
var nav
var total := 0
var corrected := 0
var failures := 0
var direct: Array[int] = []
var detours: Array[int] = []

func _initialize() -> void:
	run.call_deferred()

func at(x: float, z: float) -> Vector3:
	var p: Vector3 = wall.to_global(Vector3(x,0,z))
	p.y = 0
	return p

func report(reason: String, where: Array) -> void:
	failures += 1
	if failures <= 10:
		printerr("FAIL ",reason," ",where)

func sample(from: Vector3, target: Vector3) -> void:
	total += 1
	actor.position = from
	var space: PhysicsDirectSpaceState3D = field.get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(target+Vector3.UP,target+Vector3.DOWN,1))
	var goal = field.plan_at(hit)[actor]
	if goal.problem != &"":
		report(goal.problem,[from,target])
		return
	var foot: Vector3 = wall.to_local(goal.point).abs() - panel.solid.shape.size * 0.5
	var gap: float = Vector2(maxf(0,foot.x),maxf(0,foot.z)).length() - actor.footprint_radius
	if gap < -0.001:
		report("Inside wall",[from,target,goal.point,gap])
	if target.distance_to(goal.point) > 0.001:
		corrected += 1
		if gap > nav.clearance + 0.001:
			report("Too far",[from,target,goal.point,gap])
	var start := Time.get_ticks_usec()
	var route = nav.path(actor,goal)
	var cost := Time.get_ticks_usec() - start
	if route == null:
		report("No route",[from,target,goal.point])
		return
	if route.is_empty():
		direct.append(cost)
	else:
		detours.append(cost)
	route.append(goal.point)
	var t: Transform3D = actor.global_transform
	for point in route:
		if t.origin.distance_to(point) > 0.0001 and actor.test_move(t,point-t.origin):
			report("Sweep",[t.origin,point,from,target,goal.point,panel.wall_angle,actor.footprint_radius])
			break
		t.origin = point

func run() -> void:
	field = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(field)
	current_scene = field
	wall = field.get_node("Wall")
	actor = field.actor
	panel = field.get_node("Parameters")
	nav = field.navigation
	for angle in [-48,0,40,55.8,90]:
		actor.position = Vector3.ZERO
		panel.wall_angle = angle
		if absf(panel.wall_angle - angle) > 0.001:
			report("Wall angle", [angle,panel.wall_angle])
		for radius in [0.2,0.4,0.65]:
			actor.position = Vector3.ZERO
			panel.radius_m = radius
			await physics_frame
			await physics_frame
			for side in [-1.0,1.0]:
				for z in range(-9,10):
					for x in [-1.8,-0.6,-0.32,-0.28,0,0.28,0.32,0.6,1.8]:
						sample(at(side*2.7,0.25),at(x,0.25*z))
	direct.sort()
	detours.sort()
	for v in [direct,detours]:
		print("Samples ",v.size()," median/p95 (us) ",v[v.size()/2]," / ",v[int(v.size()*0.95)])
	print("Routes=",total," corrected=",corrected," failures=",failures)
	quit(int(failures > 0))
