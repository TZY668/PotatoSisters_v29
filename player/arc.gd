extends Node2D
const SHEETS=[preload("res://art/arc0.png"),preload("res://art/arc1.png"),preload("res://art/arc2.png")]
var radius:=465.0
var charged:=false
var age:=0.0
var job:int=Main.job
var stat:int=Main.skill_stat(Main.skill_level())
var rank:int=Main.skill_level()
func _ready() -> void:
	z_index=16
	texture_filter=TEXTURE_FILTER_NEAREST
func _process(delta:float) -> void:
	age+=delta
	if age>=0.51: queue_free()
	queue_redraw()
func angle(i:int) -> float:
	return -0.6+1.2*i/(stat-1)
func covers(v:Vector2) -> bool:
	match job:
		0,5: return v.x>=0 and v.x<=radius and absf(v.y)<=stat*0.5
		1,4: return v.length()<=radius
		3: return v.distance_to(Vector2(radius,0))<=stat
		2:
			for i in range(stat):
				var ray:=v.rotated(-angle(i))
				if ray.x>=0 and ray.x<=radius and absf(ray.y)<=43: return true
	return false
func _draw() -> void:
	var t:=clampf((age-0.085)/0.425,0,1)
	if job==5:
		var c:=Color("#7fffe5")
		var f:=1.0-t
		for signum in [-1,1]:
			draw_line(Vector2(0,signum*stat*0.45*f),Vector2(radius,0),Color(c,f),6)
		draw_colored_polygon(PackedVector2Array([Vector2.ZERO,Vector2(230,-stat*0.5*f),Vector2(radius,0),Vector2(230,stat*0.5*f)]),Color(c,0.4*f))
		draw_line(Vector2.ZERO,Vector2(radius,0),Color(Color.WHITE,f),22*f+1)
		for i in range(7):
			var a:=Vector2(120+i*162+t*270,(-1 if i%2 else 1)*stat*0.32*f)
			draw_line(a-Vector2(85,0),a,Color("#ffdf81")*Color(1,1,1,f),6)
		return
	if job==4:
		var ring:=PackedVector2Array()
		for i in range(49):
			ring.append(Vector2.from_angle(TAU*i/48)*radius*(1.0 if i%2==0 else 0.89+0.08*sin(i+age*60)))
		draw_circle(Vector2.ZERO,radius,Color(0.2,0.86,1,0.19*(1-t)))
		draw_polyline(ring,Color(0.13,0.74,1,1-t),18)
		draw_polyline(ring,Color(1,1,0.78,1-t),6)
		for i in range(8):
			var v:=Vector2.from_angle(i*PI/4+t)*radius
			draw_polyline(PackedVector2Array([v*0.18,v*0.59,v.rotated(0.28)*0.5,v]),Color(0.8,1,1,1-t),6)
		return
	if job==3:
		var center:=Vector2(radius,0)
		var fade:=1.0-t
		var color:=Color(0.81,0.56,1,fade)
		if charged:
			color=Color(1,0.79,0.34,fade)
			for i in range(8):
				var spark:=center+Vector2.from_angle(i*PI/4)*stat*(0.3+t*0.75)
				draw_rect(Rect2(spark-Vector2(3,12),Vector2(6,24)),color)
				draw_rect(Rect2(spark-Vector2(12,3),Vector2(24,6)),color)
		draw_circle(center,stat,Color(0.42,0.22,0.95,0.19*fade))
		draw_arc(center,stat,0,TAU,48,color,6)
		draw_arc(center,maxf(1,stat*(1-pow(fade,4))),0,TAU,48,Color(1,0.9,0.52,fade),5)
		for j in range(10):
			var point:Vector2=center+Vector2.from_angle(j*PI/5+t)*stat*(1 if j%2==0 else 0.46)
			draw_line(point,center+Vector2.from_angle((j+1)*PI/5+t)*stat*(0.46 if j%2==0 else 1),color,4)
			draw_rect(Rect2(point-Vector2(4,14),Vector2(8,28)),Color(1,1,0.9,fade))
			draw_rect(Rect2(point-Vector2(14,4),Vector2(28,8)),color)
		return
	var frame:=floori(t*15)
	var tex:Texture2D=SHEETS[job]
	var sz:=tex.get_size()/4
	var region:=Rect2(Vector2(frame%4,floori(frame/4.0))*sz,sz)
	var tint:=Color(1,1,1,1.0-smoothstep(0.47,1.0,t))
	if job==1:
		draw_texture_rect_region(tex,Rect2(-Vector2.ONE*radius*1.1,Vector2.ONE*radius*2.2),region,tint)
	else:
		var height:=stat*1.5 if job==0 else 108.0
		for i in range(stat if job==2 else 1):
			if job==2: draw_set_transform(Vector2.ZERO,angle(i))
			draw_texture_rect_region(tex,Rect2(0,-height/2,radius,height),region,tint)
	draw_set_transform(Vector2.ZERO)
	for i in range(rank-1):
		var p:=Vector2.from_angle(i*TAU/(rank-1)+t*5)*lerpf(88,176,t)
		draw_rect(Rect2(p-Vector2(15,3),Vector2(30,6)),Color(1,0.85,0.35,tint.a))
		draw_rect(Rect2(p-Vector2(3,15),Vector2(6,30)),tint)
