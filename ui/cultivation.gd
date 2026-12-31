extends Control
const UI=preload("res://ui/sky.gd")
const INK=Color("#0a1e2bec")
const MINT=Color("#88f5d9")
const GOLD=Color("#ffdc92")
var hero:Player
var wave:=0
var message:=""
var focus_key:=""
var sheet:Control
func present(p:Player,n:int) -> void:
	name="Cultivation"
	size=Vector2(1920,1080)
	mouse_filter=MOUSE_FILTER_STOP
	hero=p
	wave=n
	UI.icon(self,load("res://art/xian.png"),Rect2(0,0,1920,1080))
	var fog:=ColorRect.new()
	fog.size=size
	fog.color=Color("#011421a0")
	fog.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(fog)
	render()
func line(t:String,x:int,y:int,w:int,px:int=26,c:Color=UI.TEXT,h:int=54) -> Label:
	return UI.words(sheet,t,Rect2(x,y,w,h),px,c)
func action(op:String,txt:String,x:int,y:int,w:int,id:int=-1) -> Button:
	var btn:=Button.new()
	btn.position=Vector2(x,y)
	btn.size=Vector2(w,80)
	sheet.add_child(btn)
	var blocked:="" if op=="close" else Main.dao_block(op,hero.gold,wave,id)
	btn.text=txt if blocked=="" or op in ["element","advance"] else txt.split("  ·  ")[0]+"  /  "+blocked
	btn.disabled=blocked!="" and not (op=="element" and Main.relic("element")==id)
	if op=="element": btn.text=txt
	btn.tooltip_text=Main.ELEMENT_HELP[id] if op=="element" else blocked
	var chosen:=op=="element" and Main.relic("element")==id
	var hue:=Color(Main.ROOT_COLORS[id]) if op=="element" else GOLD if op=="advance" else MINT
	UI.style(btn,chosen or (not btn.disabled and op=="advance"),24,hue)
	btn.pressed.connect(apply_choice.bind(op,id))
	if focus_key==op+str(id) and not btn.disabled: btn.grab_focus()
	return btn
func apply_choice(op:String,id:int) -> void:
	if op=="close":
		queue_free()
		return
	if op=="element" and Main.relic("element")==id: return
	var prev:=Main.relic("cult")
	var from_layer:=Main.layer()
	var full:=from_layer==12
	if not Main.dao_apply(op,hero,wave,id):
		message="未完成，余额和进度不变。请检查存档后重试。"
	else:
		if op=="advance":
			var ok:=prev!=Main.relic("cult")
			message=Main.realm_title()+"    "+Main.breakthrough_text(prev,full) if ok else "未能破境，修为与丹效保留。下波可再试，当前成功率 %d%%。"%Main.chance()
			var fx:=preload("res://ui/ascension.gd").new()
			add_child(fx)
			fx.name="Breakthrough"
			fx.start(ok,full,message,-1,from_layer)
		else:
			SoundManager.play_sfx("equip",-12,1.0)
			message={"element":"五行已定，种入或租用灵根后生效。","plant":"灵根已入气海，本局一直有效。","study":"闭关结束，修为已计入当前层。","rent":"天灵根已租至下一波结束。","open":"经脉已通，本境可修至十二层。","pill":"丹药入体，成功率增加 30 个百分点，直至破境。"}[op]
		if op=="study": get_parent().init()
		get_parent().refresh_dao()
		get_parent().load_player_attr()
	focus_key=op+str(id)
	render()
func render() -> void:
	if sheet:
		remove_child(sheet)
		sheet.queue_free()
	sheet=Control.new()
	sheet.size=size
	add_child(sheet)
	move_child(sheet,2)
	queue_redraw()
	var st:=Main.relic("cult")
	var grade:=Main.relic("root33")
	var elem:=Main.relic("element")
	var next:=Main.root_grade(wave+1)
	var ready:=Main.barrier()
	line("界桥修行院    /    第 %d 波"%wave,90,41,780,47,GOLD,78)
	line("灵石 %d    ·    本波 +%d 灵石   +%d 修为"%[hero.gold,Main.relic("income"),Main.relic("gained")],786,60,614,27,MINT)
	var loom:=Button.new()
	loom.name="Tassels"
	loom.position=Vector2(1438,46)
	loom.size=Vector2(394,82)
	loom.text="剑穗坊    /    "+Main.TASSELS[Main.relic("knot")]
	UI.style(loom,true,28,MINT)
	sheet.add_child(loom)
	loom.pressed.connect(open_loom)
	UI.panel(sheet,Rect2(86,156,716,735),INK,Color("#548886"))
	UI.panel(sheet,Rect2(832,156,1000,735),INK,Color("#92744d"))
	line("丹田    /    第 %d 层    ·    上限 %d 层"%[Main.layer(),Main.layer_limit()],136,191,570,25,MINT)
	line(Main.realm_title(),132,260,620,58,GOLD,86)
	var lv:=Main.layer()
	var cap:=Main.layer_limit()
	line("本层圆满" if lv==cap else "本层修为   %d / %d"%[hero.now_exp,hero.max_exp],136,355,600,26)
	if st<4:
		var extra:=Main.relic("pity34")*20+Main.relic("pill34")*30
		if extra>0: line("丹药与重试 +%d%%"%extra,464,355,292,21,GOLD)
	for i in range(12):
		var box:=ColorRect.new()
		box.position=Vector2(137+i*51,425)
		box.size=Vector2(44,14)
		box.color=(GOLD if i>=10 else MINT) if i<lv else Color("#294253") if i<cap else Color("#69484a")
		sheet.add_child(box)
	line(ready if ready!="" else "可破境    /    失败保留修为与丹效",136,455,635,25,GOLD)
	line(["筑基  ·  剑意每秒 +1","金丹  ·  剑阵追加一轮剑雨","元婴  ·  开阵保护 +0.5 秒","化神  ·  开阵返还 20 剑意","诸法合一  ·  已获得全部境界能力"][st],136,507,630,24,MINT)
	action("advance",("突破至 %s     成功率 %d%%"%[Main.REALMS[st+1],Main.chance()]) if st<4 else "已至化神",136,573,615)
	action("open","拓脉诀  ·  %d 灵石开十二层"%Main.price34("open"),136,673,615)
	if st<4: action("pill",Main.PILL[st]+"  ·  %d 灵石    成功率 +30%%"%Main.price34("pill"),136,773,615)
	else: line("无瑕破境    %d 次"%Main.relic("perfect34"),136,771,600,28,GOLD)
	line("灵根坊    /    本命灵根",882,193,570,25,GOLD)
	line(("Lv.%d    "%grade if grade>0 else "")+Main.ROOTS[grade]+("    ·    "+Main.ELEMENTS[elem]+"行" if elem>=0 else ""),880,253,780,43,MINT,72)
	line(" → ".join(PackedStringArray(Main.ROOTS.slice(1))),883,338,900,26)
	line("每级每波修为 +2、飞剑 +2.5%。初选免费，换系 8 灵石。",883,403,891,24,UI.SOFT)
	for i in range(5):
		var label:String=["飞剑 +12%","开阵回血 2","剑意 +2/秒","剑雨 +18%","护体 +0.25秒"][i]
		var b:=action("element",Main.ELEMENTS[i]+"\n"+label,884+182*i,473,164,i)
		b.add_theme_font_size_override("font_size",21)
	var note:="选定五行后再种灵根。租根不能用于突破。"
	if elem>=0: note=Main.ELEMENT_HELP[elem]+"   /   下波 "+Main.ROOTS[next]+("（租）" if next>grade else "")+"   ·   修为 +%d"%(next*2)
	line(note,884,566,900,24,MINT)
	action("plant",("种入" if grade==0 else "晋升")+Main.ROOTS[mini(5,grade+1)]+"  ·  %d 灵石"%Main.ROOT_FEES[mini(4,grade)],884,638,434)
	action("rent","租天灵根  ·  6 灵石 / 下波",1338,638,441)
	action("study","闭关  ·  10 灵石换 20 修为",884,749,434)
	line("每波一次，满层后停止积累。",1342,759,460,22,UI.SOFT)
	var benefit:="化神为当前最高境界，可继续修至十二层。"
	if st<4:
		benefit="突破"+Main.REALMS[st+1]+"    "+Main.breakthrough_text(st,lv==12)
		if lv!=12: benefit+="    /    十二层另加 %d 生命，倍率 ×%.2f"%[Main.PERFECT_HP[st],Main.PERFECT_POWER[st]]
	line(benefit,95,902,1364,23,MINT)
	line(message if message!="" else "十层可突破，十一、十二层各增加 10 个百分点成功率。灵石购买的丹药持续到破境成功。",95,959,1360,23,GOLD)
	var leave:=action("close","返回结算    →",1484,927,343)
	if focus_key=="" or get_viewport().gui_get_focus_owner()==null or not sheet.is_ancestor_of(get_viewport().gui_get_focus_owner()): leave.grab_focus()
	var seal:=Control.new()
	seal.mouse_filter=MOUSE_FILTER_IGNORE
	seal.size=size
	sheet.add_child(seal)
	seal.draw.connect(draw_seal.bind(seal))
func draw_seal(seal:Control) -> void:
	var center:=Vector2(655,295)
	var tone:=MINT
	var points:=PackedVector2Array()
	for i in range(5):
		points.append(center+Vector2.from_angle(i*TAU/5-PI/2)*79)
	if Main.relic("element")>=0: tone=Color(Main.ROOT_COLORS[Main.relic("element")])
	for r in [61,93,99]:
		seal.draw_arc(center,r,0,TAU,64,Color(tone,0.54),2)
	for i in range(5):
		seal.draw_line(points[i],points[(i+2)%5],Color(tone,0.6),2)
		seal.draw_circle(points[i],15,Color("#0f2b39"))
		seal.draw_string(preload("res://art/tianwai.res"),points[i]+Vector2(-14,8),Main.ELEMENTS[i],HORIZONTAL_ALIGNMENT_CENTER,28,22,Color(Main.ROOT_COLORS[i]))
	seal.draw_circle(center,28,Color("#11293b"))
	seal.draw_string(preload("res://art/tianwai.res"),center+Vector2(-26,13),"气基丹婴神"[Main.relic("cult")],HORIZONTAL_ALIGNMENT_CENTER,52,35,tone)

func open_loom() -> void:
	if has_node("RiverSchool"): return
	var shop:=preload("res://ui/river_school.gd").new()
	shop.hero=hero
	shop.wave=wave
	shop.actor=0 if Main.selected_character=="player1" else 1
	sheet.hide()
	add_child(shop)
	shop.leaving.connect(close_loom)
func close_loom() -> void:
	get_parent().refresh_dao()
	get_parent().load_player_attr()
	render()
	sheet.get_node("Tassels").grab_focus()
