extends Node3D
## Left click and drag hit the posed model. Right click targets only the floor.
const Marquee = preload("res://marquee.gd")
const Unit = preload("res://unit.gd")
const Camera = preload("res://camera.gd")
const FLOOR := 1
@export var double_click_ms := 350
@export var double_click_pixels := 18.0
@export var double_click_metres := 0.75
@export var allow_sprint := true
## One policy shared by all observers in this field. Physics still checks
## the player and the camera on every tick, including during a sprint.
@export var reduce_distant_idle := true
@export_range(1, 30) var idle_interval := 6
@export_range(0, 12, 0.1) var wake_margin := 2.0

@onready var actor: Unit = $Unit
@onready var view: Camera = $View
@onready var box: Panel = $Marquee
var _pick := Marquee.new()
var _selected := false
var _dragging := false
var _start: Vector2
var _requests: Array[Callable] = []
var _last_move := 0
var _last_time := 0
var _last_pixel: Vector2
var _last_append := false

func _ready() -> void:
	_pick.register(actor, $Unit/Kain.find_children("*", "MeshInstance3D", true, false))
	_select(true)
	get_window().focus_exited.connect(_cancel_drag)

func _select(active: bool) -> void:
	_last_move = 0
	_selected = active
	actor.set_selected(active)
	$Pennants.visible = active

func _cancel_drag() -> void:
	# Clear the click pair in input order, including moves still waiting
	# for the next physics tick when the window loses focus.
	_requests.append(_break_pair)
	_dragging = false
	box.hide()

func _break_pair() -> void:
	_last_move = 0

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and _dragging:
		var rect := Rect2(_start, event.position - _start).abs()
		box.position = rect.position
		box.size = rect.size
		box.visible = rect.size.length() >= 4.0
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_start = event.position
			_dragging = true
		elif _dragging:
			_cancel_drag()
			var rect := Rect2(_start, event.position - _start).abs()
			if rect.size.length() < 4.0:
				rect = Rect2(event.position, Vector2.ZERO).grow(2.0)
			# Sample the pose on release, before a turn can move the silhouette.
			var hit := _pick.touches(actor, view, rect)
			if hit or not event.shift_pressed:
				_requests.append(_select.bind(hit))
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		var ray := view.ray_at(event.position, FLOOR)
		if ray:
			# Timestamp at input, even when both clicks land before one physics step.
			_requests.append(_move.bind(ray, event.shift_pressed, event.position, Time.get_ticks_msec()))
	elif event is InputEventKey and event.pressed and not event.echo:
		# Dispatch in the same order as clicks, including on non-Latin layouts.
		if event.keycode == KEY_S or event.physical_keycode == KEY_S:
			_requests.append(_stop)
		elif event.keycode == KEY_SPACE or event.physical_keycode == KEY_SPACE:
			_requests.append(_toggle_sneak)
		else:
			return
	else:
		return
	get_viewport().set_input_as_handled()

func _physics_process(_delta: float) -> void:
	# A click, a shift-click and Stop can all arrive before the next fixed step.
	for request in _requests:
		request.call()
	_requests.clear()

func _move(ray: PhysicsRayQueryParameters3D, append: bool, pixel: Vector2, at: int) -> void:
	var previous := _last_move
	_last_move = 0
	if not _selected:
		return
	var hit := view.surface_hit(ray)
	if hit.is_empty():
		return
	var point: Vector3 = hit.position
	if allow_sprint and previous and append == _last_append and at - _last_time <= double_click_ms \
			and pixel.distance_to(_last_pixel) <= double_click_pixels:
		var goal := actor.waypoint_at(actor.pending_count())
		# A camera pan can put unrelated ground under the same pixel.
		if goal.distance_to(point) <= double_click_metres and actor.sprint_last_order(previous):
			$Destination.show_at(goal, true)
			return
	_last_move = actor.move_to(point, append)
	_last_time = at
	_last_pixel = pixel
	_last_append = append
	$Pennants.track(append)
	$Destination.show_at(point)

func _stop() -> void:
	_last_move = 0
	if _selected:
		actor.stop()
		$Destination.hide()

func _toggle_sneak() -> void:
	_last_move = 0
	if _selected:
		actor.sneaking = not actor.sneaking
