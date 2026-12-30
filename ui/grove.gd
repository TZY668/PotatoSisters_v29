extends Control
const PETS=preload("res://art/babies.png")
const HOME=preload("res://art/grove.png")
const NAMES=["奶糖兔","蛋黄啾","栗子熊猫","泡泡海豹","桃桃螈","薄荷龙"]
const HELP=["回复 3 点生命","刷新闪避，疾跑 3 秒","清除全场敌弹","冻结敌人 1.6 秒","获得 2 秒保护","刷新职业右键技能"]
const VOICE=["我把最后一颗糖留给你啦！","跑慢点，等等我的小短腿！","别怕，我的尾巴能扫掉它们。","要来一块冰镇小鱼干吗？","听听看，我的腮在唱歌。","等我长大，就带你飞过界桥。"]
const TINT=["ffafc7","ffd36c","ffab7c","99daff","ffa5dd","77efca"]
const INK=Color("#302441")
var clock:=0.0
var cards:Array[Button]=[]
var critters:Array[TextureRect]=[]
var labels:Array[Label]=[]
var say:Label
var joy:=-1
var until:=0.0
static func unlocked(i:int) -> bool:
	return i>=0 and i<6 and Main.stat("rescued_"+str(i))>0
static func selected() -> int:
	var i:=int(Main.ranks.get_value("grove","selected",-1))
	return i if unlocked(i) else -1
static func sprite(i:int,f:int) -> AtlasTexture:
	var tex:=AtlasTexture.new()
	tex.atlas=PETS
	tex.region=Rect2(f*40,i*40,40,40)
	return tex
func caption(parent:Control,words:String,rect:Rect2,px:int,col:Color) -> Label:
	var l:=Label.new()
	l.position=rect.position
	l.size=rect.size
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.text=words
	l.mouse_filter=MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size",px)
	l.modulate=col
	parent.add_child(l)
	return l
func _ready() -> void:
	size=Vector2(1920,1080)
	texture_filter=TEXTURE_FILTER_NEAREST
	var title:=caption(self,"星 光 小 院",Rect2(450,12,1020,96),64,INK)
	title.add_theme_constant_override("outline_size",5)
	title.add_theme_color_override("font_outline_color",Color.WHITE)
	say=caption(self,"",Rect2(160,113,1600,58),31,INK)
	for i in range(6):
		var b:=Button.new()
		b.position=Vector2(147+(i%3)*552,205+floori(i/3.0)*360)
		b.size=Vector2(522,332)
		b.mouse_default_cursor_shape=CURSOR_POINTING_HAND
		b.pressed.connect(choose.bind(i))
		add_child(b)
		cards.append(b)
		var pic:=TextureRect.new()
		pic.texture=sprite(i,0)
		pic.scale=Vector2.ONE*4
		pic.position=Vector2(181,6)
		pic.mouse_filter=MOUSE_FILTER_IGNORE
		pic.modulate=Color.WHITE if unlocked(i) else Color("#6d677f")
		b.add_child(pic)
		critters.append(pic)
		caption(b,NAMES[i],Rect2(0,162,522,47),34,INK)
		caption(b,HELP[i],Rect2(0,211,522,42),26,Color("#704261"))
		labels.append(caption(b,"",Rect2(0,259,522,50),25,INK))
	var back:=Button.new()
	back.text="返回大厅    Esc"
	back.position=Vector2(785,950)
	back.size=Vector2(350,80)
	back.add_theme_font_size_override("font_size",31)
	back.pressed.connect(queue_free)
	add_child(back)
	update_cards()
	cards[maxi(0,selected())].grab_focus()
func update_cards() -> void:
	var n:=0
	for i in range(6):
		if unlocked(i): n+=1
		var active:=i==selected()
		var amount:=Main.stat("rescued_"+str(i))
		if amount>=3 and not cards[i].has_node("Crown"):
			var crown:=caption(cards[i],"★",Rect2(365,35,92,72),54,Color("#ee9420"))
			crown.name="Crown"
			crown.tooltip_text="救援三次"
		labels[i].text=("跟随中 · 再点休息" if active else "点击同行") + "   ♥ "+str(amount) if amount else "第 %d 波首次出现"%[1,2,3,4,6,7][i]
		for state in ["normal","hover","focus","pressed"]:
			var box:=StyleBoxFlat.new()
			box.bg_color=Color(TINT[i]).lerp(Color("#fff9e5"),0.47 if active else 0.8)
			box.border_color=Color("#8e546e") if state=="normal" else INK
			box.set_border_width_all(6 if active or state!="normal" else 3)
			box.border_width_bottom+=6
			box.set_corner_radius_all(12)
			cards[i].add_theme_stylebox_override(state,box)
	say.text="已救援 %d / 6    ·    选一只同行，战斗按 F 呼叫，每波一次    ·    救援 3 次点亮星星"%n
func choose(i:int) -> void:
	joy=i
	until=clock+2.0
	if not unlocked(i):
		say.text="在普通波完成救援并守到波次结束，就能接我回家！"
		return
	var next:=-1 if selected()==i else i
	Main.ranks.set_value("grove","selected",next)
	Main.save_profile()
	update_cards()
	say.text=NAMES[i]+"  ·  "+(VOICE[i] if next>=0 else "我在院子里等你，记得回来吃饭！")
	SoundManager.play_sfx("ready",-12,1.12+i*0.06)
func _input(e:InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		queue_free()
func _process(delta:float) -> void:
	clock+=delta
	if joy>=0 and clock>until:
		joy=-1
		update_cards()
	for i in range(6):
		var happy:=i==joy or cards[i].is_hovered()
		var t:=clock*3+i
		critters[i].position.y=7-absf(sin(t*(2 if happy else 1)))*(15 if happy else 5)
		var f:=5 if not unlocked(i) else (4 if happy else (2 if fmod(t,9)>8.4 else 0))
		critters[i].texture.region.position.x=f*40
	queue_redraw()
func _draw() -> void:
	draw_texture_rect(HOME,Rect2(0,0,1920,1080),false)
	for i in range(36):
		var p:=Vector2(fmod(i*157+clock*32,1920),fmod(i*81+clock*51+sin(clock+i)*19,1080))
		draw_rect(Rect2(p,Vector2(15,8)),Color("#ffd2cf"))
	draw_rect(Rect2(266,108,1388,68),Color("#fff4dcf2"))
