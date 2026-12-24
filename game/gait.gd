extends Node3D
## This node only reads the actor's pose. Movement stays in unit.gd.
## The imported mesh looks along +Z, so the scene turns it around once.

const Unit = preload("res://unit.gd")
@export var stance_seconds := 0.35
const REFERENCE_SPEED := {&"Walk": 1.4, &"Run": 2.56, &"SneakWalk": 1.28}
const SNEAK := {&"Idle": &"SneakIdle", &"Walk": &"SneakWalk",
	&"TurnL": &"SneakTurnL", &"TurnR": &"SneakTurnR"}
@onready var actor: Unit = get_parent()
@onready var player: AnimationPlayer = find_child("AnimationPlayer", true, false)
@onready var rig: Skeleton3D = find_children("*","Skeleton3D",true,false)[0]
@onready var last := actor.global_position
@onready var heading := actor.global_rotation.y
var _feet: Dictionary[int, PackedVector3Array] = {}
var _blend_left := 0.0
var _rest_time := INF

func _ready() -> void:
	_cache_feet()
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for clip in SNEAK.keys() + SNEAK.values() + [&"Run"]:
		player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	player.play(&"Idle")
	player.advance(0.0)

## Store the rigid boot vertices once, in their bone's local space.
## The same bind matrices are used for the visible mesh and picking.
func _cache_feet() -> void:
	for piece: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if not piece.skin or not piece.mesh:
			continue
		var bones := {}
		for slot in piece.skin.get_bind_count():
			var name_on_rig := piece.skin.get_bind_name(slot)
			if name_on_rig in [&"Foot.L", &"Foot.R"]:
				var bone := rig.find_bone(name_on_rig)
				bones[slot] = bone
				_feet.get_or_add(bone, PackedVector3Array())
		for surface in piece.mesh.get_surface_count():
			var data := piece.mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
			var indices: PackedInt32Array = data[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = data[Mesh.ARRAY_WEIGHTS]
			var stride := roundi(float(indices.size()) / points.size())
			for i in points.size():
				var slot := indices[i * stride]
				if weights[i * stride] == 1.0 and bones.has(slot):
					_feet[bones[slot]].append(piece.skin.get_bind_pose(slot) * points[i])

## Blending knee rotations can lengthen the leg between authored poses.
## Only lift the visible mesh enough to prevent penetration on flat ground.
func _ground_blend() -> float:
	var lowest := 0.0
	for bone in _feet:
		var pose := rig.get_bone_global_pose(bone)
		var up := pose.basis.transposed().y
		for point in _feet[bone]:
			lowest = minf(lowest, pose.origin.y + up.dot(point))
	return -lowest

## Ease in and out of a stationary posture change. During travel, elapsed
## stride time must instead stay proportional to actual displacement.
func _pose_delta(delta: float) -> float:
	if _rest_time >= stance_seconds:
		return delta
	var before := smoothstep(0.0, stance_seconds, _rest_time)
	_rest_time += delta
	var after := smoothstep(0.0, stance_seconds, _rest_time)
	return (after - before) * stance_seconds + maxf(0.0, _rest_time - stance_seconds)

func _physics_process(delta: float) -> void:
	var distance := actor.global_position.distance_to(last)
	# Tiny contact corrections against the wall do not count as steps.
	var speed := 0.0 if actor.blocked and distance <= actor.safe_margin else distance / delta
	var spin := angle_difference(heading, actor.global_rotation.y) / delta
	last = actor.global_position
	heading = actor.global_rotation.y

	var old := player.current_animation
	var next := &"Idle"
	var rate := 1.0
	if speed > 0.005:
		# The two thresholds keep small speed fluctuations from switching gait.
		var running := not actor.sneaking and speed >= (1.63 if old == &"Run" else 1.85)
		next = &"Run" if running else &"Walk"
	elif absf(spin) > 0.45:
		next = &"TurnL" if spin > 0.0 else &"TurnR"
		rate = clampf(absf(spin) / 3.0, 0.72, 1.65)

	if actor.sneaking:
		next = SNEAK[next]
	if next in REFERENCE_SPEED:
		rate = speed / (REFERENCE_SPEED[next] * scale.z)
	if old != next:
		# All stride loops start at right heel contact. Keep the planted side.
		var phase := player.current_animation_position / player.current_animation_length
		var blend := 0.11 if next in [&"Idle", &"SneakIdle"] else 0.095
		_rest_time = INF
		if old.begins_with("Sneak") != actor.sneaking:
			blend = 0.24
			if old in [&"Idle", &"SneakIdle"] and next in [&"Idle", &"SneakIdle"]:
				blend = stance_seconds
				_rest_time = 0.0
		elif old == &"Idle":
			# Let the raised hand settle while the order starts. Use clip
			# time so a fast pivot releases the gesture before the stride.
			blend = 0.20
		_blend_left = maxf(_blend_left, blend)
		player.play(next, blend)
		if old in REFERENCE_SPEED and next in REFERENCE_SPEED:
			player.seek(phase * player.current_animation_length, true)
	player.speed_scale = rate
	var step := _pose_delta(delta)
	player.advance(step)
	position.y = _ground_blend() * scale.y if _blend_left > 0.0 else 0.0
	_blend_left = maxf(0.0, _blend_left - step * minf(rate, 1.0))
	actor.profile.sample()
