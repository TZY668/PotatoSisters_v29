extends Node2D
const UI=preload("res://ui/sky.gd")
const CHAPTERS=["借月","照影","问心","还山"]
const POEM=["雾开了一线，月光落在剑脊上。","绳子垂进雾里。有人在那头轻轻拽了一下。","第二座桥在水面上碎开了。","登天令尚能用一次。渡口的灯也该点了。"]
const STAGES=["炼气","筑基","金丹","元婴","化神"]
const PATHS=[
	[["青萍剑匣","第三剑穿阵范围加宽\n穿阵伤害提高至 95%","剑"],["回春玉露","每次开剑阵回复 3 点生命\n满血时保留护体效果","露"]],
	[["引雷印","每次踏云额外回复 12 剑意\n更快开启剑阵","雷"],["定风珠","每次踏云追加 0.38 秒保护\n穿越弹幕时更从容","风"]],
	[["登天令","剑阵增加两轮剑雨\n结局走向 · 归山","天"],["渡人灯","开阵保护延长至 2.4 秒\n结局走向 · 留灯","灯"]]]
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
var panel:CanvasLayer
var fail:Label
func _ready() -> void:
	name="Arts"
	arena=get_parent()
	hero=arena.player
	camera=hero.get_node("Camera2D")
	z_index=20
	if Main.job!=5: return
	meter=Button.new()
	meter.name="SwordIntent"
	meter.position=Vector2(694,174)
	meter.size=Vector2(532,70)
	meter.focus_mode=Control.FOCUS_NONE
	meter.pressed.connect(unleash)
	arena.game_ui.add_child(meter)
	meter.hide()
	notice=UI.words(arena.game_ui,"",Rect2(521,257,878,80),43,GOLD,true)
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
	if Main.relic("realm")<stage+1:
		Main.relics.realm=stage+1
		if stage>0: charge(40)
		say("◆   "+STAGES[stage]+"境   ·   "+["照夜出鞘","剑心初成","丹成九转","神游太虚","天地同寿"][stage]+"   ◆")
		SoundManager.play_sfx("heaven",-13,1.25)
	refresh()
func stop() -> void:
	running=false
	crest_left=0
	ult=0
	wave_count=0
	shake=0
	camera.offset=Vector2.ZERO
	hits.clear()
	blades.clear()
	if meter:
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
	if q==last_q: return
	if last_q<0 or (last_q==100)!=(q==100): UI.style(meter,q==100,25,JADE)
	if q==100 and last_q>=0: SoundManager.play_sfx("ready",-14,1.13)
	last_q=q
	var grade:=Main.root_grade(wave)
	var root_text:String=Main.ROOTS[grade]+("·租" if grade>Main.relic("root33") else "")
	meter.text=Main.realm_title()+"  /  "+root_text+"  /  "+("E 万剑归宗" if q>=100 else "剑意 %d  E"%q)
func charge(n:float) -> void:
	if running and Main.job==5:
		Main.relics.qi=clampf(float(Main.relics.get("qi",0.0))+n,0.0,100.0)
func calm() -> void:
	shake=0
	if is_instance_valid(camera): camera.offset=Vector2.ZERO
func kick(amount:float) -> void:
	if not running or (amount<5 and lockout>0) or Main.shake_level()==0: return
	shake=maxf(shake,amount*float([0.0,0.38,0.78,1.12][Main.shake_level()]))
	lockout=0.19
func impact(at:Vector2,heavy:bool,boss:bool) -> void:
	if not running: return
	if hits.size()<(10 if Main.mobile_lite else 26):
		hits.append([at,0.0,1.38 if heavy else 0.84,clock*7.0])
	kick(10.0 if boss else 3.5 if heavy else 1.4)
func dash() -> void:
	if Main.job!=5: return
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
func release_skill() -> void:
	crest(hero.global_position)
	kick(float([7,9,6,8,9,11][Main.job]))
	if Main.job==5:
		charge(25)
		say("一 剑 开 天")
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
	target.enemy_hurt(damage*bonus*((1.45+0.15*Main.relic("jade")) if third else 1.0))
	if not running or not third: return
	kick(3.2)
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
	ult=2.15
	wave_count=(7 if Main.relic("dao3")==1 else 5)+(1 if stage>=2 else 0)
	if wave_count==8: ult=2.45
	delay=0.22
	hero.grace_time=maxf(hero.grace_time,(2.4 if Main.relic("dao3")==2 else 0.85)+(0.5 if stage>=3 else 0.0))
	if Main.element_is(1): hero.heal(2)
	if Main.relic("dao1")==2: hero.heal(3)
	say("天 地 为 炉    ◆    万 剑 归 宗")
	kick(12)
	SoundManager.play_sfx("heaven",-6)
	for shot in get_tree().get_nodes_in_group("hostile_shots"):
		if shot.global_position.distance_squared_to(hero.global_position)<=640000: shot.queue_free()
func rain() -> void:
	wave_count-=1
	delay+=0.26
	var radius:=800.0
	var center:Vector2=hero.global_position
	var origin:=center+Vector2.from_angle(clock*5)*470
	var drawn:=0
	for foe in get_tree().get_nodes_in_group("enemy"):
		if foe.is_queued_for_deletion() or center.distance_squared_to(foe.global_position)>radius*radius: continue
		if drawn<(3 if Main.mobile_lite else 7) and blades.size()<18:
			blades.append([origin,foe.global_position,0.0,true])
			drawn+=1
		foe.enemy_hurt((3.4+stage*1.25)*(1.18 if Main.element_is(3) else 1.0)*pow(1.24,hero.weapon_level-1))
		if not running: return
func _process(dt:float) -> void:
	if not running: return
	var real:=dt/Engine.time_scale
	clock+=dt
	lockout=maxf(0,lockout-real)
	if shake>0:
		shake=maxf(0,shake-real*53)
		camera.offset=Vector2(sin(clock*111),cos(clock*147))*shake
	elif camera.offset!=Vector2.ZERO: camera.offset=Vector2.ZERO
	var dirty:=not hits.is_empty() or not blades.is_empty() or crest_left>0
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
			if wave_count>0 and delay<=0: rain()
		dirty=true
	if dirty: queue_redraw()
func _draw() -> void:
	if not running: return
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
		if ult>0: formation(pos)
		else:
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
	var n:=12 if Main.mobile_lite else 24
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
		draw_string(ThemeDB.fallback_font,a-Vector2(19,-14),"乾兑离震巽坎艮坤"[i],HORIZONTAL_ALIGNMENT_CENTER,42,36,Color(GOLD,f))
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
	var bg:=UI.icon(panel,load("res://art/xian.png"),Rect2(0,0,1920,1080))
	bg.stretch_mode=TextureRect.STRETCH_SCALE
	var shade:=ColorRect.new()
	shade.color=Color("#071128ad")
	shade.size=Vector2(1920,1080)
	panel.add_child(shade)
	UI.words(panel,"仙   /   借 月 还 山       ◆       第 %d 劫"%trial,Rect2(0,93,1920,68),35,JADE,true)
	UI.words(panel,["破境 · 剑与药","问心 · 雷与风","抉择 · 去与留"][trial-1],Rect2(0,174,1920,117),75,GOLD,true)
	UI.words(panel,POEM[trial],Rect2(0,300,1920,62),33,UI.TEXT,true)
	for i in range(2):
		var entry:Array=PATHS[trial-1][i]
		var c:=GOLD if i==0 else JADE
		var x:=269+i*720
		UI.panel(panel,Rect2(x,413,662,462),Color("#0d2235ef"),c)
		UI.words(panel,"◇    "+entry[2]+"    ◇",Rect2(x,438,662,75),40,c,true)
		UI.words(panel,entry[0],Rect2(x,511,662,84),52,UI.TEXT,true)
		UI.words(panel,entry[1],Rect2(x,604,662,124),29,c,true)
		var btn:=Button.new()
		btn.position=Vector2(x+77,746)
		btn.size=Vector2(508,87)
		btn.text="收下"+entry[0]
		UI.style(btn,false,31,c)
		panel.add_child(btn)
		btn.pressed.connect(choose.bind(i))
		if i==0: btn.grab_focus()
	fail=UI.words(panel,"二选一   ·   法宝随本局存档保留",Rect2(0,910,1920,72),28,UI.TEXT,true)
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
	return "渡劫获得法宝   ·   第 5 / 10 / 15 波" if tags.is_empty() else "法宝    "+"  /  ".join(tags)
