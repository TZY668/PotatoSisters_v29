extends Control
const Vis=preload("res://ui/visions.gd")
# A local timeline, no character build, loot, save data, or damage in this scene.
signal leaving
const UI=preload("res://ui/sky.gd")
const INK=preload("res://ui/ink.gd")
const ART=preload("res://player/critters.gd")
const BEST=preload("res://enemy/bestiary.gd")
const SKIES=[preload("res://art/sky38_0.png"),preload("res://art/sky38_1.png"),preload("res://art/sky38_2.png"),preload("res://art/sky38_3.png")]
const COLOR=["77f2bb","ff947e","ffd06e","d5a5ff","71edff","8affe1"]
const KEYS=["bow","sword","pistol","staff","volt","jade"]
const NAMES=["星弓","长剑","手枪","星杖","雷针","照夜"]
const GUNS=["pistol","smg","shotgun","sniper"]
const SHOT=["string","slice","pistol","astra","volt","jade"]
const SKILL=["string","slice","shotgun","eclipse","surge","eclipse"]
const NOTES=["箭矢飞向锁定的目标。","剑气覆盖身前的扇形区域。","四种枪械各有射速与弹道。","第三击的金色星爆范围更大。","电弧在三个目标间跳跃。","每把照夜的第三剑能穿阵点灯。"]
const CASTS=["长箭贯穿前方直线区域。","旋身一剑，斩向四周。","多道弹幕向前展开。","星光在落点汇成结界。","震开周围弹幕，重置闪避。","巨剑落下时造成伤害。"]
var job:=0
var hero:=0
var pick:=0
var elapsed:=0.0
var tick:=-1
var span:=2.5
var buttons:Array[Button]=[]
var actions:Array[Button]=[]
var swap:Button
var sound:Button
var pace:Button
var slow:=false
var note:Label
var details:Label
var box:=Control.new()
var stage_view:=Node2D.new()
var tiles:=Node2D.new()
var actor:=Node2D.new()
var path:=preload("res://weapon/flight.gd").new()
var arc:=preload("res://player/arc.gd").new()
var circle:=preload("res://player/arts.gd").new()
var pair:=preload("res://player/tide.gd").new()
var meter:=preload("res://ui/intent.gd").new()
var shots:Array[Node2D]=[]
var start:=Vector2.ZERO
var enemies:Array[Vector2]=[]
var samples:Array=[]
var accents:=UI.SEA
var focus:=false
var evade:=false
var surge:=false
var stride:=0.0
var flash:=0.0
var board_index:=0
var cues:Array=[]
var played:=0
var clip:=0.0
var loud:=true
func make(title:String,r:Rect2,go:Callable) -> Button:
	var b:=Button.new()
	b.text=title
	b.position=r.position
	b.size=r.size
	add_child(b)
	UI.style(b,false,28,UI.SEA)
	b.pressed.connect(go)
	return b
func _ready() -> void:
	name="PracticeHall"
	mouse_filter=MOUSE_FILTER_STOP
	size=Vector2(1920,1080)
	texture_filter=TEXTURE_FILTER_NEAREST
	UI.panel(self,Rect2(0,0,1920,1080),Color("#061321"),Color("#284057"))
	UI.words(self,"演武场",Rect2(72,23,290,99),56,UI.HONEY)
	for j in range(6):
		buttons.append(make(Main.JOBS[j],Rect2(356+j*161,37,149,78),choose.bind(j)))
	swap=make("",Rect2(1367,37,267,78),change)
	make("返回",Rect2(1658,37,192,78),leave)
	box.position=Vector2(68,148)
	box.size=Vector2(1784,677)
	box.clip_contents=true
	box.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(box)
	tiles.draw.connect(landscape)
	actor.draw.connect(figures)
	box.add_child(stage_view)
	stage_view.add_child(tiles)
	arc.demo=true
	arc.job=5
	circle.preview_only=true
	pair.demo=true
	pair.sample=3
	for node in [arc,circle,pair,actor,path]: stage_view.add_child(node)
	path.z_index=0
	for i in range(10):
		var shot:=preload("res://bullet/bullet.gd").new()
		stage_view.add_child(shot)
		shot.set_physics_process(false)
		shot.remove_from_group("combat_fx")
		shots.append(shot)
	meter.position=Vector2(28,23)
	meter.scale=Vector2.ONE*0.92
	meter.audible=false
	box.add_child(meter)
	meter.mouse_filter=MOUSE_FILTER_IGNORE
	meter.focus_mode=Control.FOCUS_NONE
	note=UI.words(self,"",Rect2(73,844,824,67),34,UI.HONEY)
	details=UI.words(self,"",Rect2(850,846,997,60),27,UI.TEXT)
	details.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	for i in range(6):
		actions.append(make("",Rect2(0,932,250,96),play.bind(i)))
	pace=make("速度  1×",Rect2(1450,932,186,96),toggle_speed)
	sound=make("音效  开",Rect2(1652,932,198,96),mute)
	choose(job)
	buttons[job].grab_focus()
func toggle_speed() -> void:
	slow=not slow
	pace.text="速度  ½×" if slow else "速度  1×"
	UI.style(pace,slow,28,accents)
func mute() -> void:
	loud=not loud
	sound.text="音效  开" if loud else "音效  关"
	if loud: play(pick)
func leave() -> void:
	if is_queued_for_deletion(): return
	leaving.emit()
	queue_free()
func _input(ev:InputEvent) -> void:
	if ev.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		leave()
	elif ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode==KEY_E and job==5:
		get_viewport().set_input_as_handled()
		play(3 if pick==2 else 2)
func change() -> void:
	hero=1-hero
	play(pick)
func choose(id:int) -> void:
	job=id
	accents=Color(COLOR[job])
	UI.style(pace,slow,28,accents)
	board_index=[0,1,1,2,3,0][job]
	tiles.queue_redraw()
	for i in range(6): UI.style(buttons[i],i==job,29,accents)
	var names:=[NAMES[job],Main.ACTIVE_NAMES[job]]
	if job==2: names=["手枪","冲锋枪","霰弹枪","狙击枪","霰星齐射"]
	if job==5: names=["照夜","一剑开天","万剑归宗","同舟","断潮"]
	names.append(["掠风步","破阵步","翻滚","星移步","踏电步","踏云步"][job])
	for i in range(6):
		var b:=actions[i]
		b.visible=i<names.size()
		if not b.visible: continue
		var w:=1382.0/names.size()
		b.text=names[i]
		b.position.x=68+w*i
		b.size.x=w-16
	play(0)
func play(mode:int) -> void:
	if mode<0 or mode>=actions.size() or not actions[mode].visible: return
	pick=mode
	for i in range(6):
		if actions[i].visible: UI.style(actions[i],i==pick,31,accents)
	swap.text="换成田园犬" if hero==0 else "换成橘猫"
	note.text=("橘猫" if hero==0 else "田园犬")+"   /   "+str(Main.JOBS[job])+"   ·   "+actions[pick].text
	note.add_theme_color_override("font_color",accents)
	focus=job==5 and pick in [2,3]
	surge=job==5 and pick==4
	evade=pick==(5 if job in [2,5] else 2)
	var skill:=pick==(4 if job==2 else 1) or surge
	details.text=CASTS[job] if skill else NOTES[job]
	if focus: details.text="满剑意开阵，剑雨结束时落下巨剑。" if mode==2 else "满剑意、三灯齐亮。双剑合击，末轮基础伤害三倍。"
	if job==2 and not skill and not evade: details.text=["单发，弹道平直。","连续短点射，弹道略有散布。","四发弹丸同时散开。","高速长曳光，最多贯穿两个目标。"][pick]
	if surge: details.text="三灯齐亮时使出一剑开天，斩击范围更宽，伤害更高。"
	if evade: details.text="迎着攻击闪避，落地时清除身边的弹幕。" if job!=5 else "完美闪避点亮三盏剑灯。满灯时再踏云可使出回澜。"
	span=1.89 if evade else 3.65 if focus else 2.76 if skill else 2.48
	arc.visible=skill
	arc.job=job
	arc.rank=1
	arc.stat=[128,380,7,268,360,220][job]
	arc.empowered=false
	if job==5:
		arc.blade_tex=INK.texture("great",Color("#6afadb"))
		if surge: arc.awaken()
	arc.radius=[1320,380,770,630,360,1390][job]
	arc.scale=Vector2.ONE*float([0.88,0.81,0.77,0.92,0.81,0.80][job])
	circle.visible=focus
	pair.visible=focus and mode==3
	meter.visible=focus
	path.visible=not skill and not focus and not evade
	circle.test_dual=mode==3
	circle.position=Vector2(892,342)
	circle.scale=Vector2.ONE*0.50
	pair.position=circle.position
	pair.scale=circle.scale
	circle.rain_span=1.26
	circle.rain_total=5
	start=Vector2(354,386)
	var radius:=1000.0
	if job==1 or (skill and job==4):
		start=Vector2(757,355)
		radius=273
	elif skill and job==2:
		start=Vector2(441,343)
		radius=559
	elif skill and job==3:
		start=Vector2(471,397)
		radius=589
	elif skill and job==5:
		start=Vector2(334,413)
	if focus: start=circle.position
	if evade: start=Vector2(425,378)
	arc.position=start
	enemies.clear()
	for i in range(3):
		if evade:
			enemies.append(Vector2(1381-45*absf(i-1),190+i*177))
		elif focus: enemies.append(start+Vector2(-301,111) if i==0 else start+Vector2(303,111) if i==1 else start+Vector2(85,245))
		elif job==1 or (skill and job==4):
			enemies.append(start+Vector2.from_angle((i-1)*0.66)*radius)
		elif job==4: enemies.append(Vector2(1104+i*205,325+129*(i%2)))
		elif job==3: enemies.append(start+Vector2(radius+106*absf(i-1),125*(i-1)))
		elif skill and job in [0,5]:
			var flank:=90.0 if surge else 187.0
			enemies.append(start+Vector2(radius+absf(i-1)*(69 if surge else 261),flank*(i-1)))
		else: enemies.append(start+Vector2(radius-64*absf(i-1),155*(i-1)))
	make_cues(skill)
	played=0
	elapsed=0
	tick=-1
	sample(0.0)
func cue(at:float,key:String,pitch:float=1.0,db:float=-13.0) -> void:
	cues.append([at,key,pitch,db])
func make_cues(skill:bool) -> void:
	cues.clear()
	samples.clear()
	if evade:
		cue(0.41,"charge",1.6,-15)
		cue(0.52,"ready",1.56,-10)
	elif focus:
		cue(0.18,"charged")
		cue(0.70,"eclipse",1.18 if pick==3 else 0.98,-11)
		cue(0.70,"heaven",1.06,-10)
		for i in range(4):cue(0.92+0.26*i,"rain",0.975+0.055*i,-15)
		cue(1.96,"plunge",0.87 if pick==3 else 1.0,-8)
	elif skill:
		cue(0.41,SKILL[job],[0.68,0.74,0.80,0.94,0.91,1.14][job],-11)
		if job==5:cue(0.73,"plunge",0.91,-9)
	elif job==2:
		var gun:String=GUNS[pick]
		var interval:float=Main.WEAPON_TYPE_CONFIG[gun].shoot_interval*0.71
		for i in range([5,9,3,2][mode_index()]):
			samples.append(0.28+i*interval)
			cue(samples[-1],gun,0.99+(i%3-1)*0.03,-17 if pick==1 else -14)
	else:
		for k in range(3):
			var at:float=0.24+k*[0.79,0.52,0.16,0.84,0.66,0.62][job]
			samples.append(at)
			cue(at,SHOT[job],1.17 if k==2 and job in [3,5] else 1.0,-14)
func mode_index() -> int:
	return clampi(pick,0,3)
func _process(dt:float) -> void:
	elapsed+=dt*(0.5 if slow else 1.0)
	if elapsed>=span:
		elapsed=fposmod(elapsed,span)
		played=0
	var next:=floori(elapsed*(30 if Main.mobile_lite else 60))
	if next!=tick:
		tick=next
		sample(elapsed)
func sample(t:float) -> void:
	clip=t
	while played<cues.size() and cues[played][0]<=t:
		var item:Array=cues[played]
		if loud: SoundManager.play_sfx(item[1],item[3],item[2])
		played+=1
	stride=sin(t*5.0)*3.0
	flash=0.0
	for shot in shots: shot.visible=false
	path.strokes.clear()
	if focus:
		var delta:=t-0.70
		var live:=delta>=0 and delta<2.15
		var left:=clampi(5-floori((delta+0.04)/0.26),0,5)
		circle.ult=2.15-delta if live else 0
		circle.wave_count=left
		circle.delay=0.22+0.26*(5-left)-delta
		circle.strike_left=maxf(0,1.90-delta) if delta>=1.26 else 0
		pair.time=delta
		pair.visible=live and pick==3
		circle.queue_redraw()
		pair.queue_redraw()
		var q:=int(lerpf(88,100,smoothstep(0,0.18,t))) if delta<0 else int(4*delta)
		if live and left<5: flash=maxf(0,1.0-(delta-0.22-(4-left)*0.26)*7)
		var lights:=3 if pick==3 and delta<0 else 0
		if meter.qi!=q or meter.active!=live or meter.left!=left or meter.lamps!=lights:
			meter.update_state(q,lights,live,pick==3,5,left,"炼气一层","未种灵根")
	elif arc.visible:
		arc.age=clampf(t-0.41,0.0,0.959 if job==5 else 0.51)
		arc.modulate.a=1.0 if t>=0.41 and t-0.41<(0.96 if job==5 else 0.51) else 0.0
		if arc.modulate.a>0.0: arc.queue_redraw()
		flash=1.0-smoothstep(0.0,0.22,arc.age-(0.32 if job==5 else 0.0)) if t>=(0.73 if job==5 else 0.41) else 0.0
	elif not evade:
		basic(t)
	preview_kick(t)
	actor.queue_redraw()
	path.queue_redraw()
# The stage moves. The menu and the E meter stay fixed and this never touches Engine.time_scale.
func preview_kick(t:float) -> void:
	var peak:=0.0
	var elapsed_hit:=0.0
	var duration:=0.36
	if focus:
		elapsed_hit=t-(1.96 if t>=1.96 else 0.70)
		peak=1.0 if t>=1.96 else 0.49
		duration=0.46
	elif evade:
		elapsed_hit=t-0.52
		peak=0.26
		duration=0.21
	elif arc.visible:
		elapsed_hit=t-(0.73 if job==5 else 0.41)
		peak=0.83 if job==5 else 0.53
	elif job==2 and pick==3:
		for at in samples:
			if t>=at: elapsed_hit=t-at
		peak=0.3 if t>=samples[0] else 0.0
		duration=0.18
	if peak<=0 or elapsed_hit<0 or elapsed_hit>=duration or Main.shake_level()==0:
		stage_view.transform=Transform2D.IDENTITY
		return
	var weight:float=[0.0,0.43,0.72,1.0][Main.shake_level()]
	var kick:=peak*weight*pow(1.0-elapsed_hit/duration,2)
	var axis:=Vector2(14.0*sin(elapsed_hit*51.0),13.0*cos(elapsed_hit*46.0))
	stage_view.scale=Vector2.ONE*(1.0+0.048*kick)
	stage_view.position=((axis-box.size*0.024)*kick).round()
func basic(t:float) -> void:
	var used:=0
	var origin:=start+Vector2(132,28)
	path.low=Main.mobile_lite and Main.phone.detail==0
	for i in range(samples.size()):
		var age:float=t-samples[i]
		if age<0 or age>=0.82: continue
		var at:=enemies[1]
		var phase:float=age/path.DURATIONS[job] if job!=5 else age/0.3
		var instant:=job!=2
		match job:
			0:
				if phase<1: path.strokes.append([0,origin,at,1,0,0,phase])
			1:
				if phase<1: path.strokes.append([1,start,start+Vector2(290,0),1,deg_to_rad(50),-1 if i%2 else 1,phase])
			2:
				var config:Dictionary=Main.WEAPON_TYPE_CONFIG[GUNS[pick]]
				var count:int=config.pellet_count
				var dist:float=age*config.bullet_speed
				var landing:float=(at.x-origin.x)/config.bullet_speed
				if age>=landing: flash=maxf(flash,1.0-smoothstep(0.0,0.14,age-landing))
				if age<landing or (pick==3 and age<landing+0.12):
					for j in range(count):
						if used>=shots.size(): break
						var ball=shots[used]
						used+=1
						var v:=j/3.0-0.5 if count>1 else sin(i*4.8)*0.5
						ball.visible=true
						ball.kind=GUNS[pick]
						ball.dir=Vector2.from_angle(deg_to_rad(v*float(config.spread_deg)))
						ball.position=origin+ball.dir*dist
						ball.bullet_scale=config.bullet_scale
						ball.prepare()
			3:
				if phase<1: path.strokes.append([3,origin,at,1,172 if i==2 else 140,int(i==2),phase])
			4:
				if phase<1:
					for j in range(3): path.strokes.append([4,origin if j==0 else enemies[j-1],enemies[j],1,0,j,phase])
		if instant: flash=maxf(flash,1.0-smoothstep(0.0,0.17,age))
func landscape() -> void:
	tiles.draw_texture_rect(SKIES[board_index],Rect2(0,0,1784,677),false)
	tiles.draw_rect(Rect2(0,0,1784,677),Color("#08152d38"))
	for i in range(8):
		var x:=i*254-16
		tiles.draw_rect(Rect2(x,543,38,164),Color("#101a2a"))
		tiles.draw_rect(Rect2(x-8,533,54,16),Color("#203343"))
		tiles.draw_rect(Rect2(x-9,528,56,5),Color("#7494a1"))
		tiles.draw_rect(Rect2(x+4,552,5,120),Color("#263d4e"))
		tiles.draw_rect(Rect2(x+38,556,216,13),Color("#122539"))
		tiles.draw_rect(Rect2(x+38,556,216,3),Color("#3e6879"))
		tiles.draw_rect(Rect2(x+38,591,216,9),Color("#132333"))
	tiles.draw_rect(Rect2(0,631,1784,46),Color("#0d1a2b"))
	for j in range(20): tiles.draw_rect(Rect2(j*92,628,89,7),Color("#496472"))
func figures() -> void:
	var source:=start+Vector2(0,stride)
	var age:=clip-0.41
	var pose:=arc.visible and age>0 and age<0.48
	if focus and circle.ult>0:
		source.y-=16*sin(PI*circle.ult/2.15)
		pose=true
	var frame:=5 if pose else 4 if clip>0.031 and clip<0.14 else 6 if fmod(clip,1.0)>0.57 else 0
	var size39:=132.0 if focus else 237.0
	var tex:=ART.outfit("cat" if hero==0 else "dog",frame,job)
	for j in range(enemies.size()):
		var at:=enemies[j]+Vector2(0,6*cos(clip*4+j))
		var damage:=flash
		if (job in [0,5] and not focus and not surge and j!=1) or (job==2 and pick in [0,1,3] and j!=1): damage=0.0
		if job==3 and not arc.visible and not evade and j!=1 and (clip<samples[2]): damage=0.0
		at.x+=damage*13
		var foe:=BEST.frames(["runner","guard","melee"][j]).get_frame_texture("default",int(clip*8+j)%6)
		actor.draw_set_transform(enemies[j]+Vector2(0,63),0,Vector2(1,0.22))
		actor.draw_circle(Vector2.ZERO,65,Color("#081323db"))
		actor.draw_arc(Vector2.ZERO,64,0,TAU,24,Color(accents,0.54),5)
		actor.draw_set_transform(Vector2.ZERO)
		var half_size:=72.0 if focus else 87.0
		actor.draw_texture_rect(foe,Rect2(at-Vector2.ONE*half_size,Vector2.ONE*2*half_size),false)
		if damage>0:
			if job in [2,5] or arc.visible or focus:
				Vis.impact(actor,job,at,1-damage,189 if arc.visible or focus else 146,damage,j*0.5)
			for side in [-1,1]:
				var d:=Vector2(1,side)*damage
				actor.draw_line(at-d*52,at+d*52,Color("#fff4bf",damage),7)
	for j in range(18):
		var at:=Vector2(fposmod(clip*53+307*j,1784),fposmod(651-j*51-clip*(16+j%5*11),655))
		actor.draw_rect(Rect2(at.snapped(Vector2(4,4)),Vector2(6,4)),Color(accents,0.40))
	if evade: source=demonstrate_step(source,tex)
	actor.draw_set_transform((source if evade else start)+Vector2(0,size39*0.44),0,Vector2(1,0.21))
	actor.draw_circle(Vector2.ZERO,size39*0.65,Color("#081421e0"))
	actor.draw_arc(Vector2.ZERO,size39*0.60,0,TAU,40,Color(accents,0.85),8)
	for j in range(3):
		var spin:=clip*0.9+j*TAU/3
		actor.draw_arc(Vector2.ZERO,size39*0.72,spin,spin+1.34,12,Color(accents,0.64),5)
	actor.draw_set_transform(Vector2.ZERO)
	actor.draw_texture_rect(tex,Rect2(source-Vector2.ONE*size39*0.5,Vector2.ONE*size39),false)
	if focus or evade: return
	var id:String=GUNS[pick] if job==2 and pick<4 else KEYS[job]
	var tool:=INK.texture(id,accents)
	var dim:=tool.get_size()*minf(163.0/tool.get_width(),143.0/tool.get_height())
	var offset:float=[-0.18,-0.97,-0.14,-0.94,-0.65,-1.04][job]
	var kick:=0.0
	for at in samples:
		if clip>=at: kick=maxf(kick,1.0-smoothstep(0,0.18,clip-at))
	if pose: kick=sin(age*PI/0.48)
	var h:=offset*(1.0-kick)+sin(clip*3.4)*0.05
	var handle:=source+Vector2(112-kick*11,52-kick*28)
	actor.draw_set_transform(handle,h)
	actor.draw_texture_rect(tool,Rect2(-dim*0.5,dim),false)
	actor.draw_set_transform(Vector2.ZERO)
	if job==2 and not arc.visible:
		for point in samples:
			var y:float=(clip-point)/0.125
			if y>=0 and y<1:
				Vis.impact(actor,2,handle+Vector2(83,0).rotated(h),y,129 if pick==3 else 93,0.92,h)
	if job==5 and not arc.visible:
		for i in range(3):
			var t:float=(clip-samples[i])/0.30
			if t<0 or t>1: continue
			var start_blade:=start+Vector2(132,28)
			var end:=enemies[1]+Vector2(130 if i==2 else 0,0)
			var u:=minf(1,t*3.8)
			var head:=start_blade.lerp(end,u)+Vector2(0,-104*sin(PI*u) if i!=2 else 0)
			var tail:=start_blade.lerp(end,t*t)
			actor.draw_line(tail,head,Color(UI.HONEY if i==2 else accents,1-t),8)
			actor.draw_set_transform(head,(head-tail).angle())
			actor.draw_texture_rect(tool,Rect2(-129,-25,156,50),false,Color(1,1,1,1-t))
			actor.draw_set_transform(Vector2.ZERO)

func demonstrate_step(origin:Vector2,tex:Texture2D) -> Vector2:
	var time:=clip-0.41
	var u:=clampf(time/0.18,0,1)
	var distance:=float([1850,1250,1550,1680,1620,1990][job])*0.18*1.93
	var dest:=origin+Vector2(distance*u,-45*sin(u*PI))
	var mini:=Main.mobile_lite and Main.phone.detail==0
	var parry:=origin+Vector2(distance*0.61,-31)
	if clip<0.52:
		var pos:=enemies[1].lerp(parry,clip/0.52)
		actor.draw_line(pos,pos+Vector2(99,0),Color("#fd744a83"),17)
		actor.draw_circle(pos,28,Color("#cc264a"))
		actor.draw_circle(pos,19,Color("#ffdb92"))
		actor.draw_circle(pos,10,Color.WHITE)
	if time<=0: return origin
	Vis.step(actor,job,origin,dest,maxf(0,time-0.18),mini)
	for i in range(6):
		var lag:=time-i*0.032
		if lag<0 or lag>0.2 or (mini and i%2): continue
		var dist:=i*0.032/0.18
		var ghost:=origin+Vector2(distance*dist,-45*sin(PI*dist))
		actor.draw_texture_rect(tex,Rect2(ghost-Vector2.ONE*118.5,Vector2.ONE*237),false,Color(accents,0.53*(1-lag/0.2)))
	if time>0.11:
		Vis.impact(actor,job,parry,(time-0.11)/0.29,272)
	if time>=0.18:
		Vis.landing(actor,job,dest,(time-0.18)/0.32,310 if job==1 else 232,false,true,mini)
	if time>=0.11 and time<0.78:
		var fade:=1.0-smoothstep(0.54,0.78,time)
		var pos:=dest-Vector2(139,201+52*time)
		actor.draw_rect(Rect2(pos,Vector2(278,58)),Color("#091d30",0.91*fade))
		actor.draw_string(preload("res://art/tianwai.res"),pos+Vector2(0,41),"◆  完美闪避  ◆",HORIZONTAL_ALIGNMENT_CENTER,278,34,Color(UI.HONEY,fade))
	return dest
