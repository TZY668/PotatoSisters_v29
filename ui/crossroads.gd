extends Control
signal chosen(id:int)
const GATES=[Vector2(960,192),Vector2(960,638),Vector2(472,414),Vector2(1448,414)]
const COLORS=[Color("#ffb458"),Color("#a6e470"),Color("#6adaff"),Color("#e1aaff")]
const TAGS=["强敌  /  金币","突袭  /  经验","远程  /  宝箱","休整  /  减压"]
const NOTES=[
"矿脉里的敌人披着金甲。敌人生命提高 30%，每波结算多得 10 金币。",
"普通波全是近战敌人，六成是突袭者。每份拾取物额外提供 1 点经验。",
"普通波射手占 55%，法师占 15%。宝箱出现率增加 10 个百分点。",
"林地能削弱敌军。敌人生命降低 20%，但每波结算少得 4 金币。"]
const GLYPHS=[["01110","11011","10101","11011","01110"],["00111","01110","11111","00110","01100"],["01111","00011","00101","01001","10000"],["01110","11111","11111","01110","00100"]]
var wave:int
var pos:=Vector2(960,414)
var target:=-1
var near:=-1
var clock:=0.0
var locked:=false
var failed:=false
var art:SpriteFrames
var guide:Texture2D
var walk:=false
var flip:=false

func _ready() -> void:
	size=Vector2(1920,1080)
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	art=get_tree().current_scene.player.playerAni.sprite_frames
	guide=preload("res://player/critters.gd").sprite("dog" if Main.selected_character=="player1" else "cat",0,false,1)

func retry() -> void:
	locked=false
	failed=true

func confirm() -> void:
	if near>=0 and not locked:
		locked=true
		chosen.emit(near)

func _input(e:InputEvent) -> void:
	if locked or not is_visible_in_tree():
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_E,KEY_ENTER,KEY_SPACE]:
		get_viewport().set_input_as_handled()
		confirm()
	elif e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		var m:=get_local_mouse_position()
		if Rect2(1260,950,330,74).has_point(m):
			confirm()
			return
		for i in range(4):
			if Rect2(GATES[i]-Vector2(164,92),Vector2(328,232)).has_point(m):
				if near==i:
					confirm()
				else:
					target=i
				return

func _process(delta:float) -> void:
	if locked:
		return
	clock+=delta
	var prev:=pos
	var axis:=Vector2(int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	if axis!=Vector2.ZERO:
		target=-1
		pos=(pos+axis.normalized()*560*delta).clamp(Vector2(440,170),Vector2(1480,670))
	elif target>=0:
		pos=pos.move_toward(GATES[target],650*delta)
		if pos==GATES[target]:
			target=-1
	walk=prev!=pos
	if prev.x!=pos.x:
		flip=prev.x>pos.x
	var last:=near
	near=-1
	for i in range(4):
		if pos.distance_to(GATES[i])<=105:
			near=i
	if near!=last:
		failed=false
		if near>=0:
			SoundManager.play_sfx("ready",-16,1.1)
	queue_redraw()

func caption(s:String,x:int,y:int,w:int,px:int,col:Color) -> void:
	draw_string(preload("res://art/tianwai.res"),Vector2(x,y),s,HORIZONTAL_ALIGNMENT_CENTER,w,px,col)

func _draw() -> void:
	var cream:=Color("#fff3d3")
	var tint:Color=COLORS[near] if near>=0 else Color("#85e2e1")
	draw_rect(Rect2(0,0,1920,1080),Color("#10132a"))
	for j in range(160):
		var a:=Vector2((j*193)%1912,(j*j*71)%790)
		draw_rect(Rect2(a,Vector2(5,5)),Color("#36385c"))
	for i in range(4):
		var p:Vector2=GATES[i]
		var c:Color=COLORS[i]
		for k in range(1,12):
			var spot:=Vector2(960,414).lerp(p,k/12.0)
			draw_rect(Rect2(spot-Vector2(8,8),Vector2(16,16)),c.darkened(0.78))
		for y in range(-9,10):
			var width_px:=floorf(sqrt(100-y*y))*10
			draw_rect(Rect2(p.x-width_px,p.y+y*8,width_px*2,8),c.darkened(0.12 if near==i else 0.52))
			draw_rect(Rect2(p.x-width_px+9,p.y+y*8,width_px*2-18,8),c.darkened(0.76))
		for k in range(12):
			var angle:=k*TAU/12+clock*0.52
			var lamp:=p+Vector2(cos(angle)*111,sin(angle)*90)
			draw_rect(Rect2(lamp.snapped(Vector2(4,4))-Vector2(6,6),Vector2(12,12)),c)
		for y in range(5):
			for x in range(5):
				if GLYPHS[i][y][x]=="1":
					draw_rect(Rect2(p.x-35+x*14,p.y-35+y*14+roundf(4*sin(clock*3)),14,14),c)
		draw_rect(Rect2(p.x-183,p.y+94,366,49),Color("#191b38"))
		caption(Main.PATH_NAMES[i]+"   ·   "+Main.money(TAGS[i]),int(p.x)-183,int(p.y)+128,366,26,c)
	caption("西大陆驿站     /     第 %d – %d 波     /     %s"%[wave+1,wave+5,Main.mode_label()],0,62,1920,34,cream)
	var frame:=int(clock*9)%4 if walk else 0
	draw_set_transform(pos+Vector2(0,sin(clock*4)*3),0,Vector2(-1 if flip else 1,1))
	draw_texture_rect(art.get_frame_texture("default",frame),Rect2(-54,-54,108,108),false)
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(124,804,1672,242),tint)
	draw_rect(Rect2(129,809,1662,232),Color("#191932"))
	draw_texture_rect(guide,Rect2(163,839,164,164),false)
	var guide_name:="联军向导" if Main.endless else "界桥向导"
	var title:String=guide_name+"    /    "+("选择下一站" if near<0 else Main.PATH_NAMES[near])
	caption(title,344,865,590,32,tint)
	if near>=0:
		caption("目的地  ·  "+Main.MAPS[Main.route_region(near,wave+1)]+"   /   驻守五波",940,865,625,28,cream)
	var note:String="走近传送阵查看情报。选定后沿这条路线作战五波，直到下一位首领。" if near<0 else Main.money(NOTES[near])
	if failed:
		note="保存失败，尚未出发。请检查存储空间后重试。"
	draw_string(preload("res://art/tianwai.res"),Vector2(364,929),note,HORIZONTAL_ALIGNMENT_LEFT,1380,32,cream)
	draw_string(preload("res://art/tianwai.res"),Vector2(364,997),"WASD / 方向键移动   ·   点击阵台前往   ·   Esc 返回结算",HORIZONTAL_ALIGNMENT_LEFT,880,25,Color("#c0c4de"))
	if near>=0:
		draw_rect(Rect2(1260,950,330,74),tint)
		caption("E  /  确认传送",1260,998,330,30,Color("#18152b"))
