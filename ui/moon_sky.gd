extends Control
var age:=0.0
var wait:=0.0
func _ready() -> void:
	mouse_filter=MOUSE_FILTER_IGNORE
	size=Vector2(1920,1080)
func _process(dt:float) -> void:
	age+=dt
	wait-=dt
	if wait<=0:
		wait=0.067 if Main.mobile_lite else 0.033
		queue_redraw()
func _draw() -> void:
	for i in range(23 if Main.mobile_lite else 49):
		var pos:=Vector2(790+fposmod(157*i-age*(20+i%5*9),1150),1080-fposmod(113*i+age*(24+i%4*18),1080))
		var c:=Color(1,0.87,0.55,0.47+0.4*sin(age*2+i))
		draw_rect(Rect2(pos-Vector2(2,6),Vector2(4,12)),c)
		draw_rect(Rect2(pos-Vector2(6,2),Vector2(12,4)),c)
	for i in range(3):
		var t:=fposmod(age*0.18+i*0.34,1.0)
		var p:=Vector2(1890-1280*t,18+484*t+84*i)
		draw_line(p,p+Vector2(160,-61),Color(0.62,1,0.94,0.43*sin(t*PI)),2)
