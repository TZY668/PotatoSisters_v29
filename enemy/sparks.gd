extends Node2D
var age := 0.0
var critical := false
var impact := false
func _process(delta: float) -> void:
	age += delta
	if age > 0.32:
		queue_free()
	else:
		queue_redraw()
func _draw() -> void:
	var t := age/0.32
	var radius: float = 200 if impact else 108 if critical else 70
	var tone := Color("#fe5e78") if impact else Color("#ffac35") if critical else Color("#6cf3ff")
	if t<0.32:
		draw_rect(Rect2(-28,-5,56,10),Color.WHITE)
		draw_rect(Rect2(-5,-28,10,56),Color.WHITE)
	for i in range(22 if impact else 13):
		var d := Vector2.RIGHT.rotated(i*2.4)
		var pos := (d*radius*(1.0-pow(1.0-t,3.0))*(0.6+(i%5)*0.1)).snapped(Vector2(5,5))
		var size_px: float = 5*ceilf(3*(1-t))
		draw_rect(Rect2(pos,Vector2.ONE*size_px),Color(tone if i%3 else Color.WHITE,1-t))
