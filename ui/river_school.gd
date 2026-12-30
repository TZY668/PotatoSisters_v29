extends Control
signal leaving
const UI=preload("res://ui/sky.gd")
const Ink=preload("res://ui/ink.gd")
const SEA=Color("#8bf5db")
const GOLD=Color("#ffda88")
const PAPER=Color("#fff1d6")
const NIGHT=Color("#081724")
const ROSE=Color("#ffac96")
const TITLES=["回澜","断潮","同舟"]
const DETAILS=[
	"踏云时放出三把追剑，优先分击近敌。\n只有一个敌人，三剑就一齐追它。\n附近没有敌人，保留剑灯。",
	"击败第一个首领后解锁一剑开天。\n满灯召下金色巨剑，斩击加宽 50%。\n落剑基础伤害提高 65%，沿途清弹。",
	"满 100 剑意时开启万剑归宗。\n剑雨将尽时，双剑交错斩落。\n最后一轮的基础伤害变为三倍。"]
const HUES=[Color("#ff968e"),GOLD,SEA]
const ORIGIN=["旧渡口传下来的双结。","取自一艘旧船的铜铃。","拴在剑首的一枚白羽。"]
var hero:Player
var wave:=0
var sample:=0
var shift:=0.0
var tick:=-1
var stage:Control
var tabs:Array[Button]=[]
var offers:Array[Button]=[]
var title:Label
var note:Label
var money:Label
var outcome:Label
var sim:Node2D
var actor:=0
var prev:Control
var done:=false
var confirmation:=-1
func words(t:String,x:int,y:int,w:int,h:int,px:int,c:Color=UI.TEXT,center:=false) -> Label:
	return UI.words(self,t,Rect2(x,y,w,h),px,c,center)
func make(s:String,r:Rect2,fn:Callable) -> Button:
	var b:=Button.new()
	b.text=s
	b.position=r.position
	b.size=r.size
	UI.style(b,false,27,SEA)
	b.pressed.connect(fn)
	add_child(b)
	return b
func _ready() -> void:
	name="RiverSchool"
	z_index=20
	size=Vector2(1920,1080)
	texture_filter=TEXTURE_FILTER_NEAREST
	prev=get_viewport().gui_get_focus_owner()
	mouse_filter=MOUSE_FILTER_STOP
	UI.panel(self,Rect2(0,0,1920,1080),NIGHT,Color("#335664"))
	words("照夜剑谱",86,40,540,82,54,GOLD)
	words("第三剑命中点亮一盏灯   /   完美闪避直接点满   /   满三灯自动强化下一招",451,48,1368,70,29,SEA)
	UI.panel(self,Rect2(80,156,1002,480),Color("#0d2132"),Color("#386373"))
	stage=Control.new()
	stage.position=Vector2(84,160)
	stage.size=Vector2(994,472)
	stage.clip_contents=true
	stage.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(stage)
	stage.draw.connect(backdrop)
	UI.panel(self,Rect2(1102,156,737,480),Color("#102035"),Color("#395465"))
	for i in range(3):
		tabs.append(make(TITLES[i],Rect2(1138+i*228,191,207,80),select.bind(i)))
	title=words("",1145,316,656,66,39,GOLD)
	note=words("",1145,385,665,195,28,PAPER)
	words("剑穗",89,650,176,81,39,GOLD)
	money=words("",255,657,1500,70,27,SEA)
	for i in range(3):
		var x:=81+594*i
		UI.panel(self,Rect2(x,744,571,180),Color("#112435"),HUES[i])
		UI.icon(self,Ink.texture(Main.KNOT_KEYS[i]),Rect2(x+19,771,96,112))
		words(Main.TASSELS[i+1],x+139,766,210,54,31,HUES[i])
		words(Main.KNOT_EFFECTS[i],x+139,835,420,55,23,PAPER)
		if hero:
			offers.append(make("",Rect2(x+326,761,221,66),equip.bind(i)))
		else:
			words("18 灵石",x+389,771,145,47,24,UI.SOFT)
	outcome=words("",90,952,1395,75,25,UI.SOFT)
	var b:=make("返回修行院" if hero else "返回仙传",Rect2(1509,954,326,83),close)
	UI.style(b,true,28,SEA)
	select(0)
	sync_items()
	tabs[0].grab_focus()
func sync_items() -> void:
	if not hero:
		money.text="结算时在修行院购买    /    一次佩戴一件    /    本局已购可免费换戴"
		outcome.text="断索    /    每场首领战，满灯招式首次击中首领可击破 2 秒。试演不改变存档。"
		return
	money.text="余 %d 灵石    /    当前佩戴    %s    /    本局换戴免费"%[hero.gold,Main.TASSELS[Main.relic("knot")]]
	for i in range(3):
		var b:=offers[i]
		var reason:=Main.dao_block("knot",hero.gold,wave,i)
		b.disabled=reason!=""
		b.text=reason if b.disabled else "换戴" if Main.knot_price(i)==0 else "确认佩戴" if i==confirmation else "18 灵石"
		UI.style(b,confirmation==i,23,HUES[i])
	if outcome.text=="": outcome.text="消耗三盏剑灯时触发剑穗。购买后自动佩戴，切换不会丢失已购剑穗。"
func equip(i:int) -> void:
	if done or not hero or Main.dao_block("knot",hero.gold,wave,i)!="": return
	if Main.knot_price(i)>0 and confirmation!=i:
		confirmation=i
		outcome.text=ORIGIN[i]+" 再点一次购买并佩戴，余 %d 灵石。"%(hero.gold-Main.KNOT_FEE)
		sync_items()
		return
	confirmation=-1
	if Main.dao_apply("knot",hero,wave,i):
		outcome.text="已佩戴  ·  "+Main.TASSELS[i+1]+"     /     "+Main.KNOT_EFFECTS[i]
		SoundManager.play_sfx("equip",-12)
	else: outcome.text="未能保存，本次操作已撤回。"
	sync_items()
func backdrop() -> void:
	stage.draw_rect(Rect2(Vector2.ZERO,stage.size),Color("#0a1829"))
	for j in range(7):
		stage.draw_arc(Vector2(495,262),88+j*93,0,TAU,56,Color("#24404c"),2)
	for j in range(16):
		stage.draw_line(Vector2(495,262),Vector2(495,262)+Vector2.from_angle(j*PI/8)*610,Color("#162f40"),2)
	var cat:=preload("res://player/critters.gd").sprite("cat" if actor==0 else "dog",0,false,5)
	var origin:Vector2=[Vector2(188,263),Vector2(142,272),Vector2(495,262)][sample]
	stage.draw_texture_rect(cat,Rect2(origin-Vector2(54,54),Vector2(108,108)),false)
	for j in range(3):
		stage.draw_texture_rect(Ink.texture("ferry_lamp"),Rect2(38+j*48,29,32,36),false)
	stage.draw_string(preload("res://art/tianwai.res"),Vector2(794,57),"招式演示",HORIZONTAL_ALIGNMENT_CENTER,160,24,SEA)
func select(i:int) -> void:
	sample=i
	if sim:
		stage.remove_child(sim)
		sim.queue_free()
	shift=0
	tick=-1
	var keys:Array=["闪避","职业","剑意条"] if Main.mobile_lite else ["闪避","右键","按 E"]
	title.text=TITLES[i]+"     /     "+keys[i]
	note.text=DETAILS[i]
	for j in range(3): UI.style(tabs[j],i==j,27,SEA)
	stage.queue_redraw()
	if i==1:
		sim=preload("res://player/arc.gd").new()
		sim.set("demo",true)
		sim.set("job",5)
		sim.set("stat",220)
		sim.set("radius",1390.0)
		sim.call("awaken")
		sim.position=Vector2(142,272)
		sim.scale=Vector2.ONE*0.61
	else:
		sim=preload("res://player/tide.gd").new()
		sim.set("demo",true)
		sim.set("sample",i)
		if i==2:
			sim.position=Vector2(495,262)
			sim.scale=Vector2.ONE*0.48
	stage.add_child(sim)
func _process(dt:float) -> void:
	shift=fposmod(shift+dt,2.35)
	var frame:=int(shift*(24 if Main.mobile_lite else 48))
	if frame==tick: return
	tick=frame
	if sample==1: sim.set("age",minf(0.959,shift*0.5))
	else: sim.set("time",shift)
	sim.queue_redraw()
func close() -> void:
	if done: return
	done=true
	leaving.emit()
	queue_free()
	if is_instance_valid(prev) and prev.is_visible_in_tree(): prev.grab_focus()
func _input(e:InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
