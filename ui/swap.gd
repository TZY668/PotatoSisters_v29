extends ColorRect
var hero:Player
var gun:String
var pick:=-1
var apply_btn:=Button.new()
var closed:=false
func present(p:Player,kind:String) -> void:
	hero=p
	gun=kind
	size=Vector2(1920,1080)
	color=Color("#10142afe")
	var title:=Label.new()
	title.text="武器槽已满    /    新武器  "+Main.get_weapon_config(gun).name+"  Lv.1"
	title.size.x=1920
	title.position.y=156
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size",46)
	title.modulate=Color("#ffdd93")
	add_child(title)
	var w=hero.now_weapons
	for i in range(6):
		var button:=Button.new()
		button.size=Vector2(380,164)
		button.position=Vector2(353+i%3*414,314+207*floori(i/3.0))
		button.text=Main.money("%d  ·  %s   Lv.%d\n回收  +%d 金币")%[i+1,Main.get_weapon_config(w.slot_types[i]).name,w.slot_levels[i],w.refund(i)]
		button.modulate=Color(Main.HUES[w.slot_levels[i]-1])
		button.add_theme_font_size_override("font_size",31)
		button.pressed.connect(select_slot.bind(i))
		add_child(button)
	var cancel:=Button.new()
	cancel.text="取消，保留升级机会"
	cancel.pressed.connect(queue_free)
	apply_btn.text="请选择替换位置"
	apply_btn.disabled=true
	apply_btn.pressed.connect(confirm)
	for b in [cancel,apply_btn]:
		b.position=Vector2(415 if b==cancel else 960,796)
		b.size=Vector2(510,86)
		b.add_theme_font_size_override("font_size",28)
		add_child(b)
func select_slot(i:int) -> void:
	pick=i
	apply_btn.disabled=false
	apply_btn.text=Main.money("替换第 %d 把   ·   返还 %d 金币")%[i+1,hero.now_weapons.refund(i)]
func confirm() -> void:
	if closed or is_queued_for_deletion() or pick<0 or hero.level_add_num<=0:
		return
	var refund:int=hero.now_weapons.refund(pick)
	if not hero.now_weapons.unlock_weapon_type(gun,pick):
		return
	closed=true
	get_parent().summary.text=Main.money("换入 %s Lv.1   ·   回收 +%d    ·    余额 %d 金币")%[Main.get_weapon_config(gun).name,refund,hero.gold]
	get_parent().finish_choice()
	queue_free()
