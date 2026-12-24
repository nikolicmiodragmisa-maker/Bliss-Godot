extends RefCounted
## One small snapshot per actor and physics pose. Store relative heights
## so a change of floor never changes the shape of the actor.
var eye_offset := 0.06
var crown_offset := 0.12
var scale_y := 1.0
var head := Vector3.ZERO
var chest := 0.0
var hips := 0.0
var _actor: Node3D
var _rig: Skeleton3D
var _head: int
var _chest: int
var _hips: int

func _init(actor: Node3D, rig: Skeleton3D) -> void:
	_actor = actor
	_rig = rig
	_head = rig.find_bone(&"Head")
	_chest = rig.find_bone(&"Chest")
	_hips = rig.find_bone(&"Hips")
	sample()

func sample() -> void:
	var pose := _rig.global_transform
	var feet := _actor.global_position
	head = pose * _rig.get_bone_global_pose(_head).origin - feet
	chest = (pose * _rig.get_bone_global_pose(_chest).origin).y - feet.y
	hips = (pose * _rig.get_bone_global_pose(_hips).origin).y - feet.y

func eye_height() -> float:
	return (head.y + eye_offset) * scale_y

func top_height() -> float:
	return (head.y + crown_offset) * scale_y

func levels() -> Vector3:
	return Vector3(top_height(), chest * scale_y, hips * 0.5 * scale_y)

func head_shift(radius: float) -> Vector3:
	# Keep head motion inside the same footprint used for broad-phase tests.
	return Vector3(head.x, 0, head.z).limit_length(radius)
