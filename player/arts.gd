extends Node2D
const UI=preload("res://ui/sky.gd")
const Tale=preload("res://ui/moon_story.gd")
const CHAPTERS=Tale.CHAPTERS
const POEM=Tale.POEM
var tide
const STAGES=["炼气","筑基","金丹","元婴","化神"]
const PATHS=[
	[["青萍剑匣","第三剑穿阵范围加宽\n穿阵伤害提高至 95%","剑"],["回春玉露","每次开剑阵回复 3 点生命\n满血时保留护体效果","露"]],
	[["引雷印","每次踏云额外回复 12 剑意\n更快开启剑阵","雷"],["定风珠","每次踏云追加 0.38 秒保护\n穿越弹幕时更从容","风"]],
	[["登天令","剑阵增加两轮剑雨\n结局走向 · 登舰","天"],["渡人灯","开阵保护延长至 2.4 秒\n结局走向 · 接渡","灯"]]]
const PALETTE=["64ffe1","ff906c","ffd46a","cf9cff","67dfff","89ffdb"]
const JADE=Color("#80ffe0")
const GOLD=Color("#ffda82")
var arena
var hero
var camera:Camera2D
var hits:Array=[]
var blades:Array=[]
var clock:=0.0
var shake:=0.0
var lockout:=0.0
const FX=preload("res://ui/blade_light.gd")
var shock_axis:=Vector2.RIGHT
var shock_age:=0.0
var peak:=0.0
var duration:=0.0
var home_zoom:=Vector2.ONE
const INK36=preload("res://ui/ink.gd")
const MOTIFS=[
["......ww","....wccw","...wccw.","..wcww..",".wcwc...","cc.w....","c......."],
["........","......ww",".....wwr","....wwr.","...wwr..","..wwr...","wwwr....","rr......"],
["...g....","...ww...","g..ww..g",".gwwwwg.","..wwww..",".gwwwwg.","g..ww..g","...g...."],
["...ww...","...ww...",".ppwwpp.","wwwggwww","wwwggwww",".ppwwpp.","...ww...","...ww..."],
["....ccww","...ccww.","..ccww..",".wwwww..","...wcc..","..wcc...",".wcc....","wc......"],
["...ww...","..wccw..","..wccw..","..wccw..","..wccw..","gggwwggg","...gg...","...ww..."]]
var mark:Texture2D
var casting:=0.0
var cast_dir:=Vector2.RIGHT
var cast_at:=Vector2.ZERO
func make_mark() -> void:
	var im:=Image.create(8,8,false,Image.FORMAT_RGBA8)
	for y in range(MOTIFS[Main.job].size()):
		for x in range(8):
			var k:String=MOTIFS[Main.job][y][x]
			if k!=".": im.set_pixel(x,y,Color({"c":"64ffce","w":"fffce1","p":"cd88ff","r":"ff685f","g":"ffb949"}[k]))
	mark=ImageTexture.create_from_image(im)

var dash_from:=Vector2.ZERO
var dash_left:=0.0
var strike_left:=0.0
var strike_center:=Vector2.ZERO
var rain_span:=0.0
var running:=false
var crest_left:=0.0
var crest_at:=Vector2.ZERO
var crest_color:=Color.WHITE
var stage:=0
var ult:=0.0
var wave_count:=0
var delay:=0.0
var banner:=0.0
var notice:Label
var meter:Button
var wave:=0
var trial:int=0
var picking:=false
var last_q:=-1
var lit:=false
var panel:CanvasLayer
var fail:Label
func _ready() -> void:
	name="Arts"
	arena=get_parent()
	hero=arena.player
	camera=hero.get_node("Camera2D")
	home_zoom=camera.zoom
	texture_filter=TEXTURE_FILTER_NEAREST
	make_mark()
	z_index=20
	if Main.job!=5: return
	tide=preload("res://player/tide.gd").new()
	tide.name="ThreeLights"
	add_child(tide)
	meter=Button.new()
	meter.name="SwordIntent"
	meter.position=Vector2(694,174)
	meter.size=Vector2(532,70)
	meter.focus_mode=Control.FOCUS_NONE
	meter.pressed.connect(unleash)
	arena.game_ui.add_child(meter)
	meter.hide()
	notice=UI.words(arena.game_ui,"",Rect2(521,295,878,62),35,GOLD,true)
	notice.add_theme_constant_override("outline_size",10)
	notice.add_theme_color_override("font_outline_color",Color("#10162d"))
	notice.hide()
func begin(n:int) -> void:
	wave=n
	running=true
	if Main.job!=5: return
	Main.init_dao()
	stage=Main.relic("cult")
	last_q=-1
	meter.show()
	tide.begin()
	if Main.relic("realm")<stage+1:
		Main.relics.realm=stage+1
		if stage>0: charge(Main.SPIRIT_GAIN[stage-1])
		if stage>0: say(Main.realm_title()+"    剑意 +%d"%Main.SPIRIT_GAIN[stage-1])
		SoundManager.play_sfx("heaven",-13,1.25)
	refresh()
func stop() -> void:
	running=false
	crest_left=0
	ult=0
	dash_left=0
	strike_left=0
	wave_count=0
	casting=0
	calm()
	hits.clear()
	blades.clear()
	if meter:
		tide.stop()
		meter.hide()
		notice.hide()
		banner=0
	queue_redraw()
func say(t:String) -> void:
	notice.text=t
	notice.show()
	notice.modulate.a=1
	banner=1.65
func refresh() -> void:
	var q:=Main.relic("qi")
	if q==last_q and lit==(Main.relic("lanterns")==3): return
	lit=Main.relic("lanterns")==3
	if last_q<0 or (last_q==100)!=(q==100): UI.style(meter,q==100,22,JADE)
	if q==100 and last_q>=0 and last_q!=100: SoundManager.play_sfx("ready",-14,1.13)
	last_q=q
	var grade:=Main.root_grade(wave)
	var root_text:String=Main.ROOTS[grade]+("·租" if grade>Main.relic("root33") else "")
	var skill:="同舟" if Main.relic("lanterns")==3 else "万剑归宗"
	var state:=(("点按 " if Main.mobile_lite else "E ")+skill) if q>=100 else "剑意 %d"%q
	meter.text=Main.realm_title()+"  /  "+root_text+"  /  "+state
func charge(n:float) -> void:
	if running and Main.job==5:
		Main.relics.qi=clampf(float(Main.relics.get("qi",0.0))+n,0.0,100.0)
func calm() -> void:
	shake=0
	peak=0
	if is_instance_valid(camera):
		camera.offset=Vector2.ZERO
		camera.zoom=home_zoom
		camera.force_update_scroll()
func kick(amount:float,axis:Vector2=Vector2.ZERO) -> void:
	if not running or Main.shake_level()==0: return
	if amount<4 and lockout>0: return
	var scale36:float=[0.0,0.60,1.0,1.36][Main.shake_level()]
	var power:=minf(46,amount*scale36*(1.45 if amount>=9 else 1.16))
	if power<shake: return
	duration=0.12 if amount<4 else 0.19 if amount<9 else 0.33 if amount<18 else 0.48
	peak=power
	shake=power
	shock_age=0
	shock_axis=axis.normalized() if axis.length_squared()>0.001 else Vector2.from_angle(clock*15)
	lockout=0.14
func shake_frame(dt:float) -> void:
	if shake<=0: return
	if Main.shake_level()==0 or shock_age>=duration:
		calm()
		return
	var t:=shock_age
	var f:=1.0-t/duration
	var jitter:=shock_axis*cos(t*46)+shock_axis.orthogonal()*sin(t*71)*0.59
	shake=peak*f*f
	camera.offset=(jitter*shake).round()
	var zoom_kick:=minf(0.055,maxf(0,peak-8)*0.0016)*f*f
	camera.zoom=home_zoom*(1+zoom_kick)
	camera.force_update_scroll()
	shock_age+=dt
func sword_impact(origin:Vector2,axis:Vector2) -> void:
	crest(origin+axis*416)
	crest_color=GOLD
	kick(24.0,-axis)
	SoundManager.play_sfx("heaven",-7,0.75)
func impact(at:Vector2,heavy:bool,boss:bool) -> void:
	if not running: return
	if hits.size()<(10 if Main.mobile_lite else 26):
		hits.append([at,0.0,1.38 if heavy else 0.84,clock*7.0])
	kick(14.0 if boss else 3.5 if heavy else 1.4,hero.global_position-at)
func dash() -> void:
	if Main.job!=5: return
	dash_from=to_local(hero.global_position)
	dash_left=0.38
	if tide: tide.return_blades()
	kick(3.8,-hero.dash_dir)
	charge(24 if Main.relic("dao2")==1 else 12)
	if Main.relic("dao2")==2: hero.grace_time=maxf(hero.grace_time,0.70)
	if Main.element_is(4): hero.grace_time=maxf(hero.grace_time,0.57+(0.38 if Main.relic("dao2")==2 else 0.0))
func crest(at:Vector2) -> void:
	crest_at=to_local(at)
	crest_left=0.38
	crest_color=Color(PALETTE[Main.job])
func ascend_layer() -> void:
	if not running: return
	last_q=-1
	refresh()
	crest(hero.global_position)
	crest_color=GOLD if Main.layer()>=10 else JADE
	say("行气周天    ◆    "+Main.realm_title())
	SoundManager.play_sfx("ready",-17,1.07+Main.layer()*0.025)
func release_skill(empowered:bool=false) -> void:
	crest(hero.global_position)
	casting=0.56
	cast_dir=hero.aim
	cast_at=to_local(hero.global_position)
	kick(float([10,13,10,11,13,7][Main.job]),-hero.aim)
	if Main.job==5:
		charge(25)
		say("断 潮" if empowered else "一 剑 开 天")
		SoundManager.play_sfx("heaven",-9,1.45)
func fly(start:Vector2,target:Node2D,damage:float,third:bool) -> void:
	if not running or not is_instance_valid(target): return
	var to:=target.global_position
	var axis:=start.direction_to(to)
	if axis==Vector2.ZERO: axis=Vector2.RIGHT
	var end:=start+axis*maxf(1030,start.distance_to(to)+60) if third else to
	if blades.size()<14: blades.append([start,end,0.0,third])
	var bonus:=1.0+stage*0.055+0.025*Main.root_grade(wave)+(0.12 if Main.element_is(0) else 0.0)
	SoundManager.play_sfx("sword",-16,1.36 if third else 1.08)
	if third and tide: tide.light()
	target.enemy_hurt(damage*bonus*((1.45+0.15*Main.relic("jade")) if third else 1.0))
	if not running or not third: return
	kick(6,-axis)
	var upgraded:=Main.relic("dao1")==1
	for foe in get_tree().get_nodes_in_group("enemy"):
		if foe==target or foe.is_queued_for_deletion(): continue
		var near:=Geometry2D.get_closest_point_to_segment(foe.global_position,start,end)
		if near.distance_squared_to(foe.global_position)<(14400 if upgraded else 4900):
			foe.enemy_hurt(damage*bonus*(0.95 if upgraded else 0.65))
			if not running: break
func _unhandled_key_input(e:InputEvent) -> void:
	if Main.job==5 and e is InputEventKey and e.keycode==KEY_E and e.pressed and not e.echo:
		unleash()
		get_viewport().set_input_as_handled()
func unleash() -> void:
	if Main.job!=5 or not running or get_tree().paused or arena.is_game_over or ult>0: return
	if Main.relic("qi")<100:
		say("剑意未满   ·   击杀 +6   /   踏云 +%d"%[24 if Main.relic("dao2")==1 else 12])
		return
	Main.relics.qi=20.0 if stage>=4 else 0.0
	refresh()
	tide.duet=tide.spend()
	ult=2.15
	wave_count=(7 if Main.relic("dao3")==1 else 5)+(1 if stage>=2 else 0)
	if wave_count==8: ult=2.45
	rain_span=0.22+0.26*(wave_count-1)
	delay=0.22
	hero.grace_time=maxf(hero.grace_time,(2.4 if Main.relic("dao3")==2 else 0.85)+(0.5 if stage>=3 else 0.0))
	if Main.element_is(1): hero.heal(2)
	if Main.relic("dao1")==2: hero.heal(3)
	say("同 舟    /    双 剑 合 璧" if tide.duet else "万 剑 归 宗")
	kick(19,Vector2.DOWN)
	SoundManager.play_sfx("heaven",-6)
	for shot in get_tree().get_nodes_in_group("hostile_shots"):
		if shot.global_position.distance_squared_to(hero.global_position)<=640000: shot.queue_free()
func rain() -> void:
	wave_count-=1
	delay+=0.26
	var radius:=800.0
	var center:Vector2=hero.global_position
	if wave_count==0:
		strike_center=to_local(center)
		strike_left=0.64
		if tide.duet: tide.phase=0.58
		crest(center)
		crest_color=GOLD
		kick(26,Vector2.DOWN)
		SoundManager.play_sfx("heaven",-10,0.72)
	elif wave_count%2==0: kick(5.0,Vector2.DOWN)
	var origin:=center+Vector2.from_angle(clock*5)*470
	var drawn:=0
	for foe in get_tree().get_nodes_in_group("enemy"):
		if foe.is_queued_for_deletion() or center.distance_squared_to(foe.global_position)>radius*radius: continue
		if drawn<(3 if Main.mobile_lite else 7) and blades.size()<18:
			blades.append([origin,foe.global_position,0.0,true])
			drawn+=1
		var finisher:=3.0 if tide.duet and wave_count==0 else 1.0
		if finisher>1.0: tide.sever_chain(foe)
		foe.enemy_hurt(finisher*(3.4+stage*1.25)*(1.18 if Main.element_is(3) else 1.0)*pow(1.24,hero.weapon_level-1))
		if not running: return
func _process(dt:float) -> void:
	if not running: return
	var real:=dt/Engine.time_scale
	clock+=dt
	lockout=maxf(0,lockout-real)
	shake_frame(real)
	var dirty:=casting>0 or not hits.is_empty() or not blades.is_empty() or crest_left>0
	casting=maxf(0,casting-dt)
	dash_left=maxf(0,dash_left-dt)
	strike_left=maxf(0,strike_left-dt)
	crest_left=maxf(0,crest_left-dt)
	for i in range(hits.size()-1,-1,-1):
		hits[i][1]+=dt
		if hits[i][1]>=0.26: hits.remove_at(i)
	for i in range(blades.size()-1,-1,-1):
		blades[i][2]+=dt
		if blades[i][2]>=0.3: blades.remove_at(i)
	if Main.job==5:
		charge(dt*(4+int(Main.talents[2])+(1 if stage>=1 else 0)+(2 if Main.element_is(2) else 0)))
		refresh()
		if banner>0:
			banner=maxf(0,banner-real)
			notice.modulate.a=minf(1,banner*3)
			notice.visible=banner>0
		if ult>0:
			ult=maxf(0,ult-dt)
			delay-=dt
			while running and wave_count>0 and delay<=0: rain()
		dirty=true
	if dirty: queue_redraw()
func _draw() -> void:
	if not running: return
	if casting>0: pixel_cast()
	if crest_left>0:
		var progress:=1.0-crest_left/0.38
		var radius:=88+190*(1-pow(1.0-progress,3))
		var hue:=Color(crest_color,1-progress)
		for j in range(6):
			var start:=j*PI/3+progress*0.7
			draw_arc(crest_at,radius,start,start+0.76,10,hue,5)
			var d:=Vector2.from_angle(start)
			draw_line(crest_at+d*(radius-35),crest_at+d*(radius+20),hue,7)
			draw_rect(Rect2(crest_at+d*radius-Vector2(5,5),Vector2(10,10)),Color(Color.WHITE,1-progress))
	if Main.job==5:
		var pos:=to_local(hero.global_position)
		if dash_left>0: wind_step(pos)
		if ult>0: formation(pos)
		if strike_left>0: final_cut()
		if ult<=0:
			var aura:=JADE
			if Main.root_grade(wave)>0 and Main.relic("element")>=0:
				aura=Color(Main.ROOT_COLORS[Main.relic("element")])
			for i in range(stage+2):
				var theta:=clock*1.7+TAU*i/(stage+2)
				var a:=pos+Vector2(cos(theta)*106,sin(theta)*29+61)
				draw_line(a,a+Vector2(-sin(theta)*26,cos(theta)*8),Color(aura,0.84),4)
				draw_rect(Rect2(a-Vector2.ONE*3,Vector2.ONE*6),GOLD)
		for blade in blades:
			var a:=to_local(blade[0])
			var b:=to_local(blade[1])
			var t:float=blade[2]/0.3
			var front:=a.lerp(b,minf(1,t*3.4))
			var back:=a.lerp(b,t*t)
			var c:=GOLD if blade[3] else JADE
			draw_line(back,front,Color(c,0.24*(1-t)),22)
			draw_line(back,front,Color(c,1-t),6)
			if blade[3] and front.distance_squared_to(back)>4:
				FX.blade(self,front-(b-a).normalized()*112,(b-a).angle(),139,9,GOLD,1-t)
			if blade[3]:
				var normal:=(b-a).normalized().orthogonal()*42*sin(PI*t)
				for sign34 in [-1,1]:
					var mid:Vector2=back.lerp(front,0.5)+sign34*normal
					draw_polyline(PackedVector2Array([back,mid,front]),Color(GOLD,0.65*(1-t)),3)
			sword(front,(b-a).angle(),0.95,1-t)
	for h in hits:
		var at:=to_local(h[0])
		var t:float=h[1]/0.26
		var c:=Color(PALETTE[Main.job],1-t)
		var r:float=(20+62*t)*h[2]
		var a:float=h[3]
		var size36:=36.0+21.0*(1.0-t)
		var spot:=(at+Vector2.from_angle(a)*r*0.8).snapped(Vector2(5,5))
		draw_texture_rect(mark,Rect2(spot-Vector2.ONE*size36/2,Vector2.ONE*size36),false,Color(1,1,1,1-t))
		match Main.job:
			0:
				for i in range(4):
					var d:=Vector2.from_angle(a+i*PI/2)
					draw_line(at+d*r*0.42,at+d*r,c,5)
				draw_arc(at,r*0.63,0,TAU,16,c,3)
			1:
				for i in [-1,1]:
					var d:=Vector2.from_angle(i*0.78)
					draw_line(at-d*r,at+d*r,c,8*(1-t)+1)
			2:
				for i in range(6):
					var d:=Vector2.from_angle(a+i*TAU/6)
					draw_rect(Rect2(at+d*r,Vector2(8,8)),c)
					draw_line(at+d*r*0.56,at+d*r,c,3)
			3:
				for i in range(5):
					draw_line(at+Vector2.from_angle(a+i*TAU/5)*r,at+Vector2.from_angle(a+(i+2)*TAU/5)*r,c,4)
			4:
				for i in range(3):
					var d:=Vector2.from_angle(a+i*TAU/3)
					draw_polyline(PackedVector2Array([at,at+d*r*0.44+d.orthogonal()*19,at+d*r*0.55,at+d*r*1.25]),c,5)
			5:
				var cut:=Vector2.from_angle(a)*r*1.43
				draw_line(at-cut,at+cut,Color(JADE,0.27*(1-t)),16)
				draw_line(at-cut,at+cut,Color(Color.WHITE,1-t),3)
				for i in range(6):
					var d:=Vector2.from_angle(a+i*TAU/6)
					draw_line(at+d*r*0.25,at+d*r,c if i%2 else Color(GOLD,1-t),5)
		draw_rect(Rect2(at-Vector2.ONE*5,Vector2.ONE*10),Color(Color.WHITE,1-t))
func sword(at:Vector2,angle:float,s:float,alpha:float) -> void:
	draw_set_transform(at,angle,Vector2.ONE*s)
	draw_texture_rect(preload("res://ui/ink.gd").texture("jade"),Rect2(-84,-18,102,36),false,Color(1,1,1,alpha))
	draw_set_transform(Vector2.ZERO)
func formation(pos:Vector2) -> void:
	var t:=(2.45 if stage>=2 and Main.relic("dao3")==1 else 2.15)-ult
	var f:=minf(1,minf(ult*3,t*6))
	var radius:=minf(1,t*4.5)*800
	var hue:=Color(Main.ROOT_COLORS[Main.relic("element")]) if Main.root_grade(wave)>0 else JADE
	var descend:=smoothstep(rain_span-0.29,rain_span,t)
	if t<rain_span and not tide.duet:
		var hilt:=pos-Vector2(0,811-576*descend)
		FX.blade(self,hilt,PI/2,218+326*(1-descend),19+6*descend,GOLD,f)
		for side in [-1,1]:
			var at:=pos+Vector2(side*(510-365*descend),-480)
			draw_line(at,hilt+Vector2(0,139),Color(hue,0.54*f),4)
			for j in range(3):
				FX.blade(self,at+Vector2(-side*j*67,j*62),PI/2+side*0.52,145,8,hue,f)
	var n:=10 if Main.mobile_lite else 20
	for j in range(6):
		var tip:=j*TAU/6-t*1.7
		draw_arc(pos,radius*0.28,tip,tip+0.74,10,Color(hue,0.75*f),6)
		sword(pos+Vector2.from_angle(tip)*radius*0.28,tip-PI/2,1.05,f)
	for j in range(n):
		var u:=fmod(t*1.75+j*0.618,1.0)
		var base:=pos+Vector2.from_angle(j*TAU/n)*radius*(0.33+0.37*sin(j*2.1))
		var point:=base+Vector2(88,-450)*(1.0-u)
		draw_line(point,point+Vector2(30,-154),Color(GOLD if Main.relic("perfect34")>0 else hue,f*sin(u*PI)*0.65),5)
		sword(point,1.76,1.15,f*sin(PI*u))
	for j in range(3):
		var r:float=radius*[0.36,0.61,0.77][j]
		draw_arc(pos,r,0,TAU,64,Color(JADE,0.48*f),4)
		draw_arc(pos,r+10,0,TAU,64,Color(GOLD,0.36*f),2)
	for i in range(n):
		var angle:=i*TAU/n+t*0.78
		var d:=Vector2.from_angle(angle)
		sword(pos+d*radius*(0.58+0.09*sin(t*9+i)),angle+PI,1.6,f)
		draw_line(pos+d*radius*0.78,pos+d*radius*0.83,Color(GOLD,f),5)
		if i%2==0: draw_line(pos+d*radius*0.36,pos+Vector2.from_angle(angle+2*PI/3)*radius*0.36,Color(JADE,0.38*f),3)
	for i in range(8):
		var theta:=i*PI/4-t*0.8
		var a:=pos+Vector2.from_angle(theta)*radius*0.46
		draw_string(preload("res://art/tianwai.res"),a-Vector2(19,-14),"乾兑离震巽坎艮坤"[i],HORIZONTAL_ALIGNMENT_CENTER,42,36,Color(GOLD,f))
func pixel_cast() -> void:
	var u:=1.0-casting/0.56
	var hue:=Color(PALETTE[Main.job])
	var span:=12 if Main.mobile_lite else 21
	for i in range(span):
		var a:=TAU*i/span
		var d:=Vector2.from_angle(a)
		var p:=cast_at
		match Main.job:
			0: p+=cast_dir*(850*u+i%3*83)+cast_dir.orthogonal()*sin(a+u*7)*105*(1-u)
			1: p+=d.rotated(u*1.5)*(80+360*u)
			2: p+=cast_dir.rotated((i%7-3)*0.2)*(170+u*490+i%3*67)
			3: p+=d.rotated(-u)*(200+92*sin(u*PI+i*0.3))+cast_dir*250*u
			4: p+=d*(105+u*292+sin(i*23+u*19)*38)
			5: p+=cast_dir*(90+i*705.0/span)-Vector2(0,160*sin(u*PI)+42*cos(a))
		p=p.snapped(Vector2(6,6))
		var width:=24+6*(i%4)
		draw_texture_rect(mark,Rect2(p-Vector2.ONE*width*0.5,Vector2.ONE*width),false,Color(1,1,1,1-u*u))
		draw_rect(Rect2(p-Vector2(13,18),Vector2(6,6)),Color(hue,1-u))
func wind_step(pos:Vector2) -> void:
	var alpha:=minf(1,dash_left*4.8)
	var line:=pos-dash_from
	if line.length_squared()<4: return
	var lateral:=line.normalized().orthogonal()
	for i in range(-1,2):
		var wing:=lateral*i
		var trail:=PackedVector2Array([dash_from+wing*42,dash_from+line*0.43+wing*65,pos+wing*18])
		draw_polyline(trail,Color(JADE,alpha*0.21),16)
		draw_polyline(trail,Color(GOLD if i==0 else JADE,alpha),3)
		FX.blade(self,pos+wing*51-line.normalized()*95,line.angle(),94,5,JADE,alpha)
func final_cut() -> void:
	var t:=1.0-strike_left/0.64
	var power:=1.0-t
	var p:=strike_center
	var r:float=800*(1-pow(1-t,3))
	if t<0.54 and not tide.duet:
		for side in [-1,1]:
			FX.bolt(self,p+Vector2(side*336,-740),p,floor(t*10)+side,GOLD,1-t/0.54,9)
		draw_set_transform(p,PI/2)
		draw_texture_rect(INK36.texture("great",GOLD),Rect2(-605,-134,620,268),false,Color(1,1,1,1-t/0.54))
		draw_set_transform(Vector2.ZERO)
	for i in range(12):
		var a:=i*PI/6
		var d:=Vector2.from_angle(a)
		draw_arc(p,r+2,a,a+0.477,10,Color(GOLD,power),6)
		draw_arc(p,r*0.91+2,a,a+0.40,10,Color(JADE,power),3)
		FX.blade(self,p+d*r*0.83,a,120,6,GOLD,power)
func offer(n:int) -> bool:
	if n not in [5,10,15]: return false
	if is_instance_valid(panel): return true
	trial=int(n/5.0)
	if Main.relic("dao"+str(trial))!=0: return false
	panel=CanvasLayer.new()
	panel.layer=145
	panel.process_mode=Node.PROCESS_MODE_WHEN_PAUSED
	arena.dispenser=panel
	arena.get_node("scene_update").process_mode=Node.PROCESS_MODE_DISABLED
	arena.add_child(panel)
	var bg:=UI.icon(panel,preload("res://art/xian.png") if Main.endless else preload("res://ui/ferry.gd").panorama(trial),Rect2(0,0,1920,1080 if Main.endless else 628))
	bg.stretch_mode=TextureRect.STRETCH_SCALE
	var shade:=ColorRect.new()
	if not Main.endless:
		var base:=ColorRect.new()
		base.color=Color("#071625")
		base.position.y=625
		base.size=Vector2(1920,455)
		panel.add_child(base)
	shade.color=Color("#05122caa")
	shade.size=Vector2(1920,1080)
	panel.add_child(shade)
	var chapter_title:String=["桥头","雷阵","雾渡"][trial-1] if not Main.endless else "法宝"
	UI.words(panel,"第 %d 波    /    "%n+chapter_title,Rect2(0,45,1920,68),35,JADE,true)
	if not Main.endless:
		UI.words(panel,POEM[trial],Rect2(0,162,1920,69),39,UI.TEXT,true)
		UI.words(panel,Tale.ANSWER[trial],Rect2(0,256,1920,72),44,GOLD,true)
	else:
		UI.words(panel,"择一件法宝",Rect2(0,175,1920,96),65,GOLD,true)
	for i in range(2):
		var entry:Array=PATHS[trial-1][i]
		var c:=GOLD if i==0 else JADE
		var x:=269+i*720
		UI.panel(panel,Rect2(x,413,662,462),Color("#0d2235ef"),c)
		UI.words(panel,"◇    "+entry[2]+"    ◇",Rect2(x,438,662,75),40,c,true)
		UI.words(panel,entry[0],Rect2(x,511,662,84),52,UI.TEXT,true)
		UI.words(panel,entry[1].split("\n")[0] if Main.endless and trial==3 else entry[1],Rect2(x,604,662,124),29,c,true)
		var btn:=Button.new()
		btn.position=Vector2(x+77,746)
		btn.size=Vector2(508,87)
		btn.text="收下"+entry[0] if Main.endless else Tale.ACTIONS[trial-1][i]
		UI.style(btn,false,31,c)
		panel.add_child(btn)
		btn.pressed.connect(choose.bind(i))
		if i==0: btn.grab_focus()
	fail=UI.words(panel,"选择后获得对应法宝    /    本局一直生效",Rect2(0,910,1920,72),28,UI.TEXT,true)
	SoundManager.play_sfx("heaven",-13,0.82)
	return true
func choose(i:int) -> void:
	if picking or not is_instance_valid(panel): return
	picking=true
	var key:="dao"+str(trial)
	Main.relics[key]=i+1
	if not Main.save_game(hero,trial*5+1,false):
		Main.relics.erase(key)
		fail.text="存档失败，请再次选择。"
		picking=false
		return
	panel.hide()
	panel.queue_free()
	panel=null
	arena.dispenser=null
	picking=false
	arena.get_node("scene_update").process_mode=Node.PROCESS_MODE_WHEN_PAUSED
	arena.call_deferred("_on_scene_update_continue_game")
func inventory() -> String:
	var tags:=PackedStringArray()
	for i in range(3):
		var v:=Main.relic("dao"+str(i+1))
		if v in [1,2]: tags.append(PATHS[i][v-1][0])
	if Main.relic("knot")>0: tags.append(Main.TASSELS[Main.relic("knot")])
	return "法宝   ·   第 5 / 10 / 15 波     剑穗   ·   修行院" if tags.is_empty() else "  /  ".join(tags)
