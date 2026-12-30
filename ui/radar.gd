extends Control
const Book=preload("res://ui/tarot.gd")
const Ink=preload("res://ui/ink.gd")
var face:Texture2D
var folded:=false
var fold_button:=Button.new()
var arena
var zone:=-1
var terrain:=PackedVector2Array()
var cooldown:=0.0
func _ready() -> void:
	name="Radar"
	face=preload("res://player/critters.gd").sprite("cat" if Main.selected_character=="player1" else "dog",0,true)
	arena=get_parent().get_parent()
	mouse_filter=MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	folded=bool(Main.ranks.get_value("settings","folded_map",false))
	fold_button.flat=true
	fold_button.focus_mode=FOCUS_NONE
	fold_button.mouse_default_cursor_shape=CURSOR_POINTING_HAND
	for state in ["normal","hover","pressed","focus"]:
		fold_button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	fold_button.pressed.connect(toggle)
	fold_button.mouse_entered.connect(queue_redraw)
	fold_button.mouse_exited.connect(queue_redraw)
	add_child(fold_button)
	sync()
func sync() -> void:
	visible=Book.unlocked(Book.MAP_CARD)
	size=Vector2(82,78) if folded else Vector2(292,265)
	position=Vector2(1886-size.x,99)
	fold_button.position=Vector2.ZERO if folded else Vector2(-60,0)
	fold_button.size=size if folded else Vector2(60,60)
	fold_button.tooltip_text="展开地图  [M]" if folded else "收起地图  [M]"
	cooldown=0.0
	queue_redraw()
func toggle() -> void:
	if not is_visible_in_tree() or get_tree().paused:
		return
	folded=not folded
	Main.ranks.set_value("settings","folded_map",folded)
	Main.save_profile()
	sync()
func _unhandled_key_input(e:InputEvent) -> void:
	if is_visible_in_tree() and e is InputEventKey and e.keycode==KEY_M and e.pressed and not e.echo:
		get_viewport().set_input_as_handled()
		toggle()
func point(world:Vector2) -> Vector2:
	var local:Vector2=arena.tilemap.to_local(world)
	return (Vector2(8,8)+local*Vector2(11,11)/Vector2(arena.tilemap.tile_set.tile_size)).clamp(Vector2(10,10),Vector2(281,226))
func _process(delta:float) -> void:
	if folded or not visible: return
	cooldown-=delta/Engine.time_scale
	if cooldown>0 and zone==arena.zone:
		return
	cooldown=0.14 if Main.mobile_lite else 0.065
	if zone!=arena.zone:
		zone=arena.zone
		terrain.clear()
		for cell in arena.tilemap.get_used_cells(0):
			terrain.append(Vector2(cell)*11+Vector2(8,8))
	queue_redraw()
func dot(p:Vector2,r:float,c:Color) -> void:
	draw_rect(Rect2(p-Vector2.ONE*(r+1),Vector2.ONE*(2*r+2)),Color("#0a0d1d"))
	draw_rect(Rect2(p-Vector2.ONE*r,Vector2.ONE*2*r),c)
func _draw() -> void:
	var r:=Rect2(fold_button.position,fold_button.size)
	Ink.plate(self,r,Color("#ffd486") if fold_button.is_hovered() else Color("#657492"))
	draw_texture_rect(Ink.texture("map"),r.grow(-5),false)
	if folded: return
	draw_rect(Rect2(Vector2.ZERO,size),Color("#10152bee"))
	draw_rect(Rect2(Vector2.ZERO,size),Color("#81b7cc"),false,3)
	draw_rect(Rect2(4,4,283,228),Color("#ffe0a3"),false,2)
	if is_instance_valid(arena.field):
		draw_texture_rect_region(arena.field.ground,Rect2(8,8,275,220),Rect2(48,48,600,480),Color(0.55,0.6,0.7))
	for corner in [Vector2(0,0),Vector2(282,0),Vector2(0,255),Vector2(282,255)]:
		draw_rect(Rect2(corner,Vector2(10,10)),Color("#ffcf80"))
	for foe in get_tree().get_nodes_in_group("enemy"):
		if foe.is_queued_for_deletion(): continue
		var major:bool=foe.is_boss or foe.elite
		dot(point(foe.global_position),7 if major else 3,Color("#ed9bff" if major else "#ff666e"))
	var chest=arena.current_chest
	if is_instance_valid(chest) and not chest.completed:
		if not chest.opened:
			dot(point(chest.global_position),6,Color("#ffce58"))
		elif chest.count<chest.path.size():
			dot(point(chest.path[chest.count]),5,Color("#fff68b"))
	if arena.rescue.active:
		var spot:=point(arena.rescue.target)
		draw_circle(spot,8,Color("#362849"))
		draw_circle(spot,6,Color("#ffa9dd"))
		draw_circle(spot,3,Color.WHITE)
	var me:=point(arena.player.global_position)
	draw_circle(me,13,Color("#51ffda"))
	draw_texture_rect(face,Rect2(me-Vector2(14,14),Vector2(28,28)),false)
	for i in range(4):
		var x:=17+i*69
		var c:=Color(["51ffda","ff666e","ed9bff","ffce58"][i])
		dot(Vector2(x,245),4,c)
		draw_string(preload("res://art/tianwai.res"),Vector2(x+9,252),["自己","敌人","强敌","宝物"][i],HORIZONTAL_ALIGNMENT_LEFT,49,18,c)
