extends CharacterBody3D

const SightBody = preload("res://sight_body.gd")
const WalkSpace = preload("res://walk_space.gd")
const Footprint = preload("res://footprint.gd")
var ring_color := Footprint.MINT
var ring_width := 1.8
var show_footprint := false
@onready var model: Node3D = $Kain
@onready var profile := SightBody.new(self, $Kain.rig)

signal movement_changed
signal order_ended(id: int, reason: StringName)

# In metres. The engine discarded motions up to this length in the C02 probe.
const ARRIVAL_EPSILON := 0.00001

class Waypoint:
	var goal: WalkSpace.Goal
	var sprint := false

	func _init(target: WalkSpace.Goal) -> void:
		goal = target

## Metres per second. This is a control value for the flat-ground trials.
@export var speed := 2.56:
	set(value):
		speed = value
		movement_changed.emit()
@export_range(0.1, 1.0, 0.05) var sneak_speed_ratio := 0.5:
	set(value):
		sneak_speed_ratio = value
		movement_changed.emit()
@export_range(1.0, 2.0, 0.05) var sprint_speed_ratio := 1.5:
	set(value):
		sprint_speed_ratio = value
		movement_changed.emit()
## Time to halve the facing error. The 64 Hz rear-order control moves on tick 9.
@export_range(0.001, 1.0, 0.001) var turn_half_life := 0.125:
	set(value):
		turn_half_life = value
		movement_changed.emit()

var active_order := 0
var holding := false
var blocked := false
var navigation := WalkSpace.new()
var support: WalkSpace.Goal
var goal: WalkSpace.Goal
var failure: StringName
var can_walk := true:
	set(value):
		can_walk = value
		_checked = -1
var _checked := -1
var _corners := PackedVector3Array()
var _auto_path := false
var _corner := 0
var _leg_end: Vector3
## Sprint belongs to one order. Crouching cancels the active sprint.
var sprinting := false
var sneaking := false:
	set(value):
		sneaking = value
		if value:
			sprinting = false
		if is_node_ready():
			_fit_body()
var destination := Vector3.ZERO
## Physical footprint, independent of selection art and animation.
@onready var body: CollisionShape3D = $Collision
@onready var standing_height: float = body.shape.height
var low_ratio := 0.65
var footprint_radius: float:
	get: return body.shape.radius

func resize_body(radius: float, height: float, ratio: float) -> void:
	standing_height = height
	low_ratio = ratio
	body.shape.radius = radius
	_fit_body()
	refresh_ring()

func _ready() -> void:
	refresh_ring()

func refresh_ring() -> void:
	$Selection.paint(footprint_radius, ring_color, ring_width, 0.22 if show_footprint else 0.0)

func _fit_body() -> void:
	var height := standing_height * (low_ratio if sneaking else 1.0)
	body.shape.height = maxf(height, 2.0 * footprint_radius)
	body.position.y = body.shape.height * 0.5
	_checked = -1

var _sequence := 0
var _queue: Array[Waypoint] = []
var _head := 0
var _origin := Vector3.ZERO
var _travelled := 0.0
var _heading := 0.0
var _turning := false

func set_selected(active: bool) -> void:
	$Selection.visible = active

func pending_count() -> int:
	return _queue.size() - _head

## Read-only view of the current order followed by pending orders.
func waypoint_at(index: int) -> Vector3:
	return destination if index == 0 else _queue[_head + index - 1].goal.point

func move_to(point: Vector3, append := false) -> int:
	# Compatibility for scripted orders on the current walking surface.
	var origin := navigation.support(self)
	var target := WalkSpace.Goal.new(point, {})
	target.surface_id = origin.surface_id
	target.shape = origin.shape
	return move_on(target, append)

func move_on(target: WalkSpace.Goal, append := false) -> int:
	holding = false
	_sequence += 1
	var id := _sequence
	if append and active_order:
		_queue.append(Waypoint.new(target))
		return id
	var previous := active_order
	_begin(id, target, false)
	_cancel(previous, &"replaced")
	return id

## A second click upgrades the original order without a second flag,
## a new turn or a change of stance before the queued leg starts.
func sprint_last_order(id: int) -> bool:
	if not active_order or id != _sequence:
		return false
	if pending_count():
		_queue.back().sprint = true
	else:
		sprinting = true
		_checked = -1
	return true

func _begin(id: int, target: WalkSpace.Goal, sprint: bool) -> void:
	active_order = id
	goal = target
	blocked = false
	failure = &""
	_checked = -1
	sprinting = sprint
	destination = goal.point
	replace_path(id, PackedVector3Array())

## Only internal corners, never Shift orders or a second destination.
func replace_path(id: int, corners: PackedVector3Array) -> bool:
	if not id or active_order != id:
		return false
	for p in corners:
		if not p.is_finite() or absf(p.y - global_position.y) > WalkSpace.LEVEL_EPS:
			return false
	_corners = corners.duplicate()
	_auto_path = false
	_corner = 0
	_start_leg()
	return true

func _start_leg() -> void:
	_leg_end = _corners[_corner] if _corner < _corners.size() else destination
	_origin = global_position
	_travelled = 0.0
	var direction := _leg_end - _origin
	direction.y = 0
	_turning = direction.length() > ARRIVAL_EPSILON
	if _turning:
		_heading = atan2(-direction.x, -direction.z)

func stop() -> void:
	holding = false
	blocked = false
	failure = &""
	_end(&"stopped")

func _fail(reason: StringName) -> void:
	blocked = true
	failure = reason
	_end(reason)

func _end(reason: StringName) -> void:
	var previous := active_order
	active_order = 0
	sprinting = false
	_turning = false
	_corners.clear()
	_cancel(previous, reason)

func _cancel(previous: int, reason: StringName) -> void:
	if not previous:
		return
	# Freeze the cancelled ID range before listeners can submit new orders.
	var last := previous + pending_count()
	_queue.clear()
	_head = 0
	for id in range(previous, last + 1):
		order_ended.emit(id, reason if id == previous or reason in [&"stopped", &"replaced"] else &"cancelled")

func _arrive(id: int) -> void:
	if not id or id != active_order:
		return
	if _corner < _corners.size():
		_corner += 1
		_start_leg()
		return
	support = goal
	active_order = 0
	sprinting = false
	if pending_count():
		var next := _queue[_head]
		_head += 1
		# Copy the tail only after consuming at least as many orders as remain.
		if _head >= pending_count():
			_queue = _queue.slice(_head)
			_head = 0
		_begin(id + 1, next.goal, next.sprint)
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
	if _checked != navigation.revision and navigation.settling():
		return
	if not active_order:
		if _checked != navigation.revision:
			support = navigation.support(self)
			_checked = navigation.revision
		if _turning:
			_turn(delta)
		return

	# One time budget and one turn per tick. Orders issued by an arrival
	# listener start on the next tick, even if the listener keeps adding them.
	var last_order := _sequence
	var time_left := delta
	var turn_time := delta
	while active_order and active_order <= last_order:
		if _checked != navigation.revision:
			# An arrival listener can change the map between two Shift legs.
			if navigation.settling():
				return
			support = navigation.support(self)
			# Validate a sprint with the standing capsule. A refused order
			# must not reveal a crouched unit, even on a queued double click.
			var rising := sprinting and sneaking
			if rising:
				sneaking = false
			var problem := navigation.check(self, goal)
			if problem == &"" and not support.same_surface(goal):
				problem = &"surface"
			if problem == &"" and navigation.routes_enabled():
				var route = navigation.path(self, goal)
				if route == null:
					problem = &"blocked"
				else:
					replace_path(active_order, route)
					_auto_path = true
			elif _auto_path:
				replace_path(active_order, PackedVector3Array())
			if problem != &"":
				if rising:
					sneaking = true
				_fail(problem)
				return
			_checked = navigation.revision
		# Only after confirming the same level, remove ray rounding noise.
		var target := Vector3(_leg_end.x, _origin.y, _leg_end.z)
		var length := _origin.distance_to(target)
		if length <= ARRIVAL_EPSILON:
			_arrive(active_order)
			continue
		if time_left <= 0.0:
			return
		var pace := speed
		if sneaking:
			pace *= sneak_speed_ratio
		elif sprinting:
			pace *= sprint_speed_ratio
		if _turning:
			pace *= _turn(turn_time)
		turn_time = 0.0
		if pace <= 0.0:
			return
		# Measure from the original segment so rounding never accumulates per step.
		_travelled += pace * time_left
		var proposed := _origin.move_toward(target, _travelled)
		if move_and_collide(proposed - global_position):
			_fail(&"blocked")
			return
		if global_position.distance_to(target) > ARRIVAL_EPSILON:
			return
		time_left = maxf(0.0, (_travelled - length) / pace)
		_arrive(active_order)
