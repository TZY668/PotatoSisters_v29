extends Player

@onready var playerAni = $playerAni
@onready var now_weapons = $now_weapons

# 移动相关变量
var wasd_dir = Vector2.ZERO          # WASD输入方向
var mouse_dir = Vector2.ZERO         # 鼠标方向（实时）
var current_move_dir = Vector2.ZERO  # 当前实际移动方向
var using_mouse = false              # 是否使用鼠标控制
var travel_dir:=Vector2.ZERO

# 属性系统变量（保持原样）
var level_add_num = 0
var regen_clock := 0.0
var rush := 0.0
var grace_time: float = 0.0
var is_dead = false
var pet_visual: Node2D = null

signal player_dead

func _ready():
	is_dead = false
	init_attr()
	if Main.pending_save.is_empty():
		max_hp += int(Main.get_difficulty_config().hp_bonus)
		now_hp = max_hp
		max_hp += int([0,6,1,1,2,1][Main.job]) + 2*int(Main.talents[1])
		now_hp = max_hp
		basic_hurt += int(Main.talents[0])
		if Main.job==0:
			speed += 25*int(Main.talents[2])
	if now_weapons:
		now_weapons.sync_weapon_count(weapon_count)
	var selected_character = "player1"
	if has_node("/root/Main") and Main.selected_character != "":
		selected_character = Main.selected_character
	choosePlayer(selected_character)
	if has_node("/root/Main"):
		var fresh:=Main.pending_save.is_empty()
		Main.apply_pending_save(self)
		if Main.job==Main.XIAN:
			Main.init_dao()
			if fresh: gold+=8
			Main.sync_dao(self)
		Main.apply_pet_to_player(self)
	_setup_pet_visual()

func init_attr():
	speed = [515,505,485,475,490,510][Main.job]
	now_hp = 9
	max_hp = 9
	max_exp = 5
	now_exp = 0
	level = 1
	gold = 0
	weapon_count = 1
	weapon_level = 1
	owned_weapon_types = ["pistol"]

var breath := 0.0
var rest_weight := 0.0
func choosePlayer(type):
	var frames := SpriteFrames.new()
	var id: String = "cat" if type=="player1" else "dog"
	for i in range(7):
		frames.add_frame("default",preload("res://player/critters.gd").sprite(id,i,false,Main.job))
	frames.set_animation_speed("default",7.0)
	playerAni.sprite_frames = frames
	playerAni.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	playerAni.scale = Vector2.ONE*5.6
	playerAni.pause()
	if hands.get_parent()==null:
		hands.hframes=1
		hands.texture_filter=TEXTURE_FILTER_NEAREST
		hands.hide()
		add_child(hands)

func heal(value: int) -> void:
	if is_dead or now_hp>=max_hp or value<=0:
		return
	var gained: int = mini(max_hp-now_hp,value)
	now_hp += gained
	var popup := Label.new()
	popup.text = "+%d" % gained
	popup.position = Vector2(-32,-170)
	popup.add_theme_font_size_override("font_size",52)
	popup.add_theme_color_override("font_color",Color("#7fffaa"))
	popup.add_theme_constant_override("outline_size",9)
	popup.z_index = 40
	add_child(popup)
	var anim := popup.create_tween()
	anim.tween_property(popup,"position:y",-252,0.74)
	anim.parallel().tween_property(popup,"modulate:a",0.0,0.74)
	anim.tween_callback(popup.queue_free)

func _process(delta):
	arc_cd=maxf(0.0,arc_cd-delta)
	var regen: int = Main.talents[3]
	if not is_dead and regen>0 and now_hp<max_hp:
		regen_clock += delta
		var period: float = 10.0/regen
		while regen_clock>=period:
			regen_clock -= period
			heal(1)
	else:
		regen_clock = 0.0
	rush = maxf(0.0,rush-delta)
	if grace_time > 0:
		grace_time = maxf(0.0, grace_time-delta)
		playerAni.modulate.a = 0.58 if grace_time > 0 else 1.0
	if is_dead:
		velocity = Vector2.ZERO
		return

	# 1. 获取WASD输入（支持组合方向）
	var input_x = 0
	var input_y = 0
	if Input.is_key_pressed(KEY_A):
		input_x -= 1
	if Input.is_key_pressed(KEY_D):
		input_x += 1
	if Input.is_key_pressed(KEY_W):
		input_y -= 1
	if Input.is_key_pressed(KEY_S):
		input_y += 1
	wasd_dir = Vector2(input_x, input_y).normalized() if input_x != 0 or input_y != 0 else Vector2.ZERO
	
	# 2. 获取鼠标方向（实时）
	var mouse_pos = get_global_mouse_position()
	var self_pos = global_position
	var raw_mouse_dir = (mouse_pos - self_pos).normalized()
	mouse_dir = raw_mouse_dir if raw_mouse_dir.length() > 0 else Vector2.ZERO
	
	# Keyboard always wins, even when the cursor crosses the hero.
	current_move_dir=wasd_dir
	if not stick.is_zero_approx(): current_move_dir=stick
	if using_mouse and wasd_dir==Vector2.ZERO:
		if mouse_pos.distance_to(self_pos)>36:
			travel_dir=mouse_dir
		current_move_dir=travel_dir

	# 4. 移动（仅当可以移动且方向非零）
	dash_cooldown = maxf(0,dash_cooldown-delta)
	combo_time = maxf(0,combo_time-delta)
	if combo_time<=0:
		combo = 0
	if dash_requested:
		start_dash(current_move_dir if current_move_dir!=Vector2.ZERO else mouse_dir)
		dash_requested = false
	if dash_left>0:
		var real_step:float=delta/Engine.time_scale if Main.tarot.has(0) and Engine.time_scale<1 else delta
		var step := minf(dash_left,real_step)
		dash_left -= step
		velocity = dash_dir*float([1850,1250,1550,1680,1620,1990][Main.job])*step/maxf(delta,0.00001)
		move_and_slide()
		trace_clock -= real_step
		if trace_clock<=0:
			trail()
			trace_clock = 0.064 if Main.mobile_lite else 0.032
		if dash_left<=0:
			burst()
	elif current_move_dir != Vector2.ZERO:
		velocity = current_move_dir * (speed + pet_speed_bonus + (180 if rush>0 else 0))
		move_and_slide()
	else:
		velocity = Vector2.ZERO
	
	# 5. 角色朝向：始终面向鼠标位置（用于武器瞄准）
	var resting: bool = velocity.is_zero_approx()
	breath += delta
	rest_weight = move_toward(rest_weight,1.0 if resting else 0.0,delta*5.0)
	var lift := (0.5-0.5*cos(breath*3.0))*rest_weight
	playerAni.flip_h = mouse_pos.x < self_pos.x
	playerAni.scale = Vector2(5.6-0.055*lift,5.6+0.14*lift)
	playerAni.position.y = -2.0*lift
	var beat:=fmod(breath,3.45)
	playerAni.frame = (4 if beat>3.32 else 6 if fmod(beat,0.92)>0.56 else 0) if resting else int(breath*9.0)%4
	if Main.job==5 and get_parent().arts.ult>0:
		playerAni.frame=5
		playerAni.position.y-=14.0*(0.5+0.5*sin(breath*8.0))
	pose(delta)
	_update_pet_visual(delta)

func _setup_pet_visual() -> void:
	if pet_visual != null and is_instance_valid(pet_visual):
		remove_child(pet_visual)
		pet_visual.queue_free()
		pet_visual = null
	if pet_id == "none":
		return
	pet_visual = preload("res://player/pet_companion.gd").new()
	pet_visual.name = "PetFollower"
	pet_visual.set("pet_id", pet_id)
	pet_visual.position = Vector2(-125, 70)
	pet_visual.scale = Vector2(1.8, 1.8)
	pet_visual.z_index = 3
	add_child(pet_visual)

func _update_pet_visual(_delta: float) -> void:
	pass # Companion node animates itself.

var stick:=Vector2.ZERO
func _input(event):
	if event is InputEventKey and event.keycode==KEY_SPACE and event.pressed and not event.echo and not is_dead and not get_tree().paused:
		dash_requested = true
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed and get_viewport().gui_get_hovered_control() is Button:
		return
	# 中键切换鼠标控制模式
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_MIDDLE:
		if event.is_pressed():
			using_mouse = true   # 按住中键时，使用鼠标方向移动
		else:
			# Reset the steering direction on release.
			using_mouse = false
			travel_dir=Vector2.ZERO

# 停止区域信号（保持不变）
func _on_drop_item_area_body_entered(body):
	if body.is_in_group('drop_item') and not body.canMoving:
		self.gold += (1 + self.gold_get + pet_gold_bonus)
		var gain:int=1+exp_get+pet_exp_bonus+(1 if Main.path_for(get_tree().current_scene.game_ui.now_round_num)==1 else 0)
		if Main.job==Main.XIAN:
			Main.add_practice(self,gain)
			body.canMoving=true
			return
		self.now_exp+=gain
		if self.now_exp >= self.max_exp:
			self.level += 1
			heal(ceili(max_hp*0.2)+2*Main.relic("salve")+(1 if Main.tarot.has(12) and Main.tarot.has(14) else 0))
			self.now_exp = 0
			self.level_add_num += 1
			self.max_exp *= 2
		body.canMoving = true

# 碰撞敌人和掉落物（保持原样）
func _on_stop_body_entered(body):
	if is_dead:
		return

	if body.is_in_group("enemy"):
		take_enemy_hit(body.contact_damage)
	if body.is_in_group('drop_item'):
		if not Main.mobile_lite:
			body.queue_free()
		elif not body.retiring:
			# A drop created directly on the hero can enter both sensors in one step.
			if not body.canMoving: _on_drop_item_area_body_entered(body)
			body.retiring=true
			get_parent().mobile_pool.put.call_deferred(body,0)

func die():
	if is_dead:
		return
	is_dead = true
	now_hp = 0
	velocity = Vector2.ZERO
	using_mouse = false
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	if has_node("CollisionShape2D"):
		$CollisionShape2D.set_deferred("disabled", true)
	if has_node("stop/CollisionShape2D"):
		$stop/CollisionShape2D.set_deferred("disabled", true)
	if has_node("drop_item_area/CollisionShape2D"):
		$drop_item_area/CollisionShape2D.set_deferred("disabled", true)
	if now_weapons:
		now_weapons.hide()
		for weapon in now_weapons.get_children():
			weapon.set_process(false)
			if weapon.has_node("Timer"):
				weapon.get_node("Timer").stop()
	emit_signal("player_dead")


var perfect:=false
func take_enemy_hit(damage: int = 1) -> void:
	if dash_left>0 and not is_dead:
		if not perfect:
			perfect=true
			var wave_now:int=get_parent().game_ui.now_round_num
			if Main.stock.has(Main.BELL) and now_hp<max_hp and Main.relic("last_bell")!=wave_now:
				Main.relics.last_bell=wave_now
				heal(2)
				SoundManager.play_sfx("bell",-15,1.32)
			if Main.job==5: get_parent().arts.tide.light(true)
			get_parent().arts.crest(global_position)
			get_parent().arts.kick(4.0)
			get_parent().expedition.charge(22)
			dash_cooldown=maxf(0,dash_cooldown-0.65)
			arc_cd=maxf(0,arc_cd-1)
			Main.record_stat("perfect",1)
			var tag:=Label.new()
			tag.text="◆ 完美闪避 ◆"
			tag.mouse_filter=Control.MOUSE_FILTER_IGNORE
			tag.position=Vector2(-122,-182)
			tag.add_theme_font_size_override("font_size",36)
			tag.add_theme_constant_override("outline_size",8)
			tag.add_theme_color_override("font_outline_color",Color("#2e1b4a"))
			tag.modulate=Color("#8dffef")
			tag.z_index=43
			add_child(tag)
			var fly:=tag.create_tween()
			fly.tween_property(tag,"position:y",-248,0.53)
			fly.tween_property(tag,"modulate:a",0,0.17)
			fly.tween_callback(tag.queue_free)
			SoundManager.play_sfx("ready",-10,1.56)
		return
	if Main.debug_god or is_dead or grace_time > 0:
		return
	grace_time = float(Main.get_difficulty_config().grace)
	get_parent().arts.kick(7.0)
	get_parent().expedition.hurt()
	now_hp -= damage
	if has_node("/root/SoundManager"):
		SoundManager.play_sfx("player_hurt", -6)
	if now_hp <= 0:
		die()

var dash_left := 0.0
var dash_cooldown := 0.0
var dash_dir := Vector2.RIGHT
var trace_clock := 0.0
var dash_requested := false
var combo := 0
var combo_time := 0.0
var combo_best := 0

var resets_used:=0
const DASH_NAMES=["掠风步","破阵步","翻滚","星移步","踏电步","踏云步"]
func reset_limit() -> int:
	return 1+Main.equipped_power(7)
func dash_period() -> float:
	var base:float=[2.6,2.8,2.35,2.8,3.2,2.65][Main.job]
	var cut:float=0.15*Main.equipped_power(6)
	if Main.deck.has(3) and Main.deck.has(4):
		cut+=0.45
	if Main.tarot.has(0) and Main.tarot.has(7):
		cut+=0.35
	return maxf(1.2,base-cut-0.2*Main.relic("pace"))

func start_dash(direction: Vector2) -> void:
	if dash_cooldown>0 or dash_left>0 or is_dead or get_tree().paused:
		return
	dash_dir = direction.normalized() if direction!=Vector2.ZERO else Vector2.LEFT if playerAni.flip_h else Vector2.RIGHT
	get_parent().arts.dash()
	perfect=false
	dash_left = 0.18
	dash_cooldown = dash_period()
	grace_time = maxf(grace_time,0.32)
	trace_clock = 0.0
	SoundManager.play_sfx("charge",-15,1.6)

func trail() -> void:
	get_parent().arts.echo.sample(playerAni)

func burst() -> void:
	var fire: bool = Main.deck.has(0) and Main.deck.has(1)
	var radius:=Main.burst_radius(int(Main.stock.get(Main.SPIKE,0)))
	get_parent().arts.echo.land(global_position,radius,fire,perfect)
	for orb in get_tree().get_nodes_in_group("hostile_shots"):
		if global_position.distance_to(orb.global_position)<=radius:
			orb.queue_free()
	for foe in get_tree().get_nodes_in_group("enemy"):
		if foe.is_queued_for_deletion() or global_position.distance_to(foe.global_position)>radius:
			continue
		foe.enemy_hurt(((3.0 if fire else 1.5)+2*Main.relic("ignite"))*pow(1.5,weapon_level-1))
		if get_tree().paused:
			break

func count_kill() -> void:
	if Main.job==5: get_parent().arts.charge(6.0)
	get_parent().expedition.charge(7+2*Main.relic("coil")+(2 if Main.tarot.has(17) and Main.tarot.has(21) else 0))
	combo += 1
	if combo%5==0 and Main.stock.has(Main.LINK):
		if Main.job==Main.XIAN: get_parent().arts.charge(10.0)
		else: Main.energy=minf(100.0,Main.energy+8.0)
		get_parent().arts.crest(global_position)
	combo_best = maxi(combo_best,combo)
	combo_time = 2.6+0.5*Main.relic("tempo")
	if combo%3==0 and dash_cooldown>0 and resets_used<reset_limit():
		resets_used+=1
		dash_cooldown = 0
		SoundManager.play_sfx("ready",-12,1.25)

var arc_cd := 0.0
func arc_period() -> float:
	return Main.skill_cd(Main.skill_level())

func cast_arc(direction: Vector2) -> void:
	if not Main.active_ready() or is_dead or arc_cd>0.0 or get_tree().paused:
		return
	var axis:=direction.normalized() if not direction.is_zero_approx() else Vector2.LEFT if playerAni.flip_h else Vector2.RIGHT
	var radius:float=float([1320,380,770,630,360,1390][Main.job])+35.0*Main.relic("wide")
	if Main.job==4: dash_cooldown=0.0
	if Main.job in [1,4]: radius=Main.skill_stat(Main.skill_level())
	aim=axis
	cast_job=3 if Main.job in [4,5] else Main.job
	var keys:=["bow","sword","pistol","staff","volt","jade"]
	if Main.job==2 and now_weapons.get_child_count()>0: keys[2]=now_weapons.get_child(0).weapon_type
	hands.texture=preload("res://ui/ink.gd").texture(keys[Main.job],Color(get_parent().arts.PALETTE[Main.job]))
	hands.scale=Vector2.ONE*minf(157.0/hands.texture.get_width(),139.0/hands.texture.get_height())
	motion=0.51
	pose(0)
	arc_cd=arc_period()
	var empowered:bool=Main.job==5 and get_parent().arts.tide.spend()
	get_parent().arts.release_skill(empowered)
	var arc:=preload("res://player/arc.gd").new()
	if empowered: arc.awaken()
	arc.radius=minf(radius,direction.length()) if Main.job==3 else radius
	arc.rotation=axis.angle()
	get_parent().add_child(arc)
	arc.global_position=global_position
	if Main.relic("ward")>0:
		grace_time=maxf(grace_time,0.45+0.15*Main.relic("ward"))
	if Main.job==5:
		arc.landed.connect(resolve_arc.bind(arc,axis),CONNECT_ONE_SHOT)
		return
	resolve_arc(arc,axis)

func resolve_arc(arc:Node2D,axis:Vector2) -> void:
	if is_dead or not is_instance_valid(arc): return
	match Main.job:
		0: SoundManager.play_sfx("string",-10,0.68)
		1: SoundManager.play_sfx("slice",-10,0.74)
		2: SoundManager.play_sfx("shotgun",-10,0.80)
		3: SoundManager.play_sfx("eclipse",-11,0.94)
		4: SoundManager.play_sfx("surge",-10,0.91)
	if Main.job==5:
		get_parent().arts.sword_impact(arc.global_position,axis)
	for kind in ["hostile_shots","enemy"]:
		for unit in get_tree().get_nodes_in_group(kind):
			if unit.is_queued_for_deletion():
				continue
			var v:Vector2=unit.global_position-arc.global_position
			if not arc.covers(v.rotated(-axis.angle())):
				continue
			if kind=="hostile_shots":
				unit.queue_free()
			else:
				if arc.empowered: get_parent().arts.tide.sever_chain(unit)
				unit.enemy_hurt((1.65 if arc.empowered else 1.0)*(float([11,7,8,10,7,13][Main.job])+Main.relic("edge"))*pow(1.35,weapon_level-1)*(1+0.2*(Main.skill_level()-1)))
				if get_tree().paused:
					return

const POSES=[preload("res://art/pose0.png"),preload("res://art/pose1.png"),preload("res://art/pose2.png"),preload("res://art/pose3.png"),preload("res://art/pose3.png"),preload("res://art/pose1.png")]
var hands:=Sprite2D.new()
var motion:=0.0
var aim:=Vector2.RIGHT
var cast_job:=0
const SHIFT=[[0,-2,-3,0,3,4,3,2,1,0,0,0],[-2,-3,-2,0,2,3,3,2,1,1,0,0],[0,0,1,1,-3,-1,1,-3,-1,1,-2,0],[0,-1,-2,-3,-4,-5,-5,-4,-3,-2,-1,0]]
const RISE=[[0,1,2,1,-2,-3,-2,-1,0,1,0,0],[1,2,1,-1,-3,-4,-4,-3,-1,1,2,0],[1,0,0,-1,-2,0,-1,-2,0,-1,-2,0],[0,-1,-2,-3,-4,-5,-5,-4,-3,-2,-1,0]]
func pose(delta:float) -> void:
	if motion<=0:
		hands.hide()
		playerAni.position.x=0
		playerAni.rotation=0
		return
	var i:=clampi(floori((0.51-motion)*12/0.51),0,11)
	var face:float=-1.0 if aim.x<0 else 1.0
	var spin:float=[-1.3,-1.7,-1.2,-0.45,0.3,1.15,2.1,3.0,3.95,4.85,5.85,6.5][i]
	var tilt:float=[0.5,0.25,0.05,0.0,-0.34,-0.12,0.0,-0.34,-0.12,0.0,-0.26,0.0][i]
	var offset:float=[0.0,spin,tilt,-1.35+1.5*sin(i*0.26)][cast_job]
	playerAni.flip_h=(face<0) != (cast_job==1 and i in [6,7,8])
	playerAni.frame=4 if i==2 else 5 if i in [4,5,6,7,8] else 0
	var rise:float=RISE[cast_job][i]
	playerAni.scale=Vector2(5.6+rise*0.12,5.6-rise*0.16)
	playerAni.position=Vector2(SHIFT[cast_job][i]*face,rise)*8
	playerAni.rotation=face*SHIFT[cast_job][i]*0.055
	if Main.job==4: offset=-0.65+sin(i*0.58)*0.6
	if Main.job==5: offset=-1.64+1.7*smoothstep(2,8,i)
	hands.rotation=aim.angle()+offset*face
	var out:=Vector2.from_angle(hands.rotation)
	hands.position=playerAni.position+Vector2(0,43)+out*(101+18*sin(i*PI/11))
	hands.flip_v=face<0
	hands.z_index=-1 if out.y< -0.48 else 2
	hands.show()
	motion=maxf(0,motion-delta)
