extends Control

const HEROES = ["橘猫", "田园犬"]
const MODES = ["easy","normal","hard"]
const CREAM = Color("#fff2cf")
const GOLD = Color("#ffcc64")
const INK = Color("#19182e")
var page: int = 0
var hero: int = 0
var job: int = 0
var endless:=false
var mode: int = 1
var board := Control.new()
var buttons: Array[Button] = []
var busy: bool = false

func _ready() -> void:
	Main.end_test()
	SoundManager.play_default_bgm(-10.5)
	hero = 1 if Main.selected_character == "player2" else 0
	job = Main.job
	mode = maxi(0,MODES.find(Main.selected_difficulty))
	texture_filter=TEXTURE_FILTER_NEAREST
	spirit=clampi(int(Main.ranks.get_value("menu24","spirit",Main.spirit_id())),0,2)
	endless=bool(Main.ranks.get_value("menu24","endless",false))
	hero=clampi(int(Main.ranks.get_value("menu24","hero",hero)),0,1)
	job=clampi(int(Main.ranks.get_value("menu24","job",job)),0,Main.JOBS.size()-1)
	mode=clampi(int(Main.ranks.get_value("menu24","mode",mode)),0,2)
	add_child(board)
	board.size = Vector2(1920,1080)
	_screen(0)

const CampUI=preload("res://ui/sky.gd")
var prep_labels:Dictionary={}
var setup_art:TextureRect
var setup_gear:Node2D
var job_badges:Dictionary={}
var story_box:Panel
var story_icon:TextureRect
var story_top:Label
var story_bottom:Label
const XIAN_ART=preload("res://art/xian.png")
const CAMP=preload("res://art/camp.png")
const LEVELS=["简单","普通","困难"]
func _draw() -> void:
	if page!=11 and (page!=7 or job!=5): draw_texture_rect(CAMP,Rect2(0,0,1920,1080),false)
	if page==7 and job==5: draw_texture_rect(XIAN_ART,Rect2(0,0,1920,1080),false)
	if page!=0: draw_rect(Rect2(0,0,1920,1080),Color("#11132cc9"))

func _text(t: String, x: int, y: int, font: int, tint: Color = CREAM) -> Label:
	var l := Label.new()
	l.position = Vector2(x,y)
	l.text = t
	l.add_theme_font_size_override("font_size",font)
	l.add_theme_color_override("font_color",tint)
	l.add_theme_color_override("font_outline_color",INK)
	l.add_theme_constant_override("outline_size",5)
	board.add_child(l)
	return l

func _button(t: String, y: int, action: Callable, picked: bool = false, x: int = 150, w: int = 540, style_now:bool=true) -> Button:
	var b := Button.new()
	b.position = Vector2(x,y)
	b.size = Vector2(w,82)
	b.text = t
	if style_now: CampUI.style(b,picked,31)
	b.pressed.connect(action)
	board.add_child(b)
	buttons.append(b)
	return b

func _portrait(id: int, x: int, y: int, side: int) -> void:
	var look: int = job if page!=0 or id==hero else (job+1)%Main.JOBS.size()
	var art := TextureRect.new()
	art.texture = preload("res://player/critters.gd").sprite("cat" if id==0 else "dog",0,false,look)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.position = Vector2(x,y)
	art.size = Vector2(side,side)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_child(art)
	var gear := preload("res://player/idle.gd").new()
	gear.role = look
	gear.animal=id
	gear.position = art.size*0.5
	gear.scale = Vector2.ONE*(side/28.0)
	art.add_child(gear)
	if page==7:
		setup_art=art
		setup_gear=gear
		return
	art.pivot_offset = Vector2(side*0.5,side*0.88)
	var tw := art.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(art,"position:y",y-4,1.0+id*0.2)
	tw.parallel().tween_property(art,"scale",Vector2(0.989,1.026),1.0+id*0.2)
	tw.tween_property(art,"position:y",y,1.0+id*0.2)
	tw.parallel().tween_property(art,"scale",Vector2.ONE,1.0+id*0.2)

func _screen(id: int) -> void:
	if page==11 and id!=11: SoundManager.play_default_bgm(-10.5)
	prep_labels.clear()
	setup_art=null
	setup_gear=null
	story_box=null
	page = id
	for n in board.get_children():
		board.remove_child(n)
		n.queue_free()
	buttons.clear()
	queue_redraw()
	if page==11:
		SoundManager.play_bgm("res://audio/bgm/xian.mp3",-13)
		moon_hall()
		return
	if page==10:
		bulletin()
		return
	if page==0:
		home()
		return
	if page in [1,2,3,7,9]:
		prepare()
		return
	if page in [6,8]:
		saves()
		return
	_portrait(hero,1150,350,480)
	_text("职业进阶" if page==4 else "操作说明",145,125,78,GOLD)
	match page:
		4:
			_text("可用点数  %d    ·    每项最多 5 级，下一局生效" % Main.points(),150,262,28)
			for i in range(Main.JOBS.size()):
				_button(Main.JOBS[i],340,_pick.bind(i),job==i,150+i*161,147)
			var values := Main.build(job)
			var options := ["力量   伤害 +1","活力   生命 +2",["轻步   移速 +25","剑势   范围 +18","速射   间隔 −5%","星爆   半径 +10","传导   跳跃距离 +18","吐纳   每秒剑意 +1"][job],"自然恢复   每级 +1 / 10秒","寻宝   宝箱率 +2%"]
			for i in range(5):
				_text("%s     %d / 5" % [options[i],values[i]],150,446+82*i,26)
				_button("−",427+82*i,_adjust.bind(i,-1),false,652,88).disabled = values[i]<=0
				_button("+",427+82*i,_adjust.bind(i,1),false,765,88).disabled = values[i]>=5 or Main.points()==0
			_text(Main.RANKS[job][Main.rank_for(job)]+"   ·   投入 5 / 10 点晋阶，减点可退回",150,840,24,GOLD)
		5:
			for i in range(8):
				_text(["W A S D   或按住鼠标中键移动","数字 1–5 使用道具，背包可扩容。","ESC   暂停、商店、伙伴和存档","每 5 波击败首领，招募或升级伙伴。","同品质三卡可合成，塔罗靠成就解锁。","空格闪避清弹，三连击刷新有次数上限。","通关第 3 波解锁小地图，按 M 收起或展开。","左键子弹时间，首领战胜利解锁职业右键。"][i],150,278+i*71,28)
			_text("F 小院支援。R / Shift + R 星灵技。仙按 E 开剑阵。",150,837,24,GOLD)
	_button("←   返回",906,_back,false,150,245)
	buttons[0].grab_focus()

func _pick(i: int) -> void:
	match page:
		1: hero = i
		2,4: job = i
		3: mode = i
	_screen(page)
	buttons[i].grab_focus()

func _adjust(branch: int, change: int) -> void:
	if Main.spend(job,branch,change):
		_screen(4)
		buttons[job].grab_focus()

func _back() -> void:
	_screen(7 if page==6 else 0)

func _unhandled_input(event: InputEvent) -> void:
	if not busy and event.is_action_pressed("ui_cancel") and page != 0:
		_back()
		get_viewport().set_input_as_handled()

var overwrite:=0
var browsing:=false
func _check_save() -> void:
	overwrite=0
	_screen(6)

func choose_slot(n:int) -> void:
	if page==8:
		Main.active_slot=n
		_resume(browsing)
	elif Main.has_saved_game(endless,n) and overwrite!=n:
		overwrite=n
		_screen(6)
		buttons[n-1].grab_focus()
	else:
		Main.active_slot=n
		_start()

func browse(inf:bool) -> void:
	browsing=inf
	_screen(8)

func _start() -> void:
	if busy:
		return
	busy = true
	for k in ["hero","job","mode","endless","spirit"]:
		Main.ranks.set_value("menu24",k,get(k))
	Main.save_profile()
	Main.selected_character = "player%d" % (hero+1)
	Main.selected_difficulty = MODES[mode]
	Main.job = job
	Main.endless=endless
	Main.reset_run()
	Main.relics["spirit"]=spirit
	Main.relics["trials"]=mask
	depart(false)

func _resume(infinite:bool) -> void:
	Main.endless=infinite
	if not busy and Main.load_saved_game():
		busy = true
		depart(true)
	else:
		_screen(0)

func _quit() -> void:
	busy = true
	SoundManager.shutdown_audio()
	await get_tree().create_timer(0.15).timeout
	get_tree().quit()

func open_book() -> void:
	if has_node("Book"):
		return
	var book:=preload("res://ui/tarot.gd").new()
	book.name="Book"
	board.hide()
	add_child(book)
	book.tree_exited.connect(func():
		if is_inside_tree():
			board.show()
			if page==7: _screen(7)
		if is_inside_tree() and not buttons.is_empty():
			buttons[0].grab_focus())

func open_grove() -> void:
	if has_node("Grove"): return
	var grove:=preload("res://ui/grove.gd").new()
	grove.name="Grove"
	add_child(grove)
	grove.tree_exited.connect(func():
		if is_inside_tree() and not buttons.is_empty(): buttons[0].grab_focus())

var spirit:=0
var mask:=0
func home() -> void:
	board.add_child(preload("res://ui/main_menu/camp.gd").new())
	CampUI.panel(board,Rect2(96,82,703,924),Color("#15162eea"),Color("#837099"))
	CampUI.words(board,"◆    西 大 陆    /    天 外 来 客    ◆",Rect2(100,125,695,51),27,CampUI.SEA,true)
	var logo:=CampUI.words(board,"喵汪守界录",Rect2(100,170,695,144),103,GOLD,true)
	logo.add_theme_constant_override("outline_size",10)
	logo.add_theme_color_override("font_outline_color",Color("#793d53"))
	logo.add_theme_constant_override("shadow_offset_y",8)
	logo.add_theme_color_override("font_shadow_color",Color("#9a5147"))
	_button("开始冒险     →",357,_screen.bind(7),true,155,584)
	var saved:=Main.first_slot(true)>0 or Main.first_slot(false)>0
	browsing=endless if Main.first_slot(endless)>0 else not endless
	var resume:=_button("继续冒险" if saved else "继续冒险    ·    暂无存档",459,_screen.bind(8),false,155,584)
	resume.disabled=not saved
	for i in range(4):
		var b:=_button("     "+["职业进阶","塔罗星册","星光小院","操作说明"][i],589+101*floori(i/2.0),[_screen.bind(4),open_book,open_grove,_screen.bind(5)][i],false,155+i%2*301,283)
		var icon:Texture2D=[preload("res://ui/ink.gd").texture("sword"),preload("res://ui/tarot.gd").icon(3),preload("res://ui/grove.gd").sprite(0,0),preload("res://ui/ink.gd").texture("map")][i]
		CampUI.icon(b,icon,Rect2(28,14,52,52))
	var quit:=_button("退出游戏",841,_quit,false,545,194)
	CampUI.style(quit,false,25)
	CampUI.words(board,"最高波次    %02d\n可用进阶点    %d"%[Main.stat("wave"),Main.points()],Rect2(164,824,350,104),26,CampUI.SOFT)
	dispatch()
	_portrait(0,1006,536,367)
	_portrait(1,1432,585,334)
	var saga:=_button("仙传    ·    断剑归舟    →",947,_screen.bind(11),false,908,436)
	CampUI.style(saga,false,28,CampUI.SEA)
	var unread:=int(Main.ranks.get_value("news","seen",0))<NEWS[0][0]
	var news:=_button(("新  ·  " if unread else "")+"更新公告   V%d"%NEWS[0][0],947,open_news.bind(0),unread,1378,410)
	CampUI.style(news,unread,28,CampUI.HONEY)
	buttons[0].grab_focus()

func start_xian() -> void:
	job=5
	endless=false
	_screen(7)
	buttons[4+job].grab_focus()

func setting(key:String,value:int,focus_index:int) -> void:
	var previous:=int(get(key))
	if key=="endless": endless=value==1
	elif key=="mask": mask^=1<<value
	else: set(key,value)
	buttons[focus_index].grab_focus()
	if key=="mask":
		var active:=bool(mask&(1<<value))
		buttons[focus_index].text=("✓  " if active else "")+Main.TRIALS[value]
		CampUI.style(buttons[focus_index],active,26,Color("#ffa790"))
	elif previous!=value:
		for j in [previous,value]:
			var b:=buttons[focus_index-value+int(j)]
			if key=="spirit": CampUI.style(b,j==value,26,Color(Main.STINT[j]))
			else: CampUI.style(b,j==value,27,CampUI.SEA)
	else: return
	if key=="job" or key=="hero":
		setup_art.texture=preload("res://player/critters.gd").sprite("cat" if hero==0 else "dog",0,false,job)
		setup_gear.set("role",job)
		setup_gear.set("animal",hero)
		setup_gear.queue_redraw()
	if key=="job":
		job_story()
		if previous==5 or job==5: queue_redraw()
	refresh_choices(key)

func choices(key:String,values:Array,sel:int,x:int,y:int,width:int) -> void:
	for i in range(values.size()):
		var b:=_button(values[i],y,setting.bind(key,i,buttons.size()),sel==i,x+i*(width+14),width,false)
		b.size.y=70
		CampUI.style(b,sel==i,27,CampUI.SEA)
func section(t:String,x:int,y:int) -> void:
	CampUI.words(board,t,Rect2(x,y,610,42),25,GOLD)
const JOB_STORIES = [
	["夜巡的箭囊里常备一盏小灯，隔河也能递个信。","星弓优先分散瞄准。拉开距离，给自己留条退路。"],
	["守桥时常拿剑鞘挑灯，另一只手好扶人下车。","沿敌群边缘挥剑，一次就能扫到一片。"],
	["守夜前总留几发曳光弹。河上起雾，船就靠它认路。","冲锋枪压住近身敌人，狙击枪能打穿前排。"],
	["渡口停电那晚，船夫跟着水面上的星火靠了岸。","前两击点亮星杖。第三击范围更大，主目标受 175% 伤害。"],
	["旧码头荒了三年，那排灯每个月还要试亮一次。","雷针最多连锁三敌。施放雷霆回路可重置闪避。"],
	["顺风号晚了七天。你每天收工都要去渡口看一眼。","第三剑点灯，完美闪避点满。剑意满了就能开阵。"]
]
const BADGES = [
	["...###.....",".....##..##","......####.","......###..",".....##.#..","....##..#..","...##...#..","..##...##..",".##....#...","##....##...",".....##...."],
	["........###",".......####","......####.",".....####..","....####...","...####....",".#.###.....",".####......","..####.....",".##..#.....","##........."],
	["...........","..#.....#..",".##########","###########","#########..","..##..#....",".###.##....",".###.......","###........","###........","..........."],
	[".....#.....","....###....","....###....","...#####...",".#########.","###########","..#######..","...#####...","....###....","....###....",".....#....."],
	["......###..",".....###...","....###....","...###.....","..########.","..#######..",".....###...","....###....","...###.....","..##.......",".#........."],
	[".....#.....","....###....","..#..#..#..",".##..#..##.",".##..#..##.",".##..#..##.","..#.###.#..","..###.###..","...#.#.#...",".....#.....",".....#....."]
]
func job_story() -> void:
	var tint:Color=[Color("#85edbf"),Color("#ffab90"),Color("#ffd277"),Color("#c9afff"),Color("#72ebff"),Color("#79ffe2")][job]
	if not job_badges.has(job):
		var img:=Image.create(11,11,false,Image.FORMAT_RGBA8)
		for y in range(11):
			for x in range(11):
				if BADGES[job][y][x]=="#":
					img.set_pixel(x,y,tint.lightened(0.38) if y<4 else tint)
		job_badges[job]=ImageTexture.create_from_image(img)
	if not is_instance_valid(story_box):
		story_box=CampUI.panel(board,Rect2(989,391,810,102),Color("#262546"),tint)
		story_box.name="JobStory"
		story_box.get_theme_stylebox("panel").set_corner_radius_all(0)
		story_icon=CampUI.icon(story_box,job_badges[job],Rect2(20,18,66,66))
		story_top=CampUI.words(story_box,"",Rect2(105,8,694,42),24,tint)
		story_bottom=CampUI.words(story_box,"",Rect2(105,49,694,43),24,CREAM)
	var edge:=story_box.get_theme_stylebox("panel") as StyleBoxFlat
	edge.border_color=tint
	story_icon.texture=job_badges[job]
	story_top.text=JOB_STORIES[job][0]
	story_top.modulate=tint
	story_bottom.text=JOB_STORIES[job][1]

func refresh_choices(key:String) -> void:
	if key in ['job']:
		prep_labels[0].text="仙   /   断剑归舟" if job==5 else "出发准备"
	if key in ['job','endless']:
		prep_labels[1].text="直接进入战斗，每五波选择路线。" if endless else "仙传《断剑归舟》   ·   三次择宝 / 双结局   ·   20 波" if job==5 else "序幕《第三声钟》  →  第一章《天外来客》  ·  20 波"
	if key in ['mode']:
		prep_labels[2].text=["生命 +4，敌人较慢，受伤保护 0.95 秒。","标准生命与刷怪速度，受伤保护 0.65 秒。","敌人更多，初始伤害 2，受伤保护 0.45 秒。"][mode]
	if key in ['hero', 'job']:
		prep_labels[3].text=HEROES[hero]+"    /    "+Main.RANKS[job][Main.rank_for(job)]
	if key in ['job']:
		prep_labels[4].text=["星弓   ·   精准单体","长剑   ·   扇形剑气","手枪   ·   连续射击","星杖   ·   范围星爆","雷针   ·   三段连锁","照夜   ·   飞剑穿阵"][job]
	if key in ['job']:
		prep_labels[5].text=["0.79","0.52","0.156","0.84","0.66","0.62"][job]+" 秒 / 击     基础伤害 "+["6.00","3.80","1.04","4.80","4.10","3.70"][job]
	if key in ['job', 'mode']:
		var summary:=preload("res://ui/tarot.gd").totals(Main.equipped_tarot())
		prep_labels[6].text="生命 %d   移速 %d   首领解锁 · %s"%[int([9,15,10,10,11,10][job])+(4 if mode==0 else 0)+2*int(Main.build(job)[1])+int(summary[1]),int([515,505,485,475,490,510][job])+(25*int(Main.build(job)[2]) if job==0 else 0)+int(summary[2]),Main.ACTIVE_NAMES[job]]
	if key in ['spirit']:
		prep_labels[7].text="R   "+Main.CAST[spirit]+"       Shift + R   "+Main.ALT[spirit]
	if key in ['mask', 'mode', 'endless']:
		prep_labels[8].text="战绩倍率  ×%.2f       当前组合纪录  %d"%[1+0.25*Main.stars(mask),Main.stat(Main.best_key(endless,MODES[mode],mask))]
	if key in ['endless', 'mode', 'job', 'spirit']:
		prep_labels[9].text=("无限" if endless else "剧情")+"    /    "+LEVELS[mode]+"    /    "+Main.JOBS[job]+"    /    "+Main.SPIRITS[spirit]

func prepare() -> void:
	prep_labels[0]=CampUI.words(board,"仙   /   断剑归舟" if job==5 else "出发准备",Rect2(85,30,500,106),64,CREAM)
	CampUI.words(board,"演武场可以随时换装试招" if Main.mobile_lite else "方向键移动    Enter 确认    Esc 返回",Rect2(911,59,598,52),25,CampUI.SOFT,true)
	var preview:=Button.new()
	preview.position=Vector2(1523,42)
	preview.size=Vector2(310,84)
	preview.name="Practice"
	preview.text="演武场    →"
	CampUI.style(preview,false,30,CampUI.SEA)
	preview.pressed.connect(practice)
	board.add_child(preview)
	CampUI.panel(board,Rect2(82,154,849,786))
	CampUI.panel(board,Rect2(955,154,878,786))
	section("冒险模式",124,184)
	choices("endless",["剧情  ·  二十波","无限  ·  无尽远征"],int(endless),124,235,375)
	prep_labels[1]=CampUI.words(board,"直接进入战斗，每五波选择路线。" if endless else "仙传《断剑归舟》   ·   三次择宝 / 双结局   ·   20 波" if job==5 else "序幕《第三声钟》  →  第一章《天外来客》  ·  20 波",Rect2(124,308,770,53),24,CampUI.SOFT)
	section("外观    /    不影响战斗属性",124,374)
	choices("hero",HEROES,hero,124,418,375)
	section("职业",124,514)
	choices("job",Main.JOBS,job,124,558,116)
	section("难度",124,661)
	choices("mode",LEVELS,mode,124,708,245)
	prep_labels[2]=CampUI.words(board,["生命 +4，敌人较慢，受伤保护 0.95 秒。","标准生命与刷怪速度，受伤保护 0.65 秒。","敌人更多，初始伤害 2，受伤保护 0.45 秒。"][mode],Rect2(124,788,775,62),24,CampUI.SOFT)
	var equipped:=Main.equipped_tarot()
	var cards:=preload("res://ui/tarot.gd")
	var summary:=cards.totals(equipped)
	var strip:=Button.new()
	strip.position=Vector2(122,853)
	strip.size=Vector2(770,72)
	board.add_child(strip)
	CampUI.style(strip,false,22)
	strip.pressed.connect(open_book)
	CampUI.words(strip,"塔罗星册   %d / 3"%equipped.size(),Rect2(21,0,207,70),23,CampUI.SEA)
	for i in range(3):
		CampUI.icon(strip,cards.icon(equipped[i] if i<equipped.size() else 23),Rect2(236+57*i,4,43,63))
	var active:=cards.active_pair(equipped)
	CampUI.words(strip,"调整装备   →" if active.is_empty() else active[2]+"   ·   共鸣   →",Rect2(425,0,338,70),23,GOLD,true)
	_portrait(hero,997,161,220)
	prep_labels[3]=CampUI.words(board,HEROES[hero]+"    /    "+Main.RANKS[job][Main.rank_for(job)],Rect2(1268,167,541,68),40,GOLD)
	prep_labels[4]=CampUI.words(board,["星弓   ·   精准单体","长剑   ·   扇形剑气","手枪   ·   连续射击","星杖   ·   范围星爆","雷针   ·   三段连锁","照夜   ·   飞剑穿阵"][job],Rect2(1270,234,520,42),27)
	prep_labels[5]=CampUI.words(board,["0.79","0.52","0.156","0.84","0.66","0.62"][job]+" 秒 / 击     基础伤害 "+["6.00","3.80","1.04","4.80","4.10","3.70"][job],Rect2(1270,283,536,39),24,CampUI.SOFT)
	prep_labels[6]=CampUI.words(board,"生命 %d   移速 %d   首领解锁 · %s"%[int([9,15,10,10,11,10][job])+(4 if mode==0 else 0)+2*int(Main.build(job)[1])+int(summary[1]),int([515,505,485,475,490,510][job])+(25*int(Main.build(job)[2]) if job==0 else 0)+int(summary[2]),Main.ACTIVE_NAMES[job]],Rect2(1270,331,530,40),23,CampUI.SEA)
	job_story()
	section("同行星灵",995,501)
	for i in range(3):
		var b:=_button("      "+Main.SPIRITS[i],548,setting.bind("spirit",i,buttons.size()),spirit==i,995+i*270,255)
		CampUI.style(b,spirit==i,26,Color(Main.STINT[i]))
		b.tooltip_text=["闪电团  ·  连锁最多 4 个目标，集中雷击基础伤害 24","雪绒鸟  ·  冰羽清弹 3.2 秒，霜冻新星冻结周围敌人","烤栗熊  ·  哨塔守卫 4 秒，落火沿瞄准方向连爆三次"][i]+"（初始）"
		var tx:=AtlasTexture.new()
		tx.atlas=preload("res://art/spirits.png")
		tx.region=Rect2(0,48*i,48,48)
		CampUI.icon(b,tx,Rect2(18,7,66,66))
	prep_labels[7]=CampUI.words(board,"R   "+Main.CAST[spirit]+"       Shift + R   "+Main.ALT[spirit],Rect2(995,629,802,48),25,CampUI.SOFT)
	section("附加挑战    /    可多选，每项战绩 +25%",995,680)
	for i in range(3):
		var on:=bool(mask&(1<<i))
		var b:=_button(("✓  " if on else "")+Main.TRIALS[i],728,setting.bind("mask",i,buttons.size()),on,995+i*270,255)
		b.size.y=67
		CampUI.style(b,on,26,Color("#ffa790"))
		b.tooltip_text="第 5、10、20 波升级星灵闪避拖尾"
		var best:=Main.stat("trial22_"+str(i))
		CampUI.words(board,["敌人加速 20%","躲避坠星","每波额外精英"][i]+"\n最高 %d 波"%best,Rect2(995+i*270,799,255,78),22,CampUI.SOFT,true)
	prep_labels[8]=CampUI.words(board,"战绩倍率  ×%.2f       当前组合纪录  %d"%[1+0.25*Main.stars(mask),Main.stat(Main.best_key(endless,MODES[mode],mask))],Rect2(998,878,806,44),25,CampUI.SEA)
	_button("←   返回",966,_back,false,83,239)
	prep_labels[9]=CampUI.words(board,("无限" if endless else "剧情")+"    /    "+LEVELS[mode]+"    /    "+Main.JOBS[job]+"    /    "+Main.SPIRITS[spirit],Rect2(384,969,884,72),29,CREAM,true)
	_button("确认出发     →",966,_check_save,true,1343,490)
	buttons[0].grab_focus()

func save_info(infinite:bool,n:int=0) -> Dictionary:
	if n==0: n=Main.first_slot(infinite)
	if n==0 or not Main.has_saved_game(infinite,n): return {}
	var file:=ConfigFile.new()
	if file.load(Main.run_file(infinite,n))!=OK: return {}
	return file.get_value("run","data",{})

func saves() -> void:
	var fresh:=page==6
	var inf:=endless if fresh else browsing
	CampUI.words(board,("开始冒险" if fresh else "继续冒险")+"    /    "+("无限远征" if inf else "剧情模式"),Rect2(160,80,1600,99),62,GOLD,true)
	CampUI.words(board,("开启新局会替换第 %d 槽，其他进度不变。"%overwrite if overwrite else "选择本局使用的存档位") if fresh else "选择要返回的战场",Rect2(150,185,1620,68),30,CREAM,true)
	for i in range(3):
		var n:=i+1
		var data:=save_info(inf,n)
		var x:=120+570*i
		CampUI.panel(board,Rect2(x,287,540,500))
		CampUI.words(board,"存档  0%d"%n,Rect2(x,319,540,62),38,CampUI.SEA,true)
		var label:="空存档"
		if not data.is_empty():
			var id:=clampi(int(data.get("job",0)),0,Main.JOBS.size()-1)
			var direct:=bool(data.get("resume_direct",false))
			var stage:=maxi(1,int(data.next_round)-(0 if direct else 1))
			label="%s  ·  %s  ·  %s\n第 %d 波%s    /    %s\n生命 %d / %d    ·    %s %d"%[HEROES[0 if data.character=="player1" else 1],Main.JOBS[id],LEVELS[maxi(0,MODES.find(data.difficulty))],stage,"" if direct else "结算",Main.saved_title(data),data.now_hp,data.max_hp,"灵石" if id==5 else "金币",int(data.gold)+(int(data.get("relics",{}).get("stone",0)) if id==5 else 0)]
		CampUI.words(board,label,Rect2(x+10,405,520,190),28,CREAM,true)
		var action:="回到战场"
		if fresh: action="在此开始" if data.is_empty() else "确认覆盖" if overwrite==n else "替换存档"
		var btn:=_button(action,643,choose_slot.bind(n),fresh and overwrite==n,x+44,452)
		btn.disabled=not fresh and data.is_empty()
	if not fresh: _button("切换到剧情" if inf else "切换到无限",845,browse.bind(not inf),false,987,360)
	_button("←   返回",845,_back,false,780 if fresh else 573,360)
	for btn in buttons:
		if not btn.disabled:
			btn.grab_focus()
			break
var replay:CanvasLayer
const Tale=preload("res://ui/moon_story.gd")
func dispatch() -> void:
	var data:=save_info(false)
	var saved_job:=clampi(int(data.get("job",job)),0,Main.JOBS.size()-1)
	var saved_side:=hero if data.is_empty() else 0 if data.get("character","player1")=="player1" else 1
	var is_ferry:=saved_job==5
	var last_ending:=int(Main.ranks.get_value("xian","ending",0))
	var won:=last_ending>0 if is_ferry else Main.stat("victories")>Main.stat("xian_end_1")+Main.stat("xian_end_2")
	var wave:=0
	if not data.is_empty():
		wave=maxi(1,int(data.next_round)-(0 if data.get("resume_direct",false) else 1))
	var chapter:=clampi(int((wave-1)/5),0,3)
	var title:="第三声钟"
	var excerpt:="两岸为过桥费吵了九天。\n今晚换岗，钟却响了三声。"
	if is_ferry:
		title="仙传 · 断剑归舟"
		excerpt="顺风号失踪的第七夜，\n铁舰底下传来三声响。"
		if wave>0:
			title="仙传 · "+Tale.CHAPTERS[chapter]
			excerpt=Tale.report(chapter,int(data.get("relics",{}).get("dao3",0)))
		elif won:
			title="断剑归舟 · "+Tale.ENDINGS[clampi(last_ending,1,2)]
			excerpt="二十七条粮船都出了闸。\n船舷上响了两下。"
	elif wave>0:
		title=Main.CHAPTERS[chapter]
		excerpt=Main.DISPATCHES[chapter]
	elif won:
		title="界桥重开"
		excerpt="伤员都到了东岸。\n天亮，卖菜的又来过桥了。"
	var log_title:="断剑归舟" if is_ferry else "天外来客"
	var panel:=CampUI.panel(board,Rect2(905,87,899,338),Color("#15162ee8"),Color("#837099"))
	panel.name="Dispatch"
	CampUI.icon(panel,preload("res://ui/ink.gd").texture("map"),Rect2(42,29,66,66))
	CampUI.words(panel,"界桥战报    /    "+(log_title+"  ·  第 %d 波"%wave if wave>0 else "尾声" if won else "序幕"),Rect2(122,31,702,56),25,CampUI.SEA)
	CampUI.words(panel,title,Rect2(45,99,790,65),44,GOLD)
	CampUI.words(panel,excerpt,Rect2(46,180,528,106),26,CREAM)
	var action:=_button("继续剧情" if wave>0 else "剧情出发",190,_story_action.bind(wave>0),true,1516,242)
	CampUI.style(action,true,26,CampUI.SEA)
	var intro:=_button("回看序幕" if not won else "序幕",288,review.bind(false,-1,0,saved_job,saved_side),false,1516,116 if won else 242)
	CampUI.style(intro,false,24)
	if won:
		var ending:=_button("尾声",288,review.bind(true,-1,0,saved_job,saved_side),false,1642,116)
		CampUI.style(ending,false,24)

func _story_action(resume:bool) -> void:
	if resume: browse(false)
	else:
		endless=false
		_screen(7)

func review(ending:bool,fate:int=-1,part:int=0,cast:int=-1,side:int=-1) -> void:
	if busy or is_instance_valid(replay): return
	busy=true
	board.hide()
	get_tree().paused=true
	replay=preload("res://ui/prologue.gd").new()
	replay.ending=ending
	replay.act=part
	replay.reviewing=true
	replay.preview_side=hero if side<0 else side
	replay.preview_job=5 if fate>=0 else job if cast<0 else cast
	replay.destiny=fate
	replay.finished.connect(end_review)
	add_child(replay)

func end_review() -> void:
	replay.queue_free()
	replay=null
	get_tree().paused=false
	busy=false
	board.show()
	buttons[0].grab_focus()

var journey:Thread
func _exit_tree() -> void:
	if journey and journey.is_started(): journey.wait_to_finish()

func depart(resuming:bool) -> void:
	for b in buttons: b.disabled=true
	var stage:=maxi(1,Main.pending_resume_round-(0 if Main.pending_resume_direct else 1)) if resuming else 1
	var headline:String="无尽远征" if Main.endless else "第一章 · 天外来客" if resuming else "序幕    ·    第三声钟"
	if Main.job==5: headline="无尽问道" if Main.endless else "仙传    ·    断剑归舟"
	var subtitle:="返回第 %d 波"%stage if resuming else "西大陆    /    界桥前线" if Main.endless else "界河    /    子时" if Main.job==5 else "界桥    /    换岗时分"
	var shade:=ColorRect.new()
	shade.color=Color("#12152c")
	shade.size=Vector2(1920,1080)
	shade.modulate.a=0
	add_child(shade)
	CampUI.words(shade,subtitle,Rect2(0,426,1920,70),31,CampUI.SEA,true)
	CampUI.words(shade,headline,Rect2(0,498,1920,106),59,GOLD,true)
	# Overlap the cold load with the existing departure transition on phones.
	var path:="res://bg_map/bg_map.tscn"
	# Keep the resource-only load on a single worker and join it before editing the tree.
	journey=Thread.new()
	var async_load:=Main.mobile_lite and journey.start(func(): return load("res://bg_map/bg_map.tscn"))==OK
	var fade:=create_tween()
	fade.tween_property(shade,"modulate:a",1.0,0.3)
	fade.tween_interval(0.44)
	await fade.finished
	var packed:PackedScene
	if async_load:
		while journey.is_alive():
			await get_tree().process_frame
		packed=journey.wait_to_finish() as PackedScene
	var err:=get_tree().change_scene_to_packed(packed) if packed else get_tree().change_scene_to_file(path)
	if err!=OK:
		shade.queue_free()
		busy=false
		_screen(0)
		_text("战场加载失败，请重新导入工程。",891,455,28)

const NEWS=preload("res://ui/main_menu/news.gd").ENTRIES
var issue:=0
func open_news(index:int) -> void:
	issue=clampi(index,0,NEWS.size()-1)
	if issue==0:
		Main.ranks.set_value("news","seen",NEWS[0][0])
		Main.save_profile()
	_screen(10)

func bulletin() -> void:
	var item:Array=NEWS[issue]
	CampUI.words(board,"界桥邮局    /    更新公告",Rect2(140,50,1100,90),58,GOLD)
	_button("返回    Esc",55,_back,false,1480,290)
	var first:=floori(issue/7.0)*7
	for i in range(first,mini(first+7,NEWS.size())):
		var b:=_button("V%d    %s"%[NEWS[i][0],NEWS[i][1]],190+94*(i-first),open_news.bind(i),i==issue,140,460)
		CampUI.style(b,i==issue,26,CampUI.SEA)
		if i==issue: b.grab_focus()
	_button("上一页",873,open_news.bind(first-7),false,140,219).disabled=first==0
	_button("下一页",873,open_news.bind(first+7),false,381,219).disabled=first+7>=NEWS.size()
	var paper:=CampUI.panel(board,Rect2(642,190,1128,765),Color("#171934"),Color("#706088"))
	CampUI.words(paper,"西大陆联合通讯      /      第 %02d 期"%item[0],Rect2(68,54,930,50),27,CampUI.SEA)
	CampUI.words(paper,item[1],Rect2(66,117,900,92),54,GOLD)
	CampUI.icon(paper,preload("res://ui/ink.gd").texture("volt"),Rect2(876,74,166,106))
	for j in range(2,item.size()):
		CampUI.words(paper,"%02d"%(j-1),Rect2(68,248+75*(j-2),61,59),24,CampUI.SEA)
		CampUI.words(paper,item[j],Rect2(134,248+75*(j-2),960,59),27,CREAM)
	CampUI.words(paper,"V%d    /    喵汪守界录                      点击左侧版本查看往期公告"%item[0],Rect2(68,667,1010,60),24,CampUI.SOFT)

var rehearsal:=0
const REHEARSALS=["十二层无瑕","十层破境","十一层破境","破境未成"]
func moon_hall() -> void:
	var art:=CampUI.icon(board,XIAN_ART,Rect2(0,0,1920,1080))
	art.stretch_mode=TextureRect.STRETCH_SCALE
	board.add_child(preload("res://ui/moon_sky.gd").new())
	var slate:=CampUI.panel(board,Rect2(82,76,748,928),Color("#07192aeb"),Color("#bfa573"))
	CampUI.words(slate,"◆    仙 传     /     第 六 职 业    ◆",Rect2(56,54,632,56),27,CampUI.SEA)
	var heading:=CampUI.words(slate,"断剑归舟",Rect2(48,112,660,164),113,CampUI.HONEY)
	heading.add_theme_constant_override("outline_size",7)
	heading.add_theme_color_override("font_outline_color",Color("#5b3827"))
	CampUI.words(slate,"顺风号失踪的第七夜，一艘铁舰掠过界桥。\n你听见有人在舰底敲了三下。",Rect2(58,291,651,111),29,CREAM)
	CampUI.words(slate,"御剑    /    第三剑点灯，完美闪避点满三盏\n剑灯    /    满灯强化闪避、巨剑或剑阵\n修行    /    十层可破境，十二层可铸无瑕道基",Rect2(58,425,662,170),26,CampUI.SEA)
	var start:=_button("执剑入世     →",702,start_xian,true,140,630)
	CampUI.style(start,true,33,CampUI.HONEY)
	for i in range(3):
		var open:bool=i==0 or Main.stat("xian_end_"+str(i))>0
		var btn:=_button(Tale.ENDINGS[i]+("  ·  回看" if open else "  ·  未解锁"),815,review.bind(i!=0,i),false,140+i*214,202)
		btn.disabled=not open
		CampUI.style(btn,false,23,CampUI.SEA)
	CampUI.words(slate,"橘猫与田园犬均可修行    /    剧情 20 波",Rect2(58,837,640,54),22,CampUI.SOFT)
	var gallery:=CampUI.panel(board,Rect2(904,787,913,115),Color("#07192aef"),Color("#94794e"))
	var variant:=Button.new()
	variant.name="RitualType"
	variant.position=Vector2(12,12)
	variant.size=Vector2(162,91)
	variant.text="切换试演\n"+REHEARSALS[rehearsal]
	CampUI.style(variant,false,21,CampUI.HONEY)
	gallery.add_child(variant)
	variant.pressed.connect(func():
		if busy or board.has_node("RitualDemo"): return
		rehearsal=(rehearsal+1)%4
		variant.text="切换试演\n"+REHEARSALS[rehearsal])
	for i in range(4):
		var demo:=_button(Main.REALMS[i+1],804,watch_storm.bind(i),false,1092+i*178,160)
		CampUI.style(demo,false,29,CampUI.SEA)
	_button("←    返回营地",921,_back,false,1512,305)
	var school:=_button("照夜剑谱    /    试演",921,open_school,false,904,408)
	CampUI.style(school,true,28,CampUI.SEA)
	for i in range(1,4):
		var seen:=Main.ranks.has_section_key("ferry",str(i))
		var link:=_button(preload("res://ui/moon_story.gd").CHAPTERS[i]+"  ·  回看" if seen else "第 %d 波后解锁"%(5*i),683,review.bind(false,0,i),false,904+(i-1)*308,296)
		link.disabled=not seen
		CampUI.style(link,false,24,CampUI.SEA)
	start.grab_focus()

func open_school() -> void:
	if busy or page!=11: return
	var school:=preload("res://ui/river_school.gd").new()
	school.actor=hero
	busy=true
	board.hide()
	add_child(school)
	school.leaving.connect(func():
		busy=false
		board.show()
		buttons[9].grab_focus())

func watch_storm(index:int) -> void:
	if busy or page!=11 or board.has_node("RitualDemo"): return
	var demo:=preload("res://ui/ascension.gd").new()
	demo.name="RitualDemo"
	board.add_child(demo)
	demo.start(rehearsal!=3,rehearsal==0,REHEARSALS[rehearsal],index,11 if rehearsal==2 else 10)

func practice() -> void:
	if busy or page!=7: return
	var demo:=preload("res://ui/dojo.gd").new()
	demo.hero=hero
	demo.job=job
	busy=true
	board.hide()
	add_child(demo)
	demo.leaving.connect(func():
		board.show()
		busy=false
		board.get_node("Practice").grab_focus())
