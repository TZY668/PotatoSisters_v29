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
var bag_buttons:Array[Button]=[]
var recycle_slot:=-1
var recycle_id:=-1
var shown:Dictionary={}
var cancel:=Button.new()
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
	# Selling always takes a second action in the detail pane. The bag is read-only outside its tab.
	for i in range(5):
		var b:=Button.new()
		b.flat=true
		b.focus_mode=FOCUS_NONE
		b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		for st in ["normal","hover","pressed","focus","disabled"]:
			b.add_theme_stylebox_override(st,StyleBoxEmpty.new())
		b.position=Vector2(272+i*98,922)
		b.size=Vector2(97,98)
		add_child(b)
		b.pressed.connect(inspect_slot.bind(i))
		bag_buttons.append(b)
	button(cancel,"取消回收",Rect2(1331,850,479,77),cancel_sale)
	button(buy,"",Rect2(1331,737,479,98),commit)
	button(extra,"卸下一张",Rect2(1331,851,204,76),remove_card)
	button(expand,"",Rect2(1549,851,261,76),arena.expand_slots)
	button(Button.new(),"返回   Esc",Rect2(1591,36,265,79),arena._close_pet_shop)
	set_process(false)
func browse(id:int) -> void:
	page=id
	recycle_slot=-1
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
func inspect_slot(i:int) -> void:
	if page!=1 or i<0 or i>=Main.pack.size() or int(Main.pack[i])<0: return
	if i==recycle_slot:
		cancel_sale()
		return
	recycle_slot=i
	recycle_id=Main.pack[i]
	status=""
	refresh()
	buy.grab_focus()
func cancel_sale() -> void:
	recycle_slot=-1
	status=""
	refresh()
	grab_action()
func choose(i:int) -> void:
	if i<0 or i>=info.size(): return
	recycle_slot=-1
	selected=i
	status=""
	refresh()
	grab_action()
func _input(e:InputEvent) -> void:
	if not is_visible_in_tree() or not e is InputEventKey or not e.pressed or e.echo: return
	if recycle_slot>=0 and e.keycode==KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		cancel_sale()
		return
	var i:int=e.keycode-KEY_1
	if i>=0 and i<info.size():
		get_viewport().set_input_as_handled()
		choose(i)
func commit() -> void:
	if not is_visible_in_tree() or buy.disabled or pulse>0.22: return
	if recycle_slot>=0:
		var slot:=recycle_slot
		recycle_slot=-1
		arena.recycle_item(slot,recycle_id)
		refresh()
		grab_action()
		return
	arena._select_row(arena.SHOP_ROWS[selected])
func remove_card() -> void:
	if pulse<=0.22: arena.unequip_one(selected)
func receipt(note:String) -> void:
	recycle_slot=-1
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
		var cap:int=arena.item_limit(id)
		d.title=item[0].split(" · ")[-1]
		d.detail=Main.money(item[1].split("，")[0])
		d.tag="持有 %d"%count if not cap else "%d / %d"%[count,cap]
		d.pic=Goods.tile(9+n)
		d.price=arena.price(id)
		d.accent=Color(["ff957b","7af5ba","8adfff","cda4ff","ffcc72","87ccff","ffdc8a","ff9f80","d1afff"][n])
		d.block=arena.block_purchase(n,false)
		d.sub="本局常驻    ·    下件 %d %s"%[d.price+4,currency]
		if n<4:
			var current:=int(p.get(item[2]))
			if n==3:
				current+=1+p.pet_exp_bonus+int(Main.path_for(arena.game_ui.now_round_num)==1)
				d.detail=Main.money("拾取经验 +1")
				d.sub=Main.money("每次拾取的经验，含伙伴与路线加成")
			d.change="%d    →    %d"%[current,current+item[3]]
		elif n==4:
			var kind:String=p.now_weapons.get_child(0).weapon_type if Main.job==2 and p.now_weapons.get_child_count()>0 else "pistol"
			d.pic=Ink.texture(["bow","sword",kind,"staff","volt","jade"][Main.job],GOLD)
			d.sub=Main.JOBS[Main.job]+"专属    ·    本局常驻"
			if Main.job==2: d.sub="按首把枪的射击间隔预览，所有枪生效"
			if Main.job in [0,2,5]:
				d.change="%.3f 秒   →   %.3f 秒"%[Main.arm_interval(kind,count),Main.arm_interval(kind,mini(cap,count+1))]
			else:
				d.change="%d   →   %d 像素"%[Main.arm_reach(count),Main.arm_reach(mini(cap,count+1))]
		elif n==5:
			var luck:=roundi(Main.chest_rate(arena.game_ui.now_round_num+1)*100)
			d.detail="宝箱出现率 +3%"
			d.change="下波 %d%%   →   %d%%"%[luck,mini(40,luck+3)]
			d.sub="含当前路线与卡牌加成，总上限 40%"
		elif n==6:
			d.change="每波可触发 1 次"
			d.sub="满血时不消耗机会，受伤后仍可触发"
			if Main.relic("last_bell")==arena.game_ui.now_round_num: d.change="本波已触发"
		elif n==7:
			d.change="%d   →   %d 像素"%[Main.burst_radius(count),Main.burst_radius(mini(count+1,cap))]
			d.sub="扩大落地清弹和伤害范围，不延长位移"
		else:
			d.detail="每 5 连击回复 10 剑意" if Main.job==5 else "每 5 连击回能 8%"
			d.change="连续 10 击    +20 剑意" if Main.job==5 else "连续 10 击    +16% 能量"
			d.sub="每到 5 的倍数触发，断连后重新计数"
		if cap>0 and count>=cap and n not in [6,8]: d.change="已满级    %d / %d"%[count,cap]
	elif page==1:
		d.title=Main.good_title(n)
		d.pic=Goods.picture(n)
		d.accent=Color(Goods.TINT[n])
		d.price=arena.cost(n)
		d.detail=Main.good_effect(n)
		d.block=arena.block_purchase(n,true)
		var empty:=Main.pack.find(-1)
		d.tag="携带 ×%d"%Main.pack.count(n)
		d.sub=["满血时保留，可在战斗中使用","多次使用可延长保护时间","重复使用延长时间，移速不叠加","同时冻结敌人与敌方弹幕","立即扩容，本身不占快捷格","能量已满时保留","闪避过程中或已就绪时保留","只清除飞行中的敌弹，无目标时保留","剑意满时保留" if Main.job==5 else "首领战后解锁，技能就绪时保留"][n]
		d.change="放入快捷格  %d"%(empty+1) if empty>=0 else "先点下方道具回收"
		if n==4:
			d.tag="已开 %d / 5"%Main.pack.size()
			d.change="%d 格    →    %d 格"%[Main.pack.size(),mini(5,Main.pack.size()+1)]
		elif n==8 and Main.job!=5 and not Main.active_ready(): d.change="首领战后可购买"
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
		b.visible=true
		b.position=Vector2(62+(i%3)*408,260+floori(i/3.0)*212)
		b.size=Vector2(392,196)
		info.append(describe(i))
		b.queue_redraw()
	for i in range(5):
		bag_buttons[i].visible=page==1 and i<Main.pack.size() and Main.pack[i]>=0
	if recycle_slot>=0 and (recycle_slot>=Main.pack.size() or Main.pack[recycle_slot]!=recycle_id): recycle_slot=-1
	cancel.visible=recycle_slot>=0
	shown=info[selected]
	if recycle_slot>=0:
		shown=info[recycle_id].duplicate()
		shown.block=""
		shown.price=floori(arena.cost(recycle_id)*0.5)
		shown.change="回收后余额  %d %s"%[arena.player.gold+shown.price,currency]
		shown.sub="仅移除第 %d 格的这一件，返还半价"%(recycle_slot+1)
	var d:=shown
	buy.disabled=d.block!=""
	buy.text=d.block if buy.disabled else "装备一张" if short else "购买     %d %s"%[d.price,currency]
	if recycle_slot>=0: buy.text="确认回收   +%d %s"%[d.price,currency]
	UI.style(buy,true,30,RED if recycle_slot>=0 else GOLD)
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
	var active:=selected==i and recycle_slot<0
	var r:=Rect2(Vector2.ZERO,b.size)
	Ink.plate(b,r,c if active else Color("#7285aa") if b.is_hovered() else Color("#32415f"))
	b.draw_rect(r.grow(-7),Color("#17253f").lerp(c,0.14 if active else 0.04 if b.is_hovered() else 0.0))
	b.draw_rect(Rect2(10,10,5,h-20),c if active else Color("#384965"))
	var faded:bool=d.block!="" and not d.block.begins_with("还差")
	var hue:=Color(c,0.62 if faded else 1.0)
	b.draw_circle(Vector2(75,85),50,Color(c,0.09))
	picture(b,d.pic,Vector2(75,85),80)
	text_at(b,"%d"%(i+1),23,33,31,19,hue)
	text_at(b,d.title,142,64,230,31,PAPER if not faded else MUTED)
	text_at(b,d.detail,142,105,231,22,c if active else MUTED)
	b.draw_rect(Rect2(24,130,344,2),Color(c,0.19))
	text_at(b,d.tag,28,169,172 if page==3 else 121,22,hue)
	if page==3:
		for j in range(mini(5,Main.equipped_power(i))): b.draw_rect(Rect2(211+32*j,156,23,7),c)
	else:
		var amount:String=d.block if faded else "%d %s"%[d.price,currency]
		text_at(b,amount,144,169,226,25,GOLD if d.block=="" else MUTED if faded else RED,true)
func _draw() -> void:
	if info.is_empty(): return
	var d:=shown
	var c:Color=d.accent
	draw_rect(Rect2(Vector2.ZERO,size),NIGHT)
	for i in range(60):
		draw_rect(Rect2(i*32,0,32,8),TEAL if i%2 else Color("#317887"))
	text_at(self,"战备商店",62,94,330,55,PAPER)
	text_at(self,"%s    /    第 %d 波"%[Main.JOBS[Main.job],arena.game_ui.now_round_num],370,90,440,29,MUTED)
	text_at(self,"余额    %d %s"%[arena.player.gold,currency],1132,93,430,36,GOLD,true)
	Ink.plate(self,Rect2(1290,148,566,888),c)
	text_at(self,"回收确认" if recycle_slot>=0 else "商品详情" if page!=3 else "卡牌详情",1330,208,310,25,c)
	text_at(self,"第 %d 格"%(recycle_slot+1) if recycle_slot>=0 else "%02d / %02d"%[selected+1,info.size()],1640,208,173,23,MUTED,true)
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
		if recycle_slot<0:
			text_at(self,txt,1305,894,535,26,GOLD if not buy.disabled else RED,true)
			var hint:="本局常驻，购买后自动生效" if page==0 else "战斗中点快捷格或按数字 1–5 使用"
			if page==0 and selected in [4,6,7,8]: hint="本局持有    "+d.tag
			text_at(self,hint,1305,968,535,23,MUTED,true)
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
		Ink.plate(self,Rect2(pos,Vector2(81,81)),RED if j==recycle_slot else Color("#42547a"))
		var idx:=int(Main.deck[j]) if page==3 and j<Main.deck.size() else int(Main.pack[j]) if page!=3 and j<Main.pack.size() else -1
		if idx>=0: picture(self,badge[idx] if page==3 else Goods.picture(idx),pos+Vector2(41,41),56)
		else: text_at(self,"锁" if j>=(Main.capacity if page==3 else Main.pack.size()) else str(j+1),int(pos.x),983,81,23,MUTED,true)
	if status!="":
		text_at(self,status,770,979,480,23,TEAL,true)
	else:
		text_at(self,"点背包中的道具可半价回收" if page==1 else "点选商品查看效果" if page==0 else "先选卡牌，再装备或卸下",770,960,480,24,PAPER,true)
		text_at(self,"确认后才会扣款或移除物品" if Main.mobile_lite else "数字 1–9 选择    /    ← → 切换分类",770,1001,480,21,MUTED,true)
	for i in range(12):
		if pulse<=0: break
		var at:=center+Vector2.from_angle(TAU*i/12)*(212-pulse*223)
		draw_rect(Rect2(at,Vector2(8,8)),Color(GOLD,pulse*2))
