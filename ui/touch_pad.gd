extends Control
const PAD:=Vector2(235,786)
const POS:=[Vector2(1795,910),Vector2(1620,910),Vector2(1795,730),Vector2(1620,730),Vector2(1795,555),Vector2(1620,555),Vector2(1450,100)]
const TEXT:=["闪避","职业","星灵","变招","时间","支援","暂停"]
const E_POS:=Vector2(1444,730)
var shown_state:=-2
var knob:=Node2D.new()
var lights_on:=false
var finger:=-1
var arena
var hero
func _ready() -> void:
	name="TouchPad"
	arena=get_parent().get_parent()
	hero=arena.player
	mouse_filter=MOUSE_FILTER_IGNORE
	process_mode=Node.PROCESS_MODE_ALWAYS
	size=Vector2(1920,1080)
	knob.position=PAD
	knob.draw.connect(func(): knob.draw_circle(Vector2.ZERO,38,Color("#9ae2dbbe")))
	add_child(knob)
func reset() -> void:
	finger=-1
	if is_instance_valid(hero): hero.stick=Vector2.ZERO
	if is_instance_valid(knob): knob.position=PAD
func _notification(what:int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT: reset()
func _process(_dt:float) -> void:
	visible=not get_tree().paused and not arena.is_game_over and not arena.get_node("scene_update").visible
	if not visible and finger>=0: reset()
	if visible and Main.job==5:
		var state:int=arena.arts.charged_state()
		if state!=shown_state:
			shown_state=state
			lights_on=Main.relic("lanterns")==3
			queue_redraw()
func _input(e:InputEvent) -> void:
	if not is_visible_in_tree() or get_tree().paused: return
	if not (e is InputEventScreenTouch or e is InputEventScreenDrag): return
	var p:Vector2=get_global_transform_with_canvas().affine_inverse()*e.position
	if e.index==finger:
		if e is InputEventScreenTouch and not e.pressed: reset()
		else: steer(p)
	elif e is InputEventScreenTouch and e.pressed:
		if Main.job==5 and arena.arts.meter.visible and (arena.arts.meter.get_rect().has_point(p) or p.distance_to(E_POS)<=79):
			arena.arts.unleash()
			get_viewport().set_input_as_handled()
			return
		if finger<0 and p.distance_to(PAD)<=105:
			finger=e.index
			steer(p)
		else:
			for i in range(POS.size()):
				if p.distance_to(POS[i])<=79:
					act(i)
					get_viewport().set_input_as_handled()
					return
			return
	else: return
	get_viewport().set_input_as_handled()
func steer(p:Vector2) -> void:
	hero.stick=((p-PAD)/88.0).limit_length() if p.distance_to(PAD)>13 else Vector2.ZERO
	knob.position=PAD+hero.stick*78
func act(i:int) -> void:
	var target=arena.expedition.nearest(hero.global_position,1500,[])
	var aim:Vector2=target.global_position if target!=null else hero.global_position+(hero.stick.normalized() if not hero.stick.is_zero_approx() else Vector2.RIGHT)*250
	match i:
		0: hero.dash_requested=true
		1: hero.cast_arc(aim-hero.global_position)
		2,3: arena.expedition.cast(i==3,aim)
		4: arena.set_focus_time(not arena.focus_active)
		5: arena.rescue.assist()
		6:
			reset()
			arena._toggle_pause_menu()
func _draw() -> void:
	draw_circle(PAD,99,Color("#14182f80"))
	draw_arc(PAD,99,0,TAU,44,Color("#92e5dfad"),4)
	for i in range(POS.size()):
		var c:Vector2=POS[i]
		var tint:=Color("#ffcf80") if i<2 else Color("#9df6e8")
		draw_circle(c,73,Color("#151932bb"))
		draw_arc(c,73,0,TAU,36,tint,3)
		var label:String=TEXT[i]
		if lights_on and i<2 and (i==0 or Main.active_ready()):
			label="回澜" if i==0 else "断潮"
			draw_arc(c,78,0,TAU,36,Color("#ffe4a1"),5)
		draw_string(preload("res://art/tianwai.res"),c+Vector2(-70,12),label,HORIZONTAL_ALIGNMENT_CENTER,140,33,tint)

	if Main.job==5 and shown_state>=0:
		var current=arena.arts
		var busy:bool=current.ult>0
		var q:=Main.relic("qi")
		var dual:bool=current.tide.duet if busy else lights_on
		var hue:=Color("#ffd377") if dual else Color("#77ffde")
		var bright:=q==100 and not busy
		var progress:float=(1.0-current.wave_count/float(maxi(1,current.rain_total))) if busy else q*0.01
		draw_circle(E_POS,73,hue if bright else Color("#0a1c32ed"))
		draw_arc(E_POS,74,0,TAU,36,Color(hue,0.28),6)
		if progress>0: draw_arc(E_POS,74,-PI/2,-PI/2+TAU*progress,36,hue,7)
		var caption:="同舟" if dual else "开阵"
		if busy: caption="剑雨" if current.wave_count>0 else "合璧" if dual else "终剑"
		var face:=preload("res://art/tianwai.res")
		draw_string(face,E_POS+Vector2(-64,11 if bright else -1),caption,HORIZONTAL_ALIGNMENT_CENTER,128,34,Color("#082030") if bright else hue)
		if not bright: draw_string(face,E_POS+Vector2(-64,35),("%d/%d"%[current.rain_total-current.wave_count,current.rain_total] if busy else str(q)+"%"),HORIZONTAL_ALIGNMENT_CENTER,128,26,Color.WHITE)
