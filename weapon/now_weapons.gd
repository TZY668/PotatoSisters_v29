extends Node2D

@export var weapon_radius := 300.0
@export var max_weapon_count := 6

var weapon_scene = preload("res://weapon/weapon.tscn")
var player = null

func _ready():
	player = get_tree().get_first_node_in_group("player")
	sync_weapon_loadout()

var orbit:=0.0
func _process(delta:float) -> void:
	if is_instance_valid(player) and not player.is_dead:
		orbit=fposmod(orbit+delta*0.72,TAU)
		refresh_weapons()

var cached_frame:=-1
var cached_revision:=-1
var candidates:Array=[]
func targets() -> Array:
	var frame:=Engine.get_process_frames()
	var ver:int=player.get_parent().now_enemies.revision
	if cached_frame!=frame or cached_revision!=ver:
		cached_frame=frame
		cached_revision=ver
		candidates=get_tree().get_nodes_in_group("enemy")
	return candidates

func refresh_weapons():
	var count:=get_child_count()
	if count==0: return
	var unit:=TAU/count
	weapon_radius=164.0+6.0*count
	for i in range(count):
		get_child(i).position=Vector2.from_angle(orbit+unit*i)*weapon_radius

func get_owned_weapon_types() -> Array:
	if player == null:
		player = get_tree().get_first_node_in_group("player")
	if player != null and player.owned_weapon_types.size() > 0:
		return player.owned_weapon_types
	return ["pistol"]

var slot_types:Array=[]
var slot_levels:Array=[]
func refresh_weapon_types():
	var pool:=get_owned_weapon_types()
	while slot_types.size()<get_child_count():
		slot_types.append(pool[slot_types.size()%pool.size()])
	while slot_levels.size()<get_child_count():
		slot_levels.append(1)
	slot_types.resize(get_child_count())
	slot_levels.resize(get_child_count())
	for i in range(get_child_count()):
		get_child(i).set_weapon_type(slot_types[i])

func can_upgrade() -> bool:
	return not slot_levels.is_empty() and int(slot_levels.min())<5

func upgrade_all() -> void:
	for i in range(slot_levels.size()):
		slot_levels[i]=mini(5,slot_levels[i]+1)
	refresh_weapon_level()

func refund(i:int) -> int:
	return 4+4*int(slot_levels[i])

func refresh_weapon_level():
	if not slot_levels.is_empty():
		player.weapon_level=slot_levels.max()
	for i in range(get_child_count()):
		var w=get_child(i)
		w.rank=slot_levels[i]
		w.refresh_weapon_stats()

func sync_weapon_loadout():
	refresh_weapons()
	refresh_weapon_types()
	refresh_weapon_level()

func add_weapon() -> bool:
	if get_child_count() >= max_weapon_count:
		return false

	var new_weapon = weapon_scene.instantiate()
	add_child(new_weapon)
	sync_weapon_loadout()
	return true

func sync_weapon_count(target_count: int):
	target_count = clamp(target_count, 1, max_weapon_count)

	while get_child_count() < target_count:
		var new_weapon = weapon_scene.instantiate()
		add_child(new_weapon)

	while get_child_count() > target_count:
		var last_weapon = get_child(get_child_count() - 1)
		remove_child(last_weapon)
		last_weapon.queue_free()

	sync_weapon_loadout()

func unlock_weapon_type(new_type:String,slot:int=-1) -> bool:
	if Main.job!=2 or not Main.WEAPON_TYPE_CONFIG.has(new_type) or slot_types.has(new_type):
		return false
	if slot_types.size()>=max_weapon_count:
		if slot<0 or slot>=max_weapon_count:
			return false
		player.gold+=refund(slot)
		slot_types[slot]=new_type
		slot_levels[slot]=1
		get_child(slot).locked=null
	else:
		slot_types.append(new_type)
		slot_levels.append(1)
	player.owned_weapon_types=[]
	for gun in slot_types:
		if not player.owned_weapon_types.has(gun):
			player.owned_weapon_types.append(gun)
	player.weapon_count=slot_types.size()
	sync_weapon_count(player.weapon_count)
	return true
