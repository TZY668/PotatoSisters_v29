extends Control
const UI=preload("res://ui/sky.gd")
const Ink=preload("res://ui/ink.gd")
const Cards=preload("res://ui/card_album.gd")
const Goods=preload("res://ui/item_icon.gd")
const PAPER=Color("#fff4d6")
const MUTED=Color("#b0bfd3")
const GOLD=Color("#ffcc72")
const TEAL=Color("#77efd2")
const RED=Color("#ff9681")
const NIGHT=Color("#0b1325")
var arena
var page:=0
var selected:=0
var tabs:Array[Button]=[]
var tiles:Array[Button]=[]
var buy:=Button.new()
var extra:=Button.new()
var expand:=Button.new()
var badge:Array[Texture2D]=[]
var info:Array[Dictionary]=[]
var status:=""
var pulse:=0.0
var currency:="金币"
func button(b:Button,s:String,r:Rect2,fn:Callable) -> void:
	b.text=s
	b.position=r.position
	b.size=r.size
	b.pressed.connect(fn)
	UI.style(b,false,26,TEAL)
	add_child(b)
func _ready() -> void:
	name="Outfitter"
	size=Vector2(1920,1080)
	mouse_filter=MOUSE_FILTER_STOP
	texture_filter=TEXTURE_FILTER_NEAREST
	for i in range(4):
		var b:=Button.new()
		button(b,["属性饰品","随身道具","星光卡铺","卡槽管理"][i],Rect2(62+306*i,148,290,86),arena._tab.bind(i))
		tabs.append(b)
	for i in range(9):
		badge.append(Cards.icon(i))
		var b:=Button.new()
		b.flat=true
		b.focus_mode=FOCUS_NONE
		b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		for st in ["normal","hover","pressed","focus"]:
			b.add_theme_stylebox_override(st,StyleBoxEmpty.new())
		add_child(b)
		b.draw.connect(tile.bind(i))
		b.pressed.connect(choose.bind(i))
		b.mouse_entered.connect(b.queue_redraw)
		b.mouse_exited.connect(b.queue_redraw)
		tiles.append(b)
	button(buy,"",Rect2(1331,737,479,98),commit)
	button(extra,"卸下一张",Rect2(1331,851,204,76),remove_card)
	button(expand,"",Rect2(1549,851,261,76),arena.expand_slots)
	button(Button.new(),"返回   Esc",Rect2(1591,36,265,79),arena._close_pet_shop)
	set_process(false)
func browse(id:int) -> void:
	page=id
	selected=0
	status=""
	currency=Main.money("金币")
	if page==3:
		for i in range(9):
			if not Main.grades_for(i).is_empty():
				selected=i
				break
	for i in range(4):
		var b:=tabs[i]
		b.disabled=i==2 and (not arena.get_node("scene_update").visible or is_instance_valid(arena.get_node("scene_update").station))
		b.text=("卡铺 · 结算开放" if b.disabled else "星光卡铺") if i==2 else b.text
		UI.style(b,i==id,26,TEAL)
	refresh()
	grab_action()
func grab_action() -> void:
	if not buy.disabled: buy.grab_focus()
	elif extra.visible and not extra.disabled: extra.grab_focus()
	else: tabs[page].grab_focus()
func choose(i:int) -> void:
	selected=i
	status=""
	refresh()
	grab_action()
func _input(e:InputEvent) -> void:
	if not is_visible_in_tree() or not e is InputEventKey or not e.pressed or e.echo: return
	var i:int=e.keycode-KEY_1
	if i>=0 and i<info.size():
		get_viewport().set_input_as_handled()
		choose(i)
func commit() -> void:
	if not is_visible_in_tree() or buy.disabled or pulse>0.22: return
	arena._select_row(arena.SHOP_ROWS[selected])
func remove_card() -> void:
	if pulse<=0.22: arena.unequip_one(selected)
func receipt(note:String) -> void:
	status=note
	pulse=0.50
	refresh()
	set_process(true)
func _process(dt:float) -> void:
	pulse=maxf(0,pulse-dt)
	queue_redraw()
	if pulse==0: set_process(false)
func describe(n:int) -> Dictionary:
	var p:Player=arena.player
	var d:={"title":"","pic":badge[n],"tag":"","detail":"","change":"","block":"","price":0,"accent":TEAL,"sub":""}
	if page==0:
		var id:int=arena.accessory_index(n)
		var item:Array=arena.ITEMS[id]
		var count:=int(Main.stock.get(id,0))
		d.title=item[0].split(" · ")[-1]
		d.detail=Main.money(item[1].split("，")[0])
		d.tag=("职业专属" if n==4 else "持有")+"  "+str(count)+(" / 5" if n>=4 else "")
		d.pic=badge[[0,1,3,4,6,8][n]]
		d.price=arena.price(id)
		d.accent=Color(["ff957b","ff9ab6","90f3df","a7c7ff","ffcc72","caa7ff"][n])
		d.sub="本局常驻    ·    同款下次 +4 "+currency
		if n==4:
			d.pic=Ink.texture(["bow","sword","pistol","staff","volt","jade"][Main.job],GOLD)
			d.sub=Main.JOBS[Main.job]+"专属    ·    最多持有 5 件"
		if n<4:
			var current:=int(p.get(item[2]))
			d.change="%d    →    %d"%[current,current+item[3]]
		elif count>=5:
			d.block="已达持有上限"
			d.change="5 / 5"
		elif n==5:
			var luck:=roundi(Main.chest_rate(arena.game_ui.now_round_num+1)*100)
			d.change="下波 %d%%   →   %d%%"%[luck,mini(40,luck+3)]
			d.sub="每件 +3%    ·    总上限 40%"
		else:
			var increase:int=[8,32,6,12,26,5][Main.job]
			var unit:String="%" if Main.job in [0,2,5] else " 像素"
			d.change="%d%s   →   %d%s"%[count*increase,unit,(count+1)*increase,unit]
	elif page==1:
		d.title=Main.GOODS[n][0]
		d.pic=Goods.picture(n)
		d.accent=Color(Goods.TINT[n])
		d.price=arena.cost(n)
		d.detail=Main.GOODS[n][1]
		var empty:=Main.pack.find(-1)
		d.tag="携带  ×%d"%Main.pack.count(n)
		d.sub="战斗中点击快捷格，或按对应数字键"
		d.change="放入快捷格  %d"%(empty+1) if empty>=0 else "没有空位"
		if n==4:
			d.tag="已开  %d / 5"%Main.pack.size()
			d.sub="买下立即扩容，不占用快捷格"
			d.change="%d 格    →    %d 格"%[Main.pack.size(),mini(5,Main.pack.size()+1)]
			if Main.pack.size()>=5: d.block="已扩至 5 格"
		elif empty<0: d.block="背包已满"
	else:
		var stack:=Main.grades_for(n)
		var count:=Main.deck.count(n)
		var power:=Main.equipped_power(n)
		d.title=Main.TITLES[n]
		d.tag="装备 %d / 持有 %d"%[count,stack.size()]
		d.accent=Color(Main.HUES[stack[0]-1]) if not stack.is_empty() else MUTED
		d.detail=Main.money(["基础伤害","生命上限","每次拾金","移动速度","每次拾取经验","子弹时间每秒耗能","闪避冷却缩短","每波连击刷新","宝箱出现率加成"][n])
		var next:=power
		if count<stack.size(): next+=int(stack[count])
		if n>=5: next=mini(5,next)
		d.change=effect(n,power)+"   →   "+effect(n,next)
		d.sub="优先装备高品质    ·    卸下最低品质"
		if stack.is_empty(): d.block="尚未获得"
		elif count>=stack.size(): d.block="已全部装备"
		elif Main.deck.size()>=Main.capacity: d.block="请先卸卡或扩槽"
		elif next==power: d.block="该效果已满级"
		else: d.sub="下一张    "+Main.QUALITIES[stack[count]-1]+"    Lv.%d"%stack[count]
		if d.block!="": d.change="当前   "+effect(n,power)
	if page!=3 and d.block=="" and p.gold<d.price: d.block="还差 %d %s"%[d.price-p.gold,currency]
	return d
func effect(i:int,k:int) -> String:
	match i:
		5: return "%.1f%%"%(5-0.5*k)
		6: return "%.2f 秒"%(0.15*k)
		7: return "+%d 次"%k
		8: return "+%d%%"%(k*2)
	return "+%d"%(k*Main.UNITS[i])
func refresh() -> void:
	info.clear()
	var short:=page==3
	for i in range(9):
		var b:=tiles[i]
		b.visible=short or i<6
		if not b.visible: continue
		b.position=Vector2(62+(i%3)*408,260+floori(i/3.0)*(212 if short else 318))
		b.size=Vector2(392,196 if short else 302)
		info.append(describe(i))
		b.queue_redraw()
	var d:=info[selected]
	buy.disabled=d.block!=""
	buy.text=d.block if buy.disabled else "装备一张" if short else "购买     %d %s"%[d.price,currency]
	UI.style(buy,true,31,GOLD)
	extra.visible=short
	expand.visible=short
	extra.disabled=not Main.deck.has(selected)
	expand.disabled=Main.capacity>=5 or arena.player.gold<Main.expand_price()
	expand.text="卡槽已满" if Main.capacity>=5 else "扩槽  %d %s"%[Main.expand_price(),currency]
	UI.style(extra,false,24,TEAL)
	UI.style(expand,false,23,TEAL)
	queue_redraw()
func text_at(p:CanvasItem,s:String,x:int,y:int,w:int,px:int,c:Color,center:=false) -> void:
	var face:Font=preload("res://art/tianwai.res")
	while px>16 and face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w: px-=1
	p.draw_string(face,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,w,px,c)
func picture(p:CanvasItem,tex:Texture2D,center:Vector2,span:float) -> void:
	var dim:=tex.get_size()*minf(span/tex.get_width(),span/tex.get_height())
	p.draw_texture_rect(tex,Rect2((center-dim/2).round(),dim.round()),false)
func tile(i:int) -> void:
	if i>=info.size(): return
	var b:=tiles[i]
	var d:=info[i]
	var c:Color=d.accent
	var h:=b.size.y
	var active:=selected==i
	var r:=Rect2(Vector2.ZERO,b.size)
	Ink.plate(b,r,c if active else Color("#7285aa") if b.is_hovered() else Color("#32415f"))
	b.draw_rect(r.grow(-7),Color("#17253f").lerp(c,0.14 if active else 0.04 if b.is_hovered() else 0.0))
	b.draw_rect(Rect2(10,10,5,h-20),c if active else Color("#384965"))
	text_at(b,"%02d"%(i+1),30,43,58,21,MUTED)
	text_at(b,d.tag,114,43,253,22,c,true)
	if page==3:
		picture(b,d.pic,Vector2(73,110),70)
		text_at(b,d.title,133,102,247,30,PAPER)
		text_at(b,d.detail,133,150,247,22,MUTED)
		for j in range(mini(5,Main.equipped_power(i))): b.draw_rect(Rect2(130+34*j,166,26,5),c)
	else:
		b.draw_circle(Vector2(195,107),58,Color(c,0.09))
		picture(b,d.pic,Vector2(195,107),91)
		text_at(b,d.title,7,201,378,31,PAPER,true)
		text_at(b,d.detail,10,237,372,21,MUTED,true)
		var amount:String="%d %s"%[d.price,currency]
		if d.block!="" and not d.block.begins_with("还差"): amount=d.block
		text_at(b,amount,8,280,376,26,GOLD if d.block=="" else RED,true)
func _draw() -> void:
	if info.is_empty(): return
	var d:=info[selected]
	var c:Color=d.accent
	draw_rect(Rect2(Vector2.ZERO,size),NIGHT)
	for i in range(60):
		draw_rect(Rect2(i*32,0,32,8),TEAL if i%2 else Color("#317887"))
	text_at(self,"战备商店",62,94,330,55,PAPER)
	text_at(self,"%s    /    第 %d 波"%[Main.JOBS[Main.job],arena.game_ui.now_round_num],370,90,440,29,MUTED)
	text_at(self,"余额    %d %s"%[arena.player.gold,currency],1132,93,430,36,GOLD,true)
	Ink.plate(self,Rect2(1290,148,566,888),c)
	text_at(self,"选中商品" if page!=3 else "卡牌详情",1330,208,310,25,c)
	text_at(self,"0%d / 0%d"%[selected+1,info.size()],1640,208,173,23,MUTED,true)
	var center:=Vector2(1572,351)
	for i in range(3):
		draw_rect(Rect2(center-Vector2(145-i*12,95+i*8),Vector2(290-i*24,190+i*16)),Color(c,0.045))
	for side in [-1,1]:
		for k in range(4):
			draw_rect(Rect2(center+Vector2(side*(185+18*k),38-16*k),Vector2(6,6)),c)
	picture(self,d.pic,center-Vector2(0,roundf(19*pulse)),157)
	text_at(self,d.title,1305,510,535,39,PAPER,true)
	text_at(self,d.detail,1305,562,535,26,c,true)
	text_at(self,d.change,1305,624,535,32,TEAL,true)
	text_at(self,d.sub,1305,679,535,22,MUTED,true)
	if page!=3:
		var after:int=arena.player.gold-d.price
		var txt:String="购买后余额     %d %s"%[after,currency] if not buy.disabled else d.block
		text_at(self,txt,1305,894,535,26,GOLD if not buy.disabled else RED,true)
	else:
		var grades:=Main.grades_for(selected)
		var list:PackedStringArray=[]
		for j in range(5):
			if grades.has(j+1): list.append(Main.QUALITIES[j]+"×"+str(grades.count(j+1)))
		text_at(self,"   ".join(list),1305,969,535,20,MUTED,true)
	Ink.plate(self,Rect2(62,904,1208,132),Color("#42547a"))
	text_at(self,"出战卡槽" if page==3 else "快捷背包",94,958,200,27,PAPER)
	text_at(self,"%d / %d"%[Main.deck.size(),Main.capacity] if page==3 else "%d / %d"%[Main.pack.size()-Main.pack.count(-1),Main.pack.size()],94,1001,173,23,TEAL)
	for j in range(5):
		var pos:=Vector2(281+j*98,930)
		Ink.plate(self,Rect2(pos,Vector2(81,81)),Color("#42547a"))
		var idx:=int(Main.deck[j]) if page==3 and j<Main.deck.size() else int(Main.pack[j]) if page!=3 and j<Main.pack.size() else -1
		if idx>=0: picture(self,badge[idx] if page==3 else Goods.picture(idx),pos+Vector2(41,41),56)
		else: text_at(self,"锁" if j>=(Main.capacity if page==3 else Main.pack.size()) else str(j+1),int(pos.x),983,81,23,MUTED,true)
	if status!="":
		text_at(self,status,770,979,480,23,TEAL,true)
	else:
		text_at(self,"点击商品查看详情",770,960,480,24,PAPER,true)
		text_at(self,"数字键选择    /    ← → 切换分类",770,1001,480,21,MUTED,true)
	for i in range(12):
		if pulse<=0: break
		var at:=center+Vector2.from_angle(TAU*i/12)*(212-pulse*223)
		draw_rect(Rect2(at,Vector2(8,8)),Color(GOLD,pulse*2))
