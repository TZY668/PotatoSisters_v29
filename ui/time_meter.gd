extends Control
const Ink=preload("res://ui/ink.gd")
const MINT:=Color("#75ffdf")
const GOLD:=Color("#ffd485")
const LIGHT:=Color("#f3f7ff")
var folded:=false
var active:=false
var clock:=0.0
var blend:=0.0
var turn:=0.0
var last_energy:=-1.0
var glint:=0.0
var hero

func _ready() -> void:
	name="TimeMeter"
	mouse_filter=MOUSE_FILTER_IGNORE
	texture_filter=TEXTURE_FILTER_NEAREST
	size=Vector2(1920,1080)

var wait34:=0.0
func _process(dt:float) -> void:
	var arena=get_parent().get_parent()
	hero=arena.player
	var step:=dt/Engine.time_scale
	if active!=arena.focus_active:
		active=arena.focus_active
		turn=1.0
	clock+=step
	blend=move_toward(blend,1.0 if active else 0.0,step*4.5)
	turn=maxf(0,turn-step*2.8)
	if last_energy>=0 and Main.energy>last_energy: glint=1
	last_energy=Main.energy
	glint=maxf(0,glint-step*2)
	wait34-=step
	if not Main.mobile_lite or wait34<=0:
		queue_redraw()
		wait34=0.04 if active or blend>0 else 0.09

func text_at(at:Vector2,s:String,px:int,col:Color,width:int,align:int=HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(preload("res://art/tianwai.res"),at,s,align,width,px,col)

func _draw() -> void:
	if not is_instance_valid(hero): return
	if blend>0:
		# Keep all full-opacity effects outside the play area.
		for side in [0,1]:
			draw_set_transform(Vector2(1920*side,0),0,Vector2(1-2*side,1))
			for j in range(6 if Main.mobile_lite else 22):
				var f:=1.0-float(j)/22
				draw_rect(Rect2(8*j,0,8,1080),Color(0.15,0.12,0.38,0.67*f*f*blend))
			draw_rect(Rect2(0,0,4,1080),Color(MINT,0.9*blend))
			for i in range(12 if Main.mobile_lite else 40):
				var major:=i%5==0
				var y:=fposmod(i*27+clock*24,1080)
				draw_rect(Rect2(5,y,23 if major else 8,3),Color(MINT,blend*(0.76 if major else 0.32)))
			for i in range(4 if Main.mobile_lite else 13):
				var pos:=Vector2(34+i*37%92,fposmod(i*87-clock*(30+i*4),1080))
				var c:=Color(MINT,blend*(0.4+0.25*sin(clock*3+i)))
				draw_rect(Rect2(pos-Vector2(2,6),Vector2(4,12)),c)
				draw_rect(Rect2(pos-Vector2(6,2),Vector2(12,4)),c)
		draw_set_transform(Vector2.ZERO)
		var center:Vector2=hero.get_global_transform_with_canvas().origin
		var radius:=108+240*pow(1-turn,2.0)
		if turn>0: draw_arc(center,radius,0,TAU,88,Color(MINT,turn*blend*0.56),3)
		for i in range(12):
			var v:=Vector2.from_angle(i*TAU/12+clock*0.32)
			draw_line(center+v*95,center+v*(108 if i%3==0 else 101),Color(MINT,0.64*blend),3)
	if folded: return
	var hue:Color=Color("#b9afff").lerp(MINT,blend) if Main.energy>0 else Color("#ed957d")
	Ink.plate(self,Rect2(34,302,411,95),hue.lerp(LIGHT,glint))
	var mid:=Vector2(79,349)
	draw_arc(mid,32,-PI/2,1.5*PI,48,Color("#3d4164"),4)
	if Main.energy>0:
		draw_arc(mid,32,-PI/2,TAU*Main.energy/100-PI/2,48,hue,4)
	draw_set_transform(mid,PI*turn*turn)
	draw_texture_rect(Ink.texture("glass",MINT),Rect2(-17,-20,34,40),false)
	draw_set_transform(Vector2.ZERO)
	text_at(Vector2(128,337),"子弹时间",24,LIGHT,110)
	text_at(Vector2(242,336),"左键",18,Color("#acaed4"),56)
	var seconds:=Main.energy/Main.drain_rate()
	text_at(Vector2(296,338),"%.1f 秒"%seconds if Main.energy>0 else "已耗尽",27,hue,130,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_rect(Rect2(128,350,295,14),Color("#343853"))
	var fill:=295*Main.energy/100
	if fill>0.0:
		draw_rect(Rect2(128,350,fill,14),hue)
		draw_rect(Rect2(128,350,fill,4),LIGHT)
		draw_rect(Rect2(126+fill,347,4,20),LIGHT)
	for i in range(1,10):
		draw_rect(Rect2(128+29.5*i,350,2,14),Color("#141830"))
	text_at(Vector2(128,386),"%.1f%%   ·   每秒消耗 %.1f%%"%[Main.energy,Main.drain_rate()] if Main.energy>0 else "使用「武士-零」补充能量",17,Color("#d4d7ed"),290)
	var state:String="击败首领解锁" if not Main.active_ready() else ("就绪" if hero.arc_cd<=0 else "%.1f 秒"%hero.arc_cd)
	Ink.plate(self,Rect2(34,401,411,46),Color("#615978"))
	var accent:=Color(["65ffce","ff90b2","ffce72","d7acff","5feaff","75ffdd"][Main.job])
	if Main.job==5:
		draw_set_transform(Vector2(61,424),-0.72)
		draw_texture_rect(Ink.texture("jade"),Rect2(-23,-9,46,18),false)
		draw_set_transform(Vector2.ZERO)
	else: draw_texture_rect_region(hero.POSES[Main.job],Rect2(40,403,42,42),Rect2(224,16,32,32))
	var skill_name:String=Main.ACTIVE_NAMES[Main.job]
	if Main.job==5 and Main.relic("lanterns")==3 and Main.active_ready(): skill_name="断潮"
	text_at(Vector2(87,432),("职业 " if Main.mobile_lite else "右键 ")+skill_name+(" Lv.%d"%Main.skill_level() if Main.active_ready() else ""),20,accent,208)
	if Main.active_ready():
		draw_rect(Rect2(44,442,390*clampf(1-hero.arc_cd/hero.arc_period(),0,1),3),accent)
	text_at(Vector2(230,432),state,20,LIGHT,193,HORIZONTAL_ALIGNMENT_RIGHT)
