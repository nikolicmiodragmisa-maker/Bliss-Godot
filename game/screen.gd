extends Node
## Window ownership is restricted to the interactive game. The external
## SceneTree probes can exercise the same input without taking the desktop.
@export var edge_scroll := true
@export_range(1, 64) var edge_pixels := 12
@export var pan_speed := 12.0
@export var ramp_up := 0.12
@export var ramp_down := 0.08
@export var scale_with_zoom := true
var panel_open := false:
	set(value):
		panel_open = value
		cancel_pan()
var confine := true:
	set(value):
		confine = value
		_sync_cursor()
var fullscreen := false:
	set(value):
		fullscreen = value
		cancel_pan()
		if _native:
			get_window().mode = Window.MODE_FULLSCREEN if value else Window.MODE_WINDOWED
			_sync_cursor.call_deferred()

var _native := false
var _focused := false
var _armed := false
var _pointer := Vector2.ZERO
var _velocity := Vector2.ZERO
@onready var _view: Camera3D = get_parent()

func _ready() -> void:
	var window := get_window()
	fullscreen = window.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
	_native = DisplayServer.get_name() != "headless" and get_tree().get_script() == null
	if _native and not fullscreen and not OS.get_cmdline_args().has("--windowed"):
		fullscreen = true
	window.focus_entered.connect(_focus.bind(true))
	window.focus_exited.connect(_focus.bind(false))
	window.mouse_exited.connect(cancel_pan)
	window.size_changed.connect(cancel_pan)
	_focus(window.has_focus())

func _exit_tree() -> void:
	if _native:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _focus(active: bool) -> void:
	_focused = active
	_sync_cursor()

func _sync_cursor() -> void:
	cancel_pan()
	if _native:
		Input.mouse_mode = Input.MOUSE_MODE_CONFINED if confine and _focused else Input.MOUSE_MODE_VISIBLE

func cancel_pan() -> void:
	_armed = false
	_velocity = Vector2.ZERO

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_F11:
				fullscreen = not fullscreen
			KEY_F10:
				confine = not confine
			KEY_ESCAPE:
				if panel_open or not confine:
					return
				confine = false
			KEY_HOME:
				cancel_pan()
				return
			_:
				return
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index != MOUSE_BUTTON_RIGHT:
		cancel_pan()
	elif event is InputEventMouseMotion:
		if not _focused or panel_open or not edge_scroll or event.button_mask & ~MOUSE_BUTTON_MASK_RIGHT:
			cancel_pan()
			return
		_pointer = event.position
		_armed = true

func _direction(point: Vector2, rect: Rect2) -> Vector2:
	if not rect.has_point(point):
		return Vector2.ZERO
	var x := int(point.x >= rect.end.x - edge_pixels) - int(point.x < rect.position.x + edge_pixels)
	var y := int(point.y >= rect.end.y - edge_pixels) - int(point.y < rect.position.y + edge_pixels)
	return Vector2(x, y).normalized()

func _process(delta: float) -> void:
	if not _armed:
		return
	var viewport := get_viewport()
	if not edge_scroll or not _focused or panel_open or viewport.gui_get_hovered_control() != null:
		cancel_pan()
		return
	var direction := _direction(_pointer, viewport.get_visible_rect())
	var seconds := ramp_down if direction == Vector2.ZERO else ramp_up
	var previous := _velocity
	_velocity = direction if seconds <= 0.0 else _velocity.move_toward(direction, delta / seconds)
	if _velocity == Vector2.ZERO and previous == Vector2.ZERO:
		cancel_pan()
		return
	var speed: float = pan_speed / _view.zoom if scale_with_zoom else pan_speed
	var travel := (_velocity if seconds <= 0.0 else (_velocity + previous) * 0.5) * speed * delta
	_view.pan(Vector3(travel.x, 0, travel.y).rotated(Vector3.UP, _view.rotation.y))
