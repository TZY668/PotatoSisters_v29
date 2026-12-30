extends Node2D
var kind:=0
var axis:=0.0
var clock:=0.0
var centers:=PackedVector2Array()
const TITLES=["斜向避开十字","躲进内圈或撤出","穿过花瓣间隙"]
func prepare(id:int,at:Vector2,spin:float) -> void:
	z_as_relative=false
	z_index=46
	kind=id
	global_position=at
	global_rotation=0
	global_scale=Vector2.ONE
	axis=spin
	centers.clear()
	if id==2:
		centers.append(Vector2.ZERO)
		for i in range(6):
			centers.append(Vector2.from_angle(axis+i*PI/3)*326)
	visible=true
	queue_redraw()
func covers(at:Vector2) -> bool:
	var v:=to_local(at)
	if kind==0:
		v=v.rotated(-axis).abs()
		return maxf(v.x,v.y)<=575 and minf(v.x,v.y)<=85
	if kind==1: return v.length()>=116 and v.length()<=347
	for c in centers:
		if c.distance_to(v)<=126: return true
	return false
func _draw() -> void:
	var fill:=Color(1,0.15,0.35,0.22+clock*0.14)
	var edge:=Color("#ff4360")
	var light:=Color("#fff7bb")
	if kind==0:
		for i in range(2):
			draw_set_transform(Vector2.ZERO,axis+i*PI/2)
			draw_rect(Rect2(-575,-85,1150,170),fill)
			draw_rect(Rect2(-575,-85,1150,170),edge,false,6)
			for j in range(-6,7):
				draw_rect(Rect2(j*90-11,-4,22,8),light)
		draw_set_transform(Vector2.ZERO)
	elif kind==1:
		draw_arc(Vector2.ZERO,231.5,0,TAU,80,fill,231)
		draw_arc(Vector2.ZERO,347,0,TAU,80,edge,7)
		draw_arc(Vector2.ZERO,116,0,TAU,52,Color("#88ffda"),7)
		draw_arc(Vector2.ZERO,347-clock*231,0,TAU,60,light,5)
	else:
		for c in centers:
			draw_circle(c,126,fill)
			draw_arc(c,126,0,TAU,36,edge,6)
			draw_arc(c,maxf(2,clock*126),0,TAU,36,light,5)
	draw_arc(Vector2.ZERO,52,-PI/2,TAU*clock-PI/2,40,light,10)
