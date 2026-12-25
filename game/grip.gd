extends Node2D
## A screen-space grip. Draw above the HUD without taking GUI input.
func _draw() -> void:
	var ink := Color("0a171f")
	var light := Color("85f1ca")
	draw_circle(Vector2.ZERO, 11, Color("0a171fd9"), true, -1, true)
	draw_circle(Vector2.ZERO, 9, light, false, 1.6, true)
	for axis in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
		draw_line(axis * 6,axis * 15,ink,4,true)
		draw_line(axis * 6,axis * 14,light,1.6,true)
	draw_circle(Vector2.ZERO,2.6,Color.WHITE,true,-1,true)
