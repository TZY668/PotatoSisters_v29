extends Node2D
const LAND=[preload("res://art/land0.png"),preload("res://art/land1.png"),preload("res://art/land2.png"),preload("res://art/land3.png"),preload("res://art/land4.png"),preload("res://art/land5.png"),preload("res://art/land6.png"),preload("res://art/land7.png")]
var ground:Texture2D
var biome:=0
var base:=Node2D.new()
var clock:=0.0
func setup(id:int) -> void:
	biome=id
	ground=LAND[id]
	z_index=-50
	position=Vector2(-192,-192)
	scale=Vector2(4,4)
	texture_filter=TEXTURE_FILTER_NEAREST
	if base.get_parent()==null:
		base.show_behind_parent=true
		base.draw.connect(paint_ground)
		add_child(base)
	base.queue_redraw()
	queue_redraw()
var redraw_wait:=0.0
func _process(delta:float) -> void:
	clock+=delta
	if Main.mobile_lite:
		redraw_wait-=delta/Engine.time_scale
		if redraw_wait>0: return
		redraw_wait=0.16 if Main.phone.detail==0 else 0.08
	queue_redraw()
func paint_ground() -> void:
	if Main.mobile_lite:
		# Four bands of receding terrain instead of individual 24px tiles.
		for j in range(4):
			var light:=0.25+j*0.14
			var tone:=Color(light,light,light*1.15)
			var dx:=90*(4-j)
			var dy:=60*(4-j)
			for x in [-1,0,1]:
				var left:int=x*696
				for y in [-dy,576+dy-60]:
					base.draw_texture_rect_region(ground,Rect2(left,y,696,60),Rect2(0,0,696,24),tone)
			for x in [-dx,696+dx-90]:
				base.draw_texture_rect_region(ground,Rect2(x,-dy+60,90,456+dy*2),Rect2(0,0,72,576),tone)
		base.draw_texture(ground,Vector2.ZERO)
		return
	for x in range(-360,1056,24):
		for y in range(-240,816,24):
			if x>=0 and x<696 and y>=0 and y<576: continue
			var dist:=maxi(maxi(-x,x-672),maxi(-y,y-552))
			var light:=maxf(0.22,0.9-dist/230.0)
			base.draw_texture_rect_region(ground,Rect2(x,y,24,24),Rect2(posmod(x,696),0,24,24),Color(light,light,light*1.15))
	base.draw_texture(ground,Vector2.ZERO)
func _draw() -> void:
	for i in range(5 if biome<4 or biome==5 else 0):
		var t:=fmod(clock*0.52+i*0.2,1.0)
		var p:=Vector2(237+t*20+sin(9*t)*3,172-34*t).round()+ (Vector2(45,171) if biome==5 else Vector2.ZERO)
		draw_rect(Rect2(p,Vector2.ONE*roundf(3+6*t)),Color(0.22,0.15,0.32,0.56*(1-t)))
	for i in range((6 if Main.phone.detail==0 else 12) if Main.mobile_lite else 36):
		var t:=fmod(clock*0.39+0.137*i,1.0)
		var p:=Vector2(60+posmod(i*137,560)+sin(t*6+i)*8,73+posmod(i*81,455)-t*24).round()
		var c:=Color(1,0.97,0.7,0.75*sin(t*PI))
		match biome:
			4:
				p.y+=t*76
				p.x+=sin(t*5)*18
				c=Color("#ffb3df")
				draw_rect(Rect2(p,Vector2(5,2)),c)
			5:
				p.y=12+posmod(i*97,26) if i%2 else 534+posmod(i*79,30)
				draw_rect(Rect2(p,Vector2(8,1)),c)
			6:
				p.y-=35*t
				c=Color("#ffa34b")
			7:
				p=Vector2(348,288)+Vector2.from_angle(i*2.4+clock*0.2)*Vector2(210,170)
				c=Color(0.7,1,1,absf(sin(clock*2+i)))
		draw_rect(Rect2(p,Vector2(3,1)),c)
		draw_rect(Rect2(p+Vector2(1,-1),Vector2(1,3)),c)
