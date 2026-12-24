extends RefCounted
## A turn in place is a pair of steps. The trailing foot stays planted
## until the leading foot lands. Angles are relative to the post's home
## direction. Only the visual turns, so the observation point never drifts.
var stride_deg := 45.0
var pair_seconds := 0.44
var fast_rate_deg := 175.0
var turn_threshold_deg := 180.0 / 7.0

var yaw := 0.0
var _start := 0.0
var _turn := 0.0
var _phase := 1.0
var _seconds := pair_seconds
var _rig: Skeleton3D
var _hips: int
var _left: Vector3i
var _right: Vector3i

func _init(rig: Skeleton3D) -> void:
	_rig = rig
	_hips = rig.find_bone("Hips")
	_left = _leg(".L")
	_right = _leg(".R")

func _leg(side: String) -> Vector3i:
	return Vector3i(_rig.find_bone("Thigh"+side), _rig.find_bone("Shin"+side),
		_rig.find_bone("Foot"+side))

func stepping() -> bool:
	return _phase < 1.0

func advance(goal: float, delta: float, returning: bool) -> void:
	var stride := deg_to_rad(stride_deg)
	if not stepping():
		var gap := angle_difference(yaw, goal)
		if absf(gap) < (0.0001 if returning else deg_to_rad(turn_threshold_deg)):
			return
		_start = yaw
		_turn = clampf(gap, -stride, stride)
		# When the gaze gets more than one stride ahead, catch up with
		# quicker steps. Commit to that tempo until both soles are down.
		_seconds = pair_seconds
		if not returning and absf(gap)>stride:
			_seconds = maxf(stride/deg_to_rad(fast_rate_deg), pair_seconds*stride/absf(gap))
		_phase = 0.0
	_phase = minf(_phase + delta / _seconds, 1.0)
	yaw = wrapf(_start + _turn * smoothstep(0.0,1.0,_phase), -PI, PI)
	if not stepping():
		return
	var first := _left if _turn>0.0 else _right
	var second := _right if _turn>0.0 else _left
	# Small weight shift onto whichever leg currently bears the load.
	var weight := sin(TAU*_phase)
	var amount := sqrt(absf(_turn)/stride)
	var shift := Vector3(-signf(_turn)*weight*.018, -weight*weight*.025, 0) * amount
	var root := _rig.get_bone_parent(_hips)
	var local := _rig.get_bone_global_pose(root).basis.inverse() * shift
	_rig.set_bone_pose_position(_hips, _rig.get_bone_pose_position(_hips)+local)
	_plant(first, minf(_phase*2.,1.), amount, shift)
	_plant(second, maxf(_phase*2.-1.,0.), amount, shift)

## Solve the two-link leg against the authored ankle in the support frame.
## A planted sole keeps its complete world orientation, including its toes.
func _plant(leg: Vector3i, u: float, amount: float, shift: Vector3) -> void:
	var thigh := _rig.get_bone_global_pose(leg.x)
	var shin := _rig.get_bone_global_pose(leg.y)
	var foot := _rig.get_bone_global_pose(leg.z)
	var upper := shin.origin - thigh.origin
	var lower := foot.origin - shin.origin
	var angle := _start + _turn*smoothstep(0.0,1.0,u) - yaw
	var rotation := Basis(Vector3.UP, angle)
	var ankle := rotation * (foot.origin - shift)
	ankle.y += .065 * amount * pow(sin(PI*u),2)
	var line := ankle - thigh.origin
	var axis := line.normalized()
	var distance := minf(line.length(), upper.length()+lower.length()-.000001)
	var along := (upper.length_squared()-lower.length_squared()+distance*distance)/(2*distance)
	# Derive the knee direction from the current pose, preserving the bend
	# of this rig instead of assuming an axis in each bone's local space.
	var bend := upper.slide((upper+lower).normalized()).rotated(Vector3.UP,angle*.5)
	var out := sqrt(maxf(0.,upper.length_squared()-along*along))
	var knee := thigh.origin + axis*along + bend.slide(axis).normalized()*out
	_orient(leg.x, Basis(Quaternion(upper.normalized(),(knee-thigh.origin).normalized())) * thigh.basis)
	_orient(leg.y, Basis(Quaternion(lower.normalized(),(ankle-knee).normalized())) * shin.basis)
	_orient(leg.z, rotation*foot.basis)

func _orient(joint: int, basis: Basis) -> void:
	var parent := _rig.get_bone_global_pose(_rig.get_bone_parent(joint))
	_rig.set_bone_pose_rotation(joint, (parent.basis.inverse() * basis).get_rotation_quaternion())
