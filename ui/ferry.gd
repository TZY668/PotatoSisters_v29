extends Control
const ATLAS=preload("res://art/ferry.png")
const GOLD=Color("#ffdb91")
const MINT=Color("#90f7dc")
const FONT=preload("res://art/tianwai.res")
var at:=0
var age:=0.0
var speaker:=""
var title:=""
var knock:=0
var sounded:=0
var index:=0
var total:=1
var last_frame:=-1
var voice:=AudioStreamPlayer.new()
var sparks:=Node2D.new()
var next_page:=""
static func panorama(i:int) -> AtlasTexture:
	var image:=AtlasTexture.new()
	image.atlas=ATLAS
	image.region=Rect2(4+(i%2)*887,4+[0,296,592][int(i/2)],878,287)
	image.filter_clip=true
	return image
func _ready() -> void:
	mouse_filter=MOUSE_FILTER_IGNORE
	size=Vector2(1920,1080)
	texture_filter=TEXTURE_FILTER_NEAREST
	add_child(voice)
	add_child(sparks)
	sparks.draw.connect(motes)
func cue(data:Array,heading:String,i:int,n:int,hint:String) -> void:
	at=data[0]
	speaker=data[3]
	title=heading
	knock=data[4]
	index=i
	total=n
	next_page=hint
	age=0
	last_frame=-1
	sounded=0
	voice.stop()
	voice.stream=preload("res://audio/sfx/oar.wav")
	voice.volume_db=-9
	queue_redraw()
	sparks.queue_redraw()
func _process(dt:float) -> void:
	age+=dt
	if sounded<knock and age>=0.25+sounded*0.36:
		voice.pitch_scale=0.89 if at==1 else 1.03
		voice.play()
		sounded+=1
	var tick:=int(age*(12 if Main.mobile_lite else 24))
	if last_frame!=tick:
		last_frame=tick
		sparks.queue_redraw()
func letters(s:String,x:int,y:int,w:int,px:int,c:Color) -> void:
	draw_string(FONT,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,w,px,c)
func _draw() -> void:
	draw_rect(Rect2(0,0,1920,1080),Color("#071624"))
	draw_texture_rect(panorama(at),Rect2(0,0,1920,628),false)
	draw_rect(Rect2(0,627,1920,4),GOLD)
	draw_rect(Rect2(0,34,535,74),Color("#061422e6"))
	draw_rect(Rect2(0,34,9,74),GOLD)
	letters(title,54,83,478,31,GOLD)
	draw_rect(Rect2(1666,34,254,74),Color("#061422d9"))
	letters("跳过   →" if Main.mobile_lite else "跳过    Esc",1725,82,178,27,GOLD)
	draw_rect(Rect2(102,684,9,38),MINT)
	letters(speaker,135,716,880,36,MINT)
	for i in range(total):
		var point:=Vector2(1784-42*(total-1-i),702)
		draw_set_transform(point,PI/4)
		draw_rect(Rect2(-9,-9,18,18),GOLD if i<=index else Color("#385166"))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(106,956,1708,2),Color("#355066"))
	letters(("←   上一页" if index>0 else "断 剑 归 舟")+"     /     %02d    ·    %02d"%[index+1,total],107,1021,500,25,Color("#a1b8cb"))
	draw_string(FONT,Vector2(804,1024),next_page,HORIZONTAL_ALIGNMENT_RIGHT,1007,27,Color("#c6dcdf"))
func motes() -> void:
	for j in range(12 if Main.mobile_lite else 24):
		var p:=Vector2(fposmod(j*283+sin(j+age)*33+age*12,1920),fposmod(j*131-age*(16+j%5*6),610))
		var tint:=Color(GOLD if at!=5 else Color("#ffe7de"),(0.52+0.42*sin(j+age*2))*minf(age*2,1.0))
		sparks.draw_rect(Rect2(p.snapped(Vector2(3,3)),Vector2(4+j%3*2,4)),tint)
	for j in range(sounded):
		var p:=Vector2(1416+j*86,701)
		var t:=minf(1.0,(age-0.25-j*0.36)*1.4)
		sparks.draw_arc(p,9+31*t,0,TAU,24,Color(GOLD,1-t),3)
		sparks.draw_circle(p,6,GOLD)
