extends Node2D
signal landed
const DROP=0.32
const Ink=preload("res://ui/ink.gd")
var wave_id:=0
var empowered:=false
func awaken() -> void:
	if empowered or job!=5: return
	empowered=true
	stat=roundi(stat*1.5)

const SHEETS=[preload("res://art/arc0.png"),preload("res://art/arc1.png"),preload("res://art/arc2.png")]
var radius:=465.0
var charged:=false
var age:=0.0
var job:int=Main.job
var stat:int=Main.skill_stat(Main.skill_level())
var rank:int=Main.skill_level()
var demo:=false
func _ready() -> void:
	if demo:
		texture_filter=TEXTURE_FILTER_NEAREST
		set_process(false)
		return
	z_index=16
	if job==5: wave_id=get_parent().game_ui.now_round_num
	texture_filter=TEXTURE_FILTER_NEAREST
func _process(delta:float) -> void:
	var before:=age
	age+=delta
	if job==5:
		if not get_parent().arts.running or wave_id!=get_parent().game_ui.now_round_num:
			queue_free()
			return
		if before<DROP and age>=DROP: landed.emit()
		if age>=0.96: queue_free()
	elif age>=0.51: queue_free()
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
		summon()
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


func summon() -> void:
	var appear:=smoothstep(0.0,0.115,age)
	var fall:=smoothstep(0.16,DROP,age)
	var hit:=maxf(0,age-DROP)
	var alpha:=appear*(1.0-smoothstep(0.28,0.64,hit))
	var side:=1 if cos(rotation)>=0 else -1
	var span:=minf(910,radius*0.65)
	var point:=Vector2(span*0.52+smoothstep(0.04,0.31,hit)*(radius-span),-side*(205*(1-fall)+sin(appear*PI)*40))
	var turn:float=-side*0.58*(1-fall)
	var tex:=Ink.texture("great",Color("#ffba68") if empowered else Color("#6afadb"))
	var gold:=Color("#ffda71")
	var tint:=Color("#8bffea")
	if empowered:
		undertow(fall,hit,alpha,side)
	if age<DROP:
		for j in range(2):
			draw_set_transform(Vector2(425,0),0,Vector2(1,0.28))
			draw_arc(Vector2.ZERO,350-35*j,0,TAU,48,Color(gold,appear*0.82),8)
		draw_set_transform(Vector2.ZERO)
		for i in range(12):
			var v:=Vector2.from_angle(age*4+i*PI/6)
			var p:=Vector2(425+v.x*335,v.y*92)
			draw_rect(Rect2(p-Vector2(6,6),Vector2(12,12)),Color(tint,appear))
			draw_rect(Rect2(p-Vector2(3,3)-Vector2(0,side*age*355),Vector2(7,18)),Color(gold,appear))
	if hit>0:
		for i in range(24 if Main.mobile_lite else 46):
			var dir:=1 if i%2 else -1
			var pos:=Vector2(fmod(i*187,span)+hit*267,dir*(stat*0.32+hit*(115+i%6*59)))
			var q:=1.0-smoothstep(0,0.46,hit)
			draw_rect(Rect2(pos.snapped(Vector2(6,6)),Vector2(10+i%3*7,9)),Color(gold if i%3 else tint,q))
		for i in range(3):
			draw_set_transform(Vector2(250+i*320,0),0,Vector2(1,0.46))
			draw_arc(Vector2.ZERO,80+hit*450,0,TAU,32,Color(tint,0.6*alpha),6)
		draw_set_transform(Vector2.ZERO)
	draw_set_transform(point,turn,Vector2(1,side))
	var dim:=Vector2(span,span*45.0/102.0)*(1.21 if empowered else 1.0)*(0.66+0.34*appear)
	var box:=Rect2(-dim*0.5,dim)
	draw_texture_rect(tex,box.grow(13),false,Color(0.26,0.94,1,0.28*alpha))
	draw_texture_rect(tex,box,false,Color(1,1,1,alpha))
	draw_set_transform(Vector2.ZERO)

func undertow(fall:float,hit:float,alpha:float,side:int) -> void:
	var accent:=Color("#ffe0a1")
	var radius37:=stat*0.5
	# The two gold banks trace the actual bounds of the strike.
	for bank in [-1,1]:
		var surf:=PackedVector2Array()
		for j in range(41):
			var p:=j/40.0
			var s:=sin(p*17+bank+age*11)*24.0
			var height:=radius37+hit*(220.0+s*7.0)+s*(1-fall)
			surf.append(Vector2(p*radius,bank*height).snapped(Vector2(6,6)))
		draw_polyline(surf,Color(0.13,0.95,0.89,alpha*0.21),29)
		draw_polyline(surf,Color(accent,alpha),6)
		for j in range(4,40,4):
			draw_rect(Rect2(surf[j]-Vector2(7,6),Vector2(14,12)),Color(1,1,1,alpha))
	var at:=Vector2(442,-side*100*(1-fall))
	for i in range(3):
		var a:=TAU*i/3+age*3.0
		var p:=at+Vector2.from_angle(a)*(218+hit*505)
		draw_texture_rect(Ink.texture("ferry_lamp"),Rect2(p-Vector2(32,36),Vector2(64,72)),false,Color(1,1,1,alpha))
		draw_arc(at,214+hit*505,a+0.2,a+1.8,16,Color(accent,alpha),4)
