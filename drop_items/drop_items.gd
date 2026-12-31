extends CharacterBody2D

var spin := 0.0
var retiring:=false
var canMoving = false:
	set(value):
		canMoving=value
		if Main.mobile_lite: set_process(value)
var speed = 1500
var player

func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	set_collision_layer_value(5,true)
	player=get_parent().player
	if Main.mobile_lite: set_process(canMoving)

func _process(delta:float) -> void:
	if not Main.mobile_lite:
		spin+=delta
		queue_redraw()
	if canMoving and is_instance_valid(player):
		if Main.mobile_lite:
			global_position=global_position.move_toward(player.global_position,speed*delta)
		else:
			velocity=global_position.direction_to(player.global_position)*speed
			move_and_slide()

func _draw() -> void:
	if Main.job==5:
		draw_texture(preload("res://ui/ink.gd").texture("crystal"),Vector2(-6,-6))
		return
	var frame:=int(spin*12)%6
	var tex:=preload("res://bg_map/loot_art.gd").coin(frame)
	draw_texture(tex,Vector2(-6,-6+roundf(sin(spin*4))))
