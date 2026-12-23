extends CharacterBody3D

signal order_ended(id: int, reason: StringName)

# In metres. The engine discarded motions up to this length in the C02 probe.
const ARRIVAL_EPSILON := 0.00001

## Metres per second. This is a control value for the flat-ground trials.
@export var speed := 2.56
@export_range(0.1, 1.0, 0.05) var sneak_speed_ratio := 0.5
## Time to halve the facing error. The 64 Hz rear-order control moves on tick 9.
@export_range(0.001, 1.0, 0.001) var turn_half_life := 0.125

var active_order := 0
## Stance survives Stop, new orders, and changes of selection.
var sneaking := false
var destination := Vector3.ZERO
## Physical footprint, independent of selection art and animation.
@onready var footprint_radius: float = $Collision.shape.radius
var _sequence := 0
# Pending moves form a contiguous sequence after active_order. Only a full
# replacement or Stop can cancel them, so positions alone describe the FIFO.
var _queue := PackedVector3Array()
var _head := 0
var _origin := Vector3.ZERO
var _travelled := 0.0
var _heading := 0.0
var _turning := false

func set_selected(active: bool) -> void:
	$Selection.visible = active

func pending_count() -> int:
	return _queue.size() - _head

## Read-only view of the current leg followed by pending legs.
func waypoint_at(index: int) -> Vector3:
	return destination if index == 0 else _queue[_head + index - 1]

func move_to(point: Vector3, append := false) -> void:
	_sequence += 1
	if append and active_order:
		_queue.append(point)
		return
	var previous := active_order
	_begin(_sequence, point)
	_cancel(previous, &"replaced")

func _begin(id: int, point: Vector3) -> void:
	active_order = id
	destination = point
	_origin = global_position
	_travelled = 0.0
	var direction := destination - _origin
	direction.y = 0
	_turning = direction.length() > ARRIVAL_EPSILON
	if _turning:
		_heading = atan2(-direction.x, -direction.z)

func stop() -> void:
	var previous := active_order
	active_order = 0
	_turning = false
	_cancel(previous, &"stopped")

func _cancel(previous: int, reason: StringName) -> void:
	if not previous:
		return
	# Freeze the cancelled ID range before listeners can submit new orders.
	var last := previous + pending_count()
	_queue.clear()
	_head = 0
	for id in range(previous, last + 1):
		order_ended.emit(id, reason)

func _arrive(id: int) -> void:
	if not id or id != active_order:
		return
	active_order = 0
	if pending_count():
		var next := _queue[_head]
		_head += 1
		# Copy the tail only after consuming at least as many orders as remain.
		if _head >= pending_count():
			_queue = _queue.slice(_head)
			_head = 0
		_begin(id + 1, next)
	order_ended.emit(id, &"arrived")

func _turn(delta: float) -> float:
	var error := angle_difference(global_rotation.y, _heading)
	if delta > 0.0:
		error *= pow(0.5, delta / turn_half_life)
		if is_zero_approx(error):
			error = 0
			_turning = false
		global_rotation.y = _heading - error
	# Only the forward component can carry us along the current leg.
	return maxf(0.0, cos(error))

func _physics_process(delta: float) -> void:
	if not active_order:
		if _turning:
			_turn(delta)
		return

	# One time budget and one turn per tick. Orders issued by an arrival
	# listener start on the next tick, even if the listener keeps adding them.
	var last_order := _sequence
	var stride_speed := speed * sneak_speed_ratio if sneaking else speed
	var time_left := delta
	var turn_time := delta
	while active_order and active_order <= last_order:
		var target := Vector3(destination.x, _origin.y, destination.z)
		var length := _origin.distance_to(target)
		if length <= ARRIVAL_EPSILON:
			_arrive(active_order)
			continue
		if time_left <= 0.0:
			return
		var pace := stride_speed * _turn(turn_time) if _turning else stride_speed
		turn_time = 0.0
		if pace <= 0.0:
			return
		# Measure from the original segment so rounding never accumulates per step.
		_travelled += pace * time_left
		var proposed := _origin.move_toward(target, _travelled)
		if move_and_collide(proposed - global_position):
			# Never bank time spent pushing against an obstacle.
			_origin = global_position
			_travelled = 0.0
			return
		if global_position.distance_to(target) > ARRIVAL_EPSILON:
			return
		time_left = maxf(0.0, (_travelled - length) / pace)
		_arrive(active_order)
