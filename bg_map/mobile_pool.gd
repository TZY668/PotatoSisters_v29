extends Node
# Dormant objects live outside the tree. No processing, physics queries, or group membership.
# Only retire after physics signals have completed. All active objects belong to the arena.
const TEMPLATES:=[preload("res://drop_items/drop_items.tscn"),preload("res://enemy/enemy_projectile.tscn"),preload("res://bullet/bullet.tscn")]
const LIMITS:=[56,32,48]
var idle:=[[],[],[]]
var warm:=[0,0,0]
var cursor:=0
var opening:=true

func _process(_dt:float) -> void:
	# Limit the initial allocation to two objects per frame.
	if not opening: return
	for n in range(2):
		var kind:=cursor%3
		cursor+=1
		if kind==2 and Main.job!=2: continue
		if warm[kind]<LIMITS[kind] and idle[kind].size()<LIMITS[kind]:
			idle[kind].append(TEMPLATES[kind].instantiate())
			warm[kind]+=1
	if cursor>=3*LIMITS[0]:
		opening=false
		set_process(false)

func take(kind:int):
	if idle[kind].is_empty():
		warm[kind]+=1
		return TEMPLATES[kind].instantiate()
	var item=idle[kind].pop_back()
	item.retiring=false
	if kind==0: item.canMoving=false
	elif kind==1: item.lifetime=4.0
	else:
		item.lifetime=2.2
		item.hit_count=0
		item.kind="pistol"
	return item

func put(item:Node,kind:int) -> void:
	if not is_instance_valid(item) or item.is_queued_for_deletion(): return
	if item.get_parent()!=get_parent() or not is_inside_tree(): return
	if idle[kind].size()>=LIMITS[kind]:
		item.queue_free()
		return
	get_parent().remove_child(item)
	idle[kind].append(item)

func _exit_tree() -> void:
	for shelf in idle:
		for item in shelf:
			if is_instance_valid(item): item.free()
		shelf.clear()
