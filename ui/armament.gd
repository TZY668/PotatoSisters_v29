extends Control
const Ink=preload("res://ui/ink.gd")
var ranks:Array=[]
var models:Array=[]
var pulse:=0.0
func _ready() -> void:
	name="Armament"
	mouse_filter=MOUSE_FILTER_IGNORE
	texture_filter=TEXTURE_FILTER_NEAREST
	position=Vector2(34,453)
	size=Vector2(416,83)

var columns:=6
func fit(hourglass:bool,spirit:bool) -> void:
	columns=3 if hourglass or spirit else 6
	# Either the top or bottom panel has made room for one more row.
	position=Vector2(34,453) if columns==6 else Vector2(128,369 if hourglass else 453)
	size=Vector2(416,83) if columns==6 else Vector2(206,167)
	queue_redraw()

func slot_rect(i:int) -> Rect2:
	return Rect2((i%columns)*70,floori(float(i)/columns)*84,66,83)

func _process(dt:float) -> void:
	var kit=get_parent().player.now_weapons
	if ranks==kit.slot_levels and models==kit.slot_types and pulse<=0: return
	if not ranks.is_empty() and ranks!=kit.slot_levels:
		pulse=0.75
	if ranks!=kit.slot_levels: ranks=kit.slot_levels.duplicate()
	if models!=kit.slot_types: models=kit.slot_types.duplicate()
	pulse=maxf(0,pulse-dt/Engine.time_scale)
	queue_redraw()

func _draw() -> void:
	for i in range(6 if columns==3 else mini(6,ranks.size())):
		var cell:=slot_rect(i)
		var x:=int(cell.position.x)
		var y:=int(cell.position.y)
		if i>=ranks.size() or i>=models.size():
			draw_rect(cell,Color("#0a163978"))
			draw_rect(cell.grow(-2),Color("#6b829866"),false,2)
			draw_rect(Rect2(x+24,y+40,18,3),Color("#829ab586"))
			continue
		var col:=Color(Main.HUES[clampi(ranks[i],1,5)-1])
		var key:String=["bow","sword",models[i],"staff","volt","jade"][Main.job]
		var tex:=Ink.texture(key,col)
		Ink.plate(self,Rect2(x,y,66,83),col.lerp(Color.WHITE,pulse))
		var mid:=Vector2(x+33,y+28)
		draw_set_transform(mid,-0.4 if key!="bow" else -0.15)
		var box:=tex.get_size()*minf(54.0/tex.get_width(),43.0/tex.get_height())
		draw_texture_rect(tex,Rect2(-box*0.5,box),false)
		draw_set_transform(Vector2.ZERO)
		draw_string(preload("res://art/tianwai.res"),Vector2(x,y+65),"Lv.%d"%ranks[i],HORIZONTAL_ALIGNMENT_CENTER,66,19,col)
		for k in range(5):
			draw_rect(Rect2(x+10+10*k,y+71,7,4),col if k<ranks[i] else Color("#363b5e"))
