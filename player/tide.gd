extends Node2D
const Vis=preload("res://ui/visions.gd")
# A shared reservoir, even when six swords launch on the same frame.
const Ink=preload("res://ui/ink.gd")
const JADE=Color("#76f4dc")
const GOLD=Color("#ffcf73")
const PINK=Color("#ffa598")
const SPAN=0.46
var arts
var hero
var strip:Label
var internal:=0.0
var active:=false
var duet:=false
var phase:=0.0
var wake:=0.0
var veil:=0.0
var ring_at:=Vector2.ZERO
var trails:Array=[]
var stamp:=-1
var glow:=0.0
var time:=0.0
var lamp:Texture2D
var sword:Texture2D
var knot_color:=GOLD
var charm:Texture2D
var sever:=0.0
var anchor_at:=Vector2.ZERO
var interrupt:=false
var demo:=false
var sample:=0
func _ready() -> void:
	lamp=Ink.texture("ferry_lamp")
	if demo:
		set_process(false)
		texture_filter=TEXTURE_FILTER_NEAREST
		sword=Ink.texture("jade",GOLD)
		return
	arts=get_parent()
	hero=arts.hero
	texture_filter=TEXTURE_FILTER_NEAREST
	lamp=Ink.texture("ferry_lamp")
	sword=Ink.texture("jade",GOLD)
	strip=Label.new()
	strip.position=Vector2(596,256)
	strip.size=Vector2(728,41)
	strip.mouse_filter=Control.MOUSE_FILTER_IGNORE
	strip.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	strip.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	strip.add_theme_font_size_override("font_size",23)
	strip.add_theme_constant_override("outline_size",7)
	strip.add_theme_color_override("font_outline_color",Color("#061629"))
	arts.arena.game_ui.add_child(strip)
	strip.hide()
	set_process(false)
func begin() -> void:
	active=true
	set_process(true)
	var kind:=Main.relic("knot")
	knot_color=[GOLD,PINK,GOLD,JADE][kind]
	charm=Ink.texture(Main.KNOT_KEYS[kind-1]) if kind>0 else null
	stamp=-1
	strip.show()
	update_status()
	queue_redraw()
func stop() -> void:
	active=false
	set_process(false)
	strip.hide()
	trails.clear()
	duet=false
	phase=0
	sever=0
	interrupt=false
	veil=0
	wake=0
	internal=0
	glow=0
	queue_redraw()
func update_status() -> void:
	var n:=Main.relic("lanterns")
	if stamp==n: return
	stamp=n
	var guide:="第三剑点灯  ·  完美闪避直接点满" if arts.wave<3 else "剑灯  %d / 3"%n
	if n==3:
		guide="闪避回澜    "+("职业断潮    " if Main.mobile_lite else "右键断潮    " if Main.active_ready() else "")+("开阵同舟" if Main.mobile_lite else "E 同舟")
		if not Main.active_ready(): guide="闪避回澜    /    "+("开阵同舟" if Main.mobile_lite else "E 同舟")
	if arts.wave%5==0 and Main.relic("severed")!=arts.wave:
		guide="强化招式命中首领可断索" if n!=3 else "满灯断索    /    "+("闪避   职业   剑阵" if Main.active_ready() else "闪避   剑阵")
	strip.text=guide
	strip.add_theme_color_override("font_color",GOLD if n==3 else JADE)
func light(perfect:bool=false) -> void:
	if not active or (not perfect and internal>0): return
	var n:=Main.relic("lanterns")
	if n>=3: return
	internal=0.48
	Main.relics.lanterns=3 if perfect else n+1
	glow=0.44
	update_status()
	if stamp==3:
		SoundManager.play_sfx("oar",-12,1.29)
	queue_redraw()
func sever_chain(foe:Node2D) -> void:
	if not active or arts.wave%5!=0 or Main.relic("severed")==arts.wave: return
	if foe!=arts.arena.now_enemies.boss_enemy or foe.is_queued_for_deletion(): return
	Main.relics.severed=arts.wave
	anchor_at=to_local(foe.global_position)
	foe.break_cast()
	sever=0.58
	arts.say("断索    /    击破 2 秒")
	arts.kick(16,Vector2.UP)
	SoundManager.play_sfx("heaven",-12,1.28)
	stamp=-1
	update_status()
func spend() -> bool:
	if not active or Main.relic("lanterns")!=3 or hero.is_dead: return false
	var kind:=Main.relic("knot")
	Main.relics.lanterns=1 if kind==1 else 0
	if kind==2: arts.charge(18.0)
	if kind==3:
		hero.grace_time=maxf(hero.grace_time,1.0)
		for shot in get_tree().get_nodes_in_group("hostile_shots"):
			if hero.global_position.distance_squared_to(shot.global_position)<=360000: shot.queue_free()
		veil=1.0
	ring_at=to_local(hero.global_position)
	wake=0.51
	glow=0.0
	arts.refresh()
	update_status()
	queue_redraw()
	return true
# Snapshot the three targets once. Trigger the cut after movement, outside physics callbacks.
func return_blades() -> void:
	if not active or Main.relic("lanterns")!=3 or not trails.is_empty(): return
	var start:Vector2=hero.global_position
	var near:Array=[]
	var ds:Array=[]
	for foe in get_tree().get_nodes_in_group("enemy"):
		if foe.is_queued_for_deletion(): continue
		var d:=start.distance_squared_to(foe.global_position)
		if d>1000000: continue
		var index:=ds.bsearch(d)
		if index>2: continue
		near.insert(index,foe)
		ds.insert(index,d)
		if near.size()>3:
			ds.pop_back()
			near.pop_back()
	if near.is_empty() or not spend(): return
	for i in range(3):
		var foe=near[i%near.size()]
		trails.append([start,foe,foe.global_position,i,0.0,false])
	arts.say("回 澜")
	SoundManager.play_sfx("sword",-13,0.78)
func cut_tick(dt:float) -> void:
	for i in range(trails.size()-1,-1,-1):
		var b:Array=trails[i]
		b[4]+=dt
		var foe=b[1]
		var t:float=b[4]-b[3]*0.055
		if not b[5]:
			var alive:bool=is_instance_valid(foe) and not foe.is_queued_for_deletion()
			if alive: b[2]=foe.global_position
			if t>=0.26:
				b[5]=true
				if alive:
					sever_chain(foe)
					foe.enemy_hurt((3.6+0.85*arts.stage)*pow(1.24,hero.weapon_level-1))
					if not active: return
					arts.kick(5.2,hero.global_position-b[2])
		if t>SPAN: trails.remove_at(i)
func _process(dt:float) -> void:
	var opening:bool=arts.arena.expedition.opportunity()
	if interrupt!=opening:
		interrupt=opening
		strip.visible=not opening
	var old_time:=time
	time+=dt
	internal=maxf(0,internal-dt)
	var busy:=sever>0 or not trails.is_empty() or wake>0 or glow>0 or veil>0 or phase>0 or duet
	if not trails.is_empty(): cut_tick(dt)
	if not active: return
	sever=maxf(0.0,sever-dt)
	phase=maxf(0.0,phase-dt)
	glow=maxf(0.0,glow-dt)
	veil=maxf(0.0,veil-dt)
	wake=maxf(0.0,wake-dt)
	if duet and arts.ult<=0 and phase<=0: duet=false
	if busy or stamp>0 and (not Main.mobile_lite or int(time*24)!=int(old_time*24)): queue_redraw()
func _draw() -> void:
	if demo and sample==3:
		if time<1.26: crossing(Vector2.ZERO,smoothstep(0.61,1.26,time))
		else:
			phase=0.58-(time-1.26)
			if phase>0: paired_cut(Vector2.ZERO)
		return
	if demo:
		if sample==0:
			for i in range(3):
				var target:=Vector2(742+105*(i%2),122+i*130)
				draw_arc(target,28,0,TAU,16,Color(JADE,0.58),3)
				draw_circle(target,9,GOLD)
				path([Vector2(188,263),null,target,i,time*0.27,false])
		else:
			if time<0.91: crossing(Vector2.ZERO,time/0.91)
			else:
				phase=maxf(0,0.58-(time-0.91)*0.44)
				if phase>0: paired_cut(Vector2.ZERO)
		return
	if not active: return
	var center:=to_local(hero.global_position)
	if sever>0:
		var t:=1.0-sever/0.58
		for side in [-1,1]:
			for j in range(7):
				var d:=Vector2(side*(24+44*j+295*t),-245*t+346*t*t+sin(j+t*6)*t*104)
				draw_set_transform(anchor_at+d,side*t*(PI+j*0.8),Vector2(1.65,0.47 if j%2 else 1.0))
				draw_arc(Vector2.ZERO,19,0,TAU,14,Color(GOLD,1-t),6)
		draw_set_transform(Vector2.ZERO)
	for i in range(stamp):
		var a:=TAU*i/3+time*1.55
		var p:=(center+Vector2(cos(a)*98,-86+sin(a)*26)).round()
		var sz:=Vector2(32,36)*(1.0+glow)
		if stamp==3:
			draw_circle(p,24+glow*35,Color(GOLD,0.11))
			draw_rect(Rect2(p-Vector2(1,28),Vector2(3,56)),Color(GOLD,0.75))
		draw_texture_rect(lamp,Rect2(p-sz*0.5,sz),false)
	if wake>0:
		var u:=1.0-wake/0.51
		var rad:=96+230*(1-pow(1-u,3))
		for i in range(3):
			var a:=time*2+TAU*i/3
			draw_arc(ring_at,rad,a-0.86,a+0.86,22,Color(knot_color,1-u),5)
			draw_texture_rect(lamp,Rect2(ring_at+Vector2.from_angle(a)*rad-Vector2(24,27),Vector2(48,54)),false,Color(1,1,1,1-u))
		if charm:
			draw_texture_rect(charm,Rect2(ring_at-Vector2(38,158+52*u),Vector2(76,76)),false,Color(1,1,1,1-u))
	if veil>0:
		for i in range(5):
			var a:=time*3+i*TAU/5
			draw_arc(center,118,a,a+0.95,12,Color(JADE,minf(1,veil*4)),6)
			draw_texture_rect(charm,Rect2(center+Vector2.from_angle(a)*118-Vector2.ONE*20,Vector2.ONE*40),false)
	for b in trails: path(b)
	if duet and arts.wave_count>0:
		var closing:=clampf(1.0-((arts.wave_count-1)*0.26+arts.delay)/0.65,0.0,1.0)
		crossing(center,closing)
	if phase>0: paired_cut(arts.strike_center)
func crossing(center:Vector2,closing:float) -> void:
	if demo and sample!=3: Vis.sword_sky(self,center,time,0.91,true,Main.mobile_lite and Main.phone.detail==0)
	for sign37 in [-1,1]:
		var c:=PINK if sign37<0 else JADE
		var pt:=center+Vector2(sign37*(410-290*closing),-392+272*closing)
		var v:=Vector2(-sign37,1).normalized()
		var aim:=pt+v*173
		var trail:=PackedVector2Array()
		var n:=10 if Main.mobile_lite else 18
		for i in range(n+1):
			var r:=float(i)/n
			trail.append(pt-v*(127+240*r)+v.orthogonal()*sin(r*5+closing*8)*(34+73*r))
		draw_polyline(trail,Color(c,0.20),23)
		draw_polyline(trail,Color(c,0.86),5)
		draw_arc(aim,52+41*(1-closing),PI*closing,PI*closing+5.4,26,Color(c,0.84),4)
		for j in [1,-1]:
			draw_set_transform(pt+v.orthogonal()*107*j,v.angle())
			draw_texture_rect(sword,Rect2(-114,-24,144,48),false,Color(1,1,1,0.84))
		draw_set_transform(Vector2.ZERO)
		draw_set_transform(pt,Vector2(-sign37,1).angle())
		draw_texture_rect(Ink.texture("great",PINK if sign37<0 else JADE),Rect2(-240,-92,435,184),false,Color(1,1,1,0.78))
	draw_set_transform(Vector2.ZERO)
func position_on_path(a:Vector2,h:Vector2,b:Vector2,t:float) -> Vector2:
	return a.lerp(h,t).lerp(h.lerp(b,t),t)
func path(b:Array) -> void:
	var t:float=b[4]-b[3]*0.055
	if t<=0 or t>=SPAN: return
	var a:Vector2=b[0] if demo else to_local(b[0])
	var z:Vector2=b[2] if demo else to_local(b[2])
	var shift:Vector2=Vector2.from_angle(b[3]*TAU/3+0.6)*360
	var h:=a.lerp(z,0.48)+shift
	var alpha:=1.0-smoothstep(0.26,SPAN,t)
	var points:=PackedVector2Array()
	var col:Color=[JADE,GOLD,PINK][b[3]]
	for j in range(11):
		var u:=clampf((t-(10-j)*0.019)/0.26,0,1)
		points.append(position_on_path(a,h,z,u))
	if t>0.24: Vis.impact(self,5,z,(t-0.24)/(SPAN-0.24),193,1.0,(z-h).angle())
	if points[0]!=points[10]:
		draw_polyline(points,Color(col,alpha*0.26),20)
		draw_polyline(points,Color(col,alpha),6)
		draw_polyline(points,Color(Color.WHITE,alpha),2)
	draw_set_transform(points[10],(points[10]-points[9]).angle() if t<0.26 else (z-h).angle())
	draw_texture_rect(sword,Rect2(-152,-30,167,60),false,Color(1,1,1,alpha))
	draw_set_transform(Vector2.ZERO)
func paired_cut(p:Vector2) -> void:
	var t:=1-phase/0.58
	if demo and sample!=3: Vis.crash(self,p,t,true,Main.mobile_lite and Main.phone.detail==0)
	var alpha:=1.0-t
	var ring:=105+471*(1-pow(1-t,3))
	for i in range(3):
		var a:=TAU*i/3+1.3*t
		var end:=p+Vector2.from_angle(a)*ring
		draw_arc(p,ring,a-1.87,a,19,Color(GOLD,0.85*alpha),6)
		draw_texture_rect(lamp,Rect2(end-Vector2(35,39),Vector2(70,78)),false,Color(1,1,1,alpha))
	if t<0.60:
		for i in range(8):
			var d:=Vector2.from_angle(i*PI/4)
			var root:=p+d*64
			var h:=d.orthogonal()*(16+10*(i%2))
			var tip:=p+d*(200+260*(i%2))*(1-t)
			draw_colored_polygon(PackedVector2Array([root-h,tip,root+h]),Color(GOLD if i%2 else Color.WHITE,0.76*(1-t/0.60)))
	for j in [-1,1]:
		var c:=PINK if j<0 else JADE
		var d:=Vector2(j,1).normalized()
		var v:=d*(120+780*(1-pow(1-t,4)))
		var edge:=d.orthogonal()*37*(1.0-t)
		var apex:=p+d*81
		draw_colored_polygon(PackedVector2Array([p-v,apex+edge,p+v,apex-edge]),Color(c,0.38*alpha))
		draw_line(p-v,p+v,Color(c,alpha*0.22),54)
		draw_line(p-v,p+v,Color(c,alpha),10)
		draw_line(p-v,p+v,Color(Color.WHITE,alpha),4)
		draw_set_transform(p+d*(110+560*t),d.angle())
		draw_texture_rect(Ink.texture("great",c),Rect2(-400,-94,440,188),false,Color(1,1,1,alpha))
		draw_set_transform(Vector2.ZERO)
	for j in range(10 if Main.mobile_lite else 24):
		var dir:=Vector2.from_angle(j*2.4+t*0.46)
		var spot:=(p+dir*(95+t*(295+j%4*152))).snapped(Vector2(6,6))
		draw_rect(Rect2(spot,Vector2(14,8)),Color(PINK if j%2 else GOLD,alpha))
