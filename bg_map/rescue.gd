extends Node2D
const G=preload("res://ui/grove.gd")
var arena
var hero
var wave:=0
var kind:=0
var animal:=0
var buddy:=-1
var active:=false
var won:=false
var tick:=0.0
var stage:=0
var held:=0.0
var route:=PackedVector2Array()
var badge:=Label.new()
var help:=Label.new()
var arrow:=Label.new()
var follower:=Sprite2D.new()
var notice:=""
var until:=0.0
var cheer:=0.0
var used:=false
var target:=Vector2.ZERO
var progress:=0.0
func _ready() -> void:
	arena=get_parent()
	hero=arena.player
	z_index=12
	texture_filter=TEXTURE_FILTER_NEAREST
	for label in [badge,help,arrow]:
		label.mouse_filter=Control.MOUSE_FILTER_IGNORE
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size",24)
		label.add_theme_constant_override("outline_size",6)
		label.add_theme_color_override("font_outline_color",Color("#251836"))
		arena.game_ui.add_child(label)
	badge.position=Vector2(515,826)
	badge.size=Vector2(890,50)
	badge.modulate=Color("#ffefad")
	help.position=Vector2(505,866)
	help.size=Vector2(910,45)
	help.modulate=Color("#94ffeb")
	arrow.size=Vector2(72,60)
	arrow.add_theme_font_size_override("font_size",43)
	arrow.pivot_offset=Vector2(36,30)
	arrow.text="→"
	arrow.modulate=Color("#ffeb93")
	arrow.hide()
	follower.scale=Vector2.ONE*2.35
	follower.z_index=13
	follower.hide()
	add_child(follower)

func begin(n:int) -> void:
	wave=n
	tick=0
	won=false
	notice=""
	until=0
	cheer=0
	held=0
	progress=0
	stage=0
	buddy=G.selected()
	used=Main.relic("aid_wave")==wave
	follower.visible=buddy>=0
	if buddy>=0:
		follower.texture=G.sprite(buddy,0)
		follower.position=hero.global_position+Vector2(119,90)
	active=wave%5!=0
	arrow.hide()
	badge.text=""
	help.text=""
	route.clear()
	queue_redraw()
	if not active: return
	var index:=wave-1-floori(wave/5.0)
	animal=index%6
	kind=(index+floori(index/6.0))%4
	var origin:Vector2=hero.global_position
	for j in range([1,2,1,3][kind]):
		var goal:=origin+Vector2.from_angle(wave*2.4+j*1.7)*(480 if j==0 else 575)
		var best:=INF
		var spot:=origin
		for cell in arena.tilemap.get_used_cells(0):
			if cell.x<2 or cell.y<2 or cell.x>22 or cell.y>17: continue
			var point:Vector2=arena.tilemap.to_global(arena.tilemap.map_to_local(cell))
			var distance:=point.distance_to(origin)
			if distance<365 or distance>680: continue
			if route.size()>1 and point.distance_to(route[0])<290: continue
			var cost:=point.distance_squared_to(goal)
			if cost<best:
				best=cost
				spot=point
		route.append(spot)
		origin=spot
	target=route[0]
func message(s:String) -> void:
	notice=s
	until=tick+1.4
func _unhandled_key_input(e:InputEvent) -> void:
	if e is InputEventKey and e.keycode==KEY_F and e.pressed and not e.echo and not get_tree().paused:
		assist()
func assist() -> void:
	if buddy<0 or used or hero.is_dead or arena.is_game_over or wave<=0 or get_tree().paused: return
	match buddy:
		0:
			if hero.now_hp>=hero.max_hp:
				message("生命已满，奶糖兔保留糖果")
				return
			hero.heal(3)
		1:
			hero.dash_cooldown=0
			hero.rush=maxf(hero.rush,3)
		2:
			var bullets:=get_tree().get_nodes_in_group("hostile_shots").filter(func(b):return not b.is_queued_for_deletion())
			if bullets.is_empty():
				message("场上没有敌弹")
				return
			for b in bullets: b.queue_free()
		3:
			if get_tree().get_nodes_in_group("enemy").is_empty():
				message("等敌人靠近再呼叫")
				return
			arena.freeze_time=maxf(arena.freeze_time,1.6)
		4: hero.grace_time=maxf(hero.grace_time,2)
		5:
			if not Main.active_ready() or hero.arc_cd<=0:
				message("右键技能进入冷却后才能刷新")
				return
			hero.arc_cd=0
	Main.relics["aid_wave"]=wave
	used=true
	cheer=tick+0.85
	message(G.NAMES[buddy]+"  ♥  "+G.HELP[buddy])
	SoundManager.play_sfx("ready",-9,1.35)
func _process(delta:float) -> void:
	if not wave or arena.is_game_over: return
	badge.visible=not arena.game_ui.folds[2]
	help.visible=not arena.game_ui.folds[2]
	tick+=delta
	if buddy>=0:
		var happy:=tick<cheer
		var dest:Vector2=hero.global_position+Vector2(136+sin(tick*2)*10,79-absf(sin(tick*5))*(65 if happy else 18))
		follower.position=follower.position.lerp(dest,1-exp(-delta*12))
		var f:=4 if happy else (2 if fmod(tick,4)>3.83 else (1 if sin(9*tick)>0 else 0))
		follower.texture.region.position.x=f*40
		help.text="F  "+G.NAMES[buddy]+"   ·   "+("本波已支援" if used else G.HELP[buddy])
	else: help.text=""
	if tick<until: help.text=notice
	if not active:
		if buddy>=0 or won: queue_redraw()
		return
	var dist:float=target.distance_to(hero.global_position)
	var text:String=["靠近光圈，救出小家伙","靠近接应，再送到小旗","站在光圈内修复信标","依次点亮三颗星"][kind]
	if kind==1 and stage==1: text="带它到小旗旁"
	if kind==2:
		if dist<=177: held+=delta
		progress=minf(1,held/1.8)
		text+="  %d%%"%floori(progress*100)
	if kind==3: text+="  %d / 3"%stage
	badge.text=G.NAMES[animal]+"   ·   "+text
	var screen:Vector2=get_global_transform_with_canvas()*target
	var edge:=screen.clamp(Vector2(95,180),Vector2(1825,802))
	arrow.visible=screen.distance_to(edge)>45
	arrow.position=edge-arrow.pivot_offset
	arrow.rotation=edge.direction_to(screen).angle()
	if (progress>=1 if kind==2 else dist<=122):
		stage+=1
		SoundManager.play_sfx("ready",-12,1+0.18*stage)
		if stage>=route.size():
			active=false
			won=true
			hero.heal(2*Main.relic("rescue"))
			arena.expedition.charge(20)
			arrow.hide()
			badge.text="♥  "+G.NAMES[animal]+Main.money(" 已获救    ·    守到本波结束  +6 金币")
			hero.dash_cooldown=0
			hero.grace_time=maxf(hero.grace_time,0.7)
			cheer=tick+1
		else:
			target=route[stage]
	queue_redraw()
func settle() -> void:
	if not won or wave!=arena.game_ui.now_round_num: return
	won=false
	hero.gold+=6
	Main.record_stat("rescued_"+str(animal),1)
	if not Main.ranks.has_section_key("grove","selected"):
		Main.ranks.set_value("grove","selected",animal)
	Main.save_profile()
func _draw() -> void:
	if buddy>=0 and Main.stat("rescued_"+str(buddy))>=3:
		var star:=follower.position+Vector2(32,-42+sin(tick*4)*4)
		draw_rect(Rect2(star-Vector2(10,3),Vector2(20,6)),Color("#ffba44"))
		draw_rect(Rect2(star-Vector2(3,10),Vector2(6,20)),Color("#fff7b7"))
	if not active and not won: return
	var color:=Color(G.TINT[animal])
	var r:=177 if kind==2 else 122
	var pos:=target+Vector2(0,-16-absf(sin(tick*3))*16)
	if active:
		draw_circle(target,r,Color(0.17,0.12,0.25,0.23))
		draw_arc(target,r,0,TAU,36,Color("#322442"),11)
		draw_arc(target,r,0,TAU,36,color,6)
		if progress>0: draw_arc(target,r,-PI/2,TAU*progress-PI/2,48,Color.WHITE,13)
		for i in range(6):
			var p:=target+Vector2.from_angle(tick+i*PI/3)*r
			draw_rect(Rect2(p-Vector2(8,8),Vector2(16,16)),Color("#fff6be"))
	if active and kind==1 and stage==1:
		draw_rect(Rect2(pos.x-12,pos.y-72,13,154),Color("#3b2849"))
		draw_rect(Rect2(pos.x,pos.y-70,85,52),color)
		pos=hero.global_position+Vector2(0,-143)
	elif active and kind==3 and stage<2:
		for i in range(5):
			draw_line(pos,pos+Vector2.from_angle(TAU*i/5-PI/2)*57,Color("#ffda62"),32)
		draw_circle(pos,30,Color("#fff8c4"))
		return
	var frame:=4 if won else (2 if fmod(tick,3)>2.7 else 0)
	draw_texture_rect_region(G.PETS,Rect2(pos-Vector2(80,80),Vector2(160,160)),Rect2(frame*40,animal*40,40,40))
	if won:
		draw_string(preload("res://art/tianwai.res"),pos+Vector2(-62,-91),"谢谢你！",HORIZONTAL_ALIGNMENT_CENTER,140,32,Color("#fff7c6"))
