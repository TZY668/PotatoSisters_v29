extends Node2D
const Vis=preload("res://ui/visions.gd")
# Retain only endpoints captured when damage resolves. Never keep a reference to a dead target.
const PAPER:=Color("#fffbe0")
const HONEY:=Color("#ffce64")
const MINT:=Color("#6ffdc7")
const CORAL:=Color("#ff7665")
const ICE:=Color("#62eaff")
const VIOLET:=Color("#c692ff")
const DURATIONS:=[0.23,0.285,0.12,0.39,0.208]
var strokes:Array=[]
var low:=false
var previous:=-1
func _ready() -> void:
	z_index=4
	texture_filter=TEXTURE_FILTER_NEAREST
	set_process(false)
func clear() -> void:
	strokes.clear()
	set_process(false)
	queue_redraw()
func fire(kind:int,from:Vector2,at:Vector2,level:int,extra:float=0.0,flag:int=0) -> void:
	if not get_parent().running: return
	var limit:=18 if Main.mobile_lite else 32
	if strokes.size()>=limit: strokes.pop_front()
	strokes.append([kind,to_local(from),to_local(at),clampi(level,1,5),extra,flag,0.0])
	low=Main.mobile_lite and Main.phone.detail==0
	set_process(true)
	queue_redraw()
func _process(delta:float) -> void:
	for k in range(strokes.size()-1,-1,-1):
		var s:Array=strokes[k]
		s[6]+=delta/DURATIONS[s[0]]
		if s[6]>=1: strokes.remove_at(k)
	if strokes.is_empty():
		clear()
		return
	var tick:=int(get_parent().clock*36)
	if not low or tick!=previous: queue_redraw()
	previous=tick
func _draw() -> void:
	for s in strokes:
		match s[0]:
			0: arrow(s[1],s[2],s[3],s[6])
			1: cut(s[1],s[2],s[3],s[4],s[5],s[6])
			3: star(s[1],s[2],s[3],s[4],s[5],s[6])
			4: lightning(s[1],s[2],s[3],s[5],s[6])
func glint(p:Vector2,r:float,c:Color) -> void:
	if r<2 or c.a<0.02: return
	draw_colored_polygon(PackedVector2Array([p+Vector2(0,-r),p+Vector2(r*0.2,-r*0.2),p+Vector2(r*0.85,0),p+Vector2(r*0.2,r*0.2),p+Vector2(0,r),p+Vector2(-r*0.2,r*0.2),p-Vector2(r*0.85,0),p-Vector2(r*0.2,r*0.2)]),c)
func arrow(a:Vector2,b:Vector2,rank:int,t:float) -> void:
	var path:=b-a
	var r:=path.length()
	var d:=path/maxf(1,r)
	var n:=d.orthogonal()
	var alpha:=1.0-smoothstep(0.25,1,t)
	var front:=b-d*minf(110,r*0.55)*pow(1.0-minf(1,t*3.5),2)
	var start:=a.lerp(front,t*t)
	var accent:=MINT.lerp(Color(Main.HUES[rank-1]),0.19)
	if r<28:
		glint(b,42*(1-t),Color(MINT,alpha))
		return
	draw_line(start,front,Color(accent,alpha*0.20),20+rank*2)
	draw_line(start,front,Color(accent,alpha),6)
	draw_line(start,front,Color(PAPER,alpha),2.5)
	if not low:
		for sign39 in [-1,1]:
			var mid:Vector2=start.lerp(front,0.46)+n*sign39*minf(24,r*0.088)*sin(PI*t)
			draw_polyline(PackedVector2Array([start,mid,front]),Color(MINT,0.58*alpha),3.5)
	draw_set_transform(front,path.angle(),Vector2.ONE*clampf(r/142,0.45,1.0))
	for sign39 in [-1,1]:
		draw_colored_polygon(PackedVector2Array([Vector2(15,0),Vector2(-31,18*sign39),Vector2(-19,0)]),Color(PAPER if sign39==1 else HONEY,alpha))
		draw_colored_polygon(PackedVector2Array([Vector2(-60,0),Vector2(-82,14*sign39),Vector2(-110,14*sign39),Vector2(-91,0)]),Color(accent,alpha))
	draw_rect(Rect2(-98,-3,89,6),Color(PAPER,alpha))
	draw_set_transform(Vector2.ZERO)
	if not low: Vis.impact(self,0,front,t,97+rank*10,0.9,path.angle())
	glint(b,37*alpha,Color(PAPER,alpha))
func cut(p:Vector2,edge:Vector2,rank:int,half:float,flip:int,t:float) -> void:
	var r:=p.distance_to(edge)
	var start:=(edge-p).angle()-flip*half
	var end:=minf(1.0,t*5+0.17)
	var alpha:=1-smoothstep(0.32,1,t)
	var n:=10 if low else 19
	var hue:=CORAL.lerp(Color(Main.HUES[rank-1]),0.21)
	var outer:=PackedVector2Array()
	var inner:=PackedVector2Array()
	var echo:=PackedVector2Array()
	for i in range(n+1):
		var u:=end*i/n
		var d:=Vector2.from_angle(start+2*flip*half*u)
		var width:=sin(u*PI)*(40+rank*3)*(1-t*0.67)
		var pt:=(p+d*r).snapped(Vector2(4,4))
		outer.append(pt)
		inner.append(pt-d*width)
		echo.append(pt-d*(width+29+t*23))
	var band:=outer.duplicate()
	inner.reverse()
	band.append_array(inner)
	# The tapered ends meet the outer edge. Use a non-degenerate strip.
	if end==1.0: band.remove_at(n+1)
	band.remove_at(band.size()-1)
	draw_colored_polygon(band,Color(hue,0.74*alpha))
	draw_polyline(outer,Color(HONEY,alpha),14)
	draw_polyline(outer,Color(PAPER,alpha),6)
	draw_polyline(echo,Color(CORAL,0.75*alpha),4)
	if not low:
		Vis.impact(self,1,outer[n],t,112+10*rank,0.94,start+half*flip)
	for j in range(2 if low else 5):
		var k:=mini(n,2+j*3)
		glint(outer[k]+(outer[k]-p).normalized()*t*34,13+6*(j%2),Color(PAPER,alpha))
func star(a:Vector2,b:Vector2,rank:int,r:float,charged:int,t:float) -> void:
	var alpha:=1-smoothstep(0.23,1,t)
	var c:=HONEY if charged else VIOLET
	var mid:Vector2=(a+b)*0.5-Vector2(0,minf(a.distance_to(b)*0.32,152))
	if t<0.54:
		var path:=PackedVector2Array()
		for k in range(9):
			var u:=lerpf(t*1.75,1,k*0.125)
			path.append(a.lerp(mid,u).lerp(mid.lerp(b,u),u))
		draw_polyline(path,Color(c,(1-t/0.54)*0.39),14)
		draw_polyline(path,Color(PAPER,(1-t/0.54)*0.86),4)
		if not low: glint(path[3],25,Color(PAPER,alpha))
	var orbit:=r*(1.0-0.41*pow(1-t,5))
	draw_circle(b,r,Color(c,0.095*alpha))
	draw_arc(b,r,0,TAU,28,Color(c,0.70*alpha),4)
	var sign39:=PackedVector2Array()
	for j in range(10):
		var angle:=-PI/2+t*0.83+j*PI/5
		var point:=b+Vector2.from_angle(angle)*orbit*(1.0 if j%2==0 else 0.43)
		sign39.append(point)
		if not low and j%2==0: glint(point,14+rank,Color(PAPER,alpha))
	sign39.append(sign39[0])
	draw_polyline(sign39,Color(c,alpha),8)
	draw_polyline(sign39,Color(PAPER,alpha),3)
	glint(b,orbit*(0.66 if charged else 0.36)*(1-t),Color(PAPER,alpha))
	if charged:
		Vis.impact(self,3,b,t,r*1.36,0.94)
		for j in range(5):
			glint(b+Vector2.from_angle(TAU*j/5-t)*r*(1.0-t*0.5),21,Color(VIOLET,alpha))
func lightning(a:Vector2,b:Vector2,rank:int,hop:int,t:float) -> void:
	var pulse:=clampf(t-hop*0.085,0,1)
	var a1:=1-smoothstep(0.15,1,t)
	var tint:=HONEY if hop==1 else ICE
	var points:=PackedVector2Array([a])
	var normal:=(b-a).orthogonal().limit_length(405)*0.064
	var k:=int(pulse*4)+rank
	for i in range(1,8):
		points.append(a.lerp(b,i/8.0)+normal*(0.36+absf(sin(i*1.3+k*5)))*(-1 if i%2==0 else 1))
	points.append(b)
	draw_polyline(points,Color(tint,0.21*a1),20-3*hop)
	draw_polyline(points,Color(tint,a1),9-2*hop)
	draw_polyline(points,Color(PAPER,a1),4 if not hop else 2)
	if not low:
		Vis.impact(self,4,b,t,142-18*hop,0.86,(b-a).angle())
		var split:=points[3]
		draw_polyline(PackedVector2Array([split,split+(b-a)*0.1+normal*0.6,split+(b-a)*0.08+normal,split+(b-a)*0.23+normal*1.85]),Color(tint,0.9*a1),3)
	glint(b,(42-6*hop)*a1,Color(PAPER,a1))
	draw_arc(b,13+49*pulse,0,TAU,12,Color(tint,a1),4)
