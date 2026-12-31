extends CharacterBody2D

signal died(enemy_node)

const BASE_SPEED := 200.0
const BASE_HP := 3.0
const PROJECTILE_SCENE = preload("res://enemy/enemy_projectile.tscn")

var flip := false
var dir: Vector2 = Vector2.ZERO
var speed := BASE_SPEED
var target: Node2D = null
var full_health: float = BASE_HP
var hp := BASE_HP
var is_boss := false
var drop_count := 1
var enemy_type := "melee"
var flank:=1.0
var shot_interval := 2.1
var attack_range := 430.0
var contact_damage := 1

@onready var sprite34:AnimatedSprite2D=$AnimatedSprite2D
var frozen34:=false
var haste:=false
var arena_map
func _ready() -> void:
	if Main.mobile_lite:
		max_slides=2
		collision_mask=2
	arena_map=get_parent().get_parent()
	haste=(Main.trials()&1)!=0
	target = get_tree().get_first_node_in_group("player")
	if not Main.mobile_lite: sprite34.material=sprite34.material.duplicate()
	else: sprite34.material=null

func setup_by_round(round_num: int, boss_mode := false) -> void:
	is_boss = boss_mode
	
	# 随波次提升生命与移动速度，并采用递减增长避免后期数值失控。
	var wave_index: int = maxi(round_num - 1, 0)
	var rules: Dictionary = Main.get_difficulty_config()
	var hp_scale: float = 1.0 + wave_index * float(rules.growth)
	hp_scale*=1.0+minf(4.0,0.009*wave_index*wave_index)
	var speed_scale: float = 1.0 + minf(float(wave_index) * 0.018, 0.42)
	var difficulty_hp_mul := 1.0
	var difficulty_speed_mul := 1.0
	if has_node("/root/Main"):
		var cfg: Dictionary = Main.get_difficulty_config()
		difficulty_hp_mul = cfg.get("enemy_hp_multiplier", 1.0)
		difficulty_speed_mul = cfg.get("enemy_speed_multiplier", 1.0)

	var route:int=Main.path_for(round_num)
	if route==0:
		difficulty_hp_mul*=1.3
	elif route==3:
		difficulty_hp_mul*=0.8
	contact_damage = 1 + floori(wave_index / float(rules.damage_step))
	if has_node("/root/Main") and Main.selected_difficulty == "hard":
		contact_damage += 1
	if is_boss:
		enemy_type = "boss"
		phase=floori(round_num/5.0)
		formation=preload("res://enemy/formation.gd").new()
		formation.hide()
		add_child(formation)
		hp = round(BASE_HP * hp_scale * float(rules.boss) * difficulty_hp_mul * (1.0+0.045*wave_index))
		full_health = hp
		speed = BASE_SPEED * speed_scale * 0.82 * difficulty_speed_mul
		drop_count = 8
		self.scale = Vector2(1.6, 1.6)
		$AnimatedSprite2D.modulate = Color("#ff7777")
		_add_variant_silhouette()
		return

	# 近战追击、远程射击、快速突袭三种敌人随波次逐步解锁。
	var roll := randf()
	if route==1:
		enemy_type="runner" if roll<0.6 else "guard" if roll<0.8 else "melee"
	elif route==2:
		enemy_type="ranged" if roll<0.55 else "mage" if roll<0.70 else "melee"
	elif round_num >= 6 and roll >= 0.90:
		enemy_type = "mage"
	elif round_num >= 4 and roll >= 0.80 and roll < 0.90:
		enemy_type = "medic"
	elif round_num >= 2 and roll >= 0.65 and roll < 0.80:
		enemy_type = "guard"
	elif round_num >= 3 and roll < 0.24:
		enemy_type = "ranged"
	elif round_num >= 2 and roll < 0.48:
		enemy_type = "runner"
	else:
		enemy_type = "melee"

	hp = round(BASE_HP * hp_scale * difficulty_hp_mul * (1.25 if enemy_type == "ranged" else 0.82 if enemy_type == "runner" else 1.0))
	speed = BASE_SPEED * speed_scale * difficulty_speed_mul * (0.78 if enemy_type == "ranged" else 1.48 if enemy_type == "runner" else 1.0)
	drop_count = 1 if enemy_type != "ranged" else 2
	self.scale = Vector2(0.56, 0.56) if enemy_type == "runner" else Vector2(0.68, 0.68) if enemy_type == "ranged" else Vector2(0.6, 0.6)
	_add_variant_silhouette()
	flank=1.0 if get_instance_id()%2==0 else -1.0
	if enemy_type in ["mage","runner"]: cooldown=randf_range(0.85,1.9)
	if enemy_type=="guard":
		speed *= 0.74
		hp *= 1.6
	full_health = hp
	if enemy_type=="ranged":
		shot_interval = maxf(1.05, 2.1 - wave_index * 0.025) * float(rules.spawn_interval_multiplier) + 0.1
		cooldown=randf_range(0.55,1.35)

var crowd_push:=Vector2.ZERO
var iced:=0.0
var enraged := false

func _add_variant_silhouette() -> void:
	var art: AnimatedSprite2D = $AnimatedSprite2D
	art.modulate = Color.WHITE
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.scale = Vector2.ONE*(6.2 if is_boss else 7.0 if enemy_type=="runner" else 6.7)
	art.sprite_frames = preload("res://enemy/bestiary.gd").frames(enemy_type,enraged)
	art.play("default")
	art.frame = randi_range(0,5)

var flash_remaining:=0.0
func _process(delta: float) -> void:
	if flash_remaining>0:
		flash_remaining=maxf(0,flash_remaining-delta)
		if flash_remaining<=0:
			if Main.mobile_lite: sprite34.self_modulate=Color.WHITE
			else: sprite34.material.set_shader_parameter("flash_opacity",0)
	if target == null or not is_instance_valid(target):
		return
	if stagger>0:
		stagger=maxf(0,stagger-delta)
		modulate=Color("#ffe68b")
		queue_redraw()
		return
	iced=maxf(0,iced-delta)
	if iced>0 or arena_map.freeze_time>0:
		if frozen34: return
		modulate = Color("#8ddfff")
		frozen34=true
		sprite34.speed_scale=0.0
		return
	if modulate!=Color.WHITE: modulate=Color.WHITE
	if frozen34:
		sprite34.speed_scale=1.0
		frozen34=false
	if is_boss and skill_tick(delta):
		return
	var displacement:Vector2=target.global_position-global_position
	var distance:=displacement.length()
	dir=displacement/distance if distance>0 else Vector2.ZERO
	if not is_boss and enemy_type!="melee":
		special(delta,distance)
	if enemy_type in ["ranged","mage"] and not is_boss:
		var strafe:=dir.orthogonal()*flank
		if distance>attack_range*1.14: velocity=dir*speed
		elif distance<attack_range*0.65: velocity=(-dir+strafe*0.48).normalized()*speed*0.82
		else: velocity=strafe*speed*0.57
	elif enemy_type=="medic" and not is_boss:
		velocity=dir*clampf((distance-345.0)/140.0,-0.75,1.0)*speed+dir.orthogonal()*flank*speed*0.29
	else:
		var curve:=0.0 if is_boss else clampf((distance-135.0)/620,0,0.42)*flank
		velocity=dir.rotated(curve)*speed
	if windup>0:
		velocity = Vector2.ZERO
	elif sprint>0:
		velocity = aim * 660.0
	if haste and sprint<=0: velocity*=1.2
	if Main.mobile_lite and not is_boss and windup<=0 and sprint<=0: velocity+=crowd_push.limit_length(400.0)
	if not velocity.is_zero_approx() and move_and_slide() and enemy_type in ["mage","ranged","medic"] and flank_lock<=0:
		flank*=-1
		flank_lock=0.48
	flank_lock=maxf(0,flank_lock-delta)
	if sprite34.flip_h!=(dir.x<0): sprite34.flip_h=dir.x<0

func _fire_projectile(angle: float = 0.0) -> void:
	var projectile = arena_map.mobile_pool.take(1) if Main.mobile_lite else PROJECTILE_SCENE.instantiate()
	projectile.direction = dir.rotated(angle)
	projectile.speed = 300.0 + min(float(get_tree().current_scene.get_node("game_ui").now_round_num) * 2.0, 100.0)
	get_tree().current_scene.add_child(projectile)
	projectile.global_position = global_position
	projectile.damage = contact_damage

func enemy_hurt(hurt: float, is_critical: bool = false) -> void:
	if target == null or is_queued_for_deletion():
		return
	var final_damage:=Main.outgoing_damage(target as Player,hurt)
	if is_critical:
		final_damage *= float(target.get("pet_crit_multiplier"))
		if not Main.mobile_lite: _show_critical_text()
	if enemy_type=="guard" and aura>0:
		final_damage *= 0.35
	if stagger>0: final_damage*=1.25
	hp -= final_damage
	var arena=get_tree().current_scene
	if arena!=null and "arts" in arena:
		arena.arts.impact(global_position,is_critical or hp<=0,is_boss and hp<=0)
	if elite:
		queue_redraw()
	if is_boss and not enraged and hp>0 and hp<=full_health*0.5:
		enraged = true
		_add_variant_silhouette()
		sparks(global_position,true,true)
	enemy_flash()
	sparks(global_position,is_critical,false)
	if hp <= 0:
		enemy_dead()

func _show_critical_text() -> void:
	var crit_label: Label = Label.new()
	crit_label.text = "暴击!"
	crit_label.add_theme_font_size_override("font_size", 30)
	crit_label.add_theme_color_override("font_color", Color("#ffe66d"))
	crit_label.add_theme_color_override("font_outline_color", Color("#5b1c12"))
	crit_label.add_theme_constant_override("outline_size", 5)
	crit_label.position = Vector2(-24, -100)
	crit_label.z_index = 20
	add_child(crit_label)
	var crit_tween: Tween = create_tween()
	crit_tween.tween_property(crit_label, "position:y", crit_label.position.y - 42.0, 0.48)
	crit_tween.parallel().tween_property(crit_label, "modulate", Color(1, 1, 1, 0), 0.48)
	crit_tween.finished.connect(crit_label.queue_free)

var fallen:=false
func enemy_dead():
	if fallen or not is_inside_tree() or is_queued_for_deletion(): return
	fallen=true
	if Main.mobile_lite: get_tree().current_scene.mobile_hits.fall(global_position,is_boss)
	else: Main.animation_scene_obj.run_animation({"ani_name": "enemy_dead", "position": global_position, "scale": Vector2(1.1, 1.1) if is_boss else Vector2(0.7, 0.7)})
	if has_node("/root/SoundManager"):
		SoundManager.play_sfx("boss_dead" if is_boss else "enemy_dead", -6 if is_boss else -10)
	died.emit(self)
	queue_free()

func enemy_flash():
	if Main.mobile_lite: sprite34.self_modulate=Color(1.8,1.8,1.8)
	else: sprite34.material.set_shader_parameter("flash_opacity",1)
	flash_remaining=0.1

var cast_delay := 1.15
var warning := 0.0
var formation
var phase:=0
var attack_kind := 0
var marked := Vector2.ZERO
var casting := 0
var ring_count := 10

func sparks(at: Vector2, crit: bool, blast: bool) -> void:
	if Main.mobile_lite:
		get_tree().current_scene.mobile_hits.hit(at,crit,blast)
		return
	var fx := preload("res://enemy/sparks.gd").new()
	fx.position = at
	fx.critical = crit
	fx.impact = blast
	fx.z_index = 36
	get_tree().current_scene.add_child(fx)

func skill_tick(delta: float) -> bool:
	if warning>0:
		warning = maxf(0.0,warning-delta)
		queue_redraw()
		if attack_kind==2:
			formation.clock=1.0-warning
			formation.queue_redraw()
		if warning<=0:
			if attack_kind==2:
				formation.hide()
				sparks(marked,false,true)
				if formation.covers(target.global_position):
					target.take_enemy_hit(contact_damage+1)
			elif attack_kind==0:
				sparks(marked,false,true)
				if target.global_position.distance_to(marked)<=188:
					target.call("take_enemy_hit",contact_damage+1)
			else:
				for i in range(ring_count):
					var shot = arena_map.mobile_pool.take(1) if Main.mobile_lite else PROJECTILE_SCENE.instantiate()
					shot.direction = Vector2.RIGHT.rotated(TAU*i/ring_count+casting*0.22)
					shot.speed = 275.0 if hp>full_health*0.5 else 335.0
					shot.damage = contact_damage
					get_tree().current_scene.add_child(shot)
					shot.global_position = global_position + shot.direction*85
			SoundManager.play_sfx("equip",-8,0.68)
			casting += 1
			cast_delay = 0.80 if hp<=full_health*0.5 else 1.35
		return true
	cast_delay -= delta
	if cast_delay <= 0:
		attack_kind = [0,2,1][casting%3]
		marked = target.global_position
		if attack_kind==2:
			var pattern:=clampi(phase-1,0,2) if phase<4 else floori(casting/3.0)%3
			formation.clock=0
			formation.prepare(pattern,marked,PI/4 if casting%2==0 else 0.0)
		ring_count = mini(18,10+phase*2+(2 if enraged else 0))
		warning = 1.0
		SoundManager.play_sfx("charge",-10,0.8)
		queue_redraw()
		return true
	return false

var elite := false

func crown() -> void:
	elite = true
	scale *= 1.3
	hp = maxf(12.0,hp*3.0)
	full_health = hp
	speed *= 1.12
	queue_redraw()

func _draw() -> void:
	if stagger>0:
		for j in range(3):
			var p:=Vector2(cos(stagger*5+j*TAU/3)*71,-101+sin(stagger*5+j*TAU/3)*15)
			draw_rect(Rect2(p-Vector2(11,3),Vector2(22,6)),Color("#ffd057"))
			draw_rect(Rect2(p-Vector2(3,11),Vector2(6,22)),Color("#fff5aa"))
	if elite:
		draw_rect(Rect2(-59,-134,118,14),Color("#201a32"))
		draw_rect(Rect2(-55,-130,110*clampf(hp/full_health,0,1),6),Color("#ffbc4a"))
		for x in [-26,0,26]:
			draw_rect(Rect2(x-6,-173,12,23),Color("#ffcc54"))
			draw_rect(Rect2(x-4,-178,8,8),Color("#fff6ba"))
		draw_rect(Rect2(-32,-156,64,15),Color("#ffbd3d"))
		draw_rect(Rect2(-6,-154,12,10),Color("#ec5576"))
	if aura>0:
		var radius_px := 75.0 if enemy_type=="guard" else 265.0
		var glow := Color("#84cfff") if enemy_type=="guard" else Color("#70ffd5")
		draw_arc(Vector2.ZERO,radius_px/scale.x,0,TAU,40,glow,5)
		if enemy_type=="medic":
			draw_rect(Rect2(-16,-101,32,10),glow)
			draw_rect(Rect2(-5,-112,10,32),glow)
	if windup>0:
		for a in ([-0.27,0.0,0.27] if enemy_type=="mage" else [0.0]):
			var dist:float=(198.0 if enemy_type=="runner" else 725.0)/scale.x
			var to:Vector2=aim.rotated(a)*dist
			draw_dashed_line(Vector2.ZERO,to,Color("#ff7856bf"),7,21)
			draw_dashed_line(Vector2.ZERO,to*(1-windup/(0.38 if enemy_type=="ranged" else 0.55)),Color("#fff2ac"),4,21)
			draw_rect(Rect2(to-Vector2(6,6),Vector2(12,12)),Color("#ffb269"))
	if not is_boss or warning<=0 or attack_kind==2:
		return
	var center := to_local(marked) if attack_kind==0 else Vector2.ZERO
	var radius: float = (188.0 if attack_kind==0 else 140.0)/scale.x
	var red := Color("#ff5269")
	draw_circle(center,radius,Color(1,0.14,0.27,0.24))
	draw_arc(center,radius,0,TAU,48,red,4)
	draw_arc(center,radius*(1.0-warning),0,TAU,48,Color("#ffec97"),4)
	if attack_kind==1:
		for i in range(ring_count):
			var d := Vector2.RIGHT.rotated(TAU*i/ring_count+casting*0.22)
			draw_line(d*radius,d*radius*1.65,Color("#ffb347"),5)
	else:
		for i in range(4):
			var d := Vector2.RIGHT.rotated(i*PI/2)
			draw_line(center+d*radius*0.68,center+d*radius*1.18,Color.WHITE,4)

var flank_lock:=0.0
var cooldown := 1.25
var windup := 0.0
var aim := Vector2.RIGHT
var sprint := 0.0
var aura := 0.0

func special(delta: float,distance: float) -> void:
	sprint = maxf(0.0,sprint-delta)
	if aura>0:
		aura = maxf(0.0,aura-delta)
		queue_redraw()
	if windup>0:
		windup = maxf(0.0,windup-delta)
		queue_redraw()
		if windup<=0:
			if enemy_type=="runner":
				sprint = 0.30
			else:
				dir = aim
				for angle in ([-0.27,0.0,0.27] if enemy_type=="mage" else [0.0]):
					_fire_projectile(angle)
			queue_redraw()
		return
	cooldown -= delta
	if cooldown>0:
		return
	match enemy_type:
		"ranged":
			if distance>720: return
			var lead:Vector2=target.velocity.limit_length(480)*minf(distance/1600,0.24)
			aim=global_position.direction_to(target.global_position+lead)
			windup=0.38
			cooldown=shot_interval-0.38
		"runner","mage":
			if distance > (720 if enemy_type=="mage" else 340):
				return
			aim = dir
			windup = 0.55
			cooldown = 3.1
		"guard":
			if distance>400:
				return
			aura = 1.4
			cooldown = 4.8
		"medic":
			cooldown = 4.0
			aura = 0.48
			for ally in get_tree().get_nodes_in_group("enemy"):
				if ally==self or ally.is_boss or ally.is_queued_for_deletion():
					continue
				if global_position.distance_squared_to(ally.global_position)<=265.0*265.0:
					ally.hp = minf(ally.full_health,ally.hp+1.0)
		_:
			return
	queue_redraw()

var stagger:=0.0
func break_cast() -> void:
	warning=0
	formation.hide()
	casting+=1
	cast_delay=1.2
	stagger=2.0
	velocity=Vector2.ZERO
	sparks(global_position,true,true)
	queue_redraw()
