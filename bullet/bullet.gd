extends Area2D

var dir = Vector2.ZERO
var speed = 200
var hurt = 1
var max_hits = 1
var hit_count = 0
var bullet_scale = 0.5
var bullet_tint = Color(1, 1, 1, 1)
var lifetime = 2.2

var retiring:=false
var kind:="pistol"
var profile:=0
const BODY=[Color("#ffae54"),Color("#74f2be"),Color("#ffd967"),Color("#74dfff")]
const SPAN=[98,108,62,242]

func _ready() -> void:
	add_to_group("combat_fx")
	prepare()

func retire() -> void:
	if retiring: return
	retiring=true
	if Main.mobile_lite: get_parent().mobile_pool.put.call_deferred(self,2)
	else: queue_free()

func prepare() -> void:
	scale = Vector2(bullet_scale, bullet_scale)
	rotation = dir.angle()
	profile=maxi(0,["pistol","smg","shotgun","sniper"].find(kind))
	queue_redraw()

func _physics_process(delta):
	if retiring: return
	lifetime -= delta
	if lifetime <= 0:
		retire()
		return

	position += dir * speed * delta

func _on_area_2d_body_shape_entered(body_rid, body, body_shape_index, local_shape_index):
	if retiring: return
	if body.is_in_group("enemy"):
		var source_player: Node = get_tree().get_first_node_in_group("player")
		var crit_chance: float = 0.0
		if source_player != null:
			crit_chance = float(source_player.get("pet_crit_chance"))
		var is_critical: bool = randf() < crit_chance
		var final_hurt: float = hurt
		body.enemy_hurt(final_hurt, is_critical)
		if has_node("/root/SoundManager"):
			SoundManager.play_sfx("hit",-19,1.14 if is_critical else 0.94)
		hit_count += 1
		if hit_count >= max_hits:
			retire()
		return

	if body is TileMap:
		var coords = body.get_coords_for_body_rid(body_rid)
		var tile_data = body.get_cell_tile_data(2, coords)
		var isWall = tile_data != null and tile_data.get_custom_data("isWall")
		if isWall:
			retire()

func _draw() -> void:
	# Cached by CanvasItem. The whole tracer moves with the projectile.
	var c:Color=BODY[profile]
	var span:float=SPAN[profile]
	var white:=Color("#fffae2")
	for k in range(3):
		var h:=6+k*5
		draw_rect(Rect2(-span+span*k/3,-h*0.5,span/3+1,h),Color(c,0.21+0.18*k))
	match profile:
		0:
			draw_rect(Rect2(-27,-12,39,24),Color("#763d30"))
			draw_rect(Rect2(-24,-9,41,18),c)
			draw_rect(Rect2(16,-5,8,10),white)
			draw_rect(Rect2(-16,-7,23,6),white)
		1:
			draw_rect(Rect2(-65,-7,81,14),c)
			draw_rect(Rect2(-42,-3,65,6),white)
			draw_rect(Rect2(-91,-4,14,8),white)
		2:
			draw_rect(Rect2(-19,-12,30,24),Color("#e47340"))
			draw_rect(Rect2(-12,-17,20,34),c)
			draw_rect(Rect2(-10,-10,25,20),white)
		3:
			draw_rect(Rect2(-191,-2,201,4),white)
			draw_colored_polygon(PackedVector2Array([Vector2(-51,0),Vector2(-13,-12),Vector2(24,0),Vector2(-13,12)]),white)
			for side in [-1,1]:
				draw_rect(Rect2(-103,side*12-2,59,4),c)
