extends Node3D
## The watch owns aiming and steps. The sensor supplies a visible bearing
## or ZERO. Invisible targets never steer the pose, even while it relaxes.
const Pivot = preload("res://pivot.gd")
@export var head_limit_deg := 84.0
@export var aim_deg_per_sec := 165.0
@export var last_look := 0.48
@export var scan_rate := 1.0
const WEIGHTS := [.12, .22, .26, .40]

@onready var _rig: Skeleton3D = find_children("*", "Skeleton3D", true, false)[0]
@onready var _head := _rig.find_bone(&"Head")
@onready var _hips := _rig.find_bone(&"Hips")
@onready var _forward := _rig.get_bone_global_rest(_head).basis.inverse() * Vector3.BACK
@onready var _chain := [_rig.find_bone("Spine"), _rig.find_bone("Chest"), _rig.find_bone("Neck"), _head]
@onready var _player: AnimationPlayer = $AnimationPlayer
@onready var pivot := Pivot.new(_rig)
@onready var _home := rotation.y

var _heading := 0.0
var _linger := 0.0
var _previous: Array[Quaternion] = []
var _current: Array[Quaternion] = []
var _last_pelvis: Vector3
var _pelvis: Vector3
var _blend_remaining := 0.0
var _pending_scan := 0.0

func _ready() -> void:
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for clip in [&"Idle", &"Focus"]:
		_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_player.play(&"Idle")
	_player.advance(0.0)
	for i in _rig.get_bone_count():
		_current.append(_rig.get_bone_pose_rotation(i))
	_previous = _current.duplicate()
	_pelvis = _rig.get_bone_pose_position(_hips)
	_last_pelvis = _pelvis

func gaze() -> Vector3:
	return _rig.global_basis * (_rig.get_bone_global_pose(_head).basis * _forward)

func steady_idle() -> bool:
	return _player.is_playing() and _player.current_animation == &"Idle" and _blend_remaining <= 0.0

func defer_scan(delta: float) -> void:
	# Integrate the authored clip clock even when no bones are sampled.
	_pending_scan += delta * scan_rate

func match_previous_pose() -> void:
	_previous.assign(_current)
	_last_pelvis = _pelvis

## Called once by the observer after resolving orders and before sensing.
## Idle is the free scan. Focus raises the arms and wings for turning.
func watch(delta: float, bearing: Vector3) -> void:
	if not _player.is_playing():
		return
	var tracking := bearing != Vector3.ZERO
	if tracking:
		_linger = last_look
		if _player.current_animation == &"Idle":
			_player.play(&"Focus", .30)
	else:
		_linger = maxf(0.,_linger-delta)
	# Finish the crossfade even when the free scan is paused.
	var elapsed := delta * scan_rate if _player.current_animation == &"Idle" else delta
	if elapsed == 0.0 and _blend_remaining > 0.0:
		elapsed = minf(delta, _blend_remaining)
	_player.advance(elapsed + _pending_scan)
	_pending_scan = 0.0
	_blend_remaining = maxf(0, _blend_remaining - elapsed)
	if _player.current_animation == &"Idle":
		var face := _rig.get_bone_global_pose(_head).basis * _forward
		_heading = atan2(face.x,face.z)
	else:
		var returning := not tracking and _linger == 0.
		var aim := atan2(-bearing.x,-bearing.z) if tracking else (0.0 if returning else _heading)
		pivot.advance(aim if tracking or returning else pivot.yaw, delta, returning)
		rotation.y = _home + pivot.yaw
		# Solve in the torso's frame. At the angle wrap, keep the face on
		# the same side as the stepping body rather than twisting through it.
		var relative := angle_difference(pivot.yaw, _heading)
		var goal := angle_difference(pivot.yaw, aim)
		var limit := deg_to_rad(head_limit_deg)
		var turn := clampf(move_toward(relative,goal,deg_to_rad(aim_deg_per_sec)*delta),-limit,limit)
		_heading = pivot.yaw + turn
		_look(turn)
		if returning and not pivot.stepping() and absf(pivot.yaw)<.0001 and absf(turn)<.0001:
			_player.play(&"Idle", .30)
			_blend_remaining = .30
	var spare := _previous
	_previous = _current
	_current = spare
	_last_pelvis = _pelvis
	_pelvis = _rig.get_bone_pose_position(_hips)
	for i in _rig.get_bone_count():
		_current[i] = _rig.get_bone_pose_rotation(i).normalized()

## Distribute the missing yaw through the entire upper body, including
## during the crossfade away from an already turned scanning pose.
func _look(yaw: float) -> void:
	var face := _rig.get_bone_global_pose(_head).basis * _forward
	var correction := angle_difference(atan2(face.x,face.z),yaw)
	for i in _chain.size():
		var joint: int = _chain[i]
		var parent := _rig.get_bone_global_pose(_rig.get_bone_parent(joint))
		var axis := (parent.basis.inverse()*Vector3.UP).normalized()
		var add := Quaternion(axis,correction*WEIGHTS[i])
		_rig.set_bone_pose_rotation(joint, add * _rig.get_bone_pose_rotation(joint))

## Godot interpolates the cone and body nodes. Give the skin the matching
## fraction. Only the pelvis translates. Writing entire bone transforms
## back on every frame would feed rounding errors into unkeyed scales.
func _process(_delta: float) -> void:
	if is_physics_interpolated_and_enabled():
		var alpha := Engine.get_physics_interpolation_fraction()
		_rig.set_bone_pose_position(_hips,_last_pelvis.lerp(_pelvis,alpha))
		for i in _rig.get_bone_count():
			_rig.set_bone_pose_rotation(i,_previous[i].slerp(_current[i],alpha))
