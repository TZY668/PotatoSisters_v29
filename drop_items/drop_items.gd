extends CharacterBody2D

var spin := 0.0
var canMoving = false
var speed = 1500
var player

func _ready() -> void:
	$all_animations.hide()
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	set_collision_layer_value(5,true)
	player=get_parent().player

func _process(delta:float) -> void:
	spin+=delta
	queue_redraw()
	if canMoving and is_instance_valid(player):
		velocity=global_position.direction_to(player.global_position)*speed
		move_and_slide()

func _draw() -> void:
	var frame:=int(spin*12)%6
	var tex:=preload("res://bg_map/loot_art.gd").coin(frame)
	draw_texture(tex,Vector2(-6,-6+roundf(sin(spin*4))))
