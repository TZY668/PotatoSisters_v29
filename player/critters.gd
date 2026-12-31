extends RefCounted

# Pixel stamps shared by the portraits, run cycles and miniature followers.
const BODY = [
"......########......",
"....##oooooooo##....",
"...#ooosossosooo#...",
"..#ooooosoosooooo#..",
"..#oooooooooooooo#..",
".#oooo##oooo##oooo#.",
".#oooo#wowwo#woooo#.",
".#oooo##owwo##oooo#.",
".#ooppoww##wwoppoo#.",
".#oooowwwwwwwwoooo#.",
"..#sooww#ww#wwoos#..",
"...##swwwwwwwws##...",
"....#rrrryyrrrr#....",
"....#orr#yy#rro#....",
"...#wo#wwwwww#ow#...",
"...#ww#wwwwww#ww#...",
"....##swwwwwws##....",
".....#ooo##ooo#.....",
".....#www##www#.....",
"......###..###......"]
const TONES = {
	"cat":["ffac35","cd6327","58d4c4"], "dog":["d89148","824330","eb5148"],
	"mouse":["a5a8ce","7175a4","ffc448"], "rabbit":["fff2ed","dbadc3","e26597"],
	"fox":["f47e32","ad442b","62c4fc"]}
static var sprites:Dictionary={}
const OUTFITS=preload("res://art/wardrobe.png")
static var suits:Dictionary={}
static func outfit(id:String,frame:int,role:int) -> Texture2D:
	var column:=clampi(frame,0,6)
	var row:=2*(role if role>=0 and role<6 else 6)+int(id=="dog")
	var key:=row*7+column
	if not suits.has(key):
		var image:=AtlasTexture.new()
		image.atlas=OUTFITS
		image.region=Rect2(column*40,row*40,40,40)
		image.filter_clip=true
		suits[key]=image
	return suits[key]
static func sprite(id: String, frame: int = 0, tiny: bool = false, role: int = -1) -> Texture2D:
	if not tiny and id in ["cat","dog"]: return outfit(id,frame,role)
	var cache_key:="%s/%d/%d/%d"%[id,frame,int(tiny),role]
	if sprites.has(cache_key): return sprites[cache_key]
	var colors: Array = TONES[id]
	var palette := {"#":Color("#291e32"),"o":Color(colors[0]),"s":Color(colors[1]),"w":Color("#fff5d8"),"r":Color(colors[2]),"y":Color("#ffdb50"),"p":Color("#ff9295")}
	var img := Image.create(28,28,false,Image.FORMAT_RGBA8)
	var ears := ["##.....","#o#....","#oo#...","#opp#..","#oppo#.","#ooooo#"]
	if id == "dog":
		ears = ["..####.",".#ssss#","#sssss#","#sssss#","#ssss#.","#sss#..",".###..."]
	elif id == "rabbit":
		ears = ["..###..",".#owo#.",".#opo#.",".#opo#.",".#opo#.",".#owo#."]
	elif id == "mouse":
		ears = [".####..","#oooo#.","#opppo#","#opppo#","#opppo#",".#ooo#.","..###.."]
	var bob: int = 1 if frame%2==1 else 0
	for y in range(BODY.size()):
		for x in range(20):
			var c: String = BODY[y][x]
			if c==".":
				continue
			if id!="cat" and y<=3 and c=="s":
				c="o"
			if id=="dog" and x>=10 and x<=12 and y<9 and c=="o":
				c="w"
			if id=="dog" and y==4 and x in [6,7,12,13]:
				c="w"
			if y in [5,6,7] and x in [6,7,12,13]:
				c="w" if y==5 and x in [6,12] else "#"
				if frame==4 and y!=7:
					c="o"
			if y==6 and x==14:
				c="o"
			if tiny and y in [12,13,14]:
				continue
			var dy: int = y+6+(bob if y<16 else 0)
			if y>=17 and ((frame==1 and x<10) or (frame==3 and x>=10)):
				dy-=1
			if tiny:
				dy += 2 if y<12 else -1
			img.set_pixel(x+4,dy,palette[c])
	for y in range(ears.size()):
		for x in range(7):
			var c: String = ears[y][x]
			if c==".":
				continue
			var px: int = x+(2 if id in ["dog","mouse"] else 6 if id=="rabbit" else 5)
			var py: int = y+bob+(5 if id=="dog" else 1 if id=="rabbit" else 3 if id=="mouse" else 2)+(2 if tiny else 0)
			for dx in [px,27-px]:
				if id in ["dog","mouse"] or img.get_pixel(dx,py).a==0:
					img.set_pixel(dx,py,palette[c])
	if id=="dog":
		img.fill_rect(Rect2i(12,14+bob+(2 if tiny else 0),4,2),palette["#"])
		img.fill_rect(Rect2i(13,16+bob+(2 if tiny else 0),2,2),palette["p"])
	if id=="cat":
		for x in [4,5,22,23]:
			for y in [14,16]:
				img.set_pixel(x,y+bob+(2 if tiny else 0),palette["#"])
	if tiny:
		for x in [9,15]:
			img.fill_rect(Rect2i(x,13+bob,3,3),palette["#"] if frame!=4 else palette["o"])
			if frame==4:
				img.fill_rect(Rect2i(x,15+bob,3,1),palette["#"])
			else:
				img.set_pixel(x,13+bob,Color.WHITE)
		img.fill_rect(Rect2i(7,16+bob,3,1),palette["p"])
		img.fill_rect(Rect2i(18,16+bob,3,1),palette["p"])
	sprites[cache_key]=ImageTexture.create_from_image(img)
	return sprites[cache_key]

static func stamp(img: Image,x: int,y: int,rows: Array,palette: Dictionary) -> void:
	for j in range(rows.size()):
		for i in range(rows[j].length()):
			var code: String = rows[j][i]
			if code!=".":
				img.set_pixel(x+i,y+j,palette[code])

