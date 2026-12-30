extends Node2D
var role := 0
var clock := 0.0
var ink := Color("#201d34")
var steel := Color("#8492ac")
var gold := Color("#ffc45b")
var mint := Color("#66ebca")
var cream := Color("#fff4d9")

func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	var tick:=int(clock*16)
	clock += delta
	if Main.mobile_lite and tick==int(clock*16): return
	queue_redraw()

func px(x: int,y: int,w: int,h: int,c: Color) -> void:
	draw_rect(Rect2(x,y,w,h),c)

func _draw() -> void:
	var bob := 0.55*sin(clock*3.3)
	var key:String=["bow","sword","pistol","staff","volt","jade"][role]
	var pic:=preload("res://ui/ink.gd").texture(key,Color(["83ffcd","ffa586","ffcd69","ce92ff","89eaff","55f3ce"][role]))
	var sz:=pic.get_size()*minf(19.0/pic.get_width(),16.0/pic.get_height())
	for i in ([-1,1] if role==5 else [1]):
		var lean:float=[-0.2,-1.09,-0.26,-0.94,-0.72,-PI/2+i*0.24][role]
		draw_set_transform(Vector2(i*(12 if role==5 else 9),3+bob),lean+0.07*sin(clock*2+i))
		draw_texture_rect(pic,Rect2(-sz/2,sz),false)
	draw_set_transform(Vector2.ZERO)
