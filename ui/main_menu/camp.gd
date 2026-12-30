extends Control
var clock:=0.0
func _ready() -> void:
	mouse_filter=MOUSE_FILTER_IGNORE
	size=Vector2(1920,1080)
	texture_filter=TEXTURE_FILTER_NEAREST
var redraw_wait:=0.0
func _process(dt:float) -> void:
	clock+=dt
	if Main.mobile_lite:
		redraw_wait-=dt/Engine.time_scale
		if redraw_wait>0: return
		redraw_wait=0.08
	queue_redraw()
func _draw() -> void:
	draw_set_transform(Vector2.ZERO,0,Vector2(4,4))
	for i in range(23):
		var p:=Vector2(220+(i*73)%255,6+(i*37)%92)
		var c:=Color(1,0.96,0.73,0.48+0.48*sin(clock*2+i))
		draw_rect(Rect2(p-Vector2(1,0),Vector2(3,1)),c)
		draw_rect(Rect2(p-Vector2(0,1),Vector2(1,3)),c)
	for i in range(9):
		var t:=fmod(clock*0.51+i*0.113,1.0)
		draw_rect(Rect2(roundf(348+sin(i+clock*2)*8),roundf(215-41*t),2,2),Color(1,0.8,0.4,1-t))
	for k in range(3):
		for j in range(17-4*k):
			var w:=maxi(1,roundi((18-j-k*4)*0.44))
			var x:=roundf(sin(j*0.26+clock*6)*j*0.25)
			draw_rect(Rect2(349+x-w,222-j,w*2,1),Color(["e95e42","ffb948","fff4ad"][k]))
