extends RefCounted

const THEMES = [
["ffa034","bf4e24","753039","ffe467","65ffe2"],
["76eafa","328dcc","2d437e","dbfaff","ff9bad"],
["ed9aff","9047c5","502b78","ffd879","abff86"]]
const LID = [
"....xxxxxxxxxxxxxxxx....",
"..xxggggggggggggggggxx..",
".xgwwggwwwwwwwwwwggwwgx.",
".xwggaagaaaaaaaagaaggwx.",
"xgggsggsggggggggsggsgggx",
"xgwaagbaaaaaaaaabgaawggx",
"xggabgbbbbbbbbbbbgbabggx",
"xggbbgsssssssssssgbbsggx",
"xggggggggggggggggggggggx",
"xxxxxxxxxxxxxxxxxxxxxxxx"]
const BASE = [
".xggggggggggggggggggggx.",
".xwwggbaaaaaaaaaabggwwx.",
".xggsgbbbbbbbbbbbbgsggx.",
".xggbgssssssssssssgbggx.",
".xggagbbbbbbbbbbbbgaggx.",
".xggsgbbbbbbbbbbbbgsggx.",
".xwgggssssssssssssgggwx.",
".xggggggggggggggggggggx.",
".xxxxxxxxxxxxxxxxxxxxxx.",
"..xsssx..........xsssx..",
"..xxxxx..........xxxxx.."]
const MARKS = [
["..mmm..",".mwwwm.","mwmgwgm","mwgmgmm","mgwggmm",".mmmmm.","..mmm.."],
["...m...",".m.m.m.","..mmm..","mmwwwmm","..mmm..",".m.m.m.","...m..."],
["...m...","..mwm..","..mwm..","mmwwwmm","..mwm..","..mmm..","...m..."]]
const STAR = ["....x....","...xwx...","...xgx...","xxxgwgxxx","xwgwwwgwx",".xggwggx.","..xgmgx..","..xm.xmx.",".xx...xx."]
static var cache: Dictionary={}
static func palette(k:int) -> Dictionary:
	var c:Array=THEMES[k]
	return {"x":Color("#1d1632"),"g":Color(c[3]),"w":Color("#fffbdc"),"a":Color(c[0]),"b":Color(c[1]),"s":Color(c[2]),"m":Color(c[4])}

static func chest(k:int,step:int) -> Texture2D:
	var key:=k*10+step
	if cache.has(key):
		return cache[key]
	var im:=Image.create(32,32,false,Image.FORMAT_RGBA8)
	var pal:=palette(k)
	var brush:=preload("res://player/critters.gd")
	var y:=11-step*3
	brush.stamp(im,4,y,LID,pal)
	if step>0:
		for row in range(y+10,22):
			im.fill_rect(Rect2i(5,row,22,1),pal.x)
			im.fill_rect(Rect2i(6,row,20,1),pal.s if row<18 else pal.a)
		brush.stamp(im,6,17,["...gg....wg...gg....",".ggwwg..gwgg.gwwg.g.","gwggggggwwwwggggwggg","ggggwwggggggggwwgggg","wwwwwwwwwwwwwwwwwwww"],pal)
	brush.stamp(im,4,21,BASE,pal)
	brush.stamp(im,12,18,[".xxxxxx.","xggwwggx","xgxxxxgx","xgxmmxgx","xgxwwxgx","xggxxggx",".xggggx.","..xxxx.."],pal)
	if step==0:
		brush.stamp(im,12,3,MARKS[k],pal)
	cache[key]=ImageTexture.create_from_image(im)
	return cache[key]

static func star() -> Texture2D:
	if not cache.has(50):
		var im:=Image.create(9,9,false,Image.FORMAT_RGBA8)
		preload("res://player/critters.gd").stamp(im,0,0,STAR,palette(0))
		cache[50]=ImageTexture.create_from_image(im)
	return cache[50]

static func coin(frame:int) -> Texture2D:
	var key:=60+frame
	if cache.has(key):
		return cache[key]
	var im:=Image.create(12,12,false,Image.FORMAT_RGBA8)
	var pal:=palette(0)
	var width:int=[5,4,3,2,3,4][frame]
	for y in range(1,11):
		var r:=maxi(1,width-(2 if y==1 or y==10 else 1 if y==2 or y==9 else 0))
		im.fill_rect(Rect2i(6-r,y,r*2,1),pal.x)
		if r>1 and y>1 and y<10:
			im.fill_rect(Rect2i(7-r,y,2*r-2,1),pal.a if y>7 else pal.g)
			im.set_pixel(7-r,y,pal.w if y<6 else pal.a)
	if width>=4:
		preload("res://player/critters.gd").stamp(im,4,3,[".ww.","waag","gaag","gaag",".aa."],pal)
	cache[key]=ImageTexture.create_from_image(im)
	return cache[key]
