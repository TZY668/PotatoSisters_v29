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


# Freeze one snapshot per steering update. Same pair force in both directions.
# Split the queries over consecutive frames without changing movement, walls or hit tests.
const NEIGHBORS:=[Vector2i(-1,-1),Vector2i(0,-1),Vector2i(1,-1),Vector2i(-1,0),Vector2i.ZERO,Vector2i(1,0),Vector2i(-1,1),Vector2i(0,1),Vector2i(1,1)]
var units:Array[CharacterBody2D]=[]
var points:=PackedVector2Array()
var forces:=PackedVector2Array()
var sizes:=PackedFloat32Array()
var links:=PackedInt32Array()
var heads:Dictionary={}
var parts:=1
var part:=0
var steering_wait:=0.0
var spots:=PackedVector2Array()
var rng:=RandomNumberGenerator.new()
var revision:=0

func refresh_spots() -> void:
	spots.clear()
	for coord in tilemap.get_used_cells(0):
		spots.append(tilemap.to_global(tilemap.map_to_local(coord)))

func snapshot(delta:float) -> void:
	units.clear()
	heads.clear()
	for i in range(get_child_count()):
		var body:=get_child(i) as CharacterBody2D
		if body!=null and not body.is_queued_for_deletion(): units.append(body)
	var count:=units.size()
	parts=1 if count<12 else clampi(ceili(0.046/maxf(delta,0.001)),1,3)
	points.resize(count)
	forces.resize(count)
	forces.fill(Vector2.ZERO)
	sizes.resize(count)
	links.resize(count)
	for i in range(count):
		var u:=units[i]
		points[i]=u.position
		sizes[i]=89.0*u.scale.x
		var cell:=Vector2i((points[i]/216.0).floor())
		links[i]=heads.get(cell,-1)
		heads[cell]=i

func _process(delta:float) -> void:
	if not Main.mobile_lite: return
	steering_wait-=delta
	if part==0:
		if steering_wait>0: return
		steering_wait=0.046
		snapshot(delta)
	for i in range(part,units.size(),parts):
		var here:=points[i]
		var cell:=Vector2i((here/216.0).floor())
		var force:=forces[i]
		for offset in NEIGHBORS:
			var j:int=heads.get(cell+offset,-1)
			while j>i:
				var gap:=points[j]-here
				var radius:=sizes[i]+sizes[j]
				if gap.length_squared()<radius*radius:
					var dist:=gap.length()
					var dir:=gap/dist if dist>0.001 else Vector2.RIGHT
					var push:=dir*((radius-dist)*8.5)
					force-=push
					forces[j]+=push
				j=links[j]
		forces[i]=force
	part+=1
	if part<parts: return
	part=0
	for i in range(units.size()):
		var unit:=units[i]
		if is_instance_valid(unit) and not unit.is_queued_for_deletion():
			unit.set("crowd_push",forces[i])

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
			var nearest := INF
			for point in spots:
				var diff := absf(point.distance_to(player.global_position)-530)
				if diff<nearest:
					nearest = diff
					champion.global_position = point

func get_spawn_position(min_distance := 0.0) -> Vector2:
	if spots.is_empty(): refresh_spots()
	if spots.is_empty(): return Vector2.ZERO
	var spawn_pos:=Vector2.ZERO
	for i in range(30):
		spawn_pos=spots[rng.randi_range(0,spots.size()-1)]
		if player==null or spawn_pos.distance_squared_to(player.global_position)>=min_distance*min_distance:
			break
	return to_local(spawn_pos)

func spawn_enemy(enemy_is_boss := false):
	revision+=1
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
	revision+=1
	part=0
	steering_wait=0
	units.clear()
	heads.clear()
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
