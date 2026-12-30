extends Control
var hero
var enemies
var treasure := Label.new()
var target_dir := Vector2.ZERO
var title := Label.new()
var chain := Label.new()
var mission := Label.new()
const AQUA := Color("#75f7dc")
const HONEY := Color("#ffcd64")
const INK := Color("#101932e6")
func _ready() -> void:
	hero = get_tree().get_first_node_in_group("player")
	enemies = get_parent().get_parent().get_node("now_enemies")
	mouse_filter = MOUSE_FILTER_IGNORE
	position = Vector2(34,912)
	for l in [title,chain,mission,treasure]:
		l.mouse_filter = MOUSE_FILTER_IGNORE
		l.add_theme_font_size_override("font_size",22)
		l.add_theme_constant_override("outline_size",5)
		l.add_theme_color_override("font_outline_color",INK)
		add_child(l)
	title.position = Vector2(16,14)
	chain.position = Vector2(16,74)
	mission.position = Vector2(0,-52)
	treasure.position=Vector2(4,-100)
	mission.modulate = HONEY

var redraw_wait:=0.0
func _process(_delta: float) -> void:
	if Main.mobile_lite:
		redraw_wait-=_delta/Engine.time_scale
		if redraw_wait>0: return
		redraw_wait=0.09
	var fire: bool = Main.deck.has(0) and Main.deck.has(1)
	var swift: bool = Main.deck.has(3) and Main.deck.has(4)
	var name37:String="回澜" if Main.job==5 and Main.relic("lanterns")==3 else hero.DASH_NAMES[Main.job]
	title.text = ("闪避  %s   %s" if Main.mobile_lite else "空格  %s   %s") % [("烈焰" if fire else "")+("疾风" if swift else "")+name37, "就绪" if hero.dash_cooldown<=0 else "%.1f 秒" % hero.dash_cooldown]
	title.modulate = HONEY if fire else AQUA
	chain.text = "%d 连击  ·  三连刷新剩 %d/%d" % [hero.combo,maxi(0,hero.reset_limit()-hero.resets_used),hero.reset_limit()]
	chain.modulate = HONEY if hero.combo>0 else Color("#b2bad8")
	mission.visible = enemies.hunt_wave
	if enemies.hunt_wave:
		mission.text = Main.money("王冠挑战完成  ·  结算 +10 金币") if enemies.hunted else Main.money("击败王冠精英  ·  额外 10 金币")
	var box=get_parent().get_parent().current_chest
	treasure.visible=is_instance_valid(box)
	target_dir=Vector2.ZERO
	if treasure.visible:
		treasure.modulate=Color(box.Art.THEMES[box.kind][3])
		if box.completed:
			treasure.text="追星完成  ·  本局完成 %d 次" % Main.star_total
		else:
			var next:Vector2=box.path[box.count] if box.opened else box.global_position
			target_dir=hero.global_position.direction_to(next)
			treasure.text=("追星  %d / %d  ·  每星刷新闪避" % [box.count,box.path.size()]) if box.opened else [Main.money("琥珀箱  ·  18 金币"),"霜晶箱  ·  群体冰冻","星辉箱  ·  疾风护盾"][box.kind]
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(4,0,358,124),INK)
	draw_rect(Rect2(0,4,366,116),INK)
	var fraction := clampf(1-hero.dash_cooldown/hero.dash_period(),0,1)
	for i in range(20):
		draw_rect(Rect2(16+i*17,54,14,10),title.modulate if fraction*20>=i+1 else Color("#38435e"))
	if hero.combo_time>0:
		draw_rect(Rect2(16,111,335*hero.combo_time/(2.6+0.5*Main.relic("tempo")),4),HONEY)
	if target_dir!=Vector2.ZERO:
		draw_set_transform(Vector2(334,-84),target_dir.angle())
		draw_colored_polygon(PackedVector2Array([Vector2(16,0),Vector2(-10,-12),Vector2(-5,0),Vector2(-10,12)]),treasure.modulate)
		draw_set_transform(Vector2.ZERO)
	if is_instance_valid(enemies.champion):
		var d: Vector2 = hero.global_position.direction_to(enemies.champion.global_position)
		var center := Vector2(334,-36)
		draw_set_transform(center,d.angle())
		draw_colored_polygon(PackedVector2Array([Vector2(15,0),Vector2(-9,-11),Vector2(-4,0),Vector2(-9,11)]),HONEY)
