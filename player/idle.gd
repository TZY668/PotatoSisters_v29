extends Node2D
var role := 0
var clock := 0.0
var ink := Color("#201d34")
var steel := Color("#8492ac")
var gold := Color("#ffc45b")
var mint := Color("#66ebca")
var cream := Color("#fff4d9")

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func px(x: int,y: int,w: int,h: int,c: Color) -> void:
	draw_rect(Rect2(x,y,w,h),c)

func _draw() -> void:
	var bob := 0.55*sin(clock*3.3)
	match role:
		5:
			for i in [-1,1]:
				draw_set_transform(Vector2(i*12,2+sin(clock*2+i)*2),-PI/2+i*0.24)
				draw_texture_rect(preload("res://ui/ink.gd").texture("jade"),Rect2(-10,-4,20,8),false)
			draw_set_transform(Vector2.ZERO)
		0:
			draw_set_transform(Vector2(9,4+bob),sin(clock*2.4)*0.09)
			for i in range(-6,7):
				var x := 3-floori(i*i/8.0)
				px(x,i,2,1,ink)
				px(x,i,1,1,gold)
			px(-1,-6,1,13,cream)
			px(-5,0,12,1,mint)
			px(5,-1,1,3,mint)
		1:
			draw_set_transform(Vector2(8,5+bob),0.48+sin(clock*2.1)*0.14)
			px(-1,-10,3,14,ink)
			px(0,-11,1,11,cream)
			px(1,-9,1,9,mint)
			px(-3,-1,7,2,gold)
			px(-1,1,3,2,cream)
		2:
			draw_set_transform(Vector2(8,5+bob),-0.22+0.08*sin(clock*2.5),Vector2.ONE*0.8)
			preload("res://weapon/pixel_gun.gd").paint(self,"pistol",mint,false)
		3:
			draw_set_transform(Vector2(8,4+bob),-0.9+0.12*sin(clock*2))
			draw_texture_rect(preload("res://ui/ink.gd").texture("staff",Color("#ba91ff")),Rect2(-8,-3,18,7),false)

		4:
			draw_set_transform(Vector2(9,4+bob),-0.84+0.16*sin(clock*3))
			draw_texture_rect(preload("res://ui/ink.gd").texture("volt"),Rect2(-8,-4,17,9),false)
