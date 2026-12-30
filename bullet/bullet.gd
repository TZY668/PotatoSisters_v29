extends CharacterBody2D

@onready var bullet_sprite = $AnimatedSprite2D

var dir = Vector2.ZERO
var speed = 200
var hurt = 1
var max_hits = 1
var hit_count = 0
var bullet_scale = 0.5
var bullet_tint = Color(1, 1, 1, 1)
var lifetime = 2.2

func _ready():
	scale = Vector2(bullet_scale, bullet_scale)
	bullet_sprite.hide()
	rotation = dir.angle()

func _process(delta):
	lifetime -= delta
	if lifetime <= 0:
		queue_free()
		return

	velocity = dir * speed
	move_and_slide()

func _on_area_2d_body_shape_entered(body_rid, body, body_shape_index, local_shape_index):
	if body.is_in_group("enemy"):
		var source_player: Node = get_tree().get_first_node_in_group("player")
		var crit_chance: float = 0.0
		if source_player != null:
			crit_chance = float(source_player.get("pet_crit_chance"))
		var is_critical: bool = randf() < crit_chance
		var final_hurt: float = hurt
		body.enemy_hurt(final_hurt, is_critical)
		if has_node("/root/SoundManager"):
			SoundManager.play_sfx("hit", -7.0, randf_range(0.97, 1.03))
		hit_count += 1
		if hit_count >= max_hits:
			self.queue_free()
		return

	if body is TileMap:
		var coords = body.get_coords_for_body_rid(body_rid)
		var tile_data = body.get_cell_tile_data(2, coords)
		var isWall = tile_data != null and tile_data.get_custom_data("isWall")
		if isWall:
			self.queue_free()

func _draw() -> void:
	for i in range(5):
		var size_px: int = 24 - i * 4
		draw_rect(Rect2(-42-i*26,-size_px/2.0,size_px,size_px), Color(bullet_tint,0.68-i*0.12))
	draw_rect(Rect2(-28,-16,52,32), Color("#20233a"))
	draw_rect(Rect2(-22,-10,42,20),bullet_tint)
	draw_rect(Rect2(12,-6,16,12), Color("#ffcc56"))
	draw_rect(Rect2(-8,-6,18,6),Color.WHITE)
