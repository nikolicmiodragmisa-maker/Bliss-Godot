extends Node
signal drag_started
signal cursor_returned(pixel: Vector2)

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
		if value == panel_open:
			return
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
var _middle_state: Callable
var _focused := false
var _armed := false
var _pointer := Vector2.ZERO
var _velocity := Vector2.ZERO
@onready var _view = get_parent()
var drag_gain := 1.0
var orbit_gain := 0.32
var invert_tilt := false
var capture_drag := true
var grab_with_g := true
var release_ms := 100
var show_mouse := false
var key_speed := 12.0
var yaw_speed := 100.0
var tilt_speed := 50.0
var zoom_speed := 1.0
var dragging := false
var _key_drag := false
var _orbiting := false
var _captured := false
var _last: Vector2
var _up_at := -1
var _pending_motion := Vector2.ZERO
var _presses := 0
var _releases := 0
var _bridged := 0
var _moves := 0
var _status := "Miruje"
var _held := {}
var menu_open := false:
	set(value):
		menu_open = value
		if value:
			cancel_controls()
const VIEW_KEYS := [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_Q, KEY_E,
	KEY_PAGEUP, KEY_PAGEDOWN, KEY_MINUS, KEY_EQUAL, KEY_PLUS, KEY_KP_ADD, KEY_KP_SUBTRACT]

func _ready() -> void:
	var window := get_window()
	fullscreen = window.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
	_native = DisplayServer.get_name() != "headless" and get_tree().get_script() == null
	if _native:
		_middle_state = _window_middle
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
	if active == _focused:
		return
	_focused = active
	cancel_controls()
	_status = "Miruje" if active else "Bez fokusa"
	_sync_cursor()

func _sync_cursor() -> void:
	cancel_pan()
	if _native:
		if _captured:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CONFINED if confine and _focused else Input.MOUSE_MODE_VISIBLE

func _grab_key(event: InputEventKey) -> bool:
	return event.physical_keycode == KEY_G or (event.physical_keycode == KEY_NONE and event.keycode == KEY_G)

## Begin on the playfield after GUI dispatch. Keep the initiating device
## in charge until release, even if the other device sends button events.
func _unhandled_input(event: InputEvent) -> void:
	if dragging or menu_open or (_native and not _focused):
		return
	if event is InputEventMouseButton:
		if event.button_index != MOUSE_BUTTON_MIDDLE or not event.pressed or event.canceled:
			return
		_begin_drag(event.position, event.alt_pressed, false)
	elif event is InputEventKey and grab_with_g and _grab_key(event):
		if not event.pressed or event.echo or event.ctrl_pressed or event.meta_pressed:
			return
		if get_viewport().gui_get_hovered_control():
			return
		_begin_drag(get_viewport().get_mouse_position(), event.alt_pressed, true)
	else:
		return
	get_viewport().set_input_as_handled()

func _begin_drag(pixel: Vector2, orbit: bool, keyboard: bool) -> void:
	cancel_pan()
	_last = pixel
	_orbiting = orbit
	_key_drag = keyboard
	dragging = true
	_captured = _native and capture_drag
	_moves = 0
	drag_started.emit()
	_sync_cursor()

func _window_middle() -> bool:
	# On Windows the display server queries the window's GetKeyState.
	# Input alone reflects the events we are trying to cross-check.
	if OS.get_name() == "Windows":
		return bool(DisplayServer.mouse_get_button_state() & MOUSE_BUTTON_MASK_MIDDLE)
	return Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE)

func _still_down() -> bool:
	return _middle_state.is_valid() and _middle_state.call()

func mouse_readout() -> String:
	var state := _status
	if dragging:
		state = "Okret" if _orbiting else "Pomeranje"
		if _up_at >= 0:
			state = "Provera otpuštanja"
	var source := "G" if _key_drag else "MMB"
	var info := "%s   %s   ·   Pokreti %d\nPritisci %d   ·   Otpuštanja %d   ·   Spojeno %d" % [
		source, state, _moves, _presses, _releases, _bridged]
	if _native and _focused and OS.get_name() == "Windows":
		info += "\nMMB   Windows %s   ·   Godot %s" % [
			"dole" if _window_middle() else "gore",
			"dole" if Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE) else "gore"]
	return info

func _drag(delta: Vector2) -> void:
	if delta.is_zero_approx():
		return
	_moves += 1
	if _orbiting:
		var tilt := delta.y * orbit_gain * (-1.0 if invert_tilt else 1.0)
		_view.orbit(_view.yaw_deg - delta.x * orbit_gain, _view.tilt_deg + tilt)
	else:
		_view.drag_floor(delta * drag_gain)

func _release(reason := "Prekinuto") -> void:
	if not dragging:
		return
	_status = reason
	dragging = false
	_key_drag = false
	_up_at = -1
	_pending_motion = Vector2.ZERO
	if _captured:
		_captured = false
		_sync_cursor()
		if _focused and _native:
			get_viewport().warp_mouse(_last)
	if _focused:
		cursor_returned.emit(_last)

func _finish_drag() -> void:
	# After a real release, subsequent motion belongs to the pointer.
	_last = _limit_pixel(_last + _pending_motion)
	_release("Otpušteno")

func _limit_pixel(pixel: Vector2) -> Vector2:
	var rect := get_viewport().get_visible_rect()
	return pixel.clamp(rect.position, rect.end - Vector2.ONE)

func _reconcile(pressed: bool, now: int) -> void:
	# A short up/down pair must not toggle OS capture or re-anchor the drag.
	# Stop moving the camera immediately. Replay only if the press returns.
	if pressed:
		if _up_at >= 0:
			_up_at = -1
			_bridged += 1
			_drag(_pending_motion)
			_pending_motion = Vector2.ZERO
	elif not _captured or release_ms == 0 or (_up_at >= 0 and now - _up_at >= release_ms):
		_finish_drag()
	elif _up_at < 0:
		_up_at = now

func _drag_input(event: InputEventMouse) -> bool:
	var now := Time.get_ticks_msec()
	if event is InputEventMouseMotion:
		if not _captured:
			_drag(event.position - _last)
			_last = event.position
		elif _up_at >= 0:
			_pending_motion += event.relative
			_reconcile(_still_down(), now)
		else:
			_drag(event.relative)
		return true
	if not event is InputEventMouseButton:
		return false
	if _key_drag:
		return true
	var middle: bool = event.button_index == MOUSE_BUTTON_MIDDLE
	if _up_at >= 0 and event.pressed:
		if not middle or event.alt_pressed != _orbiting or now - _up_at >= release_ms:
			# Deliver a distinct click at the restored cursor, including a new
			# grab between frames or a switch from panning to orbiting.
			_finish_drag()
			event.position = _last
			return false
	if not middle:
		return event.pressed
	if event.canceled:
		_release()
		return true
	if not _captured and not event.pressed:
		_drag(event.position - _last)
		_last = event.position
	_reconcile(event.pressed or _still_down(), now)
	return true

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
	if dragging and event is InputEventKey and _grab_key(event):
		if _key_drag and not event.pressed:
			_finish_drag()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_MIDDLE:
		if event.pressed:
			_presses += 1
		else:
			_releases += 1
	if dragging and event is InputEventMouse and _drag_input(event):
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
			KEY_F3:
				show_mouse = not show_mouse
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
		if _key_drag:
			return
		if _middle_state.is_valid() or _up_at >= 0:
			_reconcile(_still_down(), Time.get_ticks_msec())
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
