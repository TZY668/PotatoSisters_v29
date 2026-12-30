extends Node2D
var pet_id: String = "cat"
var delight:=0.0
var last_chain:=0
var clock := 0.0
var face := Sprite2D.new()
var awake: Texture2D
var sleepy: Texture2D
var offset:=Vector2(-165,135)
var follow:=Vector2(-165,135)
var previous:=Vector2.ZERO
var gait:=0.0
var frames:Array[Texture2D]=[]
func _ready() -> void:
	previous=get_parent().global_position
	for i in range(4): frames.append(preload("res://player/critters.gd").sprite(pet_id,i,true))
	position=offset
	awake = preload("res://player/critters.gd").sprite(pet_id,0,true)
	sleepy = preload("res://player/critters.gd").sprite(pet_id,4,true)
	face.texture = awake
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	face.scale = Vector2.ONE*2.65
	add_child(face)
func _process(delta: float) -> void:
	clock += delta
	var n:int=get_parent().combo
	if n>last_chain and n%3==0:
		delight=0.78
	last_chain=n
	delight=maxf(0,delight-delta)
	queue_redraw()
	var hero:=get_parent() as CharacterBody2D
	var step:=hero.global_position-previous
	previous=hero.global_position
	var moving:=hero.velocity.length_squared()>100
	if moving:
		var side:float=-1.0 if hero.velocity.x>12 else 1.0 if hero.velocity.x< -12 else signf(offset.x)
		offset=Vector2(165*side,126 if hero.velocity.y<=15 else -126)
		face.flip_h=hero.velocity.x<0
	if step.length()>290: follow=offset
	else: follow=(follow-step).lerp(offset,1.0-exp(-delta*9.5)).limit_length(285)
	if follow.length()<177: follow=follow.normalized()*177 if follow.length()>1 else offset
	position=follow
	gait+=minf(step.length(),40)*0.04
	face.texture=frames[int(gait)%4] if moving else sleepy if fmod(clock,3.3)>3.13 else awake
	face.position.y=-absf(sin(gait))*8 if moving else sin(clock*3)*2
	if delight>0: face.position.y-=18*absf(sin(delight*8))
	face.rotation=sin(gait)*0.08 if moving else 0.0
	face.scale=Vector2.ONE*2.3
func _draw() -> void:
	draw_rect(Rect2(-17,17,34,6),Color("#16163268"))
	draw_rect(Rect2(-12,15,24,10),Color("#16163253"))
	for i in range(Main.pet_level(pet_id)):
		draw_rect(Rect2(float(i)*6-3*(Main.pet_level(pet_id)-1)-2,25,4,4),Color("#ffe585"))
	if delight<=0: return
	var y:=-46.0-(0.78-delight)*32
	var heart:=["0110110","1111111","1111111","0111110","0011100","0001000"]
	for row in range(6):
		for col in range(7):
			if heart[row][col]=="1":
				draw_rect(Rect2((col-3)*4,y+row*4,4,4),Color(1,0.34,0.56,minf(1,delight*4)))
