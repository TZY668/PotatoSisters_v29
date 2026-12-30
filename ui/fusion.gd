extends Control
var grade:=0
var picks:Array=[]
var hero:Player
var feedback:=""
func present(p:Player) -> void:
	hero=p
	size=Vector2(1920,1080)
	render()

func label(t:String,y:int,sz:int,c:Color) -> void:
	var l:=Label.new()
	l.text=t
	l.position.y=y
	l.size.x=1920
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.modulate=c
	l.add_theme_font_size_override("font_size",sz)
	l.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(l)

func action(t:String,x:int,y:int,w:int,h:int,cb:Callable) -> Button:
	var b:=Button.new()
	b.position=Vector2(x,y)
	b.size=Vector2(w,h)
	b.text=t
	b.add_theme_font_size_override("font_size",26)
	b.pressed.connect(cb)
	add_child(b)
	return b

func select_grade(g:int) -> void:
	grade=g
	picks=[]
	feedback=""
	render()

func pick(id:int) -> void:
	if picks.size()<3 and picks.count(id)<Main.copies[id][grade]:
		picks.append(id)
		feedback=""
		render()

func undo() -> void:
	if not picks.is_empty():
		picks.pop_back()
	render()

func fuse() -> void:
	if picks.size()!=3 or not Main.combine(hero,grade,picks):
		return
	feedback="合成成功  ·  "+Main.QUALITIES[grade+1]+" "+Main.TITLES[picks[0]]
	picks=[]
	get_parent().load_player_attr()
	if not Main.save_game(hero,int(get_tree().current_scene.game_ui.now_round_num)+1,false):
		feedback+="   存档失败，请手动重试"
	SoundManager.play_sfx("equip",-9)
	render()

func render() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var bg:=ColorRect.new()
	bg.size=size
	bg.color=Color("#0f1229fb")
	add_child(bg)
	var tint:=Color(Main.HUES[grade])
	label("星卡工坊",96,58,Color("#ffe39a"))
	label("选三张同品质卡，第一张决定成品种类。材料会消耗，已装备的属性同步调整。",191,25,Color.WHITE)
	for i in range(5):
		var total:=0
		for row in Main.copies:
			total+=int(row[i])
		var btn:=action("%s  × %d"%[Main.QUALITIES[i],total],305+266*i,275,246,65,select_grade.bind(i))
		btn.modulate=Color(Main.HUES[i])
		btn.disabled=grade==i
	for id in range(9):
		var remain:int=Main.copies[id][grade]-picks.count(id)
		var b:=action("%s   × %d%s"%[Main.TITLES[id],remain,"   已装备" if Main.deck.has(id) else ""],305+444*(id%3),362+89*floori(id/3.0),421,78,pick.bind(id))
		b.disabled=remain<=0 or picks.size()>=3 or grade==4
		b.modulate=tint
	var names:=PackedStringArray()
	for id in picks:
		names.append(Main.TITLES[id])
	label("最高品质，无需合成" if grade==4 else "已选 %d / 3     "%picks.size()+"  +  ".join(names),655,29,Color.WHITE)
	if feedback!="":
		label(feedback,735,30,Color("#85ffe9"))
	elif not picks.is_empty():
		label("成品    "+Main.QUALITIES[grade+1]+" · "+Main.TITLES[picks[0]],735,30,Color(Main.HUES[grade+1]))
	action("返回",390,850,260,74,queue_free)
	action("撤回一张",718,850,270,74,undo).disabled=picks.is_empty()
	action("确认合成  ·  免费",1056,850,420,74,fuse).disabled=picks.size()!=3
