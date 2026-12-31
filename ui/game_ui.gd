extends CanvasLayer

@onready var hp_value_bar = $%hp_value_bar
@onready var exp_value_bar = $%exp_value_bar
@onready var gold = $%gold

var player;
var slots: Array[Button] = []
const ItemArt=preload("res://ui/item_icon.gd")
var last_pack:Array=[]
var last_fold:=-1
var effect := Label.new()
var pet_hint: Label
var boss_bar: ProgressBar

signal round_end;
@onready var now_round = $count_down/now_round
@onready var time_show = $count_down/time_show
@onready var timer = $count_down/Timer
func wave_duration(wave:int) -> int:
	return clampi(11+wave,12,45)

var now_round_num = 0:
	set(val):
		now_round_num = val
		now_round.text = "第%s波" % [str(val)]
var round_time = 0:
	set(val):
		round_time = val
		time_show.text = str(val)
		time_show.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		time_show.position.x = -160
		time_show.size.x = 320

# Called when the node enters the scene tree for the first time.
func _ready():
	var tempo:=preload("res://ui/tempo.gd").new()
	tempo.name="Tempo"
	add_child(tempo)
	add_child(preload("res://ui/time_meter.gd").new())
	add_child(preload("res://ui/radar.gd").new())
	add_child(preload("res://ui/armament.gd").new())
	player = get_tree().get_first_node_in_group("player")
	if Main.job==Main.XIAN:
		exp_value_bar.get_parent().get_node("Label").text="修为"
		var info:Label=exp_value_bar.get_node("Label")
		info.offset_left=-260
		info.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		info.add_theme_font_size_override("font_size",24)
		gold.get_node("Control/Sprite2D").texture=preload("res://ui/ink.gd").texture("crystal")
	init_round()
	pet_hint = Label.new()
	pet_hint.position = Vector2(32, 248)
	pet_hint.size=Vector2(546,46)
	pet_hint.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	pet_hint.add_theme_font_size_override("font_size", 26)
	pet_hint.add_theme_color_override("font_color", Color("#a9e0df"))
	pet_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pet_hint)
	boss_bar = ProgressBar.new()
	boss_bar.position = Vector2(680,133)
	boss_bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#ff795f")
	boss_bar.add_theme_stylebox_override("fill",fill)
	boss_bar.hide()
	add_child(boss_bar)
	boss_bar.size=Vector2(560,28)
	var difficulty := Label.new()
	difficulty.position = Vector2(1680,36)
	difficulty.text = Main.get_difficulty_name() + "模式"
	difficulty.add_theme_font_size_override("font_size",32)
	add_child(difficulty)
	for i in range(5):
		var slot := Button.new()
		slot.size = Vector2(194,70)
		var icon_node:=TextureRect.new()
		icon_node.name="ItemIcon"
		icon_node.size=Vector2(34,34)
		icon_node.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		icon_node.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
		slot.z_index=12
		icon_node.position = Vector2(12,19)
		icon_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(icon_node)
		for j in range(2):
			var caption:=Label.new()
			caption.position=Vector2(49 if j==0 else 75,0)
			caption.size=Vector2(26 if j==0 else 115,70)
			caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
			caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			caption.add_theme_font_size_override("font_size",22 if j==0 else 24)
			caption.add_theme_color_override("font_color",Color("#ffda84") if j==0 else Color.WHITE)
			caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
			caption.text=str(i+1) if j==0 else "空"
			slot.add_child(caption)
		var skin := StyleBoxFlat.new()
		skin.bg_color = Color("#11172bdd")
		skin.border_color = Color("#61d5c9")
		skin.set_border_width_all(3)
		skin.set_corner_radius_all(6)
		slot.add_theme_stylebox_override("normal",skin)
		slot.add_theme_stylebox_override("disabled",skin)
		slot.add_theme_stylebox_override("pressed",skin)
		var hover_skin := skin.duplicate() as StyleBoxFlat
		hover_skin.border_color = Color("#ffbf67")
		slot.add_theme_stylebox_override("hover",hover_skin)
		slot.add_theme_font_size_override("font_size",23)
		slot.focus_mode = Control.FOCUS_NONE
		slot.pressed.connect(use_item.bind(i))
		add_child(slot)
		slots.append(slot)
	effect.position = Vector2(610,914)
	effect.size = Vector2(700,45)
	effect.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	effect.add_theme_font_size_override("font_size",26)
	effect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(effect)
	make_controls()
	pass # Replace with function body.

func is_boss_round(round_num = now_round_num) -> bool:
	return round_num > 0 and round_num % 5 == 0

func init_round():
	now_round_num += 1
	if is_boss_round():
		timer.stop()
		round_time = 0
		now_round.text = "第%s波 Boss" % [str(now_round_num)]
		time_show.text = "BOSS"
	else:
		round_time = wave_duration(now_round_num)
		timer.start()
	pass

# Called every frame. 'delta' is the elapsed time since the previous frame.
var redraw_wait:=0.0
func _process(delta):
	if Main.mobile_lite:
		redraw_wait-=delta/Engine.time_scale
		if redraw_wait>0: return
		redraw_wait=0.065
	refresh_items()
	var effects := PackedStringArray()
	if player.rush>0:
		effects.append("疾风 %.1f" % player.rush)
	if player.grace_time>0:
		effects.append("保护 %.1f" % player.grace_time)
	if get_parent().freeze_time>0:
		effects.append("冰冻 %.1f" % get_parent().freeze_time)
	effect.text = "    ".join(effects)
	var boss = get_parent().get_node("now_enemies").boss_enemy
	boss_bar.visible = is_instance_valid(boss)
	if boss_bar.visible:
		now_round.text = ("躲开落点" if boss.attack_kind==0 else "环形弹幕") if boss.warning>0 else "第%d波 首领" % now_round_num
		if boss.warning>0 and boss.attack_kind==2:
			now_round.text=boss.formation.TITLES[boss.formation.kind]
		if boss.stagger>0: now_round.text="击破  %.1f 秒  +25%%"%boss.stagger
		now_round.size.x = 380
		now_round.position.x = -190
		boss_bar.max_value = boss.full_health
		boss_bar.value = boss.hp
		time_show.text = "%d / %d" % [ceili(boss.hp), int(boss.full_health)]
		time_show.position.x = -time_show.size.x * 0.5
	hp_value_bar.max_value = player.max_hp
	hp_value_bar.value = player.now_hp
	hp_value_bar.get_node("Label").text = str(player.now_hp) + "/" + str(player.max_hp)
	
	exp_value_bar.max_value = player.max_exp
	exp_value_bar.value = player.now_exp
	exp_value_bar.get_node("Label").text = ("%s  %d/%d"%[Main.realm_title(),player.now_exp,player.max_exp]) if Main.job==5 else "LV." + str(player.level)
	
	gold.text = str(player.gold)+(" 灵石" if Main.job==5 else "")
	if Main.job==5:
		pet_hint.text=Main.MAPS[Main.region(now_round_num)]+"  /  "+Main.TASSELS[Main.relic("knot")]+"  /  "+Main.get_pet_config(player.pet_id)["name"]+(" Lv.%d" % Main.pet_level(player.pet_id) if player.pet_id!="none" else "")
	else:
		pet_hint.text = Main.mode_label()+"  ·  "+"%s  /  %s  /  %s  ·  ESC 商店" % [(Main.PATH_NAMES[Main.path_id]+" · "+Main.MAPS[Main.region(now_round_num)] if Main.path_for(now_round_num)>=0 else Main.MAPS[Main.region(now_round_num)]), Main.RANKS[Main.job][Main.run_rank], Main.get_pet_config(player.pet_id)["name"]+(" Lv.%d" % Main.pet_level(player.pet_id) if player.pet_id!="none" else "")]

func _on_timer_timeout():
	if get_tree().paused:
		return
	round_time -= 1
	if round_time <= 0:
		timer.stop()
		emit_signal("round_end")
	pass # Replace with function body.

func restore_round(round_num: int):
	now_round_num = max(1, round_num)
	if is_boss_round():
		timer.stop()
		round_time = 0
		now_round.text = "第%s波 Boss" % [str(now_round_num)]
		time_show.text = "BOSS"
	else:
		round_time = wave_duration(now_round_num)
		time_show.text = str(round_time)
		timer.start()

func stop_round():
	timer.stop()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var idx: int=[KEY_T,KEY_Y,KEY_B].find(event.keycode)
		if idx>=0:
			get_viewport().set_input_as_handled()
			toggle_hud(idx)
			return
		var id: int = [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5].find(event.keycode)
		if id>=0:
			use_item(id)

func refresh_items() -> void:
	if slots.size()!=5 or (last_pack==Main.pack and last_fold==int(folds[2])): return
	last_pack=Main.pack.duplicate()
	last_fold=int(folds[2])
	var compact:bool=folds[2] and not Main.mobile_lite
	var stride:=104 if compact else 202
	for i in range(5):
		var slot:=slots[i]
		var id:=int(Main.pack[i]) if i<Main.pack.size() else -1
		slot.visible=i<Main.pack.size() and (not folds[2] or (compact and id>=0))
		slot.size=Vector2(stride-8,68 if compact else 78)
		slot.position=Vector2(960-stride*Main.pack.size()*0.5+stride*i,956 if not Main.mobile_lite else 975)
		slot.disabled=id<0
		var icon_node:TextureRect=slot.get_child(0)
		icon_node.position=Vector2(13,17 if compact else 22)
		icon_node.texture=ItemArt.picture(id) if id>=0 else null
		var key:Label=slot.get_child(1)
		key.position=Vector2(54,0)
		key.size.y=slot.size.y
		var label:Label=slot.get_child(2)
		label.size.y=slot.size.y
		label.text="空" if id<0 else Main.good_title(id)
		label.visible=not compact
		slot.tooltip_text="空格位" if id<0 else "%d  %s  ·  %s"%[i+1,Main.good_title(id),Main.good_effect(id)]
func use_item(i: int) -> void:
	if get_tree().paused or player.is_dead or i<0 or i>=Main.pack.size():
		return
	var arena:=get_parent()
	if not arena.arts.running or arena.is_game_over: return
	var item:=int(Main.pack[i])
	match item:
		0:
			if player.now_hp>=player.max_hp:
				arena.expedition.tell("生命已满，果汁已保留")
				return
			player.now_hp = mini(player.max_hp,player.now_hp+5)
		1:
			player.grace_time += 4.0
		2:
			player.rush += 6.0
		3:
			get_parent().freeze_time += 3.0
		Main.ZERO_ITEM:
			if Main.energy>=100.0:
				arena.expedition.tell("能量已满，流沙瓶已保留")
				return
			Main.energy=minf(100.0,Main.energy+Main.ZERO_CHARGE)
		6:
			if player.dash_cooldown<=0.0 or player.dash_left>0.0:
				arena.expedition.tell("闪避冷却时使用，回风符已保留")
				return
			player.dash_cooldown=0.0
		7:
			var cleared:=0
			for bolt in get_tree().get_nodes_in_group("hostile_shots"):
				if not bolt.is_queued_for_deletion() and bolt.global_position.distance_squared_to(player.global_position)<=520*520:
					bolt.queue_free()
					cleared+=1
			if cleared==0:
				arena.expedition.tell("附近没有敌弹，净空雷已保留")
				return
			var pulse:=preload("res://player/pulse.gd").new()
			pulse.radius=520
			arena.add_child(pulse)
			pulse.global_position=player.global_position
			arena.arts.kick(6.0,Vector2.UP)
			arena.expedition.tell("净空雷    /    清除 %d 枚敌弹"%cleared)
		8:
			if Main.job==Main.XIAN:
				if Main.relic("qi")>=100:
					arena.expedition.tell("剑意已满，剑意露已保留")
					return
				arena.arts.charge(35)
				arena.arts.refresh()
			else:
				if not Main.active_ready() or player.arc_cd<=0:
					arena.expedition.tell("职业技能冷却时使用，聚星露已保留")
					return
				player.arc_cd=maxf(0,player.arc_cd-5)
		_:
			return
	if item!=7:
		arena.arts.crest(player.global_position)
		arena.expedition.tell("已用 "+Main.good_title(item)+"    /    "+Main.good_effect(item))
	Main.pack[i] = -1
	refresh_items()
	SoundManager.play_sfx("equip",-10)
	Main.save_game(player,now_round_num,true)


var folds:Array=[false,false,false]
var controls:Array[Button]=[]
func make_controls() -> void:
	for i in range(3):
		folds[i]=bool(Main.ranks.get_value("settings","fold23_"+str(i),false))
		var b:=preload("res://ui/fold_tab.gd").new()
		b.index=i
		b.pressed.connect(toggle_hud.bind(i))
		controls.append(b)
		add_child(b)
	sync_hud()
func toggle_hud(i:int) -> void:
	if get_tree().paused:return
	set_fold(i)
func set_fold(i:int) -> void:
	folds[i]=not folds[i]
	Main.ranks.set_value("settings","fold23_"+str(i),folds[i])
	Main.save_profile()
	sync_hud()
func sync_hud() -> void:
	for i in range(3):
		controls[i].fit(folds[i])
	$TimeMeter.folded=folds[0]
	$TimeMeter.queue_redraw()
	$Armament.visible=true
	$Armament.fit(folds[0],folds[1])
	$Tempo.visible=not folds[2]
	effect.visible=not folds[2]
	refresh_items()
