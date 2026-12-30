extends Node2D

@onready var tilemap = $TileMap
@onready var game_ui = $game_ui
@onready var now_enemies = $now_enemies
@onready var player = $player
@onready var game_over = $game_over

var arts:=preload("res://player/arts.gd").new()
var is_game_over = false
var zone: int = -1
var freeze_time := 0.0
var focus_active := false
var focus_pending := false
const SLOW_SCALE := 0.2

func set_focus_time(enable:bool) -> void:
	focus_pending=false
	if enable and (is_game_over or get_tree().paused or Main.energy<=0.0 or $scene_update.visible):
		return
	if focus_active==enable:
		return
	focus_active=enable
	Engine.time_scale=SLOW_SCALE if enable else 1.0
	if enable:
		SoundManager.play_sfx("charge",-12,0.72)

func _exit_tree() -> void:
	Main.save_profile()
	if focus_active:
		Engine.time_scale=1.0

func _notification(what:int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(player):
		player.using_mouse=false
		set_focus_time(false)

func _unhandled_key_input(event:InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_Q:
		focus_pending=not focus_pending
		get_viewport().set_input_as_handled()

var prologue: CanvasLayer
var dispenser: CanvasLayer

func _unhandled_input(event:InputEvent) -> void:
	if get_tree().paused or is_game_over or not event is InputEventMouseButton or not event.pressed:
		return
	if get_viewport().gui_get_hovered_control() is BaseButton:
		return
	match event.button_index:
		MOUSE_BUTTON_LEFT:
			if Main.mobile_lite: return
			focus_pending=not focus_pending
		MOUSE_BUTTON_RIGHT:
			player.cast_arc(player.get_global_mouse_position()-player.global_position)
		_:
			return
	get_viewport().set_input_as_handled()

func begin_story() -> void:
	if Main.endless:
		call_deferred("launch_new_run")
		return
	prologue=preload("res://ui/prologue.gd").new()
	prologue.finished.connect(finish_story)
	add_child(prologue)

func finish_story() -> void:
	if not is_instance_valid(prologue):
		return
	prologue.queue_free()
	prologue=null
	if is_game_over:
		game_over.show_result(game_ui.now_round_num,player.level,player.gold,true)
		return
	travelling=true
	var card:=preload("res://ui/act_title.gd").new()
	card.name="ActTitle"
	add_child(card)
	await card.finished
	card.queue_free()
	travelling=false
	launch_new_run()

func launch_new_run() -> void:
	game_ui.show()
	Main.record_stat("runs",1)
	if Main.stat("runs")==1:
		var active:=Main.equipped_tarot()
		if not active.has(0) and active.size()<3:
			active.push_front(0)
		Main.ranks.set_value("achievements","equipped",active)
		Main.tarot=active.duplicate()
		var toast:=Label.new()
		toast.position=Vector2(620,730)
		toast.text="塔罗解锁并装备  ·  愚者·刹那神行"
		toast.add_theme_font_size_override("font_size",34)
		toast.add_theme_constant_override("outline_size",8)
		toast.modulate=Color("#ffd87a")
		game_ui.add_child(toast)
		var t:=toast.create_tween()
		t.tween_interval(2)
		t.tween_property(toast,"modulate:a",0.0,0.5)
		t.tween_callback(toast.queue_free)
	Main.save_profile()
	preload("res://ui/tarot.gd").apply_start(player)
	get_tree().paused=false
	start_current_round()

func show_prize() -> void:
	if is_instance_valid(dispenser):
		return
	dispenser=preload("res://ui/boss_prize.gd").new()
	dispenser.accepted.connect(finish_prize)
	add_child(dispenser)

func finish_prize(note:String) -> void:
	dispenser.queue_free()
	dispenser=null
	if player.level_add_num>0:
		$scene_update.gen_attr_choose()
	$scene_update.load_player_attr()
	$scene_update.summary.text=note
	if Main.pet_ticket:
		show_pets()

var album:=preload("res://ui/card_album.gd").new()
var deck_mode := false
var expand_btn := Button.new()
var goods_mode := false
var tabs := HBoxContainer.new()
var aisle:=ScrollContainer.new()
var supplies: Button
var pause_layer: CanvasLayer
var pause_panel: PanelContainer
var shop_panel: PanelContainer
var shop_gold: Label
var shop_status: Label
var shop_rows: Dictionary = {}
var pause_status: Label
var pause_previous_state: bool = false
var pause_shade: ColorRect
var current_chest: Node2D = null

# Called when the node enters the scene tree for the first time.
var expedition:=preload("res://bg_map/expedition.gd").new()
var rescue:=preload("res://bg_map/rescue.gd").new()
func _ready():
	now_enemies.loot_requested.connect(drop_gold)
	add_child(rescue)
	add_child(expedition)
	add_child(arts)
	if has_node("/root/SoundManager"):
		if Main.job==5: SoundManager.play_bgm("res://audio/bgm/xian.mp3",-15)
		else: SoundManager.play_default_bgm(-16.5)
	if now_enemies and !now_enemies.boss_defeated.is_connected(_on_now_enemies_boss_defeated):
		now_enemies.boss_defeated.connect(_on_now_enemies_boss_defeated)
	if player and !player.player_dead.is_connected(_on_player_player_dead):
		player.player_dead.connect(_on_player_player_dead)
	if has_node("/root/Main") and Main.pending_resume_round > 0:
		if Main.pending_resume_direct:
			# 暂停菜单存档：恢复到当前波次并重新生成该波敌人。
			game_ui.restore_round(Main.pending_resume_round)
			Main.pending_resume_direct = false
			Main.pending_resume_round = 0
			call_deferred("start_current_round")
		else:
			# 波次结算自动存档：回到结算界面，继续后进入下一波。
			game_ui.restore_round(max(1, Main.pending_resume_round - 1))
			Main.pending_resume_round = 0
			call_deferred("open_round_reward_panel")
	else:
		get_tree().paused=true
		game_ui.hide()
		begin_story()
	_build_pause_menu()
	if Main.mobile_lite: game_ui.add_child(preload("res://ui/touch_pad.gd").new())
	_layout_map()
	add_child(preload("res://ui/dev_console.gd").new())


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	Main.record_play(delta/Engine.time_scale)
	if focus_active:
		# Godot scales frame delta. Convert back to real seconds before charging energy.
		Main.energy = maxf(0.0,Main.energy-Main.drain_rate()*delta/SLOW_SCALE)
		if Main.energy<0.00001:
			Main.energy=0.0
			set_focus_time(false)
	freeze_time = maxf(0.0,freeze_time-delta)
	if focus_pending:
		set_focus_time(not focus_active)

func random_tile():
	tilemap.clear_layer(1)
	var bg1_cells = tilemap.get_used_cells(0)
	var ran = RandomNumberGenerator.new()
	for cell_pos in bg1_cells:
		var num = ran.randi_range(0, 100)
		if num <= 5:
			tilemap.set_cell(1, cell_pos, 0, Vector2i(18, 1))
			
#	for cell_pos in bg1_cells:
#		var num = ran.randi_range(0, 100)
#		if num <= 1:
#			tilemap.set_cell(1, cell_pos, 0, Vector2i(9, 3))		
#	for cell_pos in bg1_cells:
#		var num = ran.randi_range(0, 100)
#		if num <= 1:
#			tilemap.set_cell(1, cell_pos, 0, Vector2i(9, 4))		
	for cell_pos in bg1_cells:
		var num = ran.randi_range(0, 100)
		if num <= 0:
			tilemap.set_cell(1, cell_pos, 0, Vector2i(6, 2))
	pass


func _on_button_pressed():
	random_tile()
	pass # Replace with function body.

var field:Node2D
func _layout_map() -> void:
	var next: int = Main.region(game_ui.now_round_num)
	if next == zone:
		return
	zone = next
	player.position = Vector2(1184, 922)
	tilemap.clear_layer(0)
	tilemap.modulate = Color.WHITE
	for x in range(25):
		for y in range(20):
			var cell := Vector2i(x,y)
			tilemap.erase_cell(2, cell)
			var edge: int = mini(x,24-x)
			var side: int = mini(y,19-y)
			var wall: bool = (zone == 1 and edge < 5 and abs(y-10) <= 2) or (zone == 2 and edge + side < 7) or (zone == 3 and edge + side < 3)
			match zone:
				4: wall=side<4 and absi(x-12)<3
				5: wall=edge<6 and side<4
				6: wall=edge<3 and side<7
				7: wall=edge*2+side<8
			if wall:
				tilemap.set_cell(2, cell, 0, Vector2i(16,1))
			else:
				tilemap.set_cell(0, cell, 0, Vector2i(18,0))
	random_tile()
	tilemap.modulate.a=0
	if not is_instance_valid(field):
		field=preload("res://bg_map/field.gd").new()
		add_child(field)
	field.setup(zone)

const GOLD_SCENE:=preload("res://drop_items/drop_items.tscn")
var loot_epoch:=0

func drop_gold(at:Vector2,count:int) -> void:
	# Death can occur during a physics callback. Only spawn after the query finishes.
	_spawn_gold.call_deferred(at,count,loot_epoch)

func _spawn_gold(at:Vector2,count:int,epoch:int) -> void:
	if epoch!=loot_epoch or not is_inside_tree() or is_queued_for_deletion() or is_game_over:
		return
	for i in range(count):
		var coin:=GOLD_SCENE.instantiate() as CharacterBody2D
		coin.position=to_local(at+Vector2(randf_range(-40,40),randf_range(-40,40)))
		coin.scale=Vector2(3,3)
		add_child(coin)

func _reset_loot() -> void:
	# A restart can reuse the same wave number, so invalidate pending spawns too.
	loot_epoch+=1
	get_tree().call_group("combat_fx","queue_free")
	for coin in get_tree().get_nodes_in_group("drop_item"):
		if coin.get_parent()==self:
			remove_child(coin)
			coin.queue_free()

func start_current_round():
	_reset_loot()
	_layout_map()
	if is_game_over:
		return
	game_ui.get_node("Radar").sync()
	player.rush=maxf(player.rush,2*Main.relic("rush"))
	player.grace_time=maxf(player.grace_time,Main.relic("shield"))
	freeze_time=maxf(freeze_time,Main.relic("frost"))
	player.arc_cd=0.0
	player.dash_left = 0.0
	player.dash_cooldown = 0.0
	player.resets_used=0
	player.combo = 0
	player.combo_time = 0
	player.combo_best = 0
	_spawn_treasure_chest()
	now_enemies.start_round(game_ui.now_round_num, game_ui.is_boss_round())
	rescue.begin(game_ui.now_round_num)
	expedition.start(game_ui.now_round_num)
	arts.begin(game_ui.now_round_num)

func open_round_reward_panel():
	if is_game_over or $scene_update.visible:
		return
	set_focus_time(false)
	get_tree().call_group("hostile_shots","queue_free")
	get_tree().paused = true
	if has_node("/root/Main"):
		var wave: int = int(game_ui.now_round_num)
		var map_locked:=Main.stat("wave")<3
		if Main.grant_wave_reward(player, wave):
			Main.settle_dao(wave,expedition.clean,player)
			Main.advance_score(wave,expedition.clean,rescue.won)
			rescue.settle()
			if map_locked and wave>=3:
				$scene_update.set_meta("map_unlocked",true)
			if now_enemies.hunted:
				player.gold += 10
			SoundManager.play_sfx("wave_complete", -8.0)
		Main.save_game(player, wave + 1)
	arts.stop()
	expedition.end()
	$scene_update.init()
	if now_enemies.hunted:
		$scene_update.summary.text = Main.money("王冠挑战完成  +10 金币   ·   最高 %d 连击") % player.combo_best
	if $scene_update.has_meta("map_unlocked"):
		$scene_update.remove_meta("map_unlocked")
		$scene_update.summary.text+="    ·    旅人·界桥绘卷已解锁，下波按 M 收展地图"
	if Main.reward_due==game_ui.now_round_num:
		show_prize()
	elif Main.pet_ticket:
		show_pets()

func _on_game_ui_round_end():
	if is_game_over:
		return
	open_round_reward_panel()
	pass # Replace with function body.


var travelling:=false
var junction:CanvasLayer
func _on_scene_update_continue_game():
	if travelling or is_game_over or is_instance_valid(junction) or Main.pet_ticket or Main.reward_due!=0:
		return
	if Main.job==5 and arts.offer(game_ui.now_round_num): return
	if Main.finale(game_ui.now_round_num):
		is_game_over=true
		game_ui.stop_round()
		now_enemies.stop_round(true)
		$scene_update.hide()
		if Main.job==5:
			Main.ranks.set_value("xian","ending",Main.relic("dao3"))
			Main.record_stat("xian_end_"+str(Main.relic("dao3")),1)
			Main.save_profile()
		Main.record_stat("victories",1)
		Main.settle()
		Main.delete_saved_game()
		prologue=preload("res://ui/prologue.gd").new()
		prologue.ending=true
		prologue.finished.connect(finish_story)
		add_child(prologue)
		get_tree().paused=true
		return
	if game_ui.is_boss_round():
		get_tree().paused=true
		junction=CanvasLayer.new()
		junction.layer=125
		junction.process_mode=Node.PROCESS_MODE_WHEN_PAUSED
		add_child(junction)
		var gates:=preload("res://ui/crossroads.gd").new()
		gates.wave=game_ui.now_round_num
		gates.chosen.connect(enter_route)
		junction.add_child(gates)
		$scene_update.process_mode=Node.PROCESS_MODE_DISABLED
		return
	advance_wave()

func close_gates() -> void:
	junction.hide()
	junction.queue_free()
	junction=null
	$scene_update.process_mode=Node.PROCESS_MODE_WHEN_PAUSED

func enter_route(id:int) -> void:
	if travelling or not is_instance_valid(junction) or id<0 or id>3:
		return
	var wave:int=game_ui.now_round_num
	var old:int=Main.path_id
	var end:int=Main.path_end
	Main.path_id=id
	Main.debug_zone=-1
	Main.path_end=wave+5
	if not Main.save_game(player,wave+1,true):
		Main.path_id=old
		Main.path_end=end
		junction.get_child(0).retry()
		return
	travelling=true
	junction.process_mode=Node.PROCESS_MODE_DISABLED
	if not Main.endless:
		var story:=preload("res://ui/prologue.gd").new()
		story.act=clampi(int(wave/5),1,3)
		story.route=id
		story.name="Interlude"
		add_child(story)
		await story.finished
		story.queue_free()
	var curtain:=CanvasLayer.new()
	curtain.layer=140
	curtain.process_mode=Node.PROCESS_MODE_ALWAYS
	add_child(curtain)
	var dusk:=ColorRect.new()
	dusk.color=Color("#141530")
	dusk.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	curtain.add_child(dusk)
	dusk.modulate.a=0.0
	var place:String=Main.MAPS[Main.region(wave+1)]
	CampUI.words(dusk,"◆   "+place+"   ◆",Rect2(0,461,1920,84),54,Color("#ffdb91"))
	CampUI.words(dusk,"第 %d — %d 波   ·   %s"%[wave+1,wave+5,Main.PATH_NAMES[id]],Rect2(0,552,1920,56),29,Color("#b6eae2"))
	if not Main.endless:
		var ch:=clampi(int(wave/5),0,3)
		CampUI.words(dusk,("仙传 · 借月还山    /    "+arts.CHAPTERS[ch]) if Main.job==5 else "第一章 · 天外来客    /    "+Main.CHAPTERS[ch],Rect2(0,354,1920,66),36,CampUI.SEA)
		CampUI.words(dusk,arts.POEM[ch] if Main.job==5 else Main.DISPATCHES[ch].replace("\n","  "),Rect2(0,658,1920,62),29,CampUI.TEXT)
	for line in dusk.get_children():
		line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	SoundManager.play_sfx("charge",-10,1.25)
	var fade:=curtain.create_tween().set_trans(Tween.TRANS_SINE)
	fade.tween_property(dusk,"modulate:a",1.0,0.32)
	await fade.finished
	close_gates()
	player.position=Vector2(1184,922)
	advance_wave(true)
	var camera:=get_viewport().get_camera_2d()
	if camera:
		camera.reset_smoothing()
	var reveal:=curtain.create_tween().set_trans(Tween.TRANS_SINE)
	reveal.tween_interval(0.42 if Main.endless else 1.85)
	reveal.tween_property(dusk,"modulate:a",0.0,0.42)
	await reveal.finished
	curtain.queue_free()
	travelling=false
	get_tree().paused=false

func advance_wave(hold:bool=false) -> void:
	get_tree().paused = hold
	$scene_update.hide()
	$game_ui.init_round()
	$now_enemies.delete_enemies()
	start_current_round()
	pass # Replace with function body.

func _on_now_enemies_boss_defeated():
	open_round_reward_panel()

func _on_player_player_dead():
	arts.stop()
	if is_game_over:
		return
	set_focus_time(false)
	is_game_over = true
	Main.settle()
	Main.delete_saved_game()
	$scene_update.hide()
	now_enemies.stop_round(true)
	game_ui.stop_round()
	game_over.show_result(game_ui.now_round_num, player.level, player.gold)
	get_tree().paused = true

func _on_game_over_restart_requested():
	var spirit:=Main.spirit_id()
	var mask:=Main.trials()
	Main.reset_run()
	Main.relics["spirit"]=spirit
	Main.relics["trials"]=mask
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_game_over_back_to_menu_requested():
	get_tree().paused = false
	get_tree().change_scene_to_file("res://ui/main_menu/main_menu.tscn")


func _toggle_pause_menu() -> void:
	if travelling:
		return
	if is_instance_valid(junction):
		close_gates()
		return
	if is_instance_valid(prologue):
		finish_story()
		return
	if is_instance_valid($scene_update.station) and not pause_layer.visible:
		$scene_update.station.queue_free()
		return
	if is_instance_valid(dispenser) or is_game_over:
		return
	if pause_layer.visible:
		if shop_panel.visible or is_instance_valid(party):
			_close_pet_shop()
		else:
			_resume_from_pause()
	else:
		_open_pause_menu()

func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#111e32")
	style.border_color = Color("#66ddd8")
	style.set_border_width_all(3)
	style.set_corner_radius_all(18)
	style.shadow_color = Color("#1ca6a555")
	style.shadow_size = 20
	style.content_margin_left = 32
	style.content_margin_right = 32
	style.content_margin_top = 24
	style.content_margin_bottom = 24
	return style

func _center_panel(width: float, height: float) -> PanelContainer:
	var panel := PanelContainer.new()
	pause_shade.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -width / 2.0
	panel.offset_right = width / 2.0
	panel.offset_top = -height / 2.0
	panel.offset_bottom = height / 2.0
	panel.add_theme_stylebox_override("panel", _panel_style())
	return panel

const CampUI=preload("res://ui/sky.gd")
var dossier:=Control.new()
var pause_actions:Array[Button]=[]
var display_toggles:Array[Button]=[]
var arsenal:PanelContainer
var readout:=Control.new()
func update_deck_label() -> void:
	for n in dossier.get_children():
		dossier.remove_child(n)
		n.queue_free()
	var wave:int=game_ui.now_round_num
	CampUI.panel(dossier,Rect2(0,0,548,858))
	CampUI.words(dossier,Main.mode_label()+"    /    第 %d 波"%wave,Rect2(34,28,485,52),33,CampUI.SEA)
	CampUI.words(dossier,Main.MAPS[zone]+"    ·    "+Main.get_difficulty_name()+"难度",Rect2(34,86,485,45),24,CampUI.SOFT)
	var cat:bool=Main.selected_character=="player1"
	CampUI.icon(dossier,preload("res://player/critters.gd").sprite("cat" if cat else "dog",0,false,Main.job),Rect2(28,141,166,166))
	CampUI.words(dossier,("橘猫" if cat else "田园犬")+"   /   "+Main.JOBS[Main.job],Rect2(208,154,320,44),29,CampUI.HONEY)
	CampUI.words(dossier,"生命 %d/%d   %s"%[player.now_hp,player.max_hp,Main.realm_title() if Main.job==5 else "Lv.%d"%player.level],Rect2(208,209,320,40),24)
	CampUI.panel(dossier,Rect2(209,263,292,16),Color("#443356"),Color("#443356"))
	CampUI.panel(dossier,Rect2(209,263,maxf(6,292.0*player.now_hp/maxi(1,player.max_hp)),16),Color("#ff8991"),Color("#ff8991"))
	CampUI.words(dossier,Main.money("金币  %d     战绩  %d")%[player.gold,Main.relic("points22")],Rect2(34,312,485,48),26)
	CampUI.words(dossier,"出战卡槽      %d / %d"%[Main.deck.size(),Main.capacity],Rect2(34,397,480,42),26,CampUI.SEA)
	var seen:Dictionary={}
	for i in range(5):
		var x:=33+i*98
		if i>=Main.deck.size():
			CampUI.panel(dossier,Rect2(x,462,89,131))
			CampUI.words(dossier,"空" if i<Main.capacity else "锁",Rect2(x,462,89,131),22,CampUI.SOFT,true)
			continue
		var id:int=Main.deck[i]
		var n:=int(seen.get(id,0))
		seen[id]=n+1
		var grade:int=Main.grades_for(id)[n]
		var c:=Color(Main.HUES[grade-1])
		CampUI.panel(dossier,Rect2(x,462,89,131),Color("#28253f"),c)
		CampUI.icon(dossier,preload("res://ui/card_album.gd").icon(id),Rect2(x+21,473,47,47))
		CampUI.words(dossier,Main.TITLES[id]+"\nLv.%d"%grade,Rect2(x,523,89,60),17,c,true)
	var luck:=Main.luck_parts(wave)
	var deck_text:="%s    %.2f 秒    /    刷新上限 %d 次\n%s   ·   %s\n宝箱率  %d%%    /    上限 40%%"%[player.DASH_NAMES[Main.job],player.dash_period(),player.reset_limit(),Main.SPIRITS[Main.spirit_id()],"先见已激活" if Main.foresight() else "星灵能量 %d%%"%Main.relics.get("spark",100),roundi(100*Main.chest_rate(wave))]
	CampUI.words(dossier,deck_text,Rect2(35,603,488,99),21)
	CampUI.words(dossier,arts.inventory() if Main.job==5 else "基础 5  加点 +%d  饰品 +%d  卡牌 +%d  地区 +%d  塔罗 +%d"%luck,Rect2(30,705,499,35),17,CampUI.SOFT)
	var tarot_ui:=preload("res://ui/tarot.gd")
	var active:=tarot_ui.active_pair(Main.tarot)
	for i in range(3):
		var tid:int=Main.tarot[i] if i<Main.tarot.size() else 23
		var pic:=CampUI.icon(dossier,tarot_ui.icon(tid),Rect2(32+66*i,750,54,81))
		pic.mouse_filter=Control.MOUSE_FILTER_STOP
		pic.tooltip_text=tarot_ui.NAMES[tid]+"  ·  "+Main.money(tarot_ui.TRAITS[tid]) if tid<23 else "空位"
	CampUI.words(dossier,"本局塔罗  %d / 3"%Main.tarot.size(),Rect2(248,750,278,38),22,CampUI.SEA)
	var link:=CampUI.words(dossier,"无共鸣" if active.is_empty() else active[2]+"  ·  已生效",Rect2(248,790,285,40),21,CampUI.HONEY)
	if not active.is_empty():
		link.mouse_filter=Control.MOUSE_FILTER_STOP
		link.tooltip_text=active[3]
	for child in readout.get_children():
		readout.remove_child(child)
		child.queue_free()
	CampUI.words(readout,"武器面板    %d / 6"%player.weapon_count,Rect2(0,0,510,54),30,CampUI.SEA)
	CampUI.words(readout,"武器及等级",Rect2(5,59,216,39),21,CampUI.SOFT)
	CampUI.words(readout,"间隔",Rect2(236,59,130,39),21,CampUI.SOFT,true)
	CampUI.words(readout,"伤害",Rect2(370,59,138,39),21,CampUI.SOFT,true)
	var guns:Array=player.now_weapons.get_children()
	for i in range(6):
		var y:=105+i*59
		CampUI.panel(readout,Rect2(0,y,510,53),Color("#1a253e"),Color("#2a3655"))
		if i>=guns.size():
			CampUI.words(readout,"%02d    空槽"%(i+1),Rect2(16,y,202,53),20,Color("#7784a2"))
			continue
		var gun=guns[i]
		var hue:=Color(Main.HUES[clampi(gun.rank,1,5)-1])
		var sprite:String=["bow","sword",gun.weapon_type,"staff","volt","jade"][Main.job]
		var weapon_name:String=["星弓","长剑",gun.get_weapon_config().name,"星杖","雷针","照夜"][Main.job]
		CampUI.icon(readout,preload("res://ui/ink.gd").texture(sprite,hue),Rect2(13,y+6,45,41))
		CampUI.words(readout,weapon_name+"  Lv.%d"%gun.rank,Rect2(69,y,180,53),21,hue)
		CampUI.words(readout,"%.3f 秒"%gun.timer.wait_time,Rect2(236,y,130,53),21,CampUI.TEXT,true)
		var damage:="%.2f"%Main.outgoing_damage(player,gun.attack_base())
		if Main.job==2 and gun.pellet_count>1: damage+=" ×%d"%gun.pellet_count
		CampUI.words(readout,damage,Rect2(370,y,138,53),21,CampUI.HONEY,true)
	CampUI.words(readout,"含属性与伙伴加成，未计暴击和减伤",Rect2(0,466,510,41),20,CampUI.SOFT,true)
	refresh_toggles()

func refresh_toggles() -> void:
	for i in range(display_toggles.size()):
		var b:=display_toggles[i]
		b.text=["沙漏","星灵","背包"][i]+("  ·  图标" if game_ui.folds[i] else "  ·  展开")
		CampUI.style(b,not game_ui.folds[i],20,CampUI.SEA)

func toggle_display(i:int) -> void:
	game_ui.set_fold(i)
	refresh_toggles()

func manage_cards() -> void:
	_open_pet_shop()
	_tab(3)

func _build_pause_menu() -> void:
	pause_layer = CanvasLayer.new()
	pause_layer.name = "PauseMenuLayer"
	pause_layer.set_script(preload("res://bg_map/pause_controller.gd"))
	pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_layer.layer = 100
	add_child(pause_layer)
	pause_shade = ColorRect.new()
	pause_layer.add_child(pause_shade)
	pause_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_shade.color=Color("#0d0e23e8")
	pause_panel=_center_panel(550,858)
	pause_shade.add_child(dossier)
	dossier.position=Vector2(106,111)
	dossier.size=Vector2(548,858)
	arsenal=_center_panel(578,561)
	arsenal.position=Vector2(1266,111)
	arsenal.add_child(readout)
	var settings:=CampUI.panel(pause_shade,Rect2(1266,697,578,272))
	CampUI.words(settings,"" if Main.mobile_lite else "界面显示",Rect2(28,13,212,58),28,CampUI.SEA)
	var shake:=Button.new()
	shake.name="Shake"
	shake.position=Vector2(267,14)
	shake.size=Vector2(276,54)
	shake.text="震屏   ·   "+["关闭","轻微","标准","强烈"][Main.shake_level()]
	CampUI.style(shake,false,22,CampUI.SEA)
	shake.pressed.connect(func():
		Main.ranks.set_value("settings","shake32",(Main.shake_level()+1)%4)
		shake.text="震屏   ·   "+["关闭","轻微","标准","强烈"][Main.shake_level()]
		Main.save_profile())
	settings.add_child(shake)
	if Main.mobile_lite:
		var cap:=Button.new()
		cap.name="FrameCap"
		cap.position=Vector2(23,14)
		cap.size=Vector2(231,54)
		CampUI.style(cap,false,21,CampUI.HONEY)
		cap.text="帧率上限   %d"%Engine.max_fps
		cap.pressed.connect(func():
			Engine.max_fps=30 if Engine.max_fps==60 else 60
			Main.ranks.set_value("settings","battery34",Engine.max_fps==30)
			Main.save_profile()
			cap.text="帧率上限   %d"%Engine.max_fps)
		settings.add_child(cap)
	for i in range(3):
		var b:=Button.new()
		b.position=Vector2(26+178*i,85)
		b.size=Vector2(167,63)
		b.pressed.connect(toggle_display.bind(i))
		settings.add_child(b)
		display_toggles.append(b)
	pause_panel.visibility_changed.connect(func():
		arsenal.visible=pause_panel.visible
		dossier.visible=pause_panel.visible
		settings.visible=pause_panel.visible)
	var column:=VBoxContainer.new()
	column.alignment=BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation",19)
	pause_panel.add_child(column)
	var title:=Label.new()
	title.text="游戏暂停  ·  槽 %d"%Main.active_slot
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size",51)
	title.modulate=CampUI.HONEY
	column.add_child(title)
	_add_pause_button(column,"继续游戏     Esc",_resume_from_pause)
	_add_pause_button(column,"卡槽管理",manage_cards)
	_add_pause_button(column,"战备商店",_open_pet_shop)
	_add_pause_button(column,"宠物伙伴",show_pets)
	var auto_switch:=CheckButton.new()
	auto_switch.name="AutoPet"
	auto_switch.text="领取奖励后自动切换伙伴"
	auto_switch.add_theme_font_size_override("font_size",23)
	auto_switch.button_pressed=Main.auto_pet()
	auto_switch.position=Vector2(26,179)
	auto_switch.size=Vector2(526,57)
	settings.add_child(auto_switch)
	auto_switch.toggled.connect(func(enabled:bool):
		Main.ranks.set_value("settings","auto_pet",enabled)
		if Main.save_profile():
			pause_status.text="奖励伙伴将自动出战" if enabled else "已有伙伴时保留当前出战伙伴"
		else:
			Main.ranks.set_value("settings","auto_pet",not enabled)
			auto_switch.set_pressed_no_signal(not enabled)
			pause_status.text="未能保存设置"
	)
	_add_pause_button(column, "保存进度", _save_from_pause)
	_add_pause_button(column, "保存并返回主菜单", _return_to_menu_from_pause)
	pause_status = Label.new()
	pause_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_status.add_theme_font_size_override("font_size", 20)
	pause_status.custom_minimum_size.x = 460
	column.add_child(pause_status)
	_build_pet_shop()
	pause_layer.hide()

func _add_pause_button(parent: VBoxContainer, label_text: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = label_text
	button.custom_minimum_size = Vector2(440, 80)
	CampUI.style(button,pause_actions.is_empty(),27)
	pause_actions.append(button)
	button.pressed.connect(callback)
	parent.add_child(button)

func _open_pause_menu() -> void:
	arts.calm()
	if is_game_over:
		return
	set_focus_time(false)
	update_deck_label()
	pause_previous_state = get_tree().paused
	$scene_update.process_mode = Node.PROCESS_MODE_DISABLED
	pause_status.text = "当前在结算页，保存后可继续选择" if pause_previous_state else "战斗中保存，读档时从本波开头继续"
	if Main.testing(): pause_status.text="调试局  ·  进度不会保存"
	shop_panel.hide()
	pause_panel.show()
	pause_layer.show()
	pause_actions[0].grab_focus()
	get_tree().paused = true

func _resume_from_pause() -> void:
	game_ui.refresh_items()
	pause_layer.hide()
	$scene_update.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	get_tree().paused = pause_previous_state
	player.using_mouse = false

func _save_from_pause() -> bool:
	if Main.testing():
		pause_status.text="调试局不写入存档"
		return false
	Main.save_profile()
	var is_intermission: bool = bool($scene_update.visible)
	var save_round: int = maxi(1, int(game_ui.now_round_num) + (1 if is_intermission else 0))
	var ok: bool = Main.save_game(player, save_round, not is_intermission)
	pause_status.text = "已保存至第 %d 槽"%Main.active_slot if ok else "存档失败，请重试"
	return ok

func _return_to_menu_from_pause() -> void:
	if not Main.testing() and not _save_from_pause():
		return
	get_tree().paused = false
	get_tree().change_scene_to_file("res://ui/main_menu/main_menu.tscn")

func _build_pet_shop() -> void:
	shop_panel = _center_panel(1080, 1064)
	pause_shade.add_child(album)
	album.hide()
	shop_panel.visibility_changed.connect(func():
		album.visible=shop_panel.visible and deck_mode)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	shop_panel.add_child(column)
	var heading := Label.new()
	heading.text = "战备商店"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 40)
	heading.add_theme_color_override("font_color", Color("#83f9e7"))
	column.add_child(heading)
	shop_gold = Label.new()
	shop_gold.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shop_gold.add_theme_font_size_override("font_size", 25)
	column.add_child(shop_gold)
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(tabs)
	for i in range(4):
		var button := Button.new()
		button.text = ["属性饰品","道具背包","明牌选购","卡槽管理"][i]
		CampUI.style(button,false,23,CampUI.SEA)
		button.custom_minimum_size = Vector2(226,54)
		button.add_theme_font_size_override("font_size",24)
		button.pressed.connect(_tab.bind(i))
		tabs.add_child(button)
		if i==2:
			supplies = button
	aisle.follow_focus=true
	aisle.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	aisle.size_flags_vertical=Control.SIZE_EXPAND_FILL
	column.add_child(aisle)
	var listing:=VBoxContainer.new()
	listing.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	listing.size_flags_vertical=Control.SIZE_EXPAND_FILL
	listing.alignment=BoxContainer.ALIGNMENT_CENTER
	listing.add_theme_constant_override("separation",6)
	aisle.add_child(listing)
	for id in SHOP_ROWS:
		var data: Dictionary = Main.get_pet_config(id)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		row.custom_minimum_size = Vector2(0, 64)
		listing.add_child(row)
		row.draw.connect(func():
			var hot:bool=row.get_rect().has_point(row.get_parent().get_local_mouse_position())
			var stripe:=Color("#284368") if hot else (Color("#192b46") if row.get_index()%2==0 else Color("#15243b"))
			row.draw_rect(Rect2(Vector2.ZERO,row.size),stripe)
			row.draw_rect(Rect2(0,0,4,row.size.y),Color("#60e2d0") if hot else Color("#45537b")))
		row.mouse_entered.connect(row.queue_redraw)
		row.mouse_exited.connect(row.queue_redraw)
		var portrait:=TextureRect.new()
		portrait.texture=preload("res://ui/card_album.gd").icon(SHOP_ROWS.find(id))
		portrait.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
		portrait.custom_minimum_size=Vector2(54,54)
		portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.stretch_mode=TextureRect.STRETCH_SCALE
		portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		portrait.hide()
		row.add_child(portrait)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		var name_label := Label.new()
		name_label.text = str(data["name"])
		name_label.add_theme_font_size_override("font_size", 24)
		info.add_child(name_label)
		var detail := Label.new()
		detail.text = str(data["description"])
		detail.add_theme_font_size_override("font_size", 22)
		detail.add_theme_color_override("font_color", Color("#c8d9df"))
		detail.custom_minimum_size.x = 460
		detail.add_theme_font_size_override("font_size", 19)
		info.add_child(detail)
		var buy := Button.new()
		buy.custom_minimum_size = Vector2(210, 58)
		buy.add_theme_font_size_override("font_size", 26)
		buy.pressed.connect(_select_row.bind(id))
		row.add_child(buy)
		var remove:=Button.new()
		remove.text="卸下一张"
		remove.add_theme_font_size_override("font_size",23)
		remove.custom_minimum_size=Vector2(145,55)
		remove.pressed.connect(unequip_one.bind(SHOP_ROWS.find(id)))
		row.add_child(remove)
		shop_rows[id] = [buy,name_label,detail,remove,portrait]
	shop_status = Label.new()
	shop_status.text = "已购买的宠物可免费切换，同一时间仅一只伙伴生效。"
	shop_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shop_status.add_theme_font_size_override("font_size", 22)
	column.add_child(shop_status)
	expand_btn.custom_minimum_size = Vector2(0,52)
	expand_btn.add_theme_font_size_override("font_size",23)
	expand_btn.pressed.connect(expand_slots)
	column.add_child(expand_btn)
	var back := Button.new()
	back.text = "返回   Esc"
	CampUI.style(back,false,23,CampUI.SEA)
	back.custom_minimum_size = Vector2(0, 62)
	back.add_theme_font_size_override("font_size", 25)
	back.pressed.connect(_close_pet_shop)
	column.add_child(back)
	shop_panel.hide()

const SHOP_ROWS = ["cat","dog","mouse","rabbit","fox","time","step","echo","chart"]
const PETS = ["cat", "dog", "mouse", "rabbit", "fox"]
const ITEMS = [
	["赤晶吊坠", "基础伤害 +1", "basic_hurt", 1, 12],
	["橡木护符", "生命上限与当前生命 +3", "max_hp", 3, 10],
	["轻羽靴", "移速 +35", "speed", 35, 9],
	["学者胸章", "每次拾取经验 +1", "exp_get", 1, 14],
	["游侠专属 · 风眼", "射击间隔缩短 8%，最多 5 件", "haste", 1, 18],
	["剑士专属 · 月牙", "挥斩半径 +32，最多 5 件", "reach", 1, 18],
	["枪手专属 · 雷鸣", "连射间隔缩短 6%，最多 5 件", "rapid", 1, 18],
	["寻宝罗盘","本局宝箱出现率 +3%，最多 5 件","luck",3,16],
	["星尘透镜","星杖爆炸半径 +12，最多 5 件","nova",12,18],
	["巡雷师专属 · 引线","连锁距离 +26，最多 5 件","link",26,15],
	["仙专属 · 磨剑石","飞剑攻击间隔缩短 5%，最多 5 件","whet",5,15]
]
var pets_mode := false
var direct := false

var party:Control
func show_pets() -> void:
	_open_pet_shop(true)

func _open_pet_shop(pets: bool = false) -> void:
	if is_game_over:
		return
	direct = not pause_layer.visible
	if direct:
		_open_pause_menu()
	deck_mode = false
	goods_mode = false
	pets_mode = pets
	pause_panel.hide()
	if pets:
		if is_instance_valid(party): return
		shop_panel.hide()
		party=preload("res://ui/party.gd").new()
		party.arena=self
		pause_shade.add_child(party)
		return
	shop_panel.show()
	_refresh_pet_shop()
	focus_shop()

func _close_pet_shop() -> void:
	if is_instance_valid(party):
		party.hide()
		party.queue_free()
		party=null
	pets_mode=false
	update_deck_label()
	shop_panel.hide()
	pause_panel.show()
	if $scene_update.visible:
		$scene_update.load_player_attr()
		$scene_update.continue_btn.text = Main.next_caption(game_ui.now_round_num)
	if direct:
		_resume_from_pause()

func price(i: int) -> int:
	return int(ITEMS[i][4]) + 4 * int(Main.stock.get(i, 0)) + floori((game_ui.now_round_num - 1) / 2.0)

func _tab(id: int) -> void:
	if id==2:
		if not $scene_update.visible or is_instance_valid($scene_update.station):
			return
		_resume_from_pause()
		shop_panel.hide()
		$scene_update._show_reward()
		return
	deck_mode = id==3
	goods_mode = id==1
	_refresh_pet_shop()
	focus_shop()

func focus_shop() -> void:
	aisle.scroll_vertical=0
	for key in SHOP_ROWS:
		var b:Button=shop_rows[key][0]
		if b.is_visible_in_tree() and not b.disabled:
			b.grab_focus()
			return
	tabs.get_child(0 if goods_mode or deck_mode else 1).grab_focus()

func cost(n: int) -> int:
	return int(Main.GOODS[n][2]) + (Main.pack.size()-3)*12 if n==4 else int(Main.GOODS[n][2])

func expand_slots() -> void:
	if not deck_mode or Main.capacity>=5 or player.gold<Main.expand_price():
		return
	player.gold -= Main.expand_price()
	Main.capacity += 1
	_save_from_pause()
	_refresh_pet_shop()

func _refresh_pet_shop() -> void:
	album.visible=deck_mode and shop_panel.visible
	album.queue_redraw()
	expand_btn.visible = deck_mode
	expand_btn.disabled = Main.capacity>=5 or player.gold<Main.expand_price()
	expand_btn.text = "卡槽已达上限" if Main.capacity>=5 else Main.money("扩槽芯片   ·   %d 金币    /    增加 1 格") % Main.expand_price()
	tabs.get_child(3).disabled = deck_mode
	tabs.visible = not pets_mode
	supplies.disabled = not $scene_update.visible or is_instance_valid($scene_update.station)
	supplies.text = "结算时选卡" if not $scene_update.visible else "明牌选购"
	tabs.get_child(0).disabled = not goods_mode and not deck_mode
	tabs.get_child(1).disabled = goods_mode
	var active_tab:=3 if deck_mode else 1 if goods_mode else 0
	for i in range(4):
		var tab:Button=tabs.get_child(i)
		CampUI.style(tab,false,23,CampUI.SEA)
		if i==active_tab:
			tab.add_theme_color_override("font_disabled_color",CampUI.SEA)
			tab.get_theme_stylebox("disabled").border_color=CampUI.SEA
	shop_panel.get_child(0).get_child(0).text = ["战备商店  /  饰品","战备商店  /  随身补给","","星光卡册  /  配装"][active_tab]
	game_ui.gold.text=str(player.gold)+(" 灵石" if Main.job==5 else "")
	shop_gold.add_theme_color_override("font_color",CampUI.HONEY)
	shop_gold.text = Main.money("%s    /    第 %d 波    /    %d 金币") % [Main.JOBS[Main.job],game_ui.now_round_num,player.gold]
	var switch_now:=Main.auto_pet() or Main.selected_pet=="none"
	var pet_note:="首领奖励 · 招募或升级一次，选中后立即出战" if switch_now else "首领奖励 · 招募或升级一次，保留当前出战伙伴。可在 Esc 设置中开启自动切换。"
	shop_status.text = (pet_note if Main.pet_ticket else "击败首领可招募或升级伙伴。平时可免费切换，只有出战伙伴生效。") if pets_mode else Main.money("← → 切换分类    ·    同款每件加价 4 金币，每两波另加 1 金币。")
	if goods_mode:
		shop_status.text = "← → 切换分类    ·    快捷栏 %d / %d    ·    战斗中按数字键使用" % [Main.pack.size()-Main.pack.count(-1),Main.pack.size()]
	if deck_mode:
		shop_status.text = "已装备 %d / %d    ·    同名可叠加，优先高品质。功能卡合计最多 5 级" % [Main.deck.size(),Main.capacity]
	for n in range(9):
		var id: String = SHOP_ROWS[n]
		var row: Array = shop_rows[id]
		var btn: Button = row[0]
		row[4].visible=not pets_mode
		var glyph:int=n if deck_mode else ([1,7,3,5,4,6][mini(n,5)] if goods_mode else [0,1,3,4,6,8][mini(n,5)])
		if not goods_mode: row[4].texture=preload("res://ui/card_album.gd").icon(glyph)
		if not deck_mode and not pets_mode and n==4:
			row[4].texture=preload("res://ui/ink.gd").texture("bag" if goods_mode else ["bow","sword","pistol","staff","volt","jade"][Main.job])
		if goods_mode and n<6:
			row[4].texture=preload("res://ui/item_icon.gd").picture(n)
		row[1].add_theme_color_override("font_color",CampUI.TEXT)
		CampUI.style(btn,false,21,CampUI.SEA)
		CampUI.style(row[3],false,20)

		row[3].visible=deck_mode
		row[3].disabled=not Main.deck.has(n)
		btn.get_parent().visible = n<5 or (n==5 and not pets_mode) or deck_mode or (goods_mode and n<6)
		if not btn.get_parent().visible:
			continue
		if deck_mode:
			var owned:=Main.grades_for(n)
			var count:=Main.deck.count(n)
			var power:=Main.equipped_power(n)
			row[1].text=Main.TITLES[n]+"   已装备 %d / 持有 %d"%[count,owned.size()]
			if n<5:
				row[2].text="%s +%d"%[Main.money(Main.BONUSES[n]),power*Main.UNITS[n]]
			elif n==5:
				row[2].text="每秒消耗 %.1f%%    ·    最低 2.5%%"%Main.drain_rate()
			elif n==6:
				row[2].text="闪避冷却 -%.2f 秒，最低 1.2 秒"%(0.15*power)
			elif n==7:
				row[2].text="每波连击刷新次数 +%d，上限 6 次"%power
			else:
				row[2].text="宝箱出现率 +%d%%"%(2*power)
			btn.disabled=count>=owned.size() or Main.deck.size()>=Main.capacity
			btn.text="未获得" if owned.is_empty() else "已穿戴全部" if count>=owned.size() else "卡槽已满" if btn.disabled else "装备 "+Main.QUALITIES[owned[count]-1]
		elif goods_mode:
			row[1].text = Main.GOODS[n][0]+("    ×%d"%Main.pack.count(n) if n!=4 else "   %d / 5"%Main.pack.size())
			row[2].text = Main.GOODS[n][1]
			var full: bool = Main.pack.size()>=5 if n==4 else not Main.pack.has(-1)
			btn.disabled = full or player.gold<cost(n)
			if full: btn.text="已满级" if n==4 else "背包已满"
			else: quote_item(btn,cost(n))
		elif pets_mode:
			var cfg: Dictionary = Main.get_pet_config(id)
			var rank_now := Main.pet_level(id)
			row[1].text = cfg.name+("   最高品质 %d / 5" % rank_now if rank_now else "   ·   未招募")+("    出战中" if Main.selected_pet==id else "")
			row[2].text = cfg.description
			if Main.pet_ticket:
				btn.disabled = rank_now>=5
				btn.text = "已满级" if rank_now>=5 else "升至 Lv.%d" % (rank_now+1) if rank_now else ("招募并出战" if switch_now else "仅招募")
				if rank_now>0 and rank_now<5:
					row[2].text += "   →   "+Main.pet_stats(id,rank_now+1).description
			else:
				btn.disabled = Main.selected_pet==id or rank_now==0
				btn.text = "出战中" if Main.selected_pet==id else "更换" if rank_now else "未获得"
		else:
			var i: int = n if n < 4 else (7 if n==5 else ([4,5,6,8,9,10][Main.job]))
			var count: int = Main.stock.get(i,0)
			row[1].text = "%s    ×%d" % [ITEMS[i][0],count]
			row[2].text = Main.money(ITEMS[i][1])
			var capped: bool = i >= 4 and count >= 5
			btn.disabled = capped or player.gold < price(i)
			if i<4:
				var current:int=player[ITEMS[i][2]]
				row[2].text+="     ·     %d → %d"%[current,current+ITEMS[i][3]]
			if capped: btn.text="已满级"
			else: quote_item(btn,price(i))

func quote_item(btn:Button,fee:int) -> void:
	var after:int=player.gold-fee
	btn.disabled=after<0
	btn.text=Main.money("%d 金  ·  余 %d")%[fee,after] if after>=0 else Main.money("%d 金  ·  差 %d")%[fee,-after]
	CampUI.style(btn,after>=0,21,CampUI.SEA)

func unequip_one(id:int) -> void:
	if deck_mode and Main.equip_card(player,id,true):
		_refresh_pet_shop()
		_save_from_pause()

func _select_row(id: String) -> void:
	if deck_mode:
		if not Main.equip_card(player,SHOP_ROWS.find(id)):
			return
	elif goods_mode:
		var n: int = SHOP_ROWS.find(id)
		var fee: int = cost(n)
		if player.gold<fee:
			return
		if n==4:
			if Main.pack.size()>=5:
				return
			Main.pack.append(-1)
		else:
			var empty: int = Main.pack.find(-1)
			if empty<0:
				return
			Main.pack[empty] = n
		player.gold -= fee
	elif pets_mode:
		if not Main.equip(player,id):
			return
	else:
		var i: int = SHOP_ROWS.find(id)
		if i == 5:
			i=7
		elif i == 4:
			i = [4,5,6,8,9,10][Main.job]
		var count: int = int(Main.stock.get(i,0))
		if player.gold < price(i) or (i >= 4 and count >= 5):
			return
		player.gold -= price(i)
		Main.stock[i] = count + 1
		if i < 4:
			player[ITEMS[i][2]] += ITEMS[i][3]
			if i == 1:
				player.now_hp += 3
		player.now_weapons.refresh_weapon_level()
	SoundManager.play_sfx("pet_purchase", -8.0)
	if not pets_mode:
		_refresh_pet_shop()
		if not deck_mode:
			var title:String=shop_rows[id][1].text.split("    ")[0]
			shop_status.text=Main.money("已购  ·  %s     /     余额 %d 金     /     ← → 切换分类")%[title,player.gold]
	_save_from_pause()
	if pets_mode and not Main.pet_ticket:
		_close_pet_shop()

func _spawn_treasure_chest() -> void:
	if is_instance_valid(current_chest):
		current_chest.queue_free()
	current_chest=null
	var wave:int=game_ui.now_round_num
	if Main.star_wave==wave:
		return
	if Main.loot_wave==wave:
		if Main.loot_route.size()>=2:
			place_chest(wave)
		return
	Main.loot_wave=wave
	Main.loot_route=PackedVector2Array()
	Main.star_index=0
	var rng:=RandomNumberGenerator.new()
	rng.seed=Main.draw_seed+wave*1597
	if rng.randf()>=Main.chest_rate(wave):
		return
	var length:=rng.randi_range(1,3)
	Main.star_bonus=rng.randi_range(0,3)
	var choices:Array[Vector2i]=[]
	var floor_cells:Array[Vector2i]=tilemap.get_used_cells(0)
	for cell in floor_cells:
		var d:float=tilemap.to_global(tilemap.map_to_local(cell)).distance_to(player.global_position)
		if d>=440 and d<=840 and clear_tile(cell):
			choices.append(cell)
	if choices.is_empty():
		return
	choices.shuffle()
	for cell in choices:
		var route:Array[Vector2]=[]
		if plan_path(cell,[cell],route,length):
			Main.loot_wave=wave
			Main.star_index=0
			Main.loot_route=PackedVector2Array([tilemap.to_global(tilemap.map_to_local(cell))])
			Main.loot_route.append_array(PackedVector2Array(route))
			place_chest(wave)
			return

func place_chest(wave:int) -> void:
	var box:=preload("res://bg_map/treasure_chest.tscn").instantiate()
	box.kind=(wave-1)%3
	box.wave=wave
	for i in range(1,Main.loot_route.size()):
		box.path.append(Main.loot_route[i])
	box.position=to_local(Main.loot_route[0])
	if Main.chest_wave==wave:
		box.opened=true
		box.hero=player
		box.elapsed=1.0
		box.count=Main.star_index
		box.monitoring=false
	current_chest=box
	add_child(box)

func clear_tile(cell:Vector2i) -> bool:
	for d in [Vector2i.ZERO,Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
		if tilemap.get_cell_source_id(0,cell+d)<0 or tilemap.get_cell_source_id(2,cell+d)>=0:
			return false
	return true

func plan_path(cell:Vector2i,visited:Array,route:Array[Vector2],length:int) -> bool:
	if route.size()==length:
		return true
	var directions: Array[Vector2i]=[Vector2i.LEFT,Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN]
	directions.shuffle()
	for d in directions:
		var dest:=cell+d*6
		var blocked:=false
		for prev in visited:
			if dest.distance_to(prev)<6:
				blocked=true
				break
		for step in range(1,7):
			if not clear_tile(cell+d*step):
				blocked=true
				break
		if blocked:
			continue
		route.append(tilemap.to_global(tilemap.map_to_local(dest)))
		visited.append(dest)
		if plan_path(dest,visited,route,length):
			return true
		visited.pop_back()
		route.pop_back()
	return false
