extends Node2D

signal boss_defeated
signal loot_requested(at:Vector2,count:int)
var generation:=0

@onready var enemy = preload("res://enemy/enemy.tscn")
@onready var spawn_timer = $Timer

var tilemap = null
var player = null
var current_round = 1
var current_is_boss_round = false
var boss_enemy = null
var champion = null
var hunted := false
var hunt_wave := false

# Called when the node enters the scene tree for the first time.
func _ready():
	tilemap = get_tree().get_first_node_in_group("map")
	player = get_tree().get_first_node_in_group("player")
	spawn_timer.stop()
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
# Mobile crowds use a local separation force. Physics still handles walls,
# contact with the player, attack areas and all projectiles.
var steering_wait:=0.0
func _process(delta:float) -> void:
	if not Main.mobile_lite: return
	steering_wait-=delta
	if steering_wait>0: return
	steering_wait=0.046
	var cells:Dictionary={}
	for unit in get_children():
		if not unit is CharacterBody2D or unit.is_queued_for_deletion(): continue
		unit.crowd_push=Vector2.ZERO
		var here:Vector2=unit.position
		var cell:=Vector2i((here/216.0).floor())
		for y in range(cell.y-1,cell.y+2):
			for x in range(cell.x-1,cell.x+2):
				var k:=Vector2i(x,y)
				if not cells.has(k): continue
				for other in cells[k]:
					var gap:Vector2=here-other.position
					var r:float=89.0*(unit.scale.x+other.scale.x)
					if gap.length_squared()>=r*r: continue
					var dist:=gap.length()
					var dir:=gap/dist if dist>0.001 else Vector2.RIGHT
					var push:=dir*((r-dist)*8.5)
					unit.crowd_push+=push
					other.crowd_push-=push
		if not cells.has(cell): cells[cell]=[]
		cells[cell].append(unit)


func start_round(round_num: int, is_boss_round: bool = false):
	current_round = max(round_num, 1)
	hunted = false
	champion = null
	hunt_wave = current_round%5 in [3,4]
	current_is_boss_round = is_boss_round
	boss_enemy = null
	
	if current_is_boss_round:
		spawn_timer.stop()
		spawn_boss()
		if Main.selected_difficulty!="easy":
			spawn_timer.wait_time=3.8 if Main.selected_difficulty=="normal" else 2.8
			spawn_timer.start()
	else:
		var base_delay: float = maxf(0.30, 0.66 / (1.0 + 0.042 * (current_round - 1)))
		spawn_timer.wait_time = base_delay * float(Main.get_difficulty_config().spawn_interval_multiplier)
		spawn_timer.start()
		if Main.selected_difficulty!="easy":
			for i in range(mini(6,2+floori(current_round/4.0))):
				var scout=spawn_enemy()
				scout.position=get_spawn_position(660)
		if hunt_wave:
			champion = spawn_enemy()
			champion.crown()
			var cells = tilemap.get_used_cells(0)
			var nearest := INF
			for cell in cells:
				var point: Vector2 = tilemap.to_global(tilemap.map_to_local(cell))
				var diff := absf(point.distance_to(player.global_position)-530)
				if diff<nearest:
					nearest = diff
					champion.global_position = point

func get_spawn_position(min_distance := 0.0) -> Vector2:
	var used_cells = tilemap.get_used_cells(0)
	var ran = RandomNumberGenerator.new()
	var spawn_pos = Vector2.ZERO
	
	for i in range(30):
		var num = ran.randi_range(0, len(used_cells) - 1)
		var local_position = tilemap.map_to_local(used_cells[num])
		spawn_pos = local_position * Vector2(6, 6)
		if player == null or spawn_pos.distance_to(player.global_position) >= min_distance:
			return spawn_pos
	
	return spawn_pos

func spawn_enemy(enemy_is_boss := false):
	var enemy_temp = enemy.instantiate()
	enemy_temp.position = get_spawn_position(700.0 if enemy_is_boss else 350.0)
	add_child(enemy_temp)
	enemy_temp.setup_by_round(current_round, enemy_is_boss)
	enemy_temp.died.connect(_on_enemy_died.bind(generation),CONNECT_ONE_SHOT)
	if enemy_is_boss:
		boss_enemy = enemy_temp
		if has_node("/root/SoundManager"):
			get_node("/root/SoundManager").play_sfx("boss_spawn", -4)
	return enemy_temp

func spawn_boss():
	if boss_enemy != null and is_instance_valid(boss_enemy):
		return
	spawn_enemy(true)

func _on_timer_timeout():
	if current_is_boss_round:
		if is_instance_valid(boss_enemy) and get_child_count()<8:
			spawn_enemy()
			if boss_enemy.enraged and get_child_count()<8:
				spawn_enemy()
		return
	if get_child_count()>=57:
		return
	spawn_enemy(false)
	if current_round>=3 and get_child_count()<57 and randf()<minf(0.46,0.11+0.014*current_round):
		spawn_enemy(false)
	pass # Replace with function body.

func _on_enemy_died(enemy_node,stamp:int):
	if stamp!=generation or not is_inside_tree() or enemy_node.get_parent()!=self: return
	loot_requested.emit(enemy_node.global_position,enemy_node.drop_count)
	player.count_kill()
	Main.record_stat("kills",1)
	Main.record_stat("combo",player.combo,true)
	if enemy_node.is_boss:
		Main.record_stat("bosses",1)
	if enemy_node.elite:
		hunted = true
		champion = null
	if enemy_node.is_boss:
		boss_enemy = null
		spawn_timer.stop()
		emit_signal("boss_defeated")

func delete_enemies():
	generation+=1
	champion=null
	spawn_timer.stop()
	boss_enemy = null
	for n in self.get_children():
		if n.name != 'Timer':
			self.remove_child(n)
			n.queue_free()
	pass

func stop_round(freeze_existing := false):
	spawn_timer.stop()
	if freeze_existing:
		for child in get_children():
			if child.name == "Timer":
				continue
			child.set_process(false)
			child.set_physics_process(false)
