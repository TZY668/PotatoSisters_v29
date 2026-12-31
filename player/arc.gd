extends Node2D
const Vis=preload("res://ui/visions.gd")
signal landed
const DROP=0.32
const Ink=preload("res://ui/ink.gd")
var wave_id:=0
var blade_tex:Texture2D
var empowered:=false
func awaken() -> void:
	if empowered or job!=5: return
	empowered=true
	blade_tex=Ink.texture("great",Color("#ffba68"))
	stat=roundi(stat*1.5)

const WHIRL=preload("res://art/arc1.png")
var radius:=465.0
var charged:=false
var age:=0.0
var job:int=Main.job
var stat:int=Main.skill_stat(Main.skill_level())
var rank:int=Main.skill_level()
var demo:=false
func _ready() -> void:
	if job==5: blade_tex=Ink.texture("great",Color("#ffba68") if empowered else Color("#6afadb"))
	if demo:
		texture_filter=TEXTURE_FILTER_NEAREST
		set_process(false)
		return
	z_index=13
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
	var reduced:=Main.mobile_lite and Main.phone.detail==0
	Vis.invocation(self,job,age,radius,rotation,empowered,reduced)
	var t:=clampf((age-0.085)/0.425,0,1)
	if job==5:
		summon()
		return
	if job==0 or job==2:
		fan()
		return
	if job==4:
		var ring:=PackedVector2Array()
		for i in range(49):
			ring.append(Vector2.from_angle(TAU*i/48)*radius*(1.0 if i%2==0 else 0.89+0.08*sin(i+age*60)))
		draw_circle(Vector2.ZERO,radius,Color(0.2,0.86,1,0.12*(1-t)))
		draw_arc(Vector2.ZERO,radius*(0.25+0.75*t),0,TAU,32,Color("#ffdc86",1-t),6)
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
	var sz:=WHIRL.get_size()/4
	var region:=Rect2(Vector2(frame%4,floori(frame/4.0))*sz,sz)
	var tint:=Color(1,0.89,0.83,1.0-smoothstep(0.47,1.0,t))
	draw_texture_rect_region(WHIRL,Rect2(-Vector2.ONE*radius*1.1,Vector2.ONE*radius*2.2),region,tint)
	for j in range(3):
		var a:=j*TAU/3+t*4
		draw_arc(Vector2.ZERO,radius,a-1.8,a,14,Color("#ff8866",1-t),8)
		draw_arc(Vector2.ZERO,radius-12,a-1.36,a,13,Color("#ffef9b",1-t),4)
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
	var tex:=blade_tex
	var gold:=Color("#ffda71")
	var tint:=Color("#8bffea")
	var low:=Main.mobile_lite and Main.phone.detail==0
	if age<DROP: sword_gate(age,fall,side,span,tint,gold)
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
		break_water(hit,span,tint,gold)
		for i in range((10 if low else 17) if Main.mobile_lite else 36):
			var dir:=1 if i%2 else -1
			var pos:=Vector2(fmod(i*187,span)+hit*267,dir*(stat*0.32+hit*(115+i%6*59)))
			var q:=1.0-smoothstep(0,0.46,hit)
			draw_rect(Rect2(pos.snapped(Vector2(6,6)),Vector2(10+i%3*7,9)),Color(gold if i%3 else tint,q))
		for i in range(3):
			draw_set_transform(Vector2(250+i*320,0),0,Vector2(1,0.46))
			draw_arc(Vector2.ZERO,80+hit*450,0,TAU,32,Color(tint,0.6*alpha),6)
		draw_set_transform(Vector2.ZERO)
	var dim:=Vector2(span,span*45.0/102.0)*(1.21 if empowered else 1.0)*(0.66+0.34*appear)
	var box:=Rect2(-dim*0.5,dim)
	if age>0.16 and age<0.43:
		for j in range(1 if low else 2):
			var delay:float=0.041*(j+1)
			var past:=smoothstep(0.16,DROP,age-delay)
			var lag:float=fall-past
			var shadow:=point+Vector2(-72*j,-side*(lag*205+38*(j+1)))
			draw_set_transform(shadow,-side*0.58*(1.0-past),Vector2(1,side))
			draw_texture_rect(tex,box,false,Color(tint,alpha*(0.42-0.12*j)))
	draw_set_transform(point,turn,Vector2(1,side))
	draw_texture_rect(tex,box.grow(13),false,Color(0.26,0.94,1,0.28*alpha))
	draw_texture_rect(tex,box,false,Color(1,1,1,alpha))
	draw_set_transform(Vector2.ZERO)

func undertow(fall:float,hit:float,alpha:float,side:int) -> void:
	var accent:=Color("#ffe0a1")
	var radius37:=stat*0.5
	# The two gold banks trace the actual bounds of the strike.
	for bank in [-1,1]:
		var surf:=PackedVector2Array()
		var steps:=20 if Main.mobile_lite else 40
		for j in range(steps+1):
			var p:=float(j)/steps
			var s:=sin(p*17+bank+age*11)*24.0
			var height:=radius37+hit*(220.0+s*7.0)+s*(1-fall)
			surf.append(Vector2(p*radius,bank*height).snapped(Vector2(6,6)))
		draw_polyline(surf,Color(0.13,0.95,0.89,alpha*0.21),29)
		draw_polyline(surf,Color(accent,alpha),6)
		for j in range(4,steps,4):
			draw_rect(Rect2(surf[j]-Vector2(7,6),Vector2(14,12)),Color(1,1,1,alpha))
	var at:=Vector2(442,-side*100*(1-fall))
	for i in range(3):
		var a:=TAU*i/3+age*3.0
		var p:=at+Vector2.from_angle(a)*(218+hit*505)
		draw_texture_rect(Ink.texture("ferry_lamp"),Rect2(p-Vector2(32,36),Vector2(64,72)),false,Color(1,1,1,alpha))
		draw_arc(at,214+hit*505,a+0.2,a+1.8,16,Color(accent,alpha),4)

# The guard opens first. After contact, two banks of spray kick outwards
# while the gold edge races to the real end of the hit corridor.
func sword_gate(t:float,fall:float,side:int,span:float,tint:Color,gold:Color) -> void:
	var scale_in:=smoothstep(0,0.12,t)
	var fold:=1.0-smoothstep(0.26,DROP,t)
	var a:=scale_in*fold
	if a<0.01: return
	var focus:=Vector2(span*0.49,-side*(188-150*fall))
	var r:=112.0+63.0*scale_in
	var low:=Main.mobile_lite and Main.phone.detail==0
	draw_set_transform(focus,-side*0.58*(1-fall),Vector2(0.42,1))
	for k in range(2):
		draw_arc(Vector2.ZERO,r+14*k,0,TAU,36,Color(gold if k==1 else tint,a),6-2*k)
	draw_set_transform(Vector2.ZERO)
	for k in range(4 if low else 8):
		var v:=Vector2.from_angle(TAU*k/(4.0 if low else 8.0)+side*age*3.5)
		var at:=focus+Vector2(v.x*0.42,v.y).rotated(-side*0.58*(1-fall))*r
		draw_line(at,at-Vector2(86+24*(k%3),-side*54),Color(tint,0.45*a),5)
		draw_rect(Rect2(at-Vector2(6,6),Vector2(12,12)),Color(paper38,a))

const paper38:=Color("#fff6d6")
func break_water(hit:float,span:float,tint:Color,gold:Color) -> void:
	var t:=minf(1.0,hit/0.62)
	var a:=1.0-smoothstep(0.04,0.55,hit)
	if a<0.015: return
	var low:=Main.mobile_lite and Main.phone.detail==0
	var travel:=1.0-pow(1.0-minf(1,t*2.7),3.0)
	var tip:=Vector2(span*0.86+(radius-span*0.86)*travel,0)
	var reach:=stat*0.5
	var outer:=Color("#ffac66") if empowered else tint
	for bank in [-1,1]:
		var crest:=PackedVector2Array()
		var n:=13 if low else 23
		for j in range(n):
			var s:=float(j)/(n-1)
			var wave:=sin(PI*s)*(sin(17*s+bank*4+hit*12)*27.0+88*t)
			var h:float=bank*(reach*(0.61+0.39*travel)+wave)
			crest.append(Vector2(33+s*(tip.x-33),h).snapped(Vector2(5,5)))
		draw_polyline(crest,Color(outer,0.26*a),19)
		draw_polyline(crest,Color(gold if empowered else paper38,a),4)
		for j in range(2,n-1,3):
			var at:=crest[j]
			var drift:=Vector2(-41-23*(j%3),bank*(72+j%4*22))*(0.4+2*t)
			var edge:=Vector2(bank*12,3)*(1-t)
			draw_colored_polygon(PackedVector2Array([at,at+drift*0.34-edge,at+drift,at+drift*0.47+edge]),Color(outer,a*0.75))
			draw_line(at+drift*0.47,at+drift,Color(paper38,a),4)
	# Point contact spark, kept clear of the hero and the weapon grip.
	var snap:=1.0-smoothstep(0,0.25,hit)
	if snap>0:
		for j in range(4):
			var d:=Vector2.from_angle(PI*j/4.0+0.21)
			var width:=d.orthogonal()*(10.0 if j%2==0 else 5.0)
			var v:=d*(213.0 if j%2==0 else 112.0)*snap
			draw_colored_polygon(PackedVector2Array([tip-v,tip-width,tip+v,tip+width]),Color(paper38,snap))

func fan() -> void:
	var s:=clampf(age/0.51,0,1)
	var alpha:=1.0-smoothstep(0.34,1,s)
	var arch:=job==0
	var col:=Color("#72ffcd") if arch else Color("#ffb552")
	var half:=stat*0.5 if arch else 43.0
	for j in range(1 if arch else stat):
		var a:=0.0 if arch else angle(j)
		draw_set_transform(Vector2.ZERO,a)
		var lead:=radius*minf(1.0,0.38+s*4.6)
		var tail:=radius*s*s
		draw_rect(Rect2(0,-half,radius,2*half),Color(col,0.08*alpha))
		draw_rect(Rect2(tail,-10,lead-tail,20),Color(col,0.58*alpha))
		draw_rect(Rect2(tail,-3,lead-tail,6),Color("#fffce0",alpha))
		if arch:
			for side in [-1,1]:
				draw_line(Vector2(3,side*half),Vector2(radius,side*half),Color(col,0.74*alpha),4)
				for k in range(4):
					var x:=fposmod(s*1.4+k*0.25,1.0)*radius
					draw_polyline(PackedVector2Array([Vector2(x-74,half*side),Vector2(x,0),Vector2(x-97,half*side*0.46)]),Color("#d2ffbb",alpha),7)
			draw_colored_polygon(PackedVector2Array([Vector2(lead,0),Vector2(lead-131,-half),Vector2(lead-91,0),Vector2(lead-131,half)]),Color("#fff6cb",alpha))
		else:
			draw_rect(Rect2(lead-47,-12,45,24),Color("#fff9cd",alpha))
			draw_rect(Rect2(lead-12,-7,13,14),Color(col,alpha))
			draw_line(Vector2(lead-128,17),Vector2(lead-63,17),Color("#ff7748",alpha),4)
	draw_set_transform(Vector2.ZERO)
