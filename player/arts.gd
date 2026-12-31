extends Node2D
const Vis=preload("res://ui/visions.gd")
const UI=preload("res://ui/sky.gd")
const Tale=preload("res://ui/moon_story.gd")
const CHAPTERS=Tale.CHAPTERS
const POEM=Tale.POEM
var tide
var echo:Node2D
var paths:=preload("res://weapon/flight.gd").new()
const STAGES=["炼气","筑基","金丹","元婴","化神"]
const PATHS=[
	[["青萍剑匣","第三剑穿阵范围加宽\n穿阵伤害提高至 95%","剑"],["回春玉露","每次开剑阵回复 3 点生命\n满血时保留护体效果","露"]],
	[["引雷印","每次踏云额外回复 12 剑意\n更快开启剑阵","雷"],["定风珠","每次踏云追加 0.38 秒保护\n穿越弹幕时更从容","风"]],
	[["登天令","剑阵增加两轮剑雨\n结局走向 · 守闸","天"],["渡人灯","开阵保护延长至 2.4 秒\n结局走向 · 领航","灯"]]]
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
var heavy_art:Texture2D
var jade_art:Texture2D
var layer_pulse:=0.0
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
var rain_total:=0
var hud_tick:=-1
var hud_lamps:=-1
var length_e:=2.15
var wave:=0
var trial:int=0
var picking:=false
var last_q:=-1
var lit:=false
var panel:CanvasLayer
var fail:Label
var preview_only:=false
var test_dual:=false
func _ready() -> void:
	if preview_only:
		set_process(false)
		paths.free()
		heavy_art=INK36.texture("great",GOLD)
		jade_art=INK36.texture("jade")
		texture_filter=TEXTURE_FILTER_NEAREST
		return
	name="Arts"
	arena=get_parent()
	hero=arena.player
	camera=hero.get_node("Camera2D")
	home_zoom=camera.zoom
	texture_filter=TEXTURE_FILTER_NEAREST
	make_mark()
	add_child(paths)
	echo=preload("res://player/dash_trail.gd").new()
	add_child(echo)
	# Below enemy silhouettes (14), impacts (36) and hostile projectiles (100).
	z_index=13
	if Main.job!=5: return
	heavy_art=INK36.texture("great",GOLD)
	jade_art=INK36.texture("jade")
	tide=preload("res://player/tide.gd").new()
	tide.name="ThreeLights"
	add_child(tide)
	meter=preload("res://ui/intent.gd").new()
	meter.name="SwordIntent"
	meter.position=Vector2(630,169)
	meter.size=Vector2(660,84)
	meter.focus_mode=Control.FOCUS_NONE
	meter.pressed.connect(unleash)
	arena.game_ui.add_child(meter)
	meter.hide()
	notice=UI.words(arena.game_ui,"",Rect2(521,303,878,60),32,GOLD,true)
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
	layer_pulse=0
	ult=0
	rain_total=0
	hud_tick=-1
	dash_left=0
	strike_left=0
	wave_count=0
	casting=0
	calm()
	paths.clear()
	echo.clear()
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
	var lights:=Main.relic("lanterns")
	var tick:=wave_count if ult>0 else -1
	if last_q==q and hud_lamps==lights and hud_tick==tick: return
	last_q=q
	hud_lamps=lights
	hud_tick=tick
	lit=lights==3
	var grade:=Main.root_grade(wave)
	var root_text:String=Main.ROOTS[grade]+("·租" if grade>Main.relic("root33") else "")
	meter.call("update_state",q,lights,ult>0,tide.duet,rain_total,wave_count,Main.realm_title(),root_text)
func charged_state() -> int:
	if not running: return -1
	if ult>0: return 1000+wave_count*2+int(tide.duet)
	return mini(100,Main.relic("qi"))*2+int(Main.relic("lanterns")==3)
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
	if not running or amount<4 and lockout>0: return
	if Main.shake_level()==0: return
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
	if zoom_kick>0 or camera.zoom!=home_zoom: camera.zoom=home_zoom*(1+zoom_kick)
	if not Main.mobile_lite: camera.force_update_scroll()
	shock_age+=dt
func sword_impact(origin:Vector2,axis:Vector2) -> void:
	crest(origin+axis*416)
	crest_color=GOLD
	kick(24.0,-axis)
	SoundManager.play_sfx("plunge",-9,0.91)
func impact(at:Vector2,heavy:bool,boss:bool) -> void:
	if not running: return
	# Small devices already use the front, batched class spark. Omit the second halo.
	if (not Main.mobile_lite or (Main.phone.detail>0 and heavy)) and hits.size()<(int([0,4,7][Main.phone.detail]) if Main.mobile_lite else 26):
		hits.append([at,0.0,1.38 if heavy else 0.84,clock*7.0])
	kick(14.0 if boss else 3.5 if heavy else 1.4,hero.global_position-at)
func dash() -> void:
	echo.start(hero.global_position)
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
	layer_pulse=0.76
	if Main.layer()>=10: kick(8,Vector2.UP)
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
		SoundManager.play_sfx("eclipse",-13,1.14)
func fly(start:Vector2,target:Node2D,damage:float,third:bool) -> void:
	if not running or not is_instance_valid(target): return
	var to:=target.global_position
	var axis:=start.direction_to(to)
	if axis==Vector2.ZERO: axis=Vector2.RIGHT
	var end:=start+axis*maxf(1030,start.distance_to(to)+60) if third else to
	if blades.size()<14: blades.append([start,end,0.0,third])
	var bonus:=1.0+stage*0.055+0.025*Main.root_grade(wave)+(0.12 if Main.element_is(0) else 0.0)
	SoundManager.fire("jade",third)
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
		meter.call("pulse",true)
		say("剑意未满   ·   击杀 +6   /   踏云 +%d"%[24 if Main.relic("dao2")==1 else 12])
		return
	Main.relics.qi=20.0 if stage>=4 else 0.0
	refresh()
	tide.duet=tide.spend()
	ult=2.15
	wave_count=(7 if Main.relic("dao3")==1 else 5)+(1 if stage>=2 else 0)
	if wave_count==8: ult=2.45
	length_e=ult
	rain_total=wave_count
	refresh()
	rain_span=0.22+0.26*(wave_count-1)
	delay=0.22
	hero.grace_time=maxf(hero.grace_time,(2.4 if Main.relic("dao3")==2 else 0.85)+(0.5 if stage>=3 else 0.0))
	if Main.element_is(1): hero.heal(2)
	if Main.relic("dao1")==2: hero.heal(3)
	banner=0
	notice.hide()
	kick(19,Vector2.DOWN)
	SoundManager.play_sfx("heaven",-10,1.06)
	SoundManager.play_sfx("eclipse",-11,1.18 if tide.duet else 0.98)
	for shot in get_tree().get_nodes_in_group("hostile_shots"):
		if shot.global_position.distance_squared_to(hero.global_position)<=640000: shot.queue_free()
func rain() -> void:
	wave_count-=1
	if wave_count>0: SoundManager.play_sfx("rain",-15,0.92+(rain_total-wave_count)*0.055)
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
		SoundManager.play_sfx("plunge",-8,0.87 if tide.duet else 1.0)
	elif wave_count%2==0: kick(5.0,Vector2.DOWN)
	var origin:=center+Vector2.from_angle(clock*5)*470
	var drawn:=0
	var damage:float=(3.4+stage*1.25)*(1.18 if Main.element_is(3) else 1.0)*pow(1.24,hero.weapon_level-1)
	var finisher:=3.0 if tide.duet and wave_count==0 else 1.0
	for foe in get_tree().get_nodes_in_group("enemy"):
		if foe.is_queued_for_deletion() or center.distance_squared_to(foe.global_position)>radius*radius: continue
		if drawn<(2 if Main.mobile_lite else 5) and blades.size()<18:
			blades.append([origin,foe.global_position,0.0,true])
			drawn+=1
		if finisher>1.0: tide.sever_chain(foe)
		foe.enemy_hurt(finisher*damage)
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
		layer_pulse=maxf(0.0,layer_pulse-dt)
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
			if running: refresh()
		dirty=true
	if dirty: queue_redraw()
func _draw() -> void:
	if preview_only:
		if ult>0: formation(Vector2.ZERO)
		if strike_left>0: final_cut()
		return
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
		if layer_pulse>0: lotus_step(pos)
		if dash_left>0: wind_step(pos)
		if ult>0: formation(strike_center if wave_count<=0 else pos)
		if strike_left>0: final_cut()
		if ult<=0:
			var aura:=JADE
			if Main.root_grade(wave)>0 and Main.relic("element")>=0:
				aura=Color(Main.ROOT_COLORS[Main.relic("element")])
			if stage>0: aura_sign(pos,aura)
			for i in range(stage+2):
				var theta:=clock*1.7+TAU*i/(stage+2)
				var a:=pos+Vector2(cos(theta)*106,sin(theta)*29+61)
				draw_line(a,a+Vector2(-sin(theta)*26,cos(theta)*8),Color(aura,0.84),4)
				draw_rect(Rect2(a-Vector2.ONE*3,Vector2.ONE*6),GOLD)
		for blade in blades:
			var a:=to_local(blade[0])
			var b:=to_local(blade[1])
			var t:float=blade[2]/0.3
			var u:=minf(1,t*3.8)
			var axis:=(b-a).normalized()
			var n:=axis.orthogonal()
			var bend:=0.0 if blade[3] else minf(104,a.distance_to(b)*0.23)
			var front:=a.lerp(b,u)+n*bend*sin(u*PI)
			var tail:=a.lerp(b,t*t)+n*bend*sin(t*t*PI)
			var c:=GOLD if blade[3] else JADE
			var alpha:=1.0-t
			var mid:=tail.lerp(front,0.47)+n*bend*0.28
			if bend>0 and not Main.mobile_lite:
				var trail:=PackedVector2Array([tail,mid,front])
				draw_polyline(trail,Color(c,0.29*alpha),16)
				draw_polyline(trail,Color(JADE,alpha),5)
			else:
				draw_line(tail,front,Color(c,0.24*alpha),18)
				draw_line(tail,front,Color(c,alpha),5)
			if blade[3] and (not Main.mobile_lite or Main.phone.detail>0):
				var normal:=n*34*sin(PI*t)
				for sign34 in [-1,1]:
					draw_polyline(PackedVector2Array([tail,mid+sign34*normal,front]),Color(GOLD,0.62*alpha),3)
			if blade[3] and t>0.26 and not Main.mobile_lite:
				Vis.impact(self,5,b,(t-0.26)/0.74,142,0.75,axis.angle())
			sword(front,(front-tail).angle(),1.4 if blade[3] else 1.12,alpha)
	for h in hits:
		var at:=to_local(h[0])
		var t:float=h[1]/0.26
		var c:=Color(PALETTE[Main.job],1-t)
		var r:float=(20+62*t)*h[2]
		var a:float=h[3]
		var size36:=36.0+21.0*(1.0-t)
		var spot:=(at+Vector2.from_angle(a)*r*0.8).snapped(Vector2(5,5))
		draw_texture_rect(mark,Rect2(spot-Vector2.ONE*size36/2,Vector2.ONE*size36),false,Color(1,1,1,1-t))
		if Main.mobile_lite and hits.size()>3: continue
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
	draw_texture_rect(jade_art,Rect2(-84,-18,102,36),false,Color(1,1,1,alpha))
	draw_set_transform(Vector2.ZERO)
func formation(pos:Vector2) -> void:
	# Follow the actual wave timer, including bullet time. 800 is the hit and clearance radius.
	var t:=length_e-ult
	var intro:=smoothstep(0.0,0.21,t)
	var fade:=minf(1.0,ult*3.6)
	var cheap:=Main.mobile_lite and Main.phone.detail==0
	var seg:=32 if cheap else 54
	var hue:=Color(Main.ROOT_COLORS[Main.relic("element")]) if not preview_only and Main.root_grade(wave)>0 else JADE
	var twin:bool=test_dual if preview_only else tide.duet
	var ink:=GOLD if twin else JADE
	var last:=wave_count<=0
	var span:=0.22 if wave_count==rain_total else 0.26
	var u:=1.0-clampf(delay/span,0,1)
	var flash:=maxf(0,1-u*4) if wave_count<rain_total and not last else 0.0
	var r:=maxf(1,800*intro)
	var alpha:=fade*(0.2+0.8*intro)
	if not last: Vis.sword_sky(self,pos,t,rain_span,twin,cheap)
	# The outer ticks mark the real boundary. The middle divination wheel rotates independently.
	draw_arc(pos,r,0,TAU,seg,Color(ink,0.42*alpha),4)
	var inner:=r*(0.32+0.015*flash)
	draw_arc(pos,inner+2,0,TAU,seg,Color(ink,0.48*alpha),5)
	draw_arc(pos,inner+50,0,TAU,seg,Color(GOLD,0.58*alpha),3)
	for j in range(8):
		var a:=j*PI/4-t*0.66
		var d:=Vector2.from_angle(a)
		var key:=pos+d*(inner+25)
		if intro>0.48:
			draw_string(preload("res://art/tianwai.res"),key+Vector2(-24,14),"乾兑离震巽坎艮坤"[j],HORIZONTAL_ALIGNMENT_CENTER,48,34,Color(GOLD,alpha))
		draw_arc(pos,maxf(2,r-12),a-0.19,a+0.19,7,Color(GOLD,0.74*alpha),6)
		draw_line(pos+d*(r-18),pos+d*(r+14),Color(WHITE38,alpha),5)
		if not cheap and j%2==0:
			draw_line(pos+d*(inner+47),pos+Vector2.from_angle(a+PI*0.5)*(inner+47),Color(ink,0.32*alpha),3)
	if last: return
	# A sword circle is drawn in front of the first beat, then peels off in salvos.
	var count:=8 if cheap else 12
	var descend:=smoothstep(rain_span-0.31,rain_span,t)
	for j in range(count):
		var a:=TAU*j/count+t*0.81
		var d:=Vector2.from_angle(a)
		var b:=pos+d*(592-169*intro+32*cos(3.0*t+j*PI)+descend*138)
		draw_set_transform(b,a+PI*0.5+intro*1.05+descend*0.5)
		var width:=165 if j%2==0 else 115
		draw_texture_rect(jade_art,Rect2(-0.82*width,-width*0.16,width,width*0.32),false,Color(1,1,1,fade*(0.44+0.55*intro)))
		draw_set_transform(Vector2.ZERO)
		if not cheap: draw_arc(pos,423+138*descend,a-0.28,a-0.03,6,Color(hue,0.52*alpha),4)
	# Each flight visibly reaches ground on the damage pulse, even if there are no targets.
	var count_rain:=4 if cheap else 6 if Main.mobile_lite else 8
	var beat:=rain_total-wave_count
	for i in range(count_rain):
		var a:=TAU*i/count_rain+beat*2.4+0.4
		var tip:=pos+Vector2.from_angle(a)*(337+(i*71+beat*127)%373)
		var forward:=Vector2(0.23 if (i+beat)%2==0 else -0.23,1).normalized()
		var p:=tip-forward*(573*(1.0-u*u))
		var visible_now:=smoothstep(0.0,0.29,u)*fade
		var color:=GOLD if i%2==0 else hue
		draw_line(p,p-forward*268,Color(color,visible_now*0.26),14)
		draw_line(p,p-forward*258,Color(WHITE38,visible_now),3.0)
		draw_set_transform(p,forward.angle())
		draw_texture_rect(jade_art,Rect2(-151,-23,161,46),false,Color(1,1,1,visible_now))
		draw_set_transform(Vector2.ZERO)
		if beat>0 and u<0.62 and (not cheap or i%2==0):
			var floor_hit:=pos+Vector2.from_angle(a-2.4)*(337+(i*71+(beat-1)*127)%373)
			Vis.impact(self,5,floor_hit,u/0.62,142,0.85,a)
		if flash>0:
			var prior:=pos+Vector2.from_angle(a-2.4)*(337+(i*71+(beat-1)*127)%373)
			draw_set_transform(prior,0,Vector2(1,0.36))
			draw_arc(Vector2.ZERO,90-67*flash,0,TAU,14,Color(color,flash),8)
			draw_set_transform(Vector2.ZERO)
			draw_line(prior,prior-Vector2(0,165*flash),Color(WHITE38,flash),5)
	if twin: return
	var point_tip:=pos-Vector2(0,(172+sin(t*5)*18)*(1.0-descend))
	var tilt:=sin(t*5)*0.055*(1-descend)
	var width:=0.65+descend*0.39
	for j in [-1,1]:
		var point:=pos+Vector2(j*(513-378*descend),-403)
		var end:=point_tip+Vector2(j*44,-154)
		if not cheap:
			FX.bolt(self,point,end,float(int(t*13))+j,hue,0.82*intro,5)
		else: draw_line(point,end,Color(ink,0.54*alpha),4)
		for k in range(2):
			var edge:=point+Vector2(j*k*80,k*84)
			draw_set_transform(edge,PI/2+j*(0.6-0.35*descend))
			draw_texture_rect(jade_art,Rect2(-155,-27,171,54),false,Color(1,1,1,alpha))
			draw_set_transform(Vector2.ZERO)
	draw_set_transform(point_tip,PI/2+tilt,Vector2.ONE*width)
	draw_texture_rect(heavy_art,Rect2(-578,-126,620,252),false,Color(1,1,1,intro))
	draw_set_transform(Vector2.ZERO)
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
	Vis.crash(self,p,t,test_dual if preview_only else tide.duet,Main.mobile_lite and Main.phone.detail==0)
	if t<0.54 and not (test_dual if preview_only else tide.duet):
		for side in [-1,1]:
			FX.bolt(self,p+Vector2(side*336,-740),p,floor(t*10)+side,GOLD,1-t/0.54,9)
		draw_set_transform(p,PI/2)
		draw_texture_rect(heavy_art,Rect2(-605,-134,620,268),false,Color(1,1,1,1-t/0.54))
		draw_set_transform(Vector2.ZERO)
	var rays:=8 if Main.mobile_lite and Main.phone.detail==0 else 12
	for i in range(rays):
		var a:=i*TAU/rays
		var d:=Vector2.from_angle(a)
		draw_arc(p,r+2,a,a+0.477,10,Color(GOLD,power),6)
		draw_arc(p,r*0.91+2,a,a+0.40,10,Color(JADE,power),3)
		draw_set_transform(p+d*r*0.89,a)
		draw_texture_rect(jade_art,Rect2(-83,-22,143,48),false,Color(1,1,1,power))
		draw_set_transform(Vector2.ZERO)
		var mid:=d.rotated(PI/rays)
		var base:=p+mid*r*0.84
		draw_line(base,p+mid*r*(1.03+0.17*(i%2)),Color(WHITE38,power),5)
	if t<0.42:
		var a:=1.0-t/0.42
		draw_arc(p,maxf(3,r*0.74),0,TAU,48,Color(GOLD,a),17*a+1)
		for i in range(6):
			var d:=Vector2.from_angle(i*PI/3+0.28)
			var pt:=p+d*r*0.91
			var n:=d.orthogonal()
			draw_colored_polygon(PackedVector2Array([p+d*84,pt+n*23,pt+d*153,pt-n*23]),Color(JADE,a*0.43))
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
	var chapter_title:String=["舰尾","雷阵","雾渡"][trial-1] if not Main.endless else "法宝"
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

const WHITE38:=Color("#fffbea")
func lotus_step(p:Vector2) -> void:
	var u:=1.0-layer_pulse/0.76
	var alpha:=1.0-u*u
	var bright:=Main.layer()>=10
	var n:=12 if bright else 6
	for j in range(n):
		var d:=Vector2.from_angle(TAU*j/n+u*0.6)
		var at:=p+Vector2(d.x*133,d.y*36+65)
		var root:=at-Vector2(d.x*36,0)
		var tip:=at+Vector2(d.x*(32+72*u),-38-u*(125+33*(j%3)))
		var mid:=at.lerp(tip,0.49)
		var v:=Vector2(7+11*sin(PI*u),0)
		draw_colored_polygon(PackedVector2Array([root,mid-v,tip,mid+v]),Color(crest_color,0.46*alpha))
		draw_line(mid,tip,Color(WHITE38,alpha),4)

func aura_sign(p:Vector2,c:Color) -> void:
	# A readable fixed silhouette even with all optional motes turned down.
	var at:=p+Vector2(0,62)
	draw_set_transform(at,0,Vector2(1,0.29))
	draw_arc(Vector2.ZERO,111,0,TAU,32,Color(c,0.54),5)
	draw_set_transform(Vector2.ZERO)
	if stage==1: return
	if stage==2:
		var orb:=at+Vector2(110*cos(clock*1.7),32*sin(clock*1.7))
		draw_circle(orb,13,Color(GOLD,0.4))
		draw_circle(orb,7,WHITE38)
	elif stage==3:
		for j in range(-2,3):
			var base:=at+Vector2(j*25,23)
			var tip:=base+Vector2(j*22,16-absf(j)*14)
			draw_polyline(PackedVector2Array([base-Vector2(14,0),tip,base+Vector2(14,0)]),Color(c,0.73),4)
	else:
		for side in [-1,1]:
			var point:=p+Vector2(91*side,-18+sin(clock*3)*9)
			draw_set_transform(point,PI/2+side*0.3)
			draw_texture_rect(jade_art,Rect2(-56,-16,109,35),false,Color(1,1,1,0.79))
			draw_set_transform(Vector2.ZERO)
