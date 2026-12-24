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
		cancel_controls()
var confine := true:
	set(value):
		confine = value
		_sync_cursor()
var fullscreen := false:
	set(value):
		fullscreen = value
		cancel_controls()
		if _native:
			get_window().mode = Window.MODE_FULLSCREEN if value else Window.MODE_WINDOWED
			_sync_cursor.call_deferred()

var _native := false
var _focused := false
var _armed := false
var _pointer := Vector2.ZERO
var _velocity := Vector2.ZERO
@onready var _view = get_parent()
var drag_gain := 1.0
var orbit_gain := 0.32
var invert_tilt := false
var capture_drag := true
var key_speed := 12.0
var yaw_speed := 100.0
var tilt_speed := 50.0
var zoom_speed := 1.0
var dragging := false
var _orbiting := false
var _captured := false
var _last: Vector2
var _held := {}
var menu_open := false
const VIEW_KEYS := [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_Q, KEY_E,
	KEY_PAGEUP, KEY_PAGEDOWN, KEY_MINUS, KEY_EQUAL, KEY_PLUS, KEY_KP_ADD, KEY_KP_SUBTRACT]

func _ready() -> void:
	var window := get_window()
	fullscreen = window.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
	_native = DisplayServer.get_name() != "headless" and get_tree().get_script() == null
	if _native and not fullscreen and not OS.get_cmdline_args().has("--windowed"):
		fullscreen = true
	window.focus_entered.connect(_focus.bind(true))
	window.focus_exited.connect(_focus.bind(false))
	window.mouse_exited.connect(cancel_pan)
	window.size_changed.connect(cancel_controls)
	_focus(window.has_focus())

func _exit_tree() -> void:
	if _native:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _focus(active: bool) -> void:
	_focused = active
	cancel_controls()
	_sync_cursor()

func _sync_cursor() -> void:
	cancel_pan()
	if _native:
		if _captured:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CONFINED if confine and _focused else Input.MOUSE_MODE_VISIBLE

## Begin only on the playfield, after GUI dispatch. Own motion and release
## before GUI dispatch until the button is released, even over a control.
func begin_drag(event: InputEventMouseButton) -> void:
	if dragging or (_native and not _focused):
		return
	cancel_pan()
	_last = event.position
	_orbiting = event.alt_pressed
	dragging = true
	_captured = _native and capture_drag
	_sync_cursor()

func _drag(delta: Vector2) -> void:
	if delta.is_zero_approx():
		return
	if _orbiting:
		var tilt := delta.y * orbit_gain * (-1.0 if invert_tilt else 1.0)
		_view.orbit(_view.yaw_deg - delta.x * orbit_gain, _view.tilt_deg + tilt)
	else:
		_view.drag_floor(delta * drag_gain)

func _release() -> void:
	dragging = false
	if _captured:
		_captured = false
		_sync_cursor()
		if _focused:
			get_viewport().warp_mouse(_last)

func cancel_controls() -> void:
	_release()
	_held.clear()
	cancel_pan()

func _axis(positive: Key, negative: Key) -> int:
	return int(_held.has(positive)) - int(_held.has(negative))

func _keyboard(delta: float) -> void:
	var yaw := _axis(KEY_Q, KEY_E)
	var pitch := _axis(KEY_PAGEUP, KEY_PAGEDOWN)
	if yaw or pitch:
		_view.orbit(_view.yaw_deg + yaw * yaw_speed * delta, _view.tilt_deg + pitch * tilt_speed * delta)
	var movement := Vector3(_axis(KEY_RIGHT, KEY_LEFT), 0, _axis(KEY_DOWN, KEY_UP))
	if movement != Vector3.ZERO:
		_view.pan(movement.normalized().rotated(Vector3.UP, _view.rotation.y) * key_speed * delta / _view.zoom)
	var amount := _axis(KEY_EQUAL, KEY_MINUS) + _axis(KEY_KP_ADD, KEY_KP_SUBTRACT) + int(_held.has(KEY_PLUS))
	if amount:
		_view.zoom *= pow(2.0, signi(amount) * zoom_speed * delta)

func cancel_pan() -> void:
	_armed = false
	_velocity = Vector2.ZERO

func _input(event: InputEvent) -> void:
	if dragging:
		if event is InputEventMouseMotion:
			_drag(event.relative if _captured else event.position - _last)
			if not _captured:
				_last = event.position
			get_viewport().set_input_as_handled()
			return
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_MIDDLE:
			if not event.pressed:
				if not _captured and not event.canceled:
					_drag(event.position - _last)
				_release()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventKey and not menu_open:
		var code: Key = event.keycode if event.keycode in VIEW_KEYS else event.physical_keycode
		if code in VIEW_KEYS:
			if event.pressed:
				_held[code] = true
			else:
				_held.erase(code)
			get_viewport().set_input_as_handled()
			return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_F11:
				fullscreen = not fullscreen
			KEY_F10:
				confine = not confine
			KEY_ESCAPE:
				cancel_controls()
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
	if dragging:
		return
	if _focused and not _held.is_empty():
		_keyboard(delta)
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
