extends Node2D

@onready var weaponAni = $AnimatedSprite2D
@onready var shoot_pos = $shoot_pos
@onready var timer = $Timer
@onready var bullet = preload("res://bullet/bullet.tscn")
@onready var shoot_area_shape = $shoot_area/CollisionShape2D

var bullet_shoot_time = 0.2
var bullet_speed = 2000
var bullet_hurt = 1.0
var pellet_count = 1
var spread_angle_deg = 0.0
var bullet_penetration = 1
var bullet_scale = 0.5
var bullet_tint = Color(1, 1, 1, 1)
var stars_ready:=0
var rank:=1
var weapon_type = "pistol"

const WEAPON_LEVEL_COLORS = {
	1: "#ffffff",
	2: "#00ff66",
	3: "#3b82f6",
	4: "#a855f7",
	5: "#ff2d55",
}

var locked: Node2D
var aim_clock := 0.0
var gun_range := 0.0

func in_range(foe) -> bool:
	if not is_instance_valid(foe) or foe.is_queued_for_deletion() or not foe.is_inside_tree():
		return false
	var radius := reach if Main.job==1 else 965.0 if Main.job==5 else 1024.0 if Main.job==0 else 780.0 if Main.job==4 else 835.0 if Main.job==3 else gun_range*absf(global_scale.x)
	var origin:Vector2=player.global_position if Main.job==1 else global_position
	return origin.distance_squared_to(foe.global_position)<=radius*radius

func acquire() -> void:
	reach = 290.0 + 28.0*Main.relic("moon") + 18.0*int(Main.talents[2]) + 32.0*int(Main.stock.get(5,0))
	var claimed := {}
	for other in get_parent().get_children():
		if other!=self and is_instance_valid(other.locked) and other.in_range(other.locked):
			claimed[other.locked]=int(claimed.get(other.locked,0))+1
	var best := INF
	var winner: Node2D
	var limit:=reach if Main.job==1 else 965.0 if Main.job==5 else 1024.0 if Main.job==0 else 780.0 if Main.job==4 else 835.0 if Main.job==3 else gun_range*absf(global_scale.x)
	var start:Vector2=player.global_position if Main.job==1 else global_position
	var source:=global_position
	for foe in get_tree().get_nodes_in_group("enemy"):
		if foe.is_queued_for_deletion() or start.distance_squared_to(foe.global_position)>limit*limit:
			continue
		var score := source.distance_to(foe.global_position)+10000.0*int(claimed.get(foe,0))
		if foe==locked:
			score -= 45.0
		if score<best:
			best=score
			winner=foe
	locked=winner
	aim_clock=0.14 if Main.mobile_lite else 0.09

var player = null

func _ready():
	player = get_tree().get_first_node_in_group("player")
	weaponAni.hide()
	texture_filter=TEXTURE_FILTER_NEAREST
	shoot_area_shape.shape = shoot_area_shape.shape.duplicate()
	refresh_weapon_stats()

func get_weapon_config() -> Dictionary:
	if has_node("/root/Main"):
		return Main.get_weapon_config(weapon_type)
	return {
		"shoot_interval": 0.22,
		"bullet_speed": 2000.0,
		"damage_mul": 1.0,
		"pellet_count": 1,
		"spread_deg": 0.0,
		"range_radius": 145.0,
		"bullet_scale": 0.50,
		"penetration": 1,
		"bullet_tint": "ffffff",
	}

func set_weapon_type(new_type: String):
	weapon_type = "sniper" if Main.job==0 else new_type
	refresh_weapon_stats()

func refresh_weapon_stats():
	if player == null:
		player = get_tree().get_first_node_in_group("player")
	if player == null:
		return

	var level = clamp(rank, 1, player.MAX_WEAPON_LEVEL)
	var weapon_config = get_weapon_config()
	bullet_hurt = pow(1.5, level - 1) * float(weapon_config.get("damage_mul", 1.0))
	bullet_speed = float(weapon_config.get("bullet_speed", 2000.0))
	pellet_count = int(weapon_config.get("pellet_count", 1))
	spread_angle_deg = float(weapon_config.get("spread_deg", 0.0))
	bullet_penetration = int(weapon_config.get("penetration", 1))
	bullet_scale = float(weapon_config.get("bullet_scale", 0.5))
	bullet_tint = Color(weapon_config.get("bullet_tint", "ffffff"))
	bullet_shoot_time = float(weapon_config.get("shoot_interval", 0.22))
	if Main.job == 0:
		timer.wait_time = maxf(0.26,0.79 * pow(0.93,Main.relic("wind")) * (1.0 - 0.08 * int(Main.stock.get(4,0))))
	elif Main.job == 1:
		timer.wait_time = 0.52
	elif Main.job==3:
		timer.wait_time=0.84
	elif Main.job==4:
		timer.wait_time=0.66
	elif Main.job==5:
		timer.wait_time=0.62*(1.0-0.05*int(Main.stock.get(10,0)))
	else:
		timer.wait_time = bullet_shoot_time * 0.71 * (1.0 - 0.05 * int(Main.talents[2]) - 0.06 * int(Main.stock.get(6,0)))
		bullet_hurt *= 1.04
		bullet_penetration += Main.relic("pierce")
	timer.wait_time=maxf(0.04,timer.wait_time)
	if timer.time_left > timer.wait_time or timer.is_stopped():
		timer.start()
	queue_redraw()

	if shoot_area_shape.shape is CircleShape2D:
		gun_range = float(weapon_config.get("range_radius", 145.0))
		shoot_area_shape.shape.radius = gun_range

	if weaponAni.material:
		weaponAni.material.set_shader_parameter("color", Color(WEAPON_LEVEL_COLORS[level]))

const HALF_ANGLE := deg_to_rad(50.0)
var facing := Vector2.RIGHT
var reach := 290.0
var flash: float = 0.0
func _process(delta):
	if flash > 0:
		flash = maxf(0.0, flash - delta)
		queue_redraw()
	aim_clock -= delta
	if aim_clock<=0 or (locked!=null and (not is_instance_valid(locked) or not in_range(locked))):
		acquire()
	if Main.job == 1:
		rotation = facing.angle() if flash>0 else position.angle()
		queue_redraw()
		return
	if is_instance_valid(locked) and in_range(locked):
		if global_position!=locked.global_position:
			look_at(locked.global_position)
	else:
		rotation = position.angle()
	if Main.job==2:
		queue_redraw()

func attack_base() -> float:
	if Main.job==0:
		return 6.0*pow(1.5,rank-1)
	if Main.job==1:
		return 3.8*pow(1.5,rank-1)
	if Main.job==5: return 3.7*pow(1.5,rank-1)
	if Main.job==4: return 4.1*pow(1.5,rank-1)
	if Main.job==3: return 4.8*pow(1.5,rank-1)
	return bullet_hurt

func weapon_info() -> String:
	var label:String=["星弓","长剑",get_weapon_config().name,"星杖","雷针","照夜"][Main.job]
	var hits:String=" ×%d"%pellet_count if Main.job==2 and pellet_count>1 else ""
	return "%d   %s  Lv.%d     %.3f 秒     %.2f%s"%[get_index()+1,label,rank,timer.wait_time,Main.outgoing_damage(player,attack_base()),hits]

func _spawn_bullet(now_dir: Vector2):
	var now_bullet = bullet.instantiate()
	now_bullet.speed = bullet_speed
	now_bullet.hurt = bullet_hurt
	now_bullet.position = global_position + now_dir * minf(44.0, global_position.distance_to(locked.global_position)*0.4)
	now_bullet.dir = now_dir.normalized()
	now_bullet.max_hits = bullet_penetration
	now_bullet.bullet_scale = bullet_scale
	now_bullet.bullet_tint = bullet_tint
	get_tree().current_scene.add_child(now_bullet)

func _on_timer_timeout():
	if get_tree().paused or not is_instance_valid(player):
		return
	acquire()
	if locked==null:
		return
	if Main.job==5:
		stars_ready=(stars_ready+1)%3
		flash=0.16
		get_tree().current_scene.arts.fly(global_position,locked,attack_base(),stars_ready==0)
		return
	if Main.job==4:
		chain_lightning()
		return
	if Main.job==3:
		stars_ready=(stars_ready+1)%3
		var charged:=stars_ready==0
		queue_redraw()
		var center:Vector2=locked.global_position
		var area:=140.0+10*int(Main.talents[2])+12*int(Main.stock.get(8,0))+24*Main.relic("orbit")
		var nova:=preload("res://player/arc.gd").new()
		if charged: area+=32.0
		nova.charged=charged
		nova.radius=0
		nova.stat=int(area)
		get_tree().current_scene.add_child(nova)
		nova.global_position=center
		flash=0.15
		SoundManager.play_sfx("ready",-17,1.4)
		for foe in get_tree().get_nodes_in_group("enemy"):
			if not foe.is_queued_for_deletion() and foe.global_position.distance_to(center)<=area:
				var boost:=1.0
				if charged: boost=1.75 if foe==locked else 1.15
				foe.enemy_hurt(attack_base()*boost,randf()<player.pet_crit_chance)
				if get_tree().paused: break
		return
	if Main.job == 0:
		var closest: Node2D = locked
		if closest != null:
			if global_position!=closest.global_position:
				look_at(closest.global_position)
			flash = 0.12
			var beam := Line2D.new()
			beam.width = 7
			beam.default_color = Color("#8affee")
			beam.z_index = 30
			beam.points = PackedVector2Array([global_position, closest.global_position])
			get_tree().current_scene.add_child(beam)
			var tween := beam.create_tween()
			tween.tween_property(beam,"width",0.0,0.13)
			tween.tween_callback(beam.queue_free)
			closest.call("enemy_hurt", attack_base(),randf()<player.pet_crit_chance)
			SoundManager.play_sfx("hit",-13.0,1.23)
		return
	if Main.job == 1:
		var targets := get_tree().get_nodes_in_group("enemy")
		facing = player.global_position.direction_to(locked.global_position)
		if facing.is_zero_approx():
			facing = Vector2.RIGHT.rotated(TAU*get_index()/get_parent().get_child_count())
		rotation = facing.angle()
		flash = 0.28
		var slash:=preload("res://weapon/crescent.gd").new()
		slash.radius=reach
		slash.arc=HALF_ANGLE
		slash.rank=rank
		slash.flip=turn
		turn=-turn
		get_tree().current_scene.add_child(slash)
		slash.global_position=player.global_position
		slash.rotation=facing.angle()
		queue_redraw()
		for foe in targets:
			if foe.is_queued_for_deletion():
				continue
			var offset: Vector2 = foe.global_position - player.global_position
			if offset.length()>reach or offset.dot(facing)+0.001<offset.length()*cos(HALF_ANGLE):
				continue
			foe.enemy_hurt(attack_base(),randf()<player.pet_crit_chance)
			if get_tree().paused:
				break
		if flash > 0:
			SoundManager.play_sfx("sword",-12.0,randf_range(0.91,1.07))
		return
	if is_instance_valid(locked) and in_range(locked):
		refresh_weapon_stats()
		flash = 0.09
		if global_position!=locked.global_position:
			look_at(locked.global_position)
		var base_dir: Vector2 = global_position.direction_to(locked.global_position)
		if base_dir.is_zero_approx():
			base_dir=Vector2.RIGHT.rotated(rotation)
		if pellet_count <= 1:
			var final_dir = base_dir
			if spread_angle_deg > 0.0:
				final_dir = base_dir.rotated(deg_to_rad(randf_range(-spread_angle_deg * 0.5, spread_angle_deg * 0.5)))
			_spawn_bullet(final_dir)
		else:
			for i in range(pellet_count):
				var t = 0.5 if pellet_count == 1 else float(i) / float(pellet_count - 1)
				var offset_deg = lerpf(-spread_angle_deg * 0.5, spread_angle_deg * 0.5, t)
				_spawn_bullet(base_dir.rotated(deg_to_rad(offset_deg)))
		if has_node("/root/SoundManager"):
			get_node("/root/SoundManager").play_sfx("ready", -19, 1.65)

func _draw() -> void:
	if not is_instance_valid(player):
		return
	var key:String=["bow","sword",weapon_type,"staff","volt","jade"][Main.job]
	var tint:=Color(Main.HUES[clampi(rank,1,5)-1])
	var sprite:=preload("res://ui/ink.gd").texture(key,tint)
	var dims:=sprite.get_size()*minf(23.0/sprite.get_width(),20.0/sprite.get_height())
	var recoil:=clampf(flash/0.09,0.0,1.0) if Main.job==2 else 0.0
	var tilt:float=sin(PI*clampf(flash/0.28,0,1))*0.75 if Main.job==1 else 0.0
	draw_set_transform(Vector2(-1.2*recoil,0),tilt,Vector2(1,-1 if cos(rotation)<0 else 1))
	draw_texture_rect(sprite,Rect2(-dims*0.5,dims),false)
	draw_set_transform(Vector2.ZERO)
	if Main.job==3:
		for i in range(stars_ready):
			var pt:=Vector2(-2+4*i,-6)
			draw_rect(Rect2(pt-Vector2(1.5,1.5),Vector2(3,3)),Color("#392458"))
			draw_rect(Rect2(pt-Vector2.ONE,Vector2(2,2)),Color("#ffd479"))
	if Main.job==2:
		if recoil>0.26:
			var muzzle:=Vector2(dims.x*0.5-1.2*recoil,-1.0)
			draw_colored_polygon(PackedVector2Array([muzzle,muzzle+Vector2(3,-2),muzzle+Vector2(2,-0.7),muzzle+Vector2(7,0),muzzle+Vector2(2,1),muzzle+Vector2(3,2)]),Color("#ffc461"))
			draw_rect(Rect2(muzzle-Vector2(0,0.6),Vector2(3,1.2)),Color.WHITE)
		return
	if flash<=0:
		return
	if Main.job != 1:
		var col := Color("#8affee") if Main.job==0 else Color("#ffcc67")
		draw_rect(Rect2(-2,-1,6,2),col)
		draw_rect(Rect2(-1,-2,2,4),Color.WHITE)
		return

var turn:=1.0

func chain_lightning() -> void:
	var target:Node2D=locked
	var origin:=global_position
	var hit:=[ ]
	var reach2:=pow(285.0+18*int(Main.talents[2])+26*int(Main.stock.get(9,0)),2)
	var foes:=get_tree().get_nodes_in_group("enemy")
	SoundManager.play_sfx("hit",-16,1.42)
	for hop in range(3):
		if not is_instance_valid(target) or target.is_queued_for_deletion(): break
		var end:=target.global_position
		var bolt:=Line2D.new()
		bolt.width=8-hop*2
		bolt.default_color=Color("#97f8ff") if hop!=1 else Color("#ffdf76")
		bolt.z_index=22
		for i in range(9):
			var jitter:=0.0 if i==0 or i==8 else (12.0 if i%2 else -12.0)
			bolt.add_point(origin.lerp(end,i/8.0)+origin.direction_to(end).orthogonal()*jitter)
		get_tree().current_scene.add_child(bolt)
		var fx:=bolt.create_tween()
		fx.tween_property(bolt,"width",0.0,0.18)
		fx.tween_callback(bolt.queue_free)
		hit.append(target)
		var scale_hit:=1.0 if hop==0 else (0.54 if hop==1 else 0.32)+0.06*Main.relic("storm")
		target.enemy_hurt(attack_base()*scale_hit,randf()<player.pet_crit_chance)
		if get_tree().paused or hop==2: break
		origin=end
		target=null
		var best:=reach2
		for foe in foes:
			if not is_instance_valid(foe) or foe in hit or foe.is_queued_for_deletion(): continue
			var d:=origin.distance_squared_to(foe.global_position)
			if d<best:
				best=d
				target=foe
