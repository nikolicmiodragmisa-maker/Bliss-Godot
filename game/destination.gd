extends Node3D

## One visual acknowledgement per accepted order, independent of travel time.
@export var duration := 0.35
var _pulse: Tween

func show_at(point: Vector3, sprint := false) -> void:
	if _pulse:
		_pulse.kill()
	global_position = point
	$SprintPulse.visible = sprint
	scale = Vector3.ONE
	show()
	_pulse = create_tween()
	_pulse.tween_property(self, "scale", Vector3(0.25, 1, 0.25), duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_pulse.tween_callback(hide)
