extends RefCounted
# Left half of each silhouette. Body, articulated limbs and light layers use separate stamps.
const FORMS = {
"melee":[
".........x........",
"........xax.......",
"........xhlx......",
"........xhalx.....",
".........xhalxxxxx",
".........xlaashhhh",
"........xxsshaaaaa",
".......xhaaaalsssa",
"......xhlssallxssx",
"......xalxxssddxxd",
"......xlxdxxdddddd",
"......xsxddxgggddd",
".......xxddxwwggdd",
".......xssddgggddd",
"........xsaxdddxxx",
".........xlaxxxbxb",
"........xsslaaxbbb",
".......xhaaxllaxxx",
"......xlllsaxxsaag",
"......xssssdxddxgg",
".......xxdxxxssdxg",
".........xxxlaaxdx",
"..........xalllsx.",
"..........xssxxx.."],
"runner":[
"......x...........",
"......xx..........",
"......xax.........",
"......xhlx........",
".......xhalx......",
".......xhaaalxxxxx",
"........xhhaallaaa",
".........xssahlssx",
".........xalssxxdd",
"..........xaxddggd",
"..........xsxdwwwg",
"...........xlxdggd",
"..........xssaxxxx",
".........xhlxsbbxb",
"........xalx.xddxx",
".......xssx..xllag",
".......xxx..xxddxg",
"...........xhalxdx",
"...........xsaxx..",
"..........xslx....",
"..........xxx....."],
"ranged":[
".................g",
"................gw",
".................g",
".............gg...",
"...........gg..ggg",
"..........g.......",
"...............xxx",
".............xxhaa",
"...........xxhaalh",
"..........xhaallaa",
".........xhaalsxxx",
"........xhalxxdddg",
"........xalxdddgww",
".......xlaxxddgwgw",
".......xsaxdddgwdx",
"........xsaxddgwgg",
".........xslxddggw",
"..........xssxxxgg",
"..........xaalssxx",
".........xhaaaalgg",
".........xllssxggw",
"........xssdddxsgg",
"........xlddxxdxxs",
".......xsdxx.xsdxd",
".......xxx...xlddx",
".............xsxx.",
"..............x..."],
"boss":[
".......x..........",
"......xax........g",
".....xhlx.......gw",
".....xalx...x..ggw",
"....xhalx..xgx..gg",
"....xhalx..xwax..x",
"....xhaalxxagaxxxg",
".....xhhaaxallxagg",
".....xlaaalssahhax",
"......xxlllxaallag",
".......xssxahlssxg",
"......xxaxhaaxdddx",
".....xhlxxalxddggd",
"....xhaalxasxdgwwg",
".....xlaaxsaxddggd",
"......xssxlaaxdddd",
".......xxdxxlaaxxx",
"........xalxssabxb",
".......xlahaxssbbb",
"......xhlssaalaxxx",
"......xllxxdxxlaxg",
".......xxdddxaxggw",
"........xssxxaxgww",
".........xxdlaxggw",
"........xxaalssxxg",
".......xhaaaaxxssx",
"......xallssxlddxx",
"......xlssxxxsddx.",
".....xsxxx..xlddx.",
".....xx....xssxx..",
"...........xxx...."]}
const LIMBS = {
"melee":["....xx..","...xhax.","..xhalxx",".xhaaaal","xhlsslla","xaslxxss","xssxddxx",".xxsggsx",".xhalalx","xhaaalss","xllsxsxx","xbsxbxbx","xbxxbxxx",".x..x..."],
"runner":["x.........","xx........","xax.......","xhlxx.....",".xhaax....",".xhaalxx..","..xhlaalxx","..xallllsa","...xssxssl","...xlddxxx","....xgggx.",".....xxgxx",".......xx."],
"ranged":["...g....","..gwg...","...g....","........","...x....","..xgx...","..xwgx..",".xgwgx..","xagwgax.",".xgggx..","..xax...","...x...."],
"boss":["..x......",".xax.....",".xhax....",".xhaaxx..","..xhaalxx",".xxaaalla","xhlaxssls","xalxdggxs","xxlxdwgxd",".xsxdggxx","..xxsssxx",".xhaaxlaa","xhaaalxll","xllssxxss","xbxxbbxxb","xbxxbxxxb",".x..x...x"]}
const COLORS = {
"melee":["b9f765","5dac54","276457","203b47","ffbf44"],
"runner":["ffe892","ff8835","ca414e","682955","ffec6e"],
"ranged":["b6cfff","7775ed","4f43ae","362461","49fff2"],
"boss":["ffdd89","f36e50","97344c","462642","ff487e"]}
static var cache: Dictionary = {}
static func texture(kind: String,f: int,rage: bool=false) -> Texture2D:
	if kind != "boss":
		return preload("res://enemy/familiars.gd").texture(kind,f)
	var im := Image.create(40,40,false,Image.FORMAT_RGBA8)
	var shades: Array = COLORS[kind]
	var pal := {"x":Color("#100e23"),"d":Color("#221e38"),"b":Color("#ffedc6"),"w":Color("#fffcd8"),"h":Color(shades[0]),"a":Color(shades[1]),"l":Color(shades[2]),"s":Color(shades[3]),"g":Color(shades[4])}
	if rage:
		pal.h = Color("#fff6cf")
		pal.a = Color("#ffbe38")
		pal.l = Color("#f53a35")
		pal.g = Color("#86fcff")
	var hop: int = [0,-1,-2,-1,0,1][f]
	var y: int = int((40-FORMS[kind].size())*0.5)+hop
	var limb_y: int = {"melee":18,"runner":11,"ranged":15,"boss":13}[kind]
	var limb_x: int = 2 if kind=="boss" or kind=="runner" else 3
	if kind=="runner":
		limb_y += hop*2
	if kind=="boss" or kind=="ranged":
		limb_x += hop
		limb_y -= hop
	for side in range(2):
		var stride: int = [0,1,2,0,-1,-2][f]*(1 if side==0 else -1)
		stamp(im,FORMS[kind],2,y,side,pal,f)
		stamp(im,LIMBS[kind],limb_x,limb_y+stride,side,pal,f)
		if kind=="melee":
			stamp(im,["xssxx","xalax","xlllx","xxxxx"],12,30+stride,side,pal,f)
		if kind=="ranged" or kind=="boss":
			for j in range(3):
				var pos := Vector2i(2+(j*7+f)%9,30-(j*11+f*2)%28)
				if side==1:
					pos.x=39-pos.x
				if im.get_pixelv(pos).a==0:
					im.set_pixelv(pos,pal.g)
	return ImageTexture.create_from_image(im)

static func stamp(im: Image,rows: Array,x: int,y: int,side: int,pal: Dictionary,f: int) -> void:
	for j in range(rows.size()):
		for i in range(rows[j].length()):
			var c: String = rows[j][i]
			if c==".":
				continue
			var px: int = x+i if side==0 else 39-x-i
			im.set_pixel(px,y+j,pal.w if c=="g" and (j+f)%6==0 else pal[c])

# Baked from texture() at build time, one shared atlas for all six-frame loops.
const SHEET:=preload("res://art/mobs38.png")
const ROWS:={"melee":0,"runner":1,"guard":2,"medic":3,"ranged":4,"mage":5,"boss":6}
static func frames(kind: String, rage: bool=false) -> SpriteFrames:
	var key: String = kind+str(rage)
	if cache.has(key):
		return cache[key]
	var out := SpriteFrames.new()
	for f in range(6):
		var frame:=AtlasTexture.new()
		frame.atlas=SHEET
		frame.region=Rect2(40*f,40*(int(ROWS.get(kind,0))+int(rage and kind=="boss")),40,40)
		out.add_frame("default",frame)
	out.set_animation_speed("default",14 if kind=="runner" or rage else 7)
	cache[key]=out
	return out
