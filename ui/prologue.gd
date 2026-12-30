extends CanvasLayer
signal finished
var page:=0
var count:=0
var clock:=0.0
var elapsed:=0.0
var full:=0
var bg:=TextureRect.new()
# Speaker, first line, second line. The last reply is chosen by the player's side.
var ending:=false
var reviewing:=false
var preview_side:=0
var preview_job:=0
var act:=0
var route:=0
const FINALE=[
	[2,"母舰坠海时，东边恰好破晓。","一线金光沿着河面，慢慢爬上了桥。"],
	[0,"哨兵，昨晚说好了，等车过完，","咱们就算界碑的账。"],
	[1,"你家最后那一炮，把它劈成了两半。","我捡了块大的。你要不要量量？"],
	[0,"一国一半。都翻过来。","背面还空着，够刻一千多个名字。"],
	[2,"后来，两岸各立起了半块界碑。","碑上没有国名，只有那一夜守桥的人。"],
	[1,"炮长，咱们好像漏了一个。","那个提着小灯走在最后的家伙呢？"],
	[3,"",""]]
var DIALOGUE=[
	[2,"西大陆的河上，只有一座桥。","猫猫王国守着西头，狗狗王国守着东头。"],
	[0,"东岸的，把车退回去！","越过界碑半步，我就开炮。"],
	[1,"昨夜你们把界碑往东挪了十步。","车上都是伤员，你要他们游回去吗？"],
	[0,"两声了。再响一声，两国就得开战。","……等等。你们的钟，去年就碎了。"],
	[2,"第三声从天顶落下。河水倒映着万盏灯，","抬头望去，却连一颗星也看不见了。"],
	[1,"那是外星人的舰队！它们在往下放兵！","西城起火了……东城也在烧。"],
	[0,"西门开半扇！先放伤员过桥！","狗狗王国的炮手，还记得怎么朝天打吗？"],
	[1,"记得。上回教我瞄准的就是你。","等车过完，咱们再算界碑的账。"],
	[3,"",""]]
const ROAD=[
	["矿道底下还有一条路。","让伤员走地下，我在矿口替他们点灯。"],
	["草原上风大，灯笼举不稳。","把灯缚在车辕上，后面的跟紧我。"],
	["峡谷里的雪，把脚印都盖住了。","跟着我的灯走，别应雾里的喊声。"],
	["林子里全是萤火，认得出我吗？","三短一长。看见灯这么闪，就是我。"]]
func passage() -> Array:
	var road:Array=ROAD[route]
	match act:
		1: return [[0,"桥上的风把灯吹灭了。","哨兵，你那边怎么还有一盏？"],[1,"一个小姑娘把饭盒掏空了，凿了四个孔。","她说，给最后一辆车留点光。"],[3,road[0],road[1]]]
		2: return [[1,"炮长，别往亮处打。","它们把两座城的灯火，原样抄到了天上。"],[0,"我看见了。河上有两座桥。","可天上的那座，少了一盏会走的小灯。"],[3,["矿井的水面","草尖的露水","峡谷的冰壁","林间的水洼"][route]+"照出了母舰的影子。","两岸炮手，听我报坐标。"]]
		_: return [[0,"母舰的炮口转过来了。","哨兵，最后一辆车为什么停在桥心？"],[1,"车轴断了。两边的兵都在推。","刚才还有人问，推过界算不算越境。"],[3,["矿道","草原","峡谷","林地"][route]+"的援兵到了。告诉他们，尽管推。","这一步，算我越的。"]]
var xian:=false
var destiny:=0
const NAMES=["猫猫王国  /  炮长","狗狗王国  /  哨兵","界桥  /  上空","仙  /  照夜剑主"]
const COLORS=["ffcb85","7ce9ef","ff9fca","89ffdb"]
const ARRIVAL=4
var chapter:=Label.new()
var counter:=Label.new()
func side() -> int:
	if reviewing: return preview_side
	return 0 if Main.selected_character=="player1" else 1
func actor() -> int:
	if xian: return int(DIALOGUE[page][0])
	return side() if page==DIALOGUE.size()-1 else int(DIALOGUE[page][0])
var lines:Array[Label]=[]
var prompt:=Label.new()
var speaker:=Label.new()
var avatar:=TextureRect.new()
var textures:Array[Texture2D]=[]
var done:=false
var landscape:=preload("res://ui/west.gd").new()

func _ready() -> void:
	SoundManager.mix_story(true)
	xian=(preview_job if reviewing else Main.job)==5
	if xian:
		if not reviewing: destiny=Main.relic("dao3")
		elif destiny<=0: destiny=int(Main.ranks.get_value("xian","ending",1))
		DIALOGUE=preload("res://ui/moon_story.gd").scene(act,route,ending,destiny)
	elif act>0: DIALOGUE=passage()
	elif ending: DIALOGUE=FINALE
	layer=130
	process_mode=Node.PROCESS_MODE_WHEN_PAUSED
	for image in [bg,avatar]:
		image.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
		image.mouse_filter=Control.MOUSE_FILTER_IGNORE
		image.scale=Vector2(2,2)
		add_child(image)
	avatar.position=Vector2(1436,674)
	avatar.scale=Vector2(12,12)
	for i in range(2):
		var town:=Label.new()
		town.visible=not xian or (act>0 and not ending)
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
	if ending: chapter.text="第一章 · 天外来客    /    尾声 · 界碑的背面"
	if xian:
		chapter.text="仙传    /    借月还山    ·    "+(("留灯" if destiny==2 else "归山") if ending else ["借月","照影","问心","还山"][act])
		for row in lines: row.add_theme_font_size_override("font_size",46)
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

var moon:Image
func frame_art() -> Image:
	if xian and act==0 and moon==null:
		var painting:Texture2D=load("res://art/xian.png")
		moon=painting.get_image()
		if moon.is_compressed(): moon.decompress()
		moon.resize(960,540,Image.INTERPOLATE_NEAREST)
	var im:=landscape.landscape(not ending and (act>0 or page>=ARRIVAL))
	landscape.border_scene(8 if ending else 6+page if act>0 else page)
	if act>0: landscape.convoy(act,page)
	if ending:
		landscape.dawn(page)
	if xian and act==0:
		im=moon.duplicate()
	else: im.resize(960,540,Image.INTERPOLATE_NEAREST)
	var accent:=Color(COLORS[actor()])
	for i in range(2):
		if xian and act==0: break
		var x:=149+597*i
		im.fill_rect(Rect2i(x,269,68,23),Color("#231831"))
	im.fill_rect(Rect2i(59,317,850,198),Color("#0b0d21"))
	im.fill_rect(Rect2i(54,312,850,198),accent)
	im.fill_rect(Rect2i(58,316,842,190),Color("#14132c"))
	im.fill_rect(Rect2i(65,323,828,176),Color("#383356"))
	im.fill_rect(Rect2i(67,325,824,172),Color("#11142d"))
	for i in range(4):
		var x:=62+824*(i%2)
		var y:=320+174*floori(i/2.0)
		im.fill_rect(Rect2i(x,y,10,10),accent)
	for i in range(DIALOGUE.size()):
		im.fill_rect(Rect2i(440+i*15,345,12,5),accent if i<=page else Color("#413d60"))
	im.fill_rect(Rect2i(99,332,204,30),accent)
	im.fill_rect(Rect2i(715,335,166,152),accent)
	im.fill_rect(Rect2i(718,338,160,146),Color("#262743"))
	for i in range(16):
		im.fill_rect(Rect2i(718,340+9*i,160,3),Color("#343156"))
	return im

func show_page() -> void:
	elapsed=0.0
	count=0
	full=0
	bg.texture=ImageTexture.create_from_image(frame_art())
	var who:=actor()
	var last:=page==DIALOGUE.size()-1
	var animal:="cat" if who==0 else "dog"
	textures.clear()
	for f in [0,4]:
		if who==3:
			textures.append(preload("res://player/critters.gd").sprite("cat" if side()==0 else "dog",f,false,5))
		elif who==2:
			textures.append(landscape.signal_icon(f==4))
		else:
			textures.append(preload("res://player/critters.gd").sprite(animal,f,false,(preview_job if reviewing else Main.job) if last else [2,0][who]))
	avatar.texture=textures[0]
	counter.text="%02d / %02d"%[page+1,DIALOGUE.size()]
	prompt.text="左键 / 空格   进入战斗" if last else "左键 / 空格   继续       ·       Esc   跳过"
	if not ending and last and act==0: prompt.text="左键 / 空格   进入第一章 · 天外来客"
	if ending and last: prompt.text="左键 / 空格   查看结算"
	if reviewing: prompt.text="左键 / 空格   返回营地" if last else "左键 / 空格   继续       ·       Esc   返回营地"
	speaker.text=NAMES[who] if xian or not last else ["猫猫王国","狗狗王国"][side()]+"  /  "+Main.JOBS[preview_job if reviewing else Main.job]
	lines[1].modulate=Color(COLORS[who])
	for i in range(2):
		lines[i].text=DIALOGUE[page][i+1]
	if xian and last and act==0 and not ending and not reviewing: prompt.text="点击或空格   ·   借月还山"
	if not xian and last and act==0:
		lines[0].text="我守西门。把我的灯递给最后一辆车。" if side()==0 else "我去开路。炮长，借我一盏灯！"
		lines[1].text="天亮的时候，我要看见一整队人。"
	if not xian and ending and last:
		lines[0].text="我在这儿。小姑娘的灯，还亮着呢。" if side()==0 else "我还在呢。那一行，给我留着吧。"
		lines[1].text="喂，东岸的，来吃早饭。门开着呢。" if side()==0 else "西门再开大点。我带了两人份的早饭。"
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
	prompt.visible=count>=full

func _process(delta:float) -> void:
	clock+=delta
	elapsed+=delta
	avatar.position.y=665+roundf(sin(clock*3)*3)
	avatar.texture=textures[1 if fmod(clock,2.85)>2.70 else 0]
	var next:=mini(full,floori(elapsed*(9 if page==ARRIVAL else 19)))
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

func _input(event:InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		if event.keycode in [KEY_SPACE,KEY_ENTER,KEY_ESCAPE]:
			advance(event.keycode==KEY_ESCAPE)
	elif event is InputEventMouseButton and event.pressed:
		get_viewport().set_input_as_handled()
		if event.button_index==MOUSE_BUTTON_LEFT:
			advance()
