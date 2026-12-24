extends Node2D
## One screen-space layer, anchored to the accepted ground points. Reading
## the motor's queue avoids a second list of destinations or per-flag nodes.
const Unit = preload("res://unit.gd")
const INK := Color("100f17e8")
const GILT := Color("e7c38c")
const SILVER := Color("b8b1aa")
const VELLUM := Color("fff0cb")
const WINE := Color("6f2033f2")
const ASH := Color("361f2eee")

var actor: Unit
@onready var view: Camera3D = $"../View"
var _type := SystemFont.new()
var _route := false
var _camera: Transform3D
var _zoom := 0.0
var _inset := 0.0

func _ready() -> void:
	if not actor:
		actor = $"../Unit"
	_type.font_names = PackedStringArray(["Georgia", "Liberation Serif", "DejaVu Serif"])
	_type.font_weight = 600
	actor.order_ended.connect(_ended)
	get_viewport().size_changed.connect(queue_redraw)
	set_process(false)

func track(shift: bool) -> void:
	_route = shift
	set_process(_route)
	queue_redraw()

func _ended(_id: int, _reason: StringName) -> void:
	if not actor.active_order:
		track(false)
	elif _route:
		queue_redraw()

func _process(_delta: float) -> void:
	if view.global_transform != _camera or view.size != _zoom or view.h_offset != _inset:
		_camera = view.global_transform
		_zoom = view.size
		_inset = view.h_offset
		queue_redraw()

func _draw() -> void:
	if not _route or not actor.active_order:
		return
	var pins := {}
	var screen := get_viewport_rect()
	for i in actor.pending_count()+1:
		var p := view.unproject_position(actor.waypoint_at(i)).round()
		if not screen.has_point(p) or pins.has(p):
			continue  # Only the next visit to coincident points needs a pin.
		pins[p] = true
		_draw_flag(p, i+1)

func _draw_flag(p: Vector2, number: int) -> void:
	var text := str(number)
	var length := 22.0 + 7.0 * (text.length()-1)
	var metal := GILT if number == 1 else SILVER
	var dye := WINE if number == 1 else ASH
	# The foot stays on the clicked pixel, including along the window edges.
	var side := 1.0 if p.x+length+3.0 < get_viewport_rect().end.x else -1.0
	var down := -1.0 if p.y < 34.0 else 1.0
	draw_set_transform(p, 0.0, Vector2(side, down))
	var pole := Vector2(0,-28)
	draw_line(Vector2.ZERO, pole, INK, 3.0, true)
	draw_line(Vector2.ZERO, pole, metal, 1.0, true)
	draw_colored_polygon(PackedVector2Array([Vector2(-3,0),Vector2(0,-2),Vector2(3,0),Vector2(0,2)]), INK)
	draw_circle(Vector2.ZERO, 1.35, metal, true, -1.0, true)
	draw_colored_polygon(PackedVector2Array([Vector2(0,-32),Vector2(2,-29),Vector2(0,-26),Vector2(-2,-29)]), metal)
	var silk := PackedVector2Array([Vector2(0,-26), Vector2(length,-25),
		Vector2(length-4,-17),Vector2(length,-9),Vector2(0,-8),Vector2(0,-26)])
	draw_colored_polygon(silk.slice(0,5), dye)
	draw_polyline(silk, INK, 2.0, true)
	draw_polyline(silk, metal, 0.85, true)
	draw_line(Vector2(2,-25),Vector2(2,-9),metal.darkened(0.38),0.8,true)
	# The mirrored pennant still needs an upright numeral.
	draw_set_transform(p)
	var start := Vector2(1.0 if side > 0 else 3.0-length, -down*17.0+4.0)
	draw_string(_type, start, text, HORIZONTAL_ALIGNMENT_CENTER, length-4.0, 13, VELLUM)
