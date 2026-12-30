extends Control
const UI=preload("res://ui/sky.gd")
const ART=preload("res://player/critters.gd")
const IDS=["cat","dog","mouse","rabbit","fox"]
const ROLES=["暴击","强攻","寻宝","成长","灵巧"]
const TINT=["#ffb787","#ffdb76","#95ceff","#ffaace","#85ecce"]
var arena
var cards:Array[Button]=[]
var portraits:Array[TextureRect]=[]
var action:Button
var note:Label
var chosen:=-1
var clock:=0.0
var committed:=false
func _ready() -> void:
	size=Vector2(1920,1080)
	var bg:=UI.panel(self,Rect2(105,96,1710,884),Color("#191932"),Color("#736799"))
	UI.words(bg,"首领奖励   /   伙伴招募与升级" if Main.pet_ticket else "同行伙伴",Rect2(56,32,1100,73),43,UI.HONEY)
	UI.words(bg,"当前出战    "+Main.get_pet_config(Main.selected_pet).name,Rect2(1160,51,484,48),25,UI.SEA)
	UI.words(bg,"先选择一位伙伴查看效果，确认后才会使用本次奖励。" if Main.pet_ticket else "选择已招募的伙伴即可免费切换。只有出战伙伴的加成生效。",Rect2(57,112,1600,50),26,UI.SOFT)
	var initial:=0
	for i in range(5):
		var id:String=IDS[i]
		var level:=Main.pet_level(id)
		var active:=Main.selected_pet==id
		var color:=Color(TINT[i])
		var b:=Button.new()
		bg.add_child(b)
		b.position=Vector2(47+326*i,195)
		b.size=Vector2(310,460)
		cards.append(b)
		b.pressed.connect(select.bind(i))
		b.focus_entered.connect(select.bind(i))
		var txt:="出战中" if active else "已招募" if level>0 else "未招募"
		UI.words(b,txt+"   /   "+ROLES[i],Rect2(0,15,310,45),22,color,true)
		portraits.append(UI.icon(b,ART.sprite(id,0,true),Rect2(65,63,180,180)))
		UI.words(b,Main.PET_CONFIG[id].name,Rect2(0,244,310,52),31,UI.TEXT,true)
		for j in range(5):
			var pip:=ColorRect.new()
			pip.mouse_filter=MOUSE_FILTER_IGNORE
			pip.color=color if j<level else Color("#16152c")
			pip.position=Vector2(61+j*39,309)
			pip.size=Vector2(32,11)
			b.add_child(pip)
		var cur:String=Main.pet_stats(id,maxi(1,level)).description
		UI.words(b,("招募后  " if level==0 else "Lv.%d   "%level)+cur,Rect2(0,332,310,50),21,UI.TEXT,true)
		var next:String="已满级" if level==5 else "下级   "+Main.pet_stats(id,level+1).description if level>0 else "击败首领可招募"
		if level==0 and Main.pet_ticket: next="可招募   ·   Lv.1"
		UI.words(b,next,Rect2(0,385,310,49),21,color,true)
		if active and level<5: initial=i
		if Main.pet_ticket and Main.pet_level(IDS[initial])==5 and level<5: initial=i
	note=UI.words(bg,"",Rect2(54,675,1600,66),26,UI.TEXT)
	var back:=Button.new()
	bg.add_child(back)
	back.position=Vector2(53,767)
	back.size=Vector2(285,78)
	back.text="稍后选择" if Main.pet_ticket else "返回"
	UI.style(back,false,26)
	back.pressed.connect(arena._close_pet_shop)
	action=Button.new()
	bg.add_child(action)
	action.position=Vector2(1128,767)
	action.size=Vector2(528,78)
	action.pressed.connect(confirm)
	cards[initial].grab_focus()
	select(initial)
func select(i:int) -> void:
	if not is_instance_valid(action): return
	chosen=i
	for j in range(5):
		var b:=cards[j]
		b.modulate=Color.WHITE if j==i else Color("#d7d6eb")
		UI.style(b,false,23,Color(TINT[j]))
		if j==i:
			var box:=b.get_theme_stylebox("normal") as StyleBoxFlat
			box.border_color=Color(TINT[i])
			box.bg_color=Color("#494269")
			box.set_border_width_all(5)
	var id:String=IDS[i]
	var lv:=Main.pet_level(id)
	var name_now:String=Main.PET_CONFIG[id].name
	var active:=id==Main.selected_pet
	var deploy:=active or Main.auto_pet() or Main.selected_pet=="none"
	action.disabled=lv>=5 if Main.pet_ticket else active or lv==0
	if Main.pet_ticket:
		action.text="已满级" if lv>=5 else ("招募  "+name_now if lv==0 else "升级  "+name_now+"   →   Lv.%d"%(lv+1))
		note.text="这位伙伴已经满级，请选择其他伙伴。" if lv>=5 else ("确认后由"+name_now+"出战" if deploy else "保留"+Main.PET_CONFIG[Main.selected_pet].name+"出战，"+name_now+"留在队伍中")+"    ·    "+Main.pet_stats(id,lv+1).description
	else:
		action.text="出战中" if active else "尚未招募" if lv==0 else "让"+name_now+"出战"
		note.text=["擅长频繁攻击，能打出更多暴击。","稳定提高每次攻击的伤害。",Main.money("每次拾取都能多带回金币。"),Main.money("拾取时额外获得经验，更快升级。"),"提高移动速度，方便绕开包围。"][i]
	UI.style(action,true,28,Color(TINT[i]))
func confirm() -> void:
	if committed or action.disabled or chosen<0: return
	committed=true
	arena._select_row(IDS[chosen])
func _process(dt:float) -> void:
	clock+=dt
	for i in range(portraits.size()):
		portraits[i].position.y=63-absf(sin(clock*3+i))*(10 if chosen==i else 3)
