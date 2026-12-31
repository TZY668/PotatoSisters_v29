extends RefCounted
# Shared atlas playback. No transient nodes, timers, live texture uploads or post-processing.
const SHEET=preload("res://art/visions.png")
const HITS=preload("res://art/bursts.png")
const PALE=Color("#fffbe0")
const GOLD=Color("#ffcc67")
const MINT=Color("#72ffda")
const ROSE=Color("#ff8b8d")
const ACCENTS=[Color("#7bffbd"),Color("#ff8653"),GOLD,Color("#cea3ff"),Color("#6fefff"),MINT,ROSE]

static func spirit(p,id:int,at:Vector2,time:float,width:float,alpha:float,tilt:float=0.0,flip_x:float=1.0,flip_y:float=1.0) -> void:
	if alpha<0.015 or width<3: return
	var frame:=floori(time*16.0)&7
	var dim:=Vector2(width,width*(2.0/3.0))
	p.draw_set_transform(at.round(),tilt,Vector2(flip_x,flip_y))
	p.draw_texture_rect_region(SHEET,Rect2(-dim*0.5,dim),Rect2(frame*192,id*128,192,128),Color(1,1,1,minf(1,alpha)))
	p.draw_set_transform(Vector2.ZERO)

static func impact(p,id:int,at:Vector2,t:float,width:float,alpha:float=1.0,angle:float=0.0) -> void:
	if t<0.0 or t>=1.0 or alpha<0.01: return
	var f:=mini(7,int(t*8.0))
	var a:=alpha*(1.0-smoothstep(0.47,1.0,t))
	var rect:=Rect2(-0.5*width,-0.5*width,width,width)
	if angle==0.0: rect.position+=at.round()
	else: p.draw_set_transform(at.round(),angle)
	p.draw_texture_rect_region(HITS,rect,Rect2(f*96,id*96,96,96),Color(1,1,1,a))
	if angle!=0.0: p.draw_set_transform(Vector2.ZERO)

static func feather(p,at:Vector2,d:Vector2,length:float,tint:Color,a:float) -> void:
	if a<0.01: return
	var n:=d.orthogonal()*length*0.135
	var tail:=at-d*length
	p.draw_colored_polygon(PackedVector2Array([at,tail+n,tail-d*length*0.28,tail-n]),Color(tint,a))
	p.draw_line(at,tail,Color(PALE,a),3.5)

# The attack cone stays in local space. Upright masks are counter-rotated, even when aiming left.
static func invocation(p,id:int,t:float,r:float,axis:float,empowered:bool,low:bool) -> void:
	var side:=1.0 if cos(axis)>=0 else -1.0
	var alpha:=smoothstep(0.0,0.065,t)*(1-smoothstep(0.26,0.50,t))
	var fade:=1.0-smoothstep(0.20,0.50,t)
	var lift:=1.0-pow(1.0-minf(t/0.36,1.0),3)
	match id:
		0:
			var at:=Vector2(r*(0.23+0.56*lift+0.14*t),side*(-136.0-37*sin(t*9)))
			for i in range(3 if low else 6):
				var k:=fposmod(i*0.167+t*1.69,1.0)
				var tail:=at+Vector2(-138.0-k*562,-side*(26+sin(i*2+t*11)*57)*(0.55+k))
				feather(p,tail,Vector2.from_angle(0.21*sin(i*1.7+t*9)),45+41*(1-k),MINT,alpha*(1-k))
			spirit(p,0,at,t,364+lift*117,alpha*0.98,0.12*side*sin(t*8),1,side)
			impact(p,0,Vector2(r,0),t*2.35,277,0.93)
		1:
			var origin:=Vector2(side*(-167-lift*218-103*t),-106-lift*72-52*t).rotated(-axis)
			spirit(p,1,origin,t,275+lift*165,alpha*0.97,-axis)
			# Three slashes rake across the forward face of the true circle.
			for i in range(3):
				var s:=clampf((t-0.019*i)*4.2,0,1)
				var pos:=Vector2(r*(0.64+i*0.13),-r*0.66)
				var d:=Vector2(-0.35,0.94)
				var front:=pos+d*r*1.43*(1-pow(1-s,3))
				var start:=pos+d*r*1.40*s*s
				if s<0.01 or s>=1: continue
				p.draw_line(start,front,Color("#ff5a44",fade*0.54),24)
				p.draw_line(start,front,Color(GOLD,fade),10)
				p.draw_line(start,front,Color(PALE,fade),4)
		2:
			var at:=Vector2(r*(0.61+0.24*lift),0)
			spirit(p,2,at,t,552-180*lift+83*t,alpha*0.88,t*0.38)
			impact(p,2,Vector2(223,0),t*3.6,252,0.95,0.08)
			for i in range(3 if low else 6):
				var k:=t*2.2-i*0.044
				if k<0 or k>1: continue
				var shell:=Vector2(190,0)+Vector2(-(103+i*34)*k,-(352+i*38)*k+505*k*k).rotated(-axis)
				p.draw_set_transform(shell,k*(9+i)+i*1.5-axis)
				p.draw_rect(Rect2(-10,-5,25,11),Color("#aa542a",fade))
				p.draw_rect(Rect2(-10,-5,22,7),Color(GOLD,fade))
				p.draw_rect(Rect2(-9,-5,18,3),Color(PALE,fade))
				p.draw_rect(Rect2(-13,-6,4,12),Color(GOLD,fade))
				p.draw_set_transform(Vector2.ZERO)
		3:
			var center:=Vector2(r,0)
			var pos:=center+Vector2((-193.0+376*t)*side,-118.0-sin(t*5.4)*72).rotated(-axis)
			for i in range(3 if low else 6):
				var a:=TAU*i/(3.0 if low else 6.0)+t*2
				var point:=center+Vector2.from_angle(a)*(120.0+lift*165)
				feather(p,point,Vector2.from_angle(a+1.6),54,GOLD if i%2 else ACCENTS[3],fade)
			spirit(p,3,pos,t,332+lift*113,alpha*0.96,-axis+side*(t-0.22)*1.2,side)
			impact(p,3,center,t*2.36,383,0.95)
		4:
			var at:=Vector2(side*(-287+694*t),-129-95*lift).rotated(-axis)
			spirit(p,4,at,t,310+165*lift,alpha,-axis-0.075*side,side)
			for i in range(3):
				var a:=TAU*i/3-0.8
				var dest:=Vector2.from_angle(a)*r
				var h:=Vector2(39*sin(floor(t*27)+i),-129).rotated(-axis)
				var fork:=PackedVector2Array([dest+3*h,dest+h*1.7,dest+h*1.9+Vector2(79,0).rotated(-axis),dest])
				p.draw_polyline(fork,Color(ACCENTS[4],fade*0.48),16)
				p.draw_polyline(fork,Color(PALE,fade),5)
				impact(p,4,dest,t*2.6,151,0.87)
		5:
			var plunge:=smoothstep(0.13,0.54,t)
			var k:=smoothstep(0,0.14,t)*(1-smoothstep(0.41,0.80,t))
			var pos:=Vector2(r*(0.54+plunge*0.25),side*(60-249*smoothstep(0.12,0.31,t)+23*sin(t*8)))
			spirit(p,5,pos,t,491+143*plunge,k*0.95,side*(0.52*plunge-0.27),1,side)
			if empowered:
				spirit(p,6,Vector2(r*(0.29+plunge*0.49),side*(142+51*sin(t*6))),t,439,k*0.91*smoothstep(0.14,0.33,t),-0.16*side,1,side)
			var hit:=t-0.32
			if hit>=0:
				for i in range(2 if low else 4):
					var x:=float(i)/(1.0 if low else 3.0)
					impact(p,5,Vector2((0.32+0.64*x)*r,0),(hit-x*0.086)/0.37,315+76*x,0.92,x*1.6)

# Ring ornaments point to the real 800-unit edge. The orbit and plunge share the
# combat clock, including slow motion, the sixth wave and the seven/eight-wave relic.
static func sword_sky(p,center:Vector2,t:float,duration:float,duet:bool,low:bool) -> void:
	var u:=clampf(t/maxf(duration,0.001),0,1)
	var rise:=smoothstep(0,0.24,t)
	var fold:=smoothstep(duration-0.31,duration,t)
	var tinge:=rise*(1.0-smoothstep(0.63,1,fold))
	if tinge<0.01: return
	var count:=4 if low else 8
	for i in range(count):
		var theta:=TAU*i/count-0.35*t
		var d:=Vector2.from_angle(theta)
		var c:=ROSE if duet and d.x<0 else MINT
		var radius:=rise*(730-109*fold)
		var k:=center+d*radius
		var a:=tinge*(0.88+sin(t*9+i)*0.12)
		var n:=d.orthogonal()
		var top:=k+d*(68-13*fold)
		p.draw_colored_polygon(PackedVector2Array([k-d*62,k+n*26,top,k-n*26]),Color(c,0.22*a))
		p.draw_polyline(PackedVector2Array([k-d*62,k+n*26,top,k-n*26,k-d*62]),Color(GOLD,a),4)
		p.draw_colored_polygon(PackedVector2Array([k-d*37,k+n*12,k+d*38,k-n*12]),Color(c,a))
		p.draw_line(k-d*21,k+d*22,Color(PALE,a),4)
		for j in [-1,1]:
			var corner:Vector2=k+n*j*65-d*10
			p.draw_polyline(PackedVector2Array([top-d*25,corner,corner+n*57*j-d*15]),Color(c,a),3)
			p.draw_rect(Rect2(corner-Vector2.ONE*5,Vector2.ONE*10),Color(PALE,a))
	if duet:
		for side in [-1,1]:
			var at:=center+Vector2(side*(819-197*rise-350*fold+29*sin(t*5)),-109-76*sin(u*PI)+134*fold)
			var wing:=6 if side<0 else 5
			var tilt:float=-side*(-0.09+0.59*fold-0.13*sin(u*PI))
			spirit(p,wing,at,t+side*0.055,485+rise*99-182*fold,0.93*tinge,tilt,-side)
	else:
		var at:=center+Vector2(588*sin(PI*(1.56*u-0.74))*(1-fold),-142-174*sin(PI*u)+105*fold)
		var tilt:=-0.48*cos(PI*u)+0.62*fold
		spirit(p,5,at,t,621+rise*247-313*fold,0.89*tinge,tilt)

# White-hot core, fragments, then a split wake. No full-screen flashes.
static func crash(p,center:Vector2,t:float,duet:bool,low:bool) -> void:
	if t>=1: return
	var a:=1.0-smoothstep(0.12,0.94,t)
	var spread:=1.0-pow(1.0-t,4)
	var radius:=175.0+628*spread
	if t<0.49:
		impact(p,5,center,t/0.49,571 if duet else 485,0.84,0.78 if duet else 0)
	for sign40 in [-1,1]:
		var c:=ROSE if duet and sign40<0 else MINT
		var at:=center+Vector2(sign40*(radius-137),-38-180*sin(t*PI))
		if duet:
			spirit(p,6 if sign40>0 else 5,at,0.12+t*0.5,271+316*spread,a*0.86*smoothstep(0.03,0.27,t),-sign40*0.32,sign40)
		else:
			var track:=PackedVector2Array()
			var n:=11 if low else 19
			for j in range(n+1):
				var u:=float(j)/n
				var h:=sin(u*PI)*(74+sin(u*12+5*t)*53+u*122)
				var delta:=Vector2(sign40*(122+u*radius*0.84),71-h*spread+u*u*58)
				track.append((center+delta).snapped(Vector2(7,7)))
			p.draw_polyline(track,Color(c,0.34*a),35)
			p.draw_polyline(track,Color(c,a),13)
			p.draw_polyline(track,Color(PALE,a),4)
		var count:=5 if low else 10
		for j in range(count):
			var q:=float(j)/count
			var angle:=-1.3+q*2.73+0.26*t
			var d:=Vector2(sign40*cos(angle),sin(angle))
			var point:=center+d*(radius*(0.52+0.16*(j%4)))+Vector2(0,138*t*t)
			feather(p,point,d,27+65*(1-t),GOLD if j%2 else c,a)

# The outside edges stay beyond the calligraphy. A second silhouette only appears
# when the perfect seal is struck. A failed attempt never shows the success cue.
static func ascent(p,id:int,u:float,perfect:bool,eleven:bool) -> void:
	if u<=0.04: return
	var symbol:int=[0,6,3,5][id]
	for j in range(2 if perfect else 1):
		var beat:=u-0.06-j*0.91
		if beat<0: continue
		var side:float=-1.0 if j==0 else 1.0
		var k:=1-pow(1-minf(1,beat*1.15),3)
		var at:=Vector2(960+side*(1162-403*k+5*sin(beat*2.3)),466-97*k+38*sin(beat*2.2+j))
		var alpha:=smoothstep(0,0.37,beat)
		var angle:=side*(0.18+0.08*sin(beat*3))
		spirit(p,symbol,at,beat*0.58,339+45*k,0.92*alpha,angle,-side)
		if perfect or eleven:
			for i in range(5):
				var h:=fposmod(beat*0.52+i*0.20,1.0)
				var c:=at+Vector2(side*(i*64-128),235-410*h)
				feather(p,c,Vector2.UP.rotated(0.24*sin(i+beat)),31,GOLD,alpha*sin(PI*h))

# The wake is attached to the motion actually travelled, so stopping at a wall
# never paints a path beyond the wall.
static func step(p,id:int,start:Vector2,finish:Vector2,age:float,reduced:bool) -> void:
	var vector:=finish-start
	if vector.length_squared()<36 or age>0.27: return
	var dir:=vector.normalized()
	var n:=dir.orthogonal()
	var t:=maxf(0,age/0.27)
	var fade:=1.0-smoothstep(0.0,0.96,t)
	var hue:Color=ACCENTS[id]
	var width:=minf(1,vector.length()/157.0)
	var base:=start.lerp(finish,t*0.44)
	match id:
		0:
			for sign40 in [-1,1]:
				for i in range(2 if reduced else 4):
					var q:=0.13+i*0.17
					var at:Vector2=base.lerp(finish,q)+n*(sign40*width*(47+sin(q*PI)*48+t*41))
					feather(p,at,dir.rotated(sign40*0.38),47+q*58,MINT if i%2 else GOLD,fade)
		1:
			for j in range(3):
				var at:=finish+n*(j-1)*45*width
				var v:=base+n*(j-1)*91*width-dir*(j%2)*47
				p.draw_line(v,at,Color(hue,0.33*fade),20)
				p.draw_line(v,at,Color(hue,fade),8)
				p.draw_line(v,at,Color(PALE,0.86*fade),3)
		2:
			for j in range(4 if reduced else 6):
				var q:=j/6.0
				var at:=start.lerp(finish,q)+n*(1 if j%2 else -1)*(46+33*t)*width
				p.draw_set_transform(at,dir.angle()+j*2.3+t*6)
				p.draw_rect(Rect2(-10,-6,22,12),Color("#b35031",fade))
				p.draw_rect(Rect2(-10,-6,20,9),Color(GOLD,fade))
				p.draw_rect(Rect2(-10,-6,15,4),Color(PALE,fade))
				p.draw_set_transform(Vector2.ZERO)
				p.draw_line(at-dir*41,at-dir*82,Color(GOLD,fade*0.75),3)
		3:
			var prior:=base
			for j in range(5):
				var q:=(j+1)/5.0
				var point:Vector2=base.lerp(finish,q)+n*(1 if j%2 else -1)*sin(q*PI)*width*(54+t*82)
				p.draw_line(prior,point,Color(hue,fade*0.84),4)
				impact(p,3,point,0.36+0.64*t,73+17*(j%2),fade,j*0.7)
				prior=point
		4:
			for sign40 in [-1,1]:
				var path:=PackedVector2Array([base])
				for j in range(1,8):
					var point:Vector2=base.lerp(finish,j/8.0)+n*(sign40*width*(53+33*sin(j*2.13+floor(age*26))))
					path.append(point.snapped(Vector2(5,5)))
				path.append(finish)
				p.draw_polyline(path,Color(hue,0.48*fade),17)
				p.draw_polyline(path,Color(PALE,fade),4)
		5:
			for j in range(2 if reduced else 4):
				var u:=float(j+1)/(3.0 if reduced else 5.0)
				var at:Vector2=base.lerp(finish,u)+n*sin(PI*u*3)*(37+t*67)*width
				p.draw_set_transform(at,dir.angle(),Vector2(1,0.32))
				p.draw_arc(Vector2.ZERO,18+33*u+53*t,0,TAU,14,Color(GOLD if j%2 else hue,fade),6)
				p.draw_set_transform(Vector2.ZERO)

static func landing(p,id:int,point:Vector2,t:float,r:float,fire:bool,perfect:bool,low:bool) -> void:
	if t<0.0 or t>=1.0: return
	var accent:Color=Color("#ff9649") if fire else ACCENTS[id]
	var alpha:=1-t*t
	var radius:=maxf(2,r*(1-pow(1-t,4)))
	var count:=6 if low else 10
	for i in range(count):
		var angle:=i*TAU/count+t*0.62
		var d:=Vector2.from_angle(angle)
		var edge:=point+d*radius
		p.draw_arc(point,radius,angle+0.08,angle+TAU/count,5,Color(accent,alpha),5)
		p.draw_rect(Rect2(edge-Vector2(5,5),Vector2(10,10)),Color(PALE if i%2 else GOLD,alpha))
		if perfect:
			feather(p,edge+d*(39+41*t),d,52,GOLD,alpha)
	if perfect: p.draw_arc(point,radius+19,0,TAU,36,Color(GOLD,alpha*0.84),4)
	impact(p,id,point,t,r*2.2,alpha*0.87)
