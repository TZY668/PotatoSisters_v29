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
	size=Vector2(408,88)

var columns:=6
func fit(hourglass:bool,spirit:bool) -> void:
	columns=3 if hourglass or spirit else 6
	position=Vector2(132 if spirit and not hourglass else 34,384 if hourglass else 453)
	size=Vector2(206,167) if columns==3 else Vector2(416,83)
	queue_redraw()

func _process(dt:float) -> void:
	var kit=get_parent().player.now_weapons
	if ranks==kit.slot_levels and models==kit.slot_types and pulse<=0: return
	if not ranks.is_empty() and ranks!=kit.slot_levels:
		pulse=0.75
	ranks=kit.slot_levels.duplicate()
	models=kit.slot_types.duplicate()
	pulse=maxf(0,pulse-dt/Engine.time_scale)
	queue_redraw()

func _draw() -> void:
	for i in range(ranks.size()):
		var x:=(i%columns)*70
		var y:=floori(float(i)/columns)*84
		var col:=Color(Main.HUES[ranks[i]-1])
		var key:String=["bow","sword",models[i],"staff","volt","jade"][Main.job]
		var tex:=Ink.texture(key,col)
		Ink.plate(self,Rect2(x,y,66,83),col.lerp(Color.WHITE,pulse))
		var mid:=Vector2(x+33,y+28)
		draw_set_transform(mid,-0.4 if key!="bow" else -0.15)
		var box:=tex.get_size()*minf(2.3,52.0/tex.get_width())
		draw_texture_rect(tex,Rect2(-box*0.5,box),false)
		draw_set_transform(Vector2.ZERO)
		draw_string(ThemeDB.fallback_font,Vector2(x,y+65),"Lv.%d"%ranks[i],HORIZONTAL_ALIGNMENT_CENTER,66,19,col)
		for k in range(5):
			draw_rect(Rect2(x+10+10*k,y+71,7,4),col if k<ranks[i] else Color("#363b5e"))
