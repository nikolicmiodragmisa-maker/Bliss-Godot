extends Node3D
## Left click and drag hit the posed model. Right click targets only the floor.
const Marquee = preload("res://marquee.gd")
const Unit = preload("res://unit.gd")
const Camera = preload("res://camera.gd")
const FLOOR := 1

@onready var actor: Unit = $Unit
@onready var view: Camera = $View
@onready var box: Panel = $Marquee
var _pick := Marquee.new()
var _selected := false
var _dragging := false
var _start: Vector2
var _requests: Array[Callable] = []

func _ready() -> void:
	_pick.register(actor, $Unit/Kain.find_children("*", "MeshInstance3D", true, false))
	_select(true)
	get_window().focus_exited.connect(_cancel_drag)

func _select(active: bool) -> void:
	_selected = active
	actor.set_selected(active)
	$Pennants.visible = active

func _cancel_drag() -> void:
	_dragging = false
	box.hide()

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
			_requests.append(_move.bind(ray, event.shift_pressed))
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

func _move(ray: PhysicsRayQueryParameters3D, append: bool) -> void:
	if not _selected:
		return
	var hit := view.surface_hit(ray)
	if not hit.is_empty():
		actor.move_to(hit.position, append)
		$Pennants.track(append)
		$Destination.show_at(hit.position)

func _stop() -> void:
	if _selected:
		actor.stop()
		$Destination.hide()

func _toggle_sneak() -> void:
	if _selected:
		actor.sneaking = not actor.sneaking
