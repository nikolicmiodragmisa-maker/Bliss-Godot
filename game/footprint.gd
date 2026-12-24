extends MeshInstance3D
## Both the selection and destination use the unit's physical radius in metres.
const MINT := Color("78ffb6")
const SKY := Color("7ccfff")
const LIFT := 0.023
var _ink := ShaderMaterial.new()
var _color := Color.TRANSPARENT
var _thickness := -1.0
var _fill := -1.0

func _init() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(3, 3)
	mesh = plane
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ink.shader = preload("res://footprint.gdshader")
	material_override = _ink

func paint(radius: float, color: Color, thickness: float, fill: float) -> void:
	if not is_equal_approx(scale.x, radius):
		scale = Vector3(radius, 1.0, radius)
	if _color == color and _thickness == thickness and _fill == fill:
		return
	_color = color
	_thickness = thickness
	_fill = fill
	_ink.set_shader_parameter("ink", color)
	_ink.set_shader_parameter("stroke_px", thickness)
	_ink.set_shader_parameter("fill", fill)
