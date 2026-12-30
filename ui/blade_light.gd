extends RefCounted
# Coordinates run from the guard to the tip. No textures, physics nodes or timers.
static func blade(p,at:Vector2,angle:float,length:float,width:float,c:Color,a:float) -> void:
	if a<0.012 or length<2: return
	var x:=Vector2.from_angle(angle)*length
	var y:=Vector2.from_angle(angle+PI/2)*width
	var end:=at+x
	p.draw_line(at,end,Color(c,0.18*a),width*3.6)
	p.draw_colored_polygon(PackedVector2Array([at-y,at+x*0.72-y*0.55,end,at+x*0.72+y*0.55,at+y]),Color(c,a))
	p.draw_colored_polygon(PackedVector2Array([at-y*0.86,end,at]),Color(Color.WHITE,0.93*a))
	p.draw_line(at-x*0.24,at,Color(c,a),width*0.59)
	p.draw_polyline(PackedVector2Array([at+y*2.6+x*0.044,at-x*0.019,at-y*2.6+x*0.044]),Color("#ffda87",a),width*0.62)
	p.draw_circle(at,width*0.66,Color(Color.WHITE,a))
static func bolt(p,start:Vector2,end:Vector2,phase:float,tint:Color,a:float,w:float) -> void:
	if a<=0.01: return
	var points:=PackedVector2Array()
	var n:=(end-start).orthogonal()*0.066
	for k in range(17):
		var u:=k/16.0
		points.append(start.lerp(end,u)+n*(sin(phase+k*13.76)+0.54*cos(phase*4+k*5))*sin(PI*u))
	p.draw_polyline(points,Color(tint,a*0.22),w*4)
	p.draw_polyline(points,Color(tint,a),w)
	p.draw_polyline(points,Color(Color.WHITE,a),maxf(w*0.34,1.0))
	for k in [5,11]:
		var tail:=points[k]+(end-start)*0.17+n*sin(phase+k)*4
		p.draw_polyline(PackedVector2Array([points[k],points[k].lerp(tail,0.45)+n*0.65,tail]),Color(tint,a*0.85),w*0.36)
