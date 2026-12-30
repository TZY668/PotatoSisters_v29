extends CanvasLayer
signal finished
var page:=0
var count:=0
var clock:=0.0
var elapsed:=0.0
var full:=0
var bg:TextureRect
# Speaker and two lines of transition text.
var ending:=false
var reviewing:=false
var preview_side:=0
var preview_job:=0
var act:=0
var route:=0
const FINALE=[[2,"破晓时，母舰沉入河湾。","两岸撤去路障，界桥恢复通行。"]]
var DIALOGUE=[[2,"界桥两岸对峙了一夜。第三声钟响，","一支舰队越过界河，向两座城开火。"],[2,"两岸暂时停火，开放界桥。","守住桥头，掩护伤员的车队撤离。"]]
func passage() -> Array:
	var place:String=["矿井","草原","雪谷","密林"][route]
	return [[2,place+["","入口已清空。","上空发现母舰。","的援军已经抵达。"][act],["","跟随灯号，护送车队通过。","击破护航舰，打开通路。","最后一辆车正在过桥。"][act]]]
const Tale=preload("res://ui/moon_story.gd")
const Ferry=preload("res://ui/ferry.gd")
var ferry:Control
var xian:=false
var destiny:=0
const NAMES=["猫猫王国  /  炮长","狗狗王国  /  哨兵","界桥  /  上空","仙  /  照夜剑主"]
const COLORS=["ffcb85","7ce9ef","ff9fca","89ffdb"]
const ARRIVAL=1
var chapter:=Label.new()
var counter:Label
func side() -> int:
	if reviewing: return preview_side
	return 0 if Main.selected_character=="player1" else 1
func actor() -> int:
	return int(DIALOGUE[page][0])
var lines:Array[Label]=[]
var prompt:Label
var speaker:Label
var avatar:TextureRect
var textures:Array[Texture2D]=[]
var done:=false
var landscape:RefCounted

func _ready() -> void:
	SoundManager.mix_story(true)
	xian=(preview_job if reviewing else Main.job)==5
	if xian:
		layer=130
		process_mode=Node.PROCESS_MODE_WHEN_PAUSED
		var first:=Main.relic("dao1")
		var second:=Main.relic("dao2")
		if not reviewing:
			destiny=Main.relic("dao3")
			if act>0:
				Main.ranks.set_value("ferry",str(act),[route,first,second,destiny])
				Main.save_profile()
		elif act>0:
			var history:Array=Main.ranks.get_value("ferry",str(act),[0,0,0,1])
			route=history[0]
			first=history[1]
			second=history[2]
			destiny=history[3]
		elif destiny<=0: destiny=int(Main.ranks.get_value("xian","ending",1))
		DIALOGUE=Tale.scene(act,route,ending,destiny,first,second)
		chapter.text="仙传    /    断剑归舟    ·    "+(("接渡" if destiny==2 else "登舰") if ending else Tale.CHAPTERS[act])
		ferry=Ferry.new()
		add_child(ferry)
		add_child(chapter)
		chapter.hide()
		for i in range(2):
			var row:=Label.new()
			put(row,Vector2(130,752+86*i),47,Color("#fff3d6" if i==0 else "#d3edea"))
			lines.append(row)
		show_page()
		return
	elif act>0: DIALOGUE=passage()
	elif ending: DIALOGUE=FINALE
	layer=130
	process_mode=Node.PROCESS_MODE_WHEN_PAUSED
	landscape=preload("res://ui/west.gd").new()
	bg=TextureRect.new()
	avatar=TextureRect.new()
	speaker=Label.new()
	counter=Label.new()
	prompt=Label.new()
	frame=Node2D.new()
	for image in [bg,avatar]:
		image.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
		image.mouse_filter=Control.MOUSE_FILTER_IGNORE
		image.scale=Vector2(2,2)
		add_child(image)
	bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	bg.size=Vector2(1920,1080)
	bg.scale=Vector2.ONE
	add_child(frame)
	move_child(frame,1)
	frame.scale=Vector2(2,2)
	frame.draw.connect(paint_frame)
	avatar.position=Vector2(1436,674)
	avatar.scale=Vector2(12,12)
	for i in range(2):
		var town:=Label.new()
		town.visible=true
		town.text=["猫猫王国","狗狗王国"][i]
		put(town,Vector2(298+i*1194,539),26,Color("#ffda96" if i==0 else "#91ffe4"))
		town.size.x=136
		town.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		var row:=Label.new()
		put(row,Vector2(202,731+90*i),52,Color("#fff7e1"))
		lines.append(row)
	put(speaker,Vector2(216,667),34,Color("#101730"))
	put(prompt,Vector2(203,934),31,Color("#d0d9ff"))
	chapter.text="西大陆    /    序幕 · 第三声钟"
	if act>0: chapter.text="第一章 · 天外来客    /    "+Main.CHAPTERS[act]+"    /    "+Main.PATH_NAMES[route]
	if ending: chapter.text="第一章 · 天外来客    /    尾声 · 界桥重开"
	put(chapter,Vector2(66,34),34,Color("#ffefc4"))
	put(counter,Vector2(1182,666),31,Color("#e5e8ff"))
	for tag in [chapter,counter]:
		tag.add_theme_constant_override("outline_size",7)
		tag.add_theme_color_override("font_outline_color",Color("#111429"))
	show_page()

func put(label:Label,at:Vector2,px:int,c:Color) -> void:
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	label.position=at
	label.add_theme_font_size_override("font_size",px)
	label.add_theme_color_override("font_color",c)
	add_child(label)

var frame:Node2D
static var signals_cache:Dictionary={}
const PANELS=[preload("res://art/panels/panel0.png"),preload("res://art/panels/panel1.png"),preload("res://art/panels/panel2.png"),preload("res://art/panels/panel3.png"),preload("res://art/panels/panel4.png"),preload("res://art/panels/panel5.png")]
func paint_frame() -> void:
	var accent:=Color(COLORS[actor()])
	for i in range(2):
		var x:=149+597*i
		frame.draw_rect(Rect2(x,269,68,23),Color("#231831"))
	frame.draw_rect(Rect2(59,317,850,198),Color("#0b0d21"))
	frame.draw_rect(Rect2(54,312,850,198),accent)
	frame.draw_rect(Rect2(58,316,842,190),Color("#14132c"))
	frame.draw_rect(Rect2(65,323,828,176),Color("#383356"))
	frame.draw_rect(Rect2(67,325,824,172),Color("#11142d"))
	for i in range(4):
		var x:=62+824*(i%2)
		var y:=320+174*floori(i/2.0)
		frame.draw_rect(Rect2(x,y,10,10),accent)
	for i in range(DIALOGUE.size()):
		frame.draw_rect(Rect2(440+i*15,345,12,5),accent if i<=page else Color("#413d60"))
	frame.draw_rect(Rect2(99,332,204,30),accent)
	frame.draw_rect(Rect2(715,335,166,152),accent)
	frame.draw_rect(Rect2(718,338,160,146),Color("#262743"))
	for i in range(16):
		frame.draw_rect(Rect2(718,340+9*i,160,3),Color("#343156"))

func show_page() -> void:
	elapsed=0.0
	count=0
	full=0
	if xian:
		var last_page:=page==DIALOGUE.size()-1
		var hint:="继续" if not last_page else "返回仙传" if reviewing else "查看结算" if ending else "出发"
		if act>0 and not reviewing: hint="稍后自动出发"
		var instruction:="轻触"+hint if Main.mobile_lite else "空格或点击"+hint
		if act>0 and not reviewing: instruction="点击继续    /    "+hint
		ferry.cue(DIALOGUE[page],chapter.text,page,DIALOGUE.size(),instruction)
		for i in range(2):
			lines[i].text=DIALOGUE[page][i+1]
			full+=lines[i].text.length()
		reveal()
		return
	bg.texture=PANELS[5 if ending else 1+act if act>0 else mini(page,1)]
	frame.queue_redraw()
	var who:=actor()
	var last:=page==DIALOGUE.size()-1
	var animal:="cat" if who==0 else "dog"
	textures.clear()
	for f in [0,4]:
		if who==3:
			textures.append(preload("res://player/critters.gd").sprite("cat" if side()==0 else "dog",f,false,5))
		elif who==2:
			if not signals_cache.has(f): signals_cache[f]=landscape.signal_icon(f==4)
			textures.append(signals_cache[f])
		else:
			textures.append(preload("res://player/critters.gd").sprite(animal,f,false,(preview_job if reviewing else Main.job) if last else [2,0][who]))
	avatar.texture=textures[0]
	counter.text="%02d / %02d"%[page+1,DIALOGUE.size()]
	prompt.text="左键 / 空格   进入战斗" if last else "左键 / 空格   继续       ·       Esc   跳过"
	if not ending and last and act==0: prompt.text="左键 / 空格   进入第一章 · 天外来客"
	if ending and last: prompt.text="左键 / 空格   查看结算"
	if reviewing: prompt.text="左键 / 空格   返回营地" if last else "左键 / 空格   继续       ·       Esc   返回营地"
	speaker.text=NAMES[who] if who!=2 else "战报  /  "+Main.PATH_NAMES[route] if act>0 else "界桥"
	lines[1].modulate=Color(COLORS[who])
	for i in range(2):
		lines[i].text=DIALOGUE[page][i+1]
	if act>0 and not reviewing: prompt.text="点击继续    ·    稍后自动出发"
	for row in lines:
		full+=row.text.length()
	reveal()
	if not ending and act==0 and page in [0,2,4]:
		SoundManager.toll(int(page/2))

func _exit_tree() -> void:
	SoundManager.mix_story(false,-10.5 if reviewing else -16.5)

func reveal() -> void:
	var left:=count
	for row in lines:
		var n:=row.text.length()
		row.visible_characters=clampi(left,0,n)
		left-=n
	if not xian: prompt.visible=count>=full

func _process(delta:float) -> void:
	if done: return
	clock+=delta
	elapsed+=delta
	if act>0 and not reviewing and elapsed>=(5.6 if xian else 3.2):
		advance(true)
		return
	if xian:
		var now:=mini(full,floori(elapsed*32))
		if now>count:
			count=now
			reveal()
		return
	avatar.position.y=665+roundf(sin(clock*3)*3)
	var face:Texture2D=textures[1 if fmod(clock,2.85)>2.70 else 0]
	if avatar.texture!=face: avatar.texture=face
	var next:=mini(full,floori(elapsed*39))
	if next>count:
		count=next
		reveal()
	prompt.modulate.a=0.82+sin(clock*4)*0.18

func advance(skip:bool=false) -> void:
	if done:
		return
	if skip or (page==DIALOGUE.size()-1 and count==full):
		done=true
		finished.emit()
	elif count<full:
		count=full
		reveal()
	else:
		page+=1
		show_page()

func previous() -> void:
	if page>0 and not done:
		page-=1
		show_page()
func _input(event:InputEvent) -> void:
	if xian and event is InputEventMouseButton and event.device==InputEvent.DEVICE_ID_EMULATION:
		get_viewport().set_input_as_handled()
		return
	if xian and event is InputEventScreenTouch:
		get_viewport().set_input_as_handled()
		if event.pressed: press_scene(event.position)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		if xian and event.keycode==KEY_LEFT: previous()
		elif event.keycode in [KEY_SPACE,KEY_ENTER,KEY_ESCAPE] or (xian and event.keycode==KEY_RIGHT):
			advance(event.keycode==KEY_ESCAPE)
	elif event is InputEventMouseButton and event.pressed:
		get_viewport().set_input_as_handled()
		if event.button_index==MOUSE_BUTTON_LEFT:
			if xian: press_scene(event.position)
			else: advance()
func press_scene(p:Vector2) -> void:
	if p.x>=1590 and p.y<145: advance(true)
	elif page>0 and p.y>952 and p.x<640: previous()
	else: advance()
