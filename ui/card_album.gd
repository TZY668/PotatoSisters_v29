extends Control
const GLYPHS=[
"10387cfe7c3810","006cfefe7c3810","3854ba92ba5438","067e7c78706080","7e424a52427e40","7e241818245a7e","0e0e1c183c7e3c","385482ba824438","10447cfe7c4410"]
const COLORS=["ff7456","ff8faa","ffbe5d","91eece","87baff","dcc5ff","c1ed99","b294ff","ffd681"]
var arena
var selected:=0
var tiles:Array[Button]=[]
static func icon(id:int) -> Texture2D:
	var img:=Image.create(16,16,false,Image.FORMAT_RGBA8)
	var c:=Color(COLORS[id])
	for y in range(7):
		var bits:int=GLYPHS[id].substr(2*y,2).hex_to_int()
		for x in range(8):
			if (bits & (128>>x))==0: continue
			var col:=c.lerp(Color.WHITE,0.4) if x+y<5 else c if y<5 else c.darkened(0.35)
			img.fill_rect(Rect2i(x*2,y*2+1,2,2),col)
			if (x+y)%4==0: img.set_pixel(x*2,y*2+1,Color.WHITE)
	return ImageTexture.create_from_image(img)
var art:Array[Texture2D]=[]
func _ready() -> void:
	size=Vector2(1920,1080)
	texture_filter=TEXTURE_FILTER_NEAREST
	mouse_filter=MOUSE_FILTER_IGNORE
	for i in range(9):
		art.append(icon(i))
		var tile:=Button.new()
		tile.position=Vector2(1536+(i%3)*121,168+floori(i/3.0)*172)
		tile.size=Vector2(114,161)
		tile.flat=true
		tile.focus_mode=FOCUS_NONE
		tile.mouse_default_cursor_shape=CURSOR_POINTING_HAND
		for state in ["normal","hover","pressed"]:
			tile.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		tile.pressed.connect(focus.bind(i))
		tile.mouse_entered.connect(focus.bind(i))
		add_child(tile)
		tiles.append(tile)
func focus(i:int) -> void:
	selected=i
	queue_redraw()
func line_at(s:String,x:int,y:int,w:int,sz:int,c:Color) -> void:
	draw_string(preload("res://art/tianwai.res"),Vector2(x,y),s,HORIZONTAL_ALIGNMENT_CENTER,w,sz,c)
func plate(r:Rect2,c:Color) -> void:
	draw_rect(r,Color("#0f1027"))
	draw_rect(r.grow(-3),c,false,3)
	draw_rect(r.grow(-9),c.lerp(Color("#12152e"),0.87))
	for p in [r.position+Vector2(5,5),r.end-Vector2(12,12)]:
		draw_rect(Rect2(p,Vector2(7,7)),c)
func _draw() -> void:
	var paper:=Color("#fff1ca")
	var dim:=Color("#8391af")
	plate(Rect2(21,72,376,932),Color("#91e7ce"))
	line_at("出战卡槽   %d / %d"%[Main.deck.size(),Main.capacity],22,129,374,30,paper)
	var seen:Dictionary={}
	for i in range(5):
		var y:=160+162*i
		var rect:=Rect2(43,y,332,149)
		if i>=Main.deck.size():
			plate(rect,dim)
			line_at("空卡槽" if i<Main.capacity else "尚未扩槽",43,y+86,332,24,dim)
			continue
		var id:int=Main.deck[i]
		var k:=int(seen.get(id,0))
		seen[id]=k+1
		var grade:int=Main.grades_for(id)[k]
		var color:=Color(Main.HUES[grade-1])
		plate(rect,color)
		draw_texture_rect(art[id],Rect2(62,y+29,88,88),false)
		line_at(Main.TITLES[id],148,y+55,210,26,paper)
		line_at("%s  Lv.%d"%[Main.QUALITIES[grade-1],grade],148,y+97,210,22,color)
		for j in range(grade): draw_rect(Rect2(194+j*24,y+114,18,5),color)
	plate(Rect2(1522,72,380,932),Color("#cea6ff"))
	line_at("卡牌图鉴",1522,129,380,30,paper)
	for i in range(9):
		var r:=tiles[i].get_rect()
		var grades:=Main.grades_for(i)
		var color:=dim if grades.is_empty() else Color(Main.HUES[grades[0]-1])
		plate(r,color)
		if i==selected: draw_rect(r,Color.WHITE,false,3)
		draw_texture_rect(art[i],Rect2(r.position+Vector2(24,14),Vector2(66,66)),false,Color.WHITE if not grades.is_empty() else Color("#8f90a9"))
		line_at(Main.TITLES[i],int(r.position.x),int(r.position.y)+106,114,20,paper)
		line_at("× %d"%grades.size(),int(r.position.x),int(r.position.y)+137,114,21,color)
	line_at(Main.TITLES[selected]+"  ·  品质分布",1522,733,380,25,paper)
	for g in range(5):
		line_at("%s    Lv.%d       × %d"%[Main.QUALITIES[g],g+1,Main.copies[selected][g]],1522,778+g*43,380,22,Color(Main.HUES[g]))
