extends CanvasLayer
const UI=preload("res://ui/sky.gd")
var arena
var hero
var shade:=ColorRect.new()
var status:Label
var info:Label
var flag:Label
var prompt:LineEdit
var paused_before:=false
var previous:Control
var god:Button
var history:Array[String]=[]
var cursor:=0
var lines:Array[String]=[]
var output:Label

func _ready() -> void:
	name="DevConsole"
	layer=155
	process_mode=Node.PROCESS_MODE_ALWAYS
	arena=get_parent()
	hero=arena.player
	flag=UI.words(self,"",Rect2(684,992,552,54),23,UI.HONEY,true)
	flag.add_theme_constant_override("outline_size",7)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color=Color("#090e21dc")
	shade.hide()
	sync_flag()
	if not Main.mobile_lite: build_console()

func build_console() -> void:
	if is_instance_valid(prompt): return
	prompt=LineEdit.new()
	advanced=UI.panel(shade,Rect2(316,377,1288,326),Color("#11132af8"),Color("#69dfce"))
	UI.words(advanced,"◆  V41 控制台       /       Enter 执行     ↑ ↓ 历史     ~ 关闭",Rect2(38,19,1200,48),24,UI.SEA)
	output=UI.words(advanced,"",Rect2(38,71,1200,148),23,UI.TEXT)
	advanced.add_child(prompt)
	prompt.position=Vector2(38,226)
	prompt.size=Vector2(1212,68)
	prompt.max_length=64
	prompt.placeholder_text="输入命令，输入 help 查看帮助"
	prompt.add_theme_font_size_override("font_size",26)
	prompt.text_submitted.connect(execute)
	panel=UI.panel(shade,Rect2(316,72,1288,936),Color("#191a35"),UI.SEA)
	panel.hide()
	UI.words(panel,"◆  V41 开发者选项",Rect2(50,22,650,70),42,UI.HONEY)
	button(panel,"关闭   ~ / Esc",982,28,252,close_panel)
	status=UI.words(panel,"",Rect2(54,96,1184,44),23,UI.SEA)
	info=UI.words(panel,"",Rect2(54,143,1190,46),24,UI.TEXT)
	var titles:=["无敌","生命回满","重置冷却","清除敌弹","下一波","首领战"]
	var commands:=["god","heal","cd","clear","next","boss"]
	for i in range(titles.size()):
		var b:=button(panel,titles[i],54+198*i,205,187,execute.bind(commands[i]))
		if i==0: god=b
		if i>=4: UI.style(b,false,24,UI.HONEY)
	quick=UI.panel(panel,Rect2(54,291,1180,453),Color("#11132a"),Color("#393e67"))
	for i in range(KEYS.size()):
		var x:=17+580*(i%2)
		var y:=21+87*int(i/2)
		UI.words(quick,["波次","地图","右键等级","刷怪数量","当前生命","子弹时间","生命上限","移动速度","附加伤害",Main.money("金币")][i],Rect2(x,y,117,63),23,UI.SOFT)
		var key:String=KEYS[i]
		button(quick,"−",x+119,y,61,adjust.bind(i,-1)).name="Minus"+key
		var field:=LineEdit.new()
		quick.add_child(field)
		field.position=Vector2(x+188,y)
		field.size=Vector2(160,63)
		field.alignment=HORIZONTAL_ALIGNMENT_CENTER
		field.add_theme_font_size_override("font_size",24)
		field.select_all_on_focus=true
		field.text_submitted.connect(submit_value.bind(i))
		field.text_changed.connect(mark_edit.bind(i))
		pickers.append(field)
		button(quick,"+",x+357,y,61,adjust.bind(i,1)).name="Plus"+key
		var apply:=button(quick,["前往","切换","设置","生成","设置","设置","设置","设置","设置","设置"][i],x+431,y,116,apply_pick.bind(i))
		apply.name="Apply"+key
		UI.style(apply,true,22,UI.SEA)
	feedback=UI.words(panel,"",Rect2(54,764,920,58),24,UI.HONEY)
	switcher=button(panel,"命令行",990,765,244,show_command)
	UI.words(panel,"输入数字后按 Enter 或点击确认。切换地图重开本波。调试局不保存。",Rect2(54,842,1190,56),23,UI.SOFT)
	log_line("输入 help 查看命令。修改数据后，本局将不再保存。")
	sync_flag()

const KEYS=["wave","map","skill","spawn","hp","energy","maxhp","speed","damage","gold"]
var panel:Panel
var quick:Panel
var advanced:Panel
var feedback:Label
var switcher:Button
var pickers:Array[LineEdit]=[]
var values:Array=[]
func reset_picks() -> void:
	values=[arena.game_ui.now_round_num,arena.zone+1,maxi(1,Main.skill_level()),5,hero.now_hp,roundi(Main.energy),hero.max_hp,hero.speed,hero.basic_hurt,hero.gold]
	for i in range(KEYS.size()): adjust(i,0)

func mark_edit(v:String,i:int) -> void:
	if i==1 and v.is_valid_int() and int(v) in range(1,9): feedback.text="目的地    "+Main.MAPS[int(v)-1]
	else: feedback.text="按 Enter 或点击右边的按钮确认修改"

func adjust(i:int,delta:int) -> void:
	var upper:int=[200 if Main.endless else Main.STORY_END,8,5,20,hero.max_hp,100,9999,3000,9999,999999][i]
	var lower:int=[1,1,1,1,1,0,1,10,0,0][i]
	var field:=pickers[i]
	var n:=int(values[i])
	if delta!=0 and field.text.is_valid_int() and field.text.length()<=6: n=int(field.text)
	n+=delta*int([1,1,1,1,1,5,1,25,1,100][i])
	if i==1: n=posmod(n-1,8)+1
	values[i]=clampi(n,lower,upper)
	field.text=str(values[i])
	field.tooltip_text="%d – %d"%[lower,upper]
	if i==1:
		field.tooltip_text+="  ·  "+Main.MAPS[values[i]-1]
		if delta!=0: feedback.text="目的地    "+Main.MAPS[values[i]-1]

func submit_value(_v:String,i:int) -> void:
	apply_pick(i)

func apply_pick(i:int) -> void:
	var v:=pickers[i].text.strip_edges()
	if not v.is_valid_int() or v.length()>6:
		feedback.text="请输入有效整数"
		return
	execute(KEYS[i]+" "+v)

func show_command() -> void:
	panel.hide()
	advanced.show()
	prompt.clear()
	prompt.grab_focus()

func button(root:Control,title:String,x:int,y:int,w:int,action:Callable) -> Button:
	var b:=Button.new()
	root.add_child(b)
	b.position=Vector2(x,y)
	b.size=Vector2(w,63)
	b.text=title
	UI.style(b,false,24,UI.SEA)
	b.pressed.connect(action)
	return b

func sync_flag() -> void:
	flag.visible=Main.testing()
	flag.text="◆ 调试局   ·   不保存"+("   ·   无敌" if Main.debug_god else "")
	if Main.testing():
		arena.pause_actions[4].disabled=true
		arena.pause_actions[4].text="调试局不保存"
		arena.pause_actions[5].text="结束调试并返回主菜单"

func _input(e:InputEvent) -> void:
	if not e is InputEventKey or not e.pressed: return
	if e.keycode in [KEY_QUOTELEFT,KEY_ASCIITILDE] or e.physical_keycode==KEY_QUOTELEFT or e.unicode in [96,126,65374]:
		get_viewport().set_input_as_handled()
		if e.echo: return
		if shade.visible: close_panel()
		elif not arena.is_game_over and not arena.travelling and not arena.get_node("scene_update").visible and (not get_tree().paused or (arena.pause_layer.visible and arena.pause_panel.visible and not arena.pause_previous_state)):
			build_console()
			paused_before=get_tree().paused
			previous=get_viewport().gui_get_focus_owner()
			get_tree().paused=true
			shade.show()
			refresh()
			show_command()
		return
	if not shade.visible: return
	if e.keycode in [KEY_ENTER,KEY_KP_ENTER]:
		var focus:=get_viewport().gui_get_focus_owner()
		if focus is LineEdit:
			get_viewport().set_input_as_handled()
			if not e.echo:
				if advanced.visible: execute(prompt.text)
				elif pickers.has(focus): apply_pick(pickers.find(focus))
			return
	if e.keycode==KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if not e.echo: close_panel()
	elif advanced.visible and e.keycode in [KEY_UP,KEY_DOWN]:
		get_viewport().set_input_as_handled()
		cursor=clampi(cursor+(-1 if e.keycode==KEY_UP else 1),0,history.size())
		prompt.text=history[cursor] if cursor<history.size() else ""
		prompt.caret_column=prompt.text.length()

func close_panel() -> void:
	shade.hide()
	prompt.clear()
	hero.using_mouse=false
	get_tree().paused=paused_before
	if paused_before:
		arena.update_deck_label()
		if Main.testing(): arena.pause_status.text="调试局  ·  进度不会保存"
		if is_instance_valid(previous) and previous.visible: previous.grab_focus()

func refresh() -> void:
	sync_flag()
	status.text="%s   /   %s   /   第 %d 波   /   %s   /   %d FPS"%["临时调试" if Main.testing() else "仅查看",Main.JOBS[Main.job],arena.game_ui.now_round_num,Main.MAPS[arena.zone],Engine.get_frames_per_second()]
	info.text="生命 %d / %d       子弹时间 %d%%       星灵 %d%%       右键 Lv.%d       场上敌人 %d"%[hero.now_hp,hero.max_hp,Main.energy,arena.expedition.power,Main.skill_level(),get_tree().get_nodes_in_group("enemy").size()]
	god.text="无敌    "+("开" if Main.debug_god else "关")
	UI.style(god,Main.debug_god,24,UI.SEA)

func log_line(msg:String) -> void:
	feedback.text=msg
	lines.append(msg)
	while lines.size()>3: lines.pop_front()
	output.text="\n".join(lines)

func execute(raw:String) -> void:
	if not shade.visible: return
	if raw.strip_edges()=="TZY":
		prompt.clear()
		advanced.hide()
		panel.show()
		reset_picks()
		refresh()
		feedback.text="点选快捷操作，或在下方直接输入数值。"
		god.grab_focus()
		return
	var cmd:=raw.strip_edges().to_lower()
	prompt.clear()
	if advanced.visible: prompt.grab_focus()
	if cmd.is_empty(): return
	history.append(cmd)
	if history.size()>32: history.pop_front()
	cursor=history.size()
	var args:=cmd.split(" ",false)
	var op:=args[0]
	var wave:int=arena.game_ui.now_round_num
	var cap:int=200 if Main.endless else Main.STORY_END
	var limits:={"energy":[0,100],"hp":[1,hero.max_hp],"wave":[1,cap],"spawn":[1,20],"skill":[1,5],"map":[1,8],"maxhp":[1,9999],"speed":[10,3000],"damage":[0,9999],"gold":[0,999999]}
	if op=="help":
		log_line("角色    god    heal    hp 数值    energy 0–100    cd    skill 1–5    spark")
		log_line("战场    wave 1–%d    restart    next    boss    spawn 1–20    clear    map 1–8"%cap)
		log_line("数值    maxhp 1–9999    speed 10–3000    damage 0–9999    gold 0–999999")
		return
	if op=="map" and args.size()==1:
		args.append(str((arena.zone+1)%8+1))
	var n:=0
	if limits.has(op):
		var bounds:Array=limits[op]
		if args.size()!=2 or args[1].length()>6 or not args[1].is_valid_int() or int(args[1])<bounds[0] or int(args[1])>bounds[1]:
			log_line("参数范围    %s  %d – %d"%[op,bounds[0],bounds[1]])
			return
		n=int(args[1])
	elif args.size()!=1 or op not in ["god","heal","cd","spark","restart","next","boss","clear"]:
		log_line("未识别命令，请输入 help")
		return
	if op in ["restart","next","boss","wave","map"]:
		var target:int={"restart":wave,"next":wave+1,"boss":(int(wave/5)+1)*5,"wave":n,"map":wave}[op]
		if target>cap:
			log_line("本模式调试上限为第 %d 波"%cap)
			return
		Main.begin_test()
		if op=="map": Main.debug_zone=n-1
		jump(target)
	elif op=="spawn" and get_tree().get_nodes_in_group("enemy").size()+n>100:
		log_line("调试刷怪上限为场上 100 只")
		return
	else:
		Main.begin_test()
		match op:
			"god": Main.debug_god=not Main.debug_god
			"heal": hero.now_hp=hero.max_hp
			"hp": hero.now_hp=n
			"maxhp":
				hero.max_hp=n
				hero.now_hp=mini(hero.now_hp,n)
			"speed": hero.speed=n
			"damage": hero.basic_hurt=n
			"gold": hero.gold=n
			"energy": Main.energy=float(n)
			"cd":
				hero.arc_cd=0.0
				hero.dash_cooldown=0.0
				hero.resets_used=0
			"spark":
				arena.expedition.power=100.0
				Main.relics["spark"]=100
			"skill":
				Main.debug_skill=true
				Main.relics["mastery"]=n-1
				hero.arc_cd=0.0
			"spawn":
				for i in range(n): arena.now_enemies.spawn_enemy()
			"clear": get_tree().call_group("hostile_shots","queue_free")
	var names:Dictionary={"gold":Main.money("金币已设为 %d")%n,"maxhp":"生命上限已设为 %d"%n,"damage":"附加伤害已设为 %d"%n,"speed":"移动速度已设为 %d"%n,"god":"无敌已开启" if Main.debug_god else "无敌已关闭","heal":"生命已回满","cd":"技能与闪避冷却已重置","skill":"右键技能已设为 %d 级"%n,"spark":"星灵已充能","spawn":"已生成 %d 只怪物"%n,"clear":"敌弹已清除","energy":"子弹时间已设为 %d%%"%n,"hp":"生命已设为 %d 点"%n}
	log_line(names.get(op,"已进入%s  ·  第 %d 波"%[Main.MAPS[arena.zone],arena.game_ui.now_round_num]))
	if advanced.visible or op in ["map","wave","restart","next","boss","maxhp"]: reset_picks()
	elif op in ["heal","hp","energy","skill","damage","speed","gold","spawn"]:
		var idx:=KEYS.find("hp" if op=="heal" else op)
		values[idx]=hero.now_hp if op=="heal" else n
		adjust(idx,0)
	refresh()

func jump(wave:int) -> void:
	arena.set_focus_time(false)
	arena.expedition.end()
	arena.game_ui.stop_round()
	arena.now_enemies.delete_enemies()
	get_tree().call_group("hostile_shots","queue_free")
	for child in arena.get_children():
		if child.scene_file_path=="res://bullet/bullet.tscn": child.queue_free()
	Main.last_reward_round=wave-1
	Main.reward_due=0
	Main.pet_ticket=false
	Main.loot_wave=0
	Main.star_wave=0
	Main.chest_wave=0
	hero.position=Vector2(1184,922)
	hero.velocity=Vector2.ZERO
	hero.dash_requested=false
	arena.game_ui.restore_round(wave)
	arena.start_current_round()
