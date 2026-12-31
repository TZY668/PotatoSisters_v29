extends Node2D
# The same atlas as combat. A short sidearm rests at paw height, long shafts point outwards.
const ART=preload("res://player/critters.gd")
const INK=preload("res://ui/ink.gd")
const KEYS=["bow","sword","pistol","staff","volt","jade"]
const COLORS=["83ffcd","ff846b","ffcd69","ce92ff","89eaff","55f3ce"]
var role:=0
var animal:=0
var clock:=0.0
var prior:=-1
func _process(delta:float) -> void:
	if not is_visible_in_tree(): return
	var before:=int(clock*15)
	clock+=delta
	if before==int(clock*15): return
	var seconds:=fmod(clock+animal*0.48,3.27)
	var pose:=4 if seconds>3.10 else 6 if fmod(seconds,0.97)>0.56 else 0
	var key:=animal*100+role*10+pose
	if prior!=key:
		prior=key
		get_parent().texture=ART.outfit("cat" if animal==0 else "dog",pose,role)
	queue_redraw()
func _draw() -> void:
	var bob:=sin(clock*3.3)*0.44
	var pic:=INK.texture(KEYS[role],Color(COLORS[role]))
	var sz:=pic.get_size()*minf((15.0 if role==2 else 18.0)/pic.get_width(),14.0/pic.get_height())
	var lean:float=[-0.29,-1.07,-0.18,-1.13,-0.85,-1.30][role]
	var at:Vector2=[Vector2(11.2,5.5),Vector2(11.8,4.2),Vector2(10.8,6.6),Vector2(12,4.6),Vector2(11.9,5.2),Vector2(13.4,4.3)][role]
	if animal==1: at.x+=0.55
	for side in ([-1,1] if role==5 else [1]):
		draw_set_transform(Vector2(at.x*side,at.y+bob),lean*side+0.055*sin(clock*2+side)+(PI if side<0 else 0))
		draw_texture_rect(pic,Rect2(-sz*0.5,sz),false)
	draw_set_transform(Vector2.ZERO)
