extends Area2D

var direction := Vector2.ZERO
var speed := 330.0
var damage := 1
var lifetime := 4.0
var arena
var retiring:=false

func _ready() -> void:
	arena=get_parent()
	z_as_relative=false
	z_index=100
	add_to_group("hostile_shots")
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	if retiring or arena.freeze_time>0:
		return
	position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0: retire()

func retire() -> void:
	if retiring: return
	retiring=true
	if Main.mobile_lite: arena.mobile_pool.put.call_deferred(self,1)
	else: queue_free()

func _draw() -> void:
	draw_rect(Rect2(-13,-9,26,18),Color("#240f36"))
	draw_rect(Rect2(-9,-13,18,26),Color("#240f36"))
	draw_rect(Rect2(-10,-6,20,12),Color("#ff2458"))
	draw_rect(Rect2(-6,-10,12,20),Color("#ff2458"))
	draw_rect(Rect2(-5,-5,10,10),Color("#fff9d6"))

func _on_body_entered(body: Node) -> void:
	if not retiring and body.is_in_group("player") and arena.freeze_time<=0:
		if body.has_method("take_enemy_hit"):
			body.take_enemy_hit(damage)
		retire()
