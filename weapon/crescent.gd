extends Node2D
var radius:=290.0
var arc:=0.87
var flip:=1.0
var age:=0.0
var rank:=1
func _ready() -> void:
	z_index=17
	add_to_group("combat_fx")
func _process(dt:float) -> void:
	age+=dt
	if age>=0.285: queue_free()
	queue_redraw()
func _draw() -> void:
	var t:=clampf(age/0.285,0,1)
	var edge:=radius*(1-0.42*pow(1-t,5))
	var fade:=1.0-smoothstep(0.35,1.0,t)
	var hue:=Color("#53e9ed").lerp(Color(Main.HUES[rank-1]),0.36)
	for i in range(76):
		var u:=i/75.0
		var a:=lerpf(-arc,arc,u)*flip
		var dir:=Vector2.from_angle(a)
		var taper:=sin(u*PI)
		var tip:=(dir*(edge-9.0*(1-taper))).snapped(Vector2(4,4))
		var shine:=clampf((t*6-u)*4+0.45,0.0,1.0)*fade
		var width:=taper*(19+rank*2)
		for j in range(0,int(width)+1,5):
			var at:=(tip-dir*j).snapped(Vector2(4,4))
			var color:=Color("#fffdde") if j<=5 else hue
			color.a=shine*(1.0-float(j)/(width+8))
			draw_rect(Rect2(at-Vector2(5,5),Vector2(10,10)),color)
		if i%3==0:
			var shard:=(tip-dir*(width+18+t*46+sin(i*4)*12)).snapped(Vector2(4,4))
			draw_rect(Rect2(shard,Vector2(7,7)),Color(hue,shine*0.86))
	for k in range(5):
		var pos:=Vector2.from_angle(flip*(k-2)*arc*0.4)*(edge+30*t)
		draw_rect(Rect2(pos-Vector2(3,12),Vector2(6,24)),Color(1,1,0.8,fade))
		draw_rect(Rect2(pos-Vector2(12,3),Vector2(24,6)),Color(1,1,0.8,fade))
