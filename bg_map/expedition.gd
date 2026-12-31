extends Node2D
const ART=preload("res://art/spirits.png")
var hud:=Control.new()
var arena
var hero
var wave:=0
var id:=0
var lv:=1
var power:=100.0
var ready_glow:=0.0
var clean:=true
var clock:=0.0
var effect:=0.0
var alt:=false
var origin:=Vector2.ZERO
var axis:=Vector2.RIGHT
var pulse:=0
var wait:=0.0
var flash:=0.0
var links:=PackedVector2Array()
var storm:=0.0
var meteor:=Vector2.ZERO
var impact:=0.0
var note:=""
var hint:=0.0
var on:=false
var tint:=Color.WHITE
func _ready() -> void:
	arena=get_parent()
	hero=arena.player
	z_index=24
	texture_filter=TEXTURE_FILTER_NEAREST
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud.position=Vector2(34,552)
	hud.size=Vector2(404,128)
	hud.texture_filter=TEXTURE_FILTER_NEAREST
	hud.draw.connect(meter)
	arena.game_ui.add_child(hud)
func start(n:int) -> void:
	on=true
	wave=n
	id=Main.spirit_id()
	tint=Color(Main.STINT[id])
	lv=mini(4,1+floori((wave-1)/5.0))
	clock=0
	hint=0
	effect=0
	flash=0
	impact=0
	storm=3.8
	links.clear()
	clean=Main.relic("scar")!=wave
	power=float(Main.relics.get("spark",100))
	ready_glow=0.55 if power>=100 else 0
	if Main.trials()&4:
		var hunter=arena.now_enemies.spawn_enemy()
		hunter.global_position=arena.now_enemies.get_spawn_position(670)
		hunter.crown()
	if wave in [6,11,16]: tell("星灵成长   ·   Lv.%d"%lv)
	hud.queue_redraw()
	queue_redraw()
func end() -> void:
	on=false
	effect=0
	flash=0
	impact=0
	queue_redraw()
func hurt() -> void:
	if on:
		clean=false
		Main.relics["scar"]=wave
func charge(n:float) -> void:
	if not on: return
	if power>=100: return
	power=minf(100,power+n)
	if power>=100:
		ready_glow=0.85
		SoundManager.play_sfx("ready",-15,1.18)
	Main.relics["spark"]=floori(power)
func tell(s:String) -> void:
	note=s
	hint=1.5
func _unhandled_key_input(e:InputEvent) -> void:
	if e is InputEventKey and e.keycode==KEY_R and e.pressed and not e.echo and not get_tree().paused:
		cast(e.shift_pressed,hero.get_global_mouse_position())
func nearest(at:Vector2,r:float,skip:Array) -> Node2D:
	var chosen:Node2D
	var d:=r*r
	for unit in get_tree().get_nodes_in_group("enemy"):
		if unit.is_queued_for_deletion() or unit in skip: continue
		var next:=at.distance_squared_to(unit.global_position)
		if next<d:
			chosen=unit
			d=next
	return chosen
func cast(shift:bool,aim:Vector2) -> void:
	if not on or arena.is_game_over or hero.is_dead or get_tree().paused: return
	if effect>0:
		tell("星灵正在施法")
		return
	if power<100:
		tell("击败敌人或完美闪避可充能")
		return
	origin=hero.global_position
	axis=origin.direction_to(aim)
	if axis==Vector2.ZERO: axis=Vector2.RIGHT
	alt=shift
	var first=nearest(origin,1100,[])
	if id==0 and alt:
		var pointed=nearest(aim,290,[])
		if pointed!=null and origin.distance_to(pointed.global_position)<=1100: first=pointed
	if id==0 and first==null and opportunity(): first=arena.now_enemies.boss_enemy
	if id==2 and not alt and nearest(origin,675,[])==null and not opportunity():
		tell("附近没有敌人，保留星灵能量")
		return
	if (id==0 and first==null) or (id==1 and alt and nearest(origin,385+35*lv,[])==null):
		tell("范围内没有目标")
		return
	tell(Main.ALT[id] if alt else Main.CAST[id])
	break_boss()
	power=0
	Main.relics["spark"]=0
	SoundManager.play_sfx("charge",-8,1.35)
	pulse=0
	wait=0
	links.clear()
	match id:
		0:
			var seen:Array=[]
			links.append(origin)
			for i in range(1 if alt else 3+lv):
				if not is_instance_valid(first) or first.is_queued_for_deletion(): break
				var p:Vector2=first.global_position
				links.append(p)
				seen.append(first)
				flash=0.4
				first.enemy_hurt((24 if alt else 7.5)*strength())
				if not on: break
				first=nearest(p,520,seen)
		1:
			effect=0.52 if alt else 2.8+0.4*lv
			if alt:
				for unit in get_tree().get_nodes_in_group("enemy"):
					if not unit.is_queued_for_deletion() and origin.distance_to(unit.global_position)<=385+35*lv:
						unit.iced=1.8+lv*0.25 if not unit.is_boss else 0.85
						unit.enemy_hurt(6.5*strength())
						if not on: break
		2:
			effect=1.18 if alt else 3.4+0.6*lv
func strength() -> float:
	var best:=1
	for weapon in hero.now_weapons.get_children(): best=maxi(best,weapon.rank)
	return (1.0+(lv-1)*0.42)*pow(1.21,best-1)
func fire() -> void:
	if alt:
		var center:=origin+axis*(155+240*pulse)
		links=PackedVector2Array([center])
		flash=0.32
		for unit in get_tree().get_nodes_in_group("enemy"):
			if not unit.is_queued_for_deletion() and unit.global_position.distance_to(center)<=184:
				unit.enemy_hurt(10*strength())
				if not on: break
		pulse+=1
		wait=0.34
	else:
		var unit=nearest(origin,675,[])
		if unit!=null:
			links=PackedVector2Array([origin,unit.global_position])
			flash=0.19
			unit.enemy_hurt(2.7*strength())
		wait=0.42
var redraw34:=0.0
var had_effect:=false
func _process(dt:float) -> void:
	if not on or arena.is_game_over: return
	clock+=dt
	hint=maxf(0,hint-dt)
	flash=maxf(0,flash-dt)
	impact=maxf(0,impact-dt)
	ready_glow=maxf(0,ready_glow-dt)
	charge((4.5 if wave%5==0 else 3.0)*dt)
	if Main.trials()&2:
		storm-=dt
		if storm<=1.2 and storm+dt>1.2:
			meteor=hero.global_position
			SoundManager.play_sfx("charge",-14,0.6)
		if storm<=0:
			storm=4.6
			impact=0.32
			if meteor.distance_to(hero.global_position)<=160: hero.take_enemy_hit(1+floori(wave/10.0))
			if hero.is_dead: return
	if effect>0:
		effect=maxf(0,effect-dt)
		if id==1 and not alt:
			for shot in get_tree().get_nodes_in_group("hostile_shots"):
				if hero.global_position.distance_to(shot.global_position)<=178: shot.queue_free()
		elif id==2:
			wait-=dt
			if wait<=0 and (not alt or pulse<3): fire()
	redraw34-=dt/Engine.time_scale
	if not Main.mobile_lite or redraw34<=0:
		hud.queue_redraw()
		redraw34=0.09 if Main.mobile_lite else 0.075
	var showing:bool=effect>0 or flash>0 or impact>0 or ready_glow>0 or (bool(Main.trials()&2) and storm<1.2)
	if showing or had_effect: queue_redraw()
	had_effect=showing
func face() -> Rect2:
	return Rect2(floori(clock*8)%8*48,id*48,48,48)
func meter() -> void:
	if not on: return
	if opportunity():
		var by:=-307 if Main.job==5 else -375
		hud.draw_rect(Rect2(693,by,466,49),Color("#31203bef"))
		hud.draw_string(preload("res://art/tianwai.res"),Vector2(693,by+35),"点星灵    ·    打断蓄力" if Main.mobile_lite else "R  星灵击破    ·    打断蓄力",HORIZONTAL_ALIGNMENT_CENTER,466,28,Color("#ffdb7b"))
	if arena.game_ui.folds[1]: return
	hud.draw_rect(Rect2(0,0,404,123),Color("#171630eb"))
	hud.draw_rect(Rect2(0,0,5,123),tint)
	if power>=100:
		hud.draw_rect(Rect2(1,1,402,121),Color(tint,0.6+0.3*sin(clock*4)),false,3)
		for j in range(3):
			var p:=Vector2(44,42)+Vector2.from_angle(clock*1.4+j*TAU/3)*34
			hud.draw_rect(Rect2(p-Vector2(2,5),Vector2(4,10)),Color("#fff2ac"))
			hud.draw_rect(Rect2(p-Vector2(5,2),Vector2(10,4)),Color.WHITE)
	hud.draw_texture_rect_region(ART,Rect2(9,3,76,76),face())
	var font:=preload("res://art/tianwai.res")
	hud.draw_string(font,Vector2(92,29),"%s  Lv.%d"%[Main.SPIRITS[id],lv],HORIZONTAL_ALIGNMENT_LEFT,200,23,tint)
	hud.draw_string(font,Vector2(270,29),"%.1f 秒"%effect if effect>0 else "就绪" if power>=100 else "%d%%"%int(power),HORIZONTAL_ALIGNMENT_RIGHT,120,21,Color.WHITE)
	hud.draw_rect(Rect2(92,40,296,9),Color("#514969"))
	hud.draw_rect(Rect2(92,40,power*2.96,9),tint)
	for j in range(1,10): hud.draw_rect(Rect2(92+29.6*j,40,3,9),Color("#15132d"))
	if ready_glow>0:
		hud.draw_rect(Rect2(92,40,296,9),Color(1,1,1,ready_glow))
	var caption:String="R "+Main.CAST[id]+"   Shift+R "+Main.ALT[id]
	if effect>0: caption=(Main.ALT[id] if alt else Main.CAST[id])+"  ·  生效中"
	hud.draw_string(font,Vector2(91,76),note if hint>0 else caption,HORIZONTAL_ALIGNMENT_LEFT,310,18,Color.WHITE)
	var stats:="战绩 %d   ×%.2f    %s"%[Main.relic("points22"),1+Main.stars(Main.trials())*0.25,"无伤中" if clean else "已受伤"]
	hud.draw_string(font,Vector2(16,109),stats,HORIZONTAL_ALIGNMENT_LEFT,380,20,Color("#ffdfad"))
func _draw() -> void:
	if not on: return
	if (Main.trials()&2 and storm<1.2) or impact>0:
		draw_circle(meteor,160,Color(1,0.13,0.18,0.26))
		draw_arc(meteor,160,0,TAU,48,Color("#ff4361"),9)
		draw_arc(meteor,160*clampf(1-storm/1.2,0.02,1),0,TAU,48,Color("#fff2bc"),6)
		for i in range(8):
			var pt:=meteor+Vector2.from_angle(TAU*i/8+clock)*160
			draw_rect(Rect2(pt-Vector2.ONE*10,Vector2.ONE*20),Color("#ff7c42"))
		if impact>0: draw_circle(meteor,160*impact/0.32,Color("#fff196bb"))
	if ready_glow>0 and power>=100:
		for i in range(7):
			var pt:Vector2=hero.global_position+Vector2.from_angle(TAU*i/7+clock)*((1-ready_glow)*74+64)
			draw_rect(Rect2(pt-Vector2(4,4),Vector2(8,8)),Color(tint,ready_glow))
	if id==1 and effect>0:
		var center:Vector2=origin if alt else hero.global_position
		var r:float=(385+35*lv)*(1-effect/0.52) if alt else 178
		draw_arc(center,maxf(1,r),0,TAU,48,tint,6)
		for i in range(8):
			var pt:=center+Vector2.from_angle(TAU*i/8+clock*3)*r
			draw_rect(Rect2(pt-Vector2(5,15),Vector2(10,30)),tint)
			draw_rect(Rect2(pt-Vector2(15,5),Vector2(30,10)),Color.WHITE)
	if id==2 and effect>0 and not alt:
		draw_arc(origin,77,0,TAU,32,tint,6)
		draw_texture_rect_region(ART,Rect2(origin-Vector2(76,104),Vector2(152,152)),face())
	if flash<=0: return
	if id==2 and alt:
		draw_circle(links[0],184,Color(1,0.35,0.09,flash))
		draw_arc(links[0],184*(1-flash/0.34),0,TAU,36,tint,12)
		for i in range(16):
			var pt:=links[0]+Vector2.from_angle(i*PI/8)*(1-flash)*184
			draw_rect(Rect2(pt,Vector2(12,19)),Color("#fff399"))
	else:
		for j in range(1,links.size()):
			var a:=links[j-1]
			var b:=links[j]
			var path:=PackedVector2Array([a])
			for i in range(1,10):
				var p:=a.lerp(b,i*0.1)
				if id==0: p+=a.direction_to(b).orthogonal()*sin(i*7.8+clock*42)*21
				path.append(p)
			path.append(b)
			draw_polyline(path,Color(tint,0.24),23)
			draw_polyline(path,tint,12)
			draw_polyline(path,Color.WHITE,5)

func opportunity() -> bool:
	if not on or power<100 or effect>0 or Main.relic("broken22")==wave: return false
	var boss=arena.now_enemies.boss_enemy
	return is_instance_valid(boss) and not boss.is_queued_for_deletion() and boss.warning>0 and boss.warning<=0.55

func break_boss() -> void:
	if not opportunity(): return
	Main.relics["broken22"]=wave
	arena.now_enemies.boss_enemy.break_cast()
	tell("击破！  2 秒内伤害 +25%")
	SoundManager.play_sfx("equip",-7,0.94)
