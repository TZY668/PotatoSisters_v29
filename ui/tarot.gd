extends Control
const NAMES = ["愚者·刹那神行","魔术师","女祭司","皇后","皇帝","教皇","恋人","战车","力量","隐者","命运之轮","正义","倒吊人","死神","节制","恶魔","高塔","星星","月亮","太阳","审判","世界","旅人·界桥绘卷"]
const TRAITS = ["子弹时间内闪避不减速","附加伤害 +2","拾取经验 +1","生命上限 +5","生命上限 +3，附加伤害 +1","拾金 +1","生命上限 +4，移速 +15","移速 +55","附加伤害 +2，移速 +10","拾取经验 +2","开局金币 +22","附加伤害 +1，拾金 +1","生命上限 +6","附加伤害 +3","生命上限 +2，移速 +25","附加伤害 +2，拾金 +1","生命上限 +4，附加伤害 +1","经验 +1，移速 +30","生命上限 +4，拾金 +1","附加伤害 +2，生命上限 +3","附加伤害 +1，经验 +1","生命上限 +3，移速 +35","永久开启小地图，M 键收展"]
const MODS = [[],[2],[0,0,0,1],[0,5],[1,3],[0,0,0,0,1],[0,4,15],[0,0,55],[2,0,10],[0,0,0,2],[0,0,0,0,0,0,22],[1,0,0,0,1],[0,6],[3],[0,2,25],[2,0,0,0,1],[1,4],[0,0,30,1],[0,4,0,0,1],[2,3],[1,0,0,1],[0,3,35]]
const GOLD := Color("#ffd585")
const MINT := Color("#7ff2da")
const TARGETS=[
	["runs",1],["wave",2],["seconds",120],["kills",50],["wave",5],["seconds",300],
	["stars",3],["combo",6],["kills",150],["seconds",600],["merge",1],["bosses",3],
	["wave",10],["kills",350],["stars",8],["combo",10],["wave",15],["seconds",1200],
	["merge",5],["bosses",6],["kills",800],["wave",20],["wave",3]]
const METRICS={"runs":"开始冒险","wave":"最高通关波次","kills":"累计击败","seconds":"累计战斗","stars":"完成追星挑战","bosses":"击败首领","combo":"最高连击","merge":"合成次数"}
const MAP_CARD:=22
static func unlocked(id:int) -> bool:
	return Main.stat(TARGETS[id][0])>=int(TARGETS[id][1])
const UI=preload("res://ui/sky.gd")
const PAPER=preload("res://art/arcana.png")
const FILLS=["#10132d","#241c44","#141732"]
const PAIRS=[
	[0,7,"疾风踏影","闪避冷却缩短 0.35 秒"],
	[1,2,"秘术回响","开局子弹时间能量 +10%"],
	[3,4,"双王盟约","生命上限 +3，开局回满新增生命"],
	[5,9,"远行盘缠","开局金币 +12"],
	[6,8,"并肩而行","移动速度 +25"],
	[10,11,"幸运天平","宝箱出现率 +4 个百分点，上限 40%"],
	[12,14,"逆境生息","升级时额外回复 1 点生命"],
	[13,20,"暮钟再响","右键技能冷却缩短 0.55 秒"],
	[15,16,"破城之力","附加伤害 +1"],
	[17,21,"星海归途","每次击杀额外回复 2 点星灵能量"],
	[18,19,"日月同辉","闪避结束的冲击半径 +65"]]
const VERSE=[
	"桥的尽头没有路，\n他便往风里迈了一步。","他把星星藏进袖口，\n再从帽檐倒出黎明。","两岸都已熄灯，\n她还在读河水的来信。","王冠上最亮的宝石，\n是花园里的一滴露。","城门朝外开，\n王座就得朝着城门。","书角有一道小小的折痕，\n夹着第一张停战书。","隔着一道界碑，\n他们分吃了同一个苹果。","车轮碾过长夜，\n身后的草尖才沾上露水。","它收起利爪，\n让小猫在鬃毛里睡着。","雪原上的那盏灯，\n从来都是留给后来人的。","车轮转了一圈，\n昨日的远方已在脚下。","两端的砝码，\n各是一封未寄出的家书。","倒过来看，\n满天星斗都落在了河里。","铠甲锈尽的地方，\n开出一朵白蔷薇。","两杯水来回倾倒，\n直到分不清来自哪一岸。","小家伙许诺给你一切，\n只要你肯分它一点奶酪。","塔尖被闪电削去，\n塔下的人第一次看见海。","小灯映进水里，\n河上便多了一颗星。","他们对着同一轮月亮，\n用两种乡音唱歌。","他揣着一小块太阳，\n跑进了向日葵田。","号声越过了群山，\n把迷路的人一一唤回。","地图卷起时，\n东岸和西岸挨在了一起。","狐狸在地图正中，\n画了一座没有关卡的桥。"]
static func pair_for(id:int) -> Array:
	for pair in PAIRS:
		if id==pair[0] or id==pair[1]: return pair
	return []
static func active_pair(ids:Array) -> Array:
	for pair in PAIRS:
		if ids.has(pair[0]) and ids.has(pair[1]): return pair
	return []
static func short_name(id:int) -> String:
	return NAMES[id].get_slice("·",0)
static func icon(id:int) -> Texture2D:
	var tex:=AtlasTexture.new()
	tex.atlas=PAPER
	var row:=int(id/6)
	var y:int=[0,314,627,941,1254][row]
	var bottom:int=[314,627,941,1254][row]
	tex.region=Rect2(id%6*209+1,y+1,207,bottom-y-2)
	tex.filter_clip=true
	return tex
static func totals(ids:Array) -> Array:
	var sums:=[0,0,0,0,0,0,0]
	for id in ids:
		if id<0 or id>=MAP_CARD: continue
		for j in range(MODS[id].size()): sums[j]+=int(MODS[id][j])
	if ids.has(3) and ids.has(4): sums[1]+=3
	if ids.has(5) and ids.has(9): sums[6]+=12
	if ids.has(15) and ids.has(16): sums[0]+=1
	if ids.has(6) and ids.has(8): sums[2]+=25
	return sums
static func apply_start(p:Player) -> void:
	var sums:=totals(Main.tarot)
	for j in [0,1,2,3,4,6]:
		var field:String=["basic_hurt","max_hp","speed","exp_get","gold_get","now_hp","gold"][j]
		p[field]+=sums[j]
	p.now_hp=mini(p.now_hp+sums[1],p.max_hp)
	if Main.tarot.has(1) and Main.tarot.has(2): Main.energy=minf(100.0,Main.energy+10.0)

var page:=0
var filter:=0
var chosen:=0
var replacing:=false
var pool:Array[int]=[]
var sheets:=1
var cards:Array[Button]=[]
var slots:Array[Button]=[]
var tabs:Array[Button]=[]
var detail:Panel
var action:Button
var zoom:Control
var feedback:Label
var large:TextureRect
var clock:=0.0
var backdrop:=Control.new()
var board:=Control.new()
var message:=""
var marks:Array[Vector2]=[]
var previous_focus:Control
func _ready() -> void:
	size=Vector2(1920,1080)
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	previous_focus=get_viewport().gui_get_focus_owner()
	if previous_focus: previous_focus.release_focus()
	var rng:=RandomNumberGenerator.new()
	rng.seed=802
	for i in range(190):
		marks.append(Vector2(rng.randi_range(0,1919),rng.randi_range(0,1079)))
	add_child(backdrop)
	backdrop.mouse_filter=MOUSE_FILTER_IGNORE
	backdrop.draw.connect(paint)
	add_child(board)
	board.size=size
	board.mouse_filter=MOUSE_FILTER_IGNORE
	var picked:=Main.equipped_tarot()
	if not picked.is_empty(): chosen=picked[0]
	page=int(chosen/8)
	render()

func paint() -> void:
	for j in range(36):
		var shade:=Color(FILLS[1]).lerp(Color(FILLS[0]),absf(j-15)/20.0)
		backdrop.draw_rect(Rect2(0,j*30,1920,30),shade)
	for i in range(marks.size()):
		var p:=marks[i]
		var c:=Color(0.94,0.83,1,0.44+0.23*sin(clock*1.7+i))
		backdrop.draw_rect(Rect2(p,Vector2(3,3)),c)
		if i%8==0:
			backdrop.draw_rect(Rect2(p-Vector2(3,0),Vector2(9,2)),c)
			backdrop.draw_rect(Rect2(p-Vector2(0,3),Vector2(2,9)),c)
	for y in [118,842]:
		backdrop.draw_line(Vector2(58,y),Vector2(1862,y),Color("#675480"),2)
		for x in [58,1862,1140]:
			for j in range(-3,4):
				var w:=7-2*absi(j)
				backdrop.draw_rect(Rect2(x-w,y+j*2,w*2,2),GOLD)
func _process(delta:float) -> void:
	clock+=delta
	backdrop.queue_redraw()
	if is_instance_valid(large): large.position.y=28+roundf(sin(clock*2.4)*3.0)
func words(parent:Node,t:String,x:int,y:int,w:int,h:int,sz:int,col:Color=UI.TEXT,center:bool=false) -> Label:
	return UI.words(parent,t,Rect2(x,y,w,h),sz,col,center)
func button(parent:Node,t:String,r:Rect2,cb:Callable,lit:bool=false,font:int=23,accent:Color=GOLD) -> Button:
	var b:=Button.new()
	b.position=r.position
	b.size=r.size
	b.text=t
	UI.style(b,lit,font,accent)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b
func art(parent:Node,id:int,r:Rect2) -> TextureRect:
	var a:=UI.icon(parent,icon(id),r)
	a.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	return a
func bar(parent:Node,r:Rect2,f:float,col:Color) -> void:
	for i in range(2):
		var strip:=ColorRect.new()
		strip.position=r.position
		strip.size=Vector2(r.size.x*(1 if i==0 else clampf(f,0,1)),r.size.y)
		strip.color=Color("#494465") if i==0 else col
		strip.mouse_filter=MOUSE_FILTER_IGNORE
		parent.add_child(strip)
func progress(id:int) -> String:
	var key:String=TARGETS[id][0]
	var goal:int=TARGETS[id][1]
	var n:=mini(Main.stat(key),goal)
	if key=="seconds": return "%02d:%02d / %02d:%02d"%[int(n/60),n%60,int(goal/60),goal%60]
	return "%d / %d"%[n,goal]
func fraction(id:int) -> float:
	return clampf(float(Main.stat(TARGETS[id][0]))/float(TARGETS[id][1]),0,1)
func turn(d:int) -> void:
	page=posmod(page+d,sheets)
	chosen=pool[8*page] if pool.size()>0 else -1
	replacing=false
	message=""
	render()
func switch_filter(n:int) -> void:
	filter=n
	page=0
	chosen=-1
	replacing=false
	message=""
	render()
func go(id:int) -> void:
	filter=0
	page=int(id/8)
	chosen=id
	replacing=false
	message=""
	render()
func select(id:int) -> void:
	if chosen==id and not replacing:
		show_zoom()
		return
	chosen=id
	replacing=false
	message=""
	render()
func toggle(id:int) -> void:
	if id<0 or id>=MAP_CARD or not unlocked(id): return
	var ids:=Main.equipped_tarot()
	if ids.has(id): ids.erase(id)
	elif ids.size()<3: ids.append(id)
	else:
		replacing=not replacing
		message="点击下方要替换的牌" if replacing else ""
		render()
		return
	commit(ids)
func slot(i:int) -> void:
	var ids:=Main.equipped_tarot()
	if i>=ids.size(): return
	if not replacing:
		go(ids[i])
		return
	if not unlocked(chosen) or chosen==MAP_CARD or ids.has(chosen): return
	ids[i]=chosen
	commit(ids)
func commit(ids:Array) -> void:
	var old:=Main.equipped_tarot()
	Main.ranks.set_value("achievements","equipped",ids)
	replacing=false
	if not Main.save_profile():
		Main.ranks.set_value("achievements","equipped",old)
		message="保存失败，已恢复原配置"
	else:
		message="已保存   ·   新冒险生效"
		SoundManager.play_sfx("equip",-15,1.16)
	render()

func render() -> void:
	for old in board.get_children():
		board.remove_child(old)
		old.queue_free()
	cards.clear()
	slots.clear()
	tabs.clear()
	pool.clear()
	var ids:=Main.equipped_tarot()
	var count:=0
	for id in range(NAMES.size()):
		var own:=unlocked(id)
		if own: count+=1
		if filter==0 or (filter==1 and own) or (filter==2 and not own):
			pool.append(id)
	sheets=maxi(1,ceili(pool.size()/8.0))
	page=clampi(page,0,sheets-1)
	if not pool.has(chosen):
		chosen=-1 if pool.is_empty() else pool[page*8]
	words(board,"塔罗星册",64,20,310,81,52,GOLD)
	words(board,"已解锁   %02d / 23"%count,326,26,223,48,24,MINT)
	bar(board,Rect2(326,80,183,6),count/23.0,MINT)
	for i in range(3):
		tabs.append(button(board,["全部","已解锁","未解锁"][i],Rect2(552+i*155,31,142,62),switch_filter.bind(i),i==filter,23,MINT))
	button(board,"←",Rect2(1152,31,84,62),turn.bind(-1)).disabled=sheets==1
	words(board,"%02d    /    %02d"%[page+1,sheets],1238,31,193,62,25,UI.TEXT,true)
	button(board,"→",Rect2(1432,31,84,62),turn.bind(1)).disabled=sheets==1
	button(board,"返回    Esc",Rect2(1620,31,240,62),queue_free)
	var focus:Button
	for i in range(8):
		var index:=page*8+i
		if index>=pool.size(): break
		var id:=pool[index]
		var b:=button(board,"",Rect2(62+(i%4)*271,142+int(i/4)*348,250,330),select.bind(id))
		cards.append(b)
		var own:=unlocked(id)
		var picked:=ids.has(id)
		var tint:=MINT if picked else GOLD if chosen==id else Color("#6b5b89")
		for state in ["normal","pressed","hover"]:
			var box:=b.get_theme_stylebox(state) as StyleBoxFlat
			box.bg_color=Color("#313b57") if picked else Color("#3e3257") if chosen==id else Color("#211e3b")
			if state=="hover": box.bg_color=box.bg_color.lightened(0.16)
			box.border_color=GOLD if state=="hover" else tint
			box.set_border_width_all(4 if chosen==id else 2)
		var img:=art(b,id,Rect2(36,11,178,265))
		if not own: img.modulate=Color("#b5b0cc")
		words(b,short_name(id),0,276,250,44,25,MINT if picked else GOLD if chosen==id else UI.TEXT,true)
		var tag:="已装备" if picked else "常驻" if id==MAP_CARD and own else "%02d"%id
		UI.panel(b,Rect2(9,14,85 if picked or tag=="常驻" else 48,36),Color("#11132df5"),tint)
		words(b,tag,9,14,85 if picked or tag=="常驻" else 48,36,18,tint if picked else UI.TEXT,true)
		if not own:
			UI.panel(b,Rect2(110,233,127,38),Color("#121127f5"),Color("#655686"))
			words(b,"未解锁",110,233,127,38,18,UI.SOFT,true)
			bar(b,Rect2(26,318,198,4),fraction(id),GOLD)
		b.tooltip_text=NAMES[id]+"   ·   "+Main.money(TRAITS[id])
		if chosen==id: focus=b
	if chosen>=0:
		draw_detail(ids)
	else:
		words(board,"星册已收集完毕" if filter==2 else "开始一次冒险，解锁第一张塔罗牌",85,393,1725,103,40,GOLD,true)
		art(board,23,Rect2(875,504,170,255))
	draw_slots(ids)
	if replacing and slots.size()>0: slots[0].grab_focus()
	elif is_instance_valid(focus): focus.grab_focus()
	else: tabs[0].grab_focus()

func draw_detail(ids:Array) -> void:
	detail=UI.panel(board,Rect2(1166,142,694,678),Color("#191934f8"),Color("#816690"))
	var own:=unlocked(chosen)
	var picked:=ids.has(chosen)
	var map:=chosen==MAP_CARD
	var shade:=Color("#2d2546")
	var holder:=button(detail,"",Rect2(25,23,288,435),show_zoom)
	holder.tooltip_text="放大牌面"
	for state in ["normal","hover","pressed","focus"]:
		holder.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	large=art(detail,chosen,Rect2(26,28,286,426))
	large.modulate.a=0.5
	large.create_tween().tween_property(large,"modulate:a",1.0,0.16)
	words(detail,"NO. %02d    /    "%chosen+("已装备" if picked else "常驻" if map and own else "已解锁" if own else "未解锁"),340,25,336,43,22,MINT if own else UI.SOFT)
	words(detail,NAMES[chosen],338,75,342,64,37,GOLD)
	words(detail,Main.money(TRAITS[chosen]).replace("，","\n"),340,149,336,87,25,UI.TEXT)
	words(detail,METRICS[TARGETS[chosen][0]],340,257,325,37,21,UI.SOFT)
	words(detail,progress(chosen),340,292,327,46,26,MINT if own else GOLD)
	bar(detail,Rect2(340,347,309,9),fraction(chosen),MINT if own else GOLD)
	var title:="永久生效" if map and own else "尚未解锁" if not own else "卸下" if picked else "取消替换" if replacing else "选择替换" if ids.size()>=3 else "装备"
	action=button(detail,title,Rect2(339,383,313,72),toggle.bind(chosen),true,26,MINT if not picked else GOLD)
	action.disabled=not own or map
	if map:
		words(detail,"永久能力   ·   不占装备位",32,497,630,55,29,MINT,true)
		words(detail,"通关第 3 波后，按 M 收起或展开小地图。",25,558,643,62,24,UI.TEXT,true)
	else:
		var pair:=pair_for(chosen)
		var other:int=pair[1] if pair[0]==chosen else pair[0]
		var on:=ids.has(other) and picked
		var link:=button(detail,"",Rect2(27,490,638,160),go.bind(other))
		link.tooltip_text="查看配对牌"
		art(link,other,Rect2(16,14,88,132))
		words(link,("共鸣生效" if on else "双牌共鸣")+"   ·   "+pair[2],125,12,490,45,25,MINT if on else GOLD)
		words(link,Main.money(pair[3]),125,58,505,43,22)
		words(link,"查看「"+short_name(other)+"」   →",125,103,470,40,21,UI.SOFT)
func draw_slots(ids:Array) -> void:
	words(board,"出战塔罗   %d / 3"%ids.size(),62,864,277,58,30,GOLD)
	words(board,"新局生效",63,930,248,47,23,UI.SOFT)
	for i in range(3):
		var used:=i<ids.size()
		var s:=button(board,"",Rect2(322+i*311,868,295,152),slot.bind(i),replacing,24,GOLD)
		slots.append(s)
		s.disabled=not used
		var c:=UI.NAVY if replacing else UI.TEXT
		art(s,ids[i] if used else 23,Rect2(15,12,85,128))
		words(s,short_name(ids[i]) if used else "空位",119,33,166,48,25,c)
		words(s,"替换此牌" if replacing else "查看牌面" if used else "待装备",119,81,166,42,20,UI.NAVY if replacing else UI.SOFT)
	var pair:=active_pair(ids)
	feedback=words(board,message if message!="" else "点选牌面查看大图",1273,869,598,48,23,GOLD if replacing else UI.SOFT)
	words(board,"共鸣   ·   "+pair[2] if not pair.is_empty() else "尚未激活共鸣",1273,926,585,48,27,MINT)
	words(board,Main.money(pair[3]) if not pair.is_empty() else "装备一组配对牌可获得额外效果",1273,980,592,49,22,UI.TEXT)

func show_zoom() -> void:
	if chosen<0 or is_instance_valid(zoom): return
	zoom=Control.new()
	add_child(zoom)
	zoom.size=size
	var bg:=ColorRect.new()
	bg.size=size
	bg.color=Color("#09091df9")
	zoom.add_child(bg)
	art(zoom,chosen,Rect2(300,75,615,930))
	words(zoom,NAMES[chosen],1020,225,815,110,60,GOLD)
	words(zoom,VERSE[chosen],1022,355,810,158,34,UI.TEXT)
	words(zoom,Main.money(TRAITS[chosen]),1022,571,821,85,31,MINT)
	words(zoom,METRICS[TARGETS[chosen][0]]+"    "+progress(chosen),1022,672,807,65,27,UI.SOFT)
	button(zoom,"返回星册    Esc",Rect2(1020,808,344,81),hide_zoom,true,25).grab_focus()
func hide_zoom() -> void:
	if not is_instance_valid(zoom): return
	zoom.hide()
	zoom.queue_free()
	zoom=null
	render()
func _input(event:InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if is_instance_valid(zoom): hide_zoom()
		elif replacing:
			replacing=false
			message=""
			render()
		else: queue_free()
		return
	if is_instance_valid(zoom): return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_Q,KEY_E]:
		get_viewport().set_input_as_handled()
		turn(-1 if event.keycode==KEY_Q else 1)
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		get_viewport().set_input_as_handled()
		turn(-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1)
