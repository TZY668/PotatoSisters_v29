extends Control

signal claimed(summary: String)
const INK := Color("#101328")
const PAPER := Color("#fff4d2")
const GOLD := Color("#ffd16e")
const MINT := Color("#63f7d4")
const TIERS = ["白 · 标准","绿 · 精良","蓝 · 稀有","紫 · 史诗","红 · 传说"]
const PALETTE = ["e6eafa","70e59c","62c4ff","cd91ff","ff786c"]
const NAMES = ["焰心晶体","生命果实","黄金齿轮","疾风羽翼","星光手册","冰晶钟","扩槽芯片","赤焰磨石","珊瑚护符","薄荷风铃","时隙沙漏","轻羽步","回响印","星图残卷"]
const STATS = ["基础伤害","生命上限","拾金","移动速度","每次拾取经验","冰冻 3 秒 · 数量","卡槽上限","基础伤害","生命上限","移动速度","子弹时间"]
const KEYS = ["basic_hurt","max_hp","gold","speed","exp_get"]
const PIXELS = [
["....x....","...xox...","..xo+ox..",".xo+++ox.","xo++#++ox",".xo+++ox.","..xo+ox..","...xox...","....x...."],
[".........",".xxx.xxx.","xo++x++ox","xo#++++ox","xo+++++ox",".xo+++ox.","..xo+ox..","...xox...","....x...."],
["...xxx...",".xxo+oxx.",".x+++++x.","xo+xxx+ox","x++x#x++x","xo+xxx+ox",".x+++++x.",".xxo+oxx.","...xxx..."],
["......xxx","....xx+#x","..xx+++x.",".x++#xx..","x++#+++x.","x+#++xx..","x#xxx....","xx.......","x........"],
["..xxxxxx.",".x+++++ox","x+++#++ox","x++###+ox","x+++#++ox","xooooooox","x#######x","xooooooox",".xxxxxxx."],
["..xxxxx..","...x#x...","..x+++x..",".x+#++ox.",".x++++ox.",".x++++ox.","x#######x","xxxxxxxxx","...x+x..."],
["..x.x.x..",".xxxxxxx.","xx+++++xx",".x++#++x.","xx+###+xx",".x++#++x.","xx+++++xx",".xxxxxxx.","..x.x.x.."],
["xxxxxxxxx","x#######x",".x++++ox.","..x++ox..","...x#x...","..x+..x..",".x.+#+.x.","x+++++++x","xxxxxxxxx"]]
var back := Button.new()
var wave: int
var tier: int
var offers: Array
var cards: Array[Button] = []
var elapsed := 0.0
var quoted: Array[int] = []
var chosen := -1
var burst := 0.0
var unlocked := false
var status: Label
var tint: Color
var boss: bool
var player: Player

func label_at(parent: Control, t: String, x: int, y: int, width: int, font: int, col: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.position = Vector2(x,y)
	l.size.x = width
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size",font)
	l.add_theme_color_override("font_color",col)
	parent.add_child(l)
	return l

func card_id(id: int) -> int:
	return id-5 if id>=10 else id if id<5 else -1

var next_page:=Button.new()
var grades:Array=[]
var page:=0
var preview:Label
var balance:Label
func offers_at(n:int) -> Array:
	var ids:Array=[]
	for k in range(3):
		var pool:=Main.shuffled_ids([[0,1,3],[10,11,12],[2,4,13]][k],wave,715+k*73)
		if k==1:
			var live:=[] 
			var capped:=[]
			for offer in pool:
				var stat_id:=card_id(offer)
				if Main.equipped_power(stat_id)>=5 or (stat_id==6 and player.dash_period()<=1.2) or (stat_id==7 and player.reset_limit()>=6):
					capped.append(offer)
				else: live.append(offer)
			pool=live+capped
		ids.append(pool[n%3])
	if n==0 and boss and Main.capacity<5:
		ids[2]=6
	elif n==0 and wave%2==0 and Main.pack.has(-1):
		ids[2]=5
	return ids

func grade_at(n:int,i:int) -> int:
	var base:=mini(3,floori((wave-1)/7.0))
	return mini(4,base+(1 if (wave+i+n*2)%5==0 else 0))

func fee(id:int,g:int) -> int:
	return 10 if id==5 else 12 if id==6 else [6,11,19,32,50][g]

func present(p:Player,round_id:int) -> void:
	player=p
	wave=round_id
	boss=wave%5==0
	size=Vector2(1920,1080)
	clip_contents=true
	label_at(self,"星光卡铺",0,117,1920,55,GOLD if boss else MINT)
	balance=label_at(self,"",0,188,1920,26,PAPER)
	preview=label_at(self,"",0,244,1920,23,MINT)
	status=label_at(self,"",590,849,735,22,PAPER)
	for btn in [back,next_page]:
		preload("res://ui/sky.gd").style(btn,false,23,MINT)
		btn.size=Vector2(240,64)
		btn.add_theme_font_size_override("font_size",24)
		add_child(btn)
	back.position=Vector2(1340,834)
	back.text="返回结算"
	back.pressed.connect(queue_free)
	next_page.position=Vector2(338,834)
	next_page.pressed.connect(refresh_page)
	build_page()

func build_page() -> void:
	for b in cards:
		remove_child(b)
		b.queue_free()
	cards.clear()
	grades.clear()
	page=Main.shop_page
	offers=offers_at(page)
	var peek:=Main.foresight() and page==0 and Main.sold.is_empty()
	var following:=offers_at(1) if peek else []
	var names:=PackedStringArray()
	for i in range(3):
		if peek:
			var k:int=following[i]
			var g:=grade_at(page+1,i)
			names.append(Main.money("%s%s %d金") % [Main.QUALITIES[g] if card_id(k)>=0 else "",NAMES[k],fee(k,g)])
		var b:=Button.new()
		b.position=Vector2(326+i*438,350)
		b.size=Vector2(392,438)
		b.pivot_offset=b.size*0.5
		b.flat=true
		b.disabled=true
		b.visible=false
		for state in ["normal","disabled","hover","pressed","focus"]:
			b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		add_child(b)
		cards.append(b)
		grades.append(grade_at(page,i))
		b.pressed.connect(take.bind(i))
		b.mouse_entered.connect(hover.bind(i))
	preview.text="先见  ·  下一组    "+"   /   ".join(names) if peek else ""
	preview.visible=peek
	next_page.text="免费换一组" if page==0 else "刷新已用完"
	next_page.disabled=true
	elapsed=0.0
	chosen=-1
	unlocked=false
	status.text="数字 1–3 选购一张    ·    R 免费换组    ·    Esc 返回"
	update_balance()

func update_balance() -> void:
	balance.text=Main.money("第 %d 波     /     余额 %d 金币     /     卡槽 %d/%d     /     第 %d 组") % [wave,player.gold,Main.deck.size(),Main.capacity,page+1]
	for i in range(3):
		var b:=cards[i]
		for l in b.get_children():
			b.remove_child(l)
			l.queue_free()
		var id:int=offers[i]
		var c:=card_id(id)
		var g:int=grades[i]
		var note:="冰冻 3 秒" if id==5 else "卡槽上限 +1"
		var top:="一次性道具"
		var col:=GOLD
		if c>=0:
			col=Color(PALETTE[g])
			top="%s   ·   已有 %d 张" % [Main.QUALITIES[g],Main.copies[c][g]]
			if c==8:
				note="宝箱出现率 +%d%%"%(2*(g+1))
			elif c==6:
				note="闪避冷却 -%.2f 秒"%(0.15*(g+1))
			elif c==7:
				note="每波连击刷新 +%d 次"%(g+1)
			else:
				note="每秒耗能 %.1f%%" % (5-0.5*(g+1)) if c==5 else "%s +%d" % [Main.money(Main.BONUSES[c]),Main.UNITS[c]*(g+1)]
		label_at(b,"[%d]   "%(i+1)+top,0,12,392,23,col)
		var hint:="放入快捷栏" if id==5 else "立即扩槽"
		if c>=0:
			hint="自动装备" if Main.deck.size()<Main.capacity else "存入收藏"
			if Main.deck.has(c) and Main.deck.size()>=Main.capacity and Main.grades_for(c)[Main.deck.count(c)-1]<g+1: hint="替换低品质"
			var total:=0
			for stack in Main.copies: total+=int(stack[g])
			if total>=2 and g<4: hint+="   ·   同品质可合成"
			if (c>=5 and Main.equipped_power(c)>=5) or (c==6 and player.dash_period()<=1.2) or (c==7 and player.reset_limit()>=6) or (c==8 and Main.chest_rate(wave+1)>=0.4): hint="当前已达上限"
		label_at(b,hint,0,316,392,20,MINT)
		label_at(b,NAMES[id],0,218,392,37,PAPER)
		label_at(b,note,0,283,392,27,col)
		var cost:=fee(id,g)
		var msg:=Main.money("购买 %d 金   ·   余 %d")%[cost,player.gold-cost]
		if Main.sold.has(i):
			msg="已购"
		elif not Main.sold.is_empty():
			msg="本波已选"
		elif id==5 and not Main.pack.has(-1):
			msg="背包已满"
		elif id==6 and Main.capacity>=5:
			msg="卡槽已满"
		elif player.gold<cost:
			msg=Main.money("%d 金   ·   还差 %d")%[cost,cost-player.gold]
		label_at(b,msg,0,357,392,25,INK)
		b.disabled=not unlocked or not msg.begins_with("购买")
	next_page.disabled=not unlocked or page>=1 or not Main.sold.is_empty()
	if not Main.sold.is_empty():
		next_page.text="本波已选"
		preview.hide()
		status.text="本波已选，下一波再来"

func hover(i:int) -> void:
	if unlocked and not cards[i].disabled:
		cards[i].grab_focus()

func persist(note:String) -> void:
	Main.card_saved=Main.save_game(player,wave+1,false)
	status.text=note if Main.card_saved else "本次变更已生效，请重试存档"
	claimed.emit(note)

func refresh_page() -> void:
	if blocked() or not unlocked or Main.shop_page!=page or page>=1 or not Main.sold.is_empty():
		return
	Main.shop_page+=1
	build_page()
	persist(Main.money("已刷新  ·  余额 %d 金币")%player.gold)

func take(i:int) -> void:
	if blocked() or not unlocked or page!=Main.shop_page or not Main.sold.is_empty() or cards[i].disabled:
		return
	var id:int=offers[i]
	var g:int=grades[i]
	var cost:=fee(id,g)
	if player.gold<cost or (id==5 and not Main.pack.has(-1)) or (id==6 and Main.capacity>=5):
		return
	Main.sold.append(i)
	Main.card_wave=wave
	player.gold-=cost
	if id==5:
		Main.pack[Main.pack.find(-1)]=3
	elif id==6:
		Main.capacity+=1
	else:
		Main.add_copy(player,card_id(id),g)
	chosen=i
	burst=0.0
	Main.card_note="已购 "+NAMES[id]+Main.money("  ·  余额 %d 金币")%player.gold
	update_balance()
	persist(Main.card_note)
	SoundManager.play_sfx("equip",-8)

func _input(event:InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo or blocked(): return
	var pick: int=[KEY_1,KEY_2,KEY_3,KEY_R].find(event.keycode)
	if pick<0: return
	get_viewport().set_input_as_handled()
	if pick==3: refresh_page()
	else: take(pick)

func blocked() -> bool:
	return get_tree().current_scene.pause_layer.visible or is_queued_for_deletion()

func _process(delta:float) -> void:
	if blocked():
		return
	elapsed+=delta
	if not unlocked and elapsed>=0.78:
		unlocked=true
		update_balance()
		for b in cards:
			if not b.disabled:
				b.grab_focus()
				break
	if chosen>=0:
		burst+=delta
		if burst>=0.82:
			chosen=-1
	for i in range(3):
		var t:=clampf((elapsed-0.32-i*0.11)/0.22,0,1)
		cards[i].visible=t>0
		cards[i].scale.x=sin(t*PI*0.5)
		cards[i].modulate.a=0.65 if Main.sold.has(i) else 1.0
	queue_redraw()

func box(x: float,y: float,w: float,h: float,c: Color) -> void:
	draw_rect(Rect2(roundf(x),roundf(y),w,h),c)

func _draw() -> void:
	if cards.size()!=3:
		return
	box(0,0,1920,1080,Color("#090d20f5"))
	var accent := GOLD if boss else MINT
	for k in range(65):
		box((k*163)%1920,1080-fmod(k*k*41+elapsed*32,1080),5,5,Color(accent,0.35))
	box(226,96,1468,898,INK)
	box(246,82,1428,892,Color("#454565"))
	box(258,94,1404,862,Color("#272942"))
	box(280,106,1360,830,Color("#141b30"))
	for x in [253,1667]:
		for y in [171,887]:
			for z in range(8):
				var v := Vector2.RIGHT.rotated(z*PI/4+elapsed*0.65)*36
				box(x+v.x-10,y+v.y-10,20,20,Color("#8084a7"))
			draw_circle(Vector2(x,y),35,Color("#8084a7"))
			draw_circle(Vector2(x,y),23,INK)
			box(x-9,y-9,18,18,accent)
		for n in range(14):
			box(x-9,272+n*39,18,23,accent if (n+int(elapsed*6))%7 < 3 else Color("#525477"))
	for j in range(38):
		box(354+j*32,292,26,16,accent if j<elapsed*56 else Color("#3e445e"))
	for i in range(3):
		var x: int = 326+438*i
		var active: bool = cards[i].has_focus() or chosen==i
		var hue:=Color(PALETTE[grades[i]]) if card_id(offers[i])>=0 else GOLD
		var edge:=hue if active else hue.darkened(0.35)
		var phase := clampf((elapsed-0.32-i*0.11)/0.22,-1.0,1.0)
		var half := roundf(196*absf(sin(phase*PI*0.5)))
		var left := x+196-half
		box(left-5,352,2*half+10,446,INK)
		box(left,350,half*2,438,edge)
		if half<9:
			continue
		box(left+7,357,half*2-14,424,Color("#232e49") if active else Color("#1b2239"))
		if phase<=0:
			var unit := half/14
			for r in range(-12,13):
				var span := 12-absi(r)
				box(x+196-unit*span,562+r*14,unit*span*2,14,Color("#554887") if r%2 else Color("#7364a7"))
				if absi(r)<6:
					var star := 1 if absi(r)>2 else 2 if r else 6
					box(x+196-star*unit,562+r*14,2*star*unit,14,GOLD)
			continue
		if phase<1:
			continue
		for corner in [x+14,x+350]:
			box(corner,366,28,6,edge)
			box(corner,766,28,6,edge)
		var c:=card_id(offers[i])
		var rank:int=grades[i]+1 if c>=0 else 0
		for n in range(5 if rank else 0):
			box(x+139+n*24,547,18,7,GOLD if n<rank else Color("#434663"))
		box(x+35,695,322,60,edge if active else Color("#999fbc"))
		var id: int = offers[i]
		var center := Vector2(x+196,468+roundf(4*sin(elapsed*3+i)))
		for j in range(-6,7):
			var width_px := 96-5*absi(j)
			box(center.x-width_px,center.y+j*13-6,width_px*2,13,Color(hue,0.08))
		var base: Color = Color(["ff8751","fa5b83","ffbe46","58dbdf","c28aff","84fafa","ffd962","ffe27d","ff8793","5be2c4","72ffe4","a8ebff","ffaaec","ffc650"][id])
		for a in range(9):
			for b in range(9):
				var pixel: String = PIXELS[[0,1,2,3,4,5,6,2,1,3,7,3,2,6][id]][a][b]
				if pixel!=".":
					box(center.x-72+b*16,center.y-72+a*16,16,16,{"x":INK,"o":base.darkened(0.4),"+":base,"#":PAPER}[pixel])
		if chosen == i:
			for n in range(44):
				var d := Vector2.RIGHT.rotated(n*TAU/44.0)*(80+burst*(125+n%6*32))
				box(center.x+d.x,center.y+d.y,10,10,Color(accent,1.0-burst))
