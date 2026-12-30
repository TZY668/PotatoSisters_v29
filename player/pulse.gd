extends Node2D
var radius := 155.0
var hot := false
var age := 0.0
func _ready() -> void:
	z_index = 19
func _process(delta: float) -> void:
	age += delta
	if age>=0.32:
		queue_free()
	queue_redraw()
func _draw() -> void:
	var t := clampf(age/0.32,0,1)
	var c := Color("#ff9649") if hot else Color("#4df6ec")
	for i in range(48):
		var d := Vector2.from_angle(TAU*i/48.0)
		var p := (d*radius*(1-pow(1-t,4))).snapped(Vector2(6,6))
		draw_rect(Rect2(p-Vector2(6,6),Vector2(12,12)),Color(c,1-t))
		if i%3==0:
			var q := (d*radius*(0.32+t*(0.66+0.1*(i%5)))).snapped(Vector2(5,5))
			draw_rect(Rect2(q,Vector2(8,8)),Color(Color.WHITE,1-t))
