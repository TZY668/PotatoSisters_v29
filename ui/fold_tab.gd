extends Button
const Ink=preload("res://ui/ink.gd")
var index:=0
var compact:=false
var icon_art:Texture2D
var charge:=-1
func _ready() -> void:
	flat=true
	focus_mode=FOCUS_NONE
	mouse_default_cursor_shape=CURSOR_POINTING_HAND
	texture_filter=TEXTURE_FILTER_NEAREST
	for state in ["normal","hover","pressed","focus"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	if index==0:
		icon_art=Ink.texture("glass",Color("#8bfce2"))
	elif index==1:
		var star:=AtlasTexture.new()
		star.atlas=preload("res://art/spirits.png")
		star.region=Rect2(0,Main.spirit_id()*48,48,48)
		icon_art=star
	else:
		icon_art=Ink.texture("bag")
func _process(_dt:float) -> void:
	if not compact or index==2: return
	var next:=int(Main.energy) if index==0 else int(Main.relics.get("spark",100))
	if next!=charge:
		charge=next
		queue_redraw()
func fit(fold:bool) -> void:
	compact=fold
	size=Vector2(82,78) if compact else Vector2(56,56)
	position=[Vector2(34,303),Vector2(34,553),Vector2(34,972)][index] if compact else [Vector2(450,303),Vector2(444,553),Vector2(406,903)][index]
	tooltip_text=("展开" if compact else "收起")+["子弹时间与职业技能","星灵","底部状态和背包" if Main.mobile_lite else "底部状态与道具名称"][index]+"  ["+["T","Y","B"][index]+"]"
	queue_redraw()
func _draw() -> void:
	var hue:=Color("#ffda85") if is_hovered() else Color(["83eedc","b69cff","ffbd84"][index])
	Ink.plate(self,Rect2(Vector2.ZERO,size),hue)
	var dim:=Vector2(47,51) if compact else Vector2(32,34)
	if index==1: dim+=Vector2(8,8)
	draw_texture_rect(icon_art,Rect2((size-dim)/2-Vector2(3,3 if compact else 0),dim),false)
	if compact and index!=2:
		draw_rect(Rect2(11,65,60,4),Color("#484667"))
		draw_rect(Rect2(11,65,clampf(charge*0.6,0,60),4),hue)
	for j in range(4):
		draw_rect(Rect2(size.x-13+(j if compact else -j),size.y/2-6+j*2,3,3),hue)
		draw_rect(Rect2(size.x-13+(j if compact else -j),size.y/2+6-j*2,3,3),hue)
