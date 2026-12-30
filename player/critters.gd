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
static func sprite(id: String, frame: int = 0, tiny: bool = false, role: int = -1) -> Texture2D:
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
	if not tiny:
		for x in [9,15]:
			img.fill_rect(Rect2i(x,11+bob,3,3),palette["#"])
			img.set_pixel(x,11+bob,Color.WHITE)
			img.set_pixel(x+2,13+bob,Color("#695269"))
			if frame==4:
				img.fill_rect(Rect2i(x,11+bob,3,2),palette["o"])
		for x in [7,18]:
			img.fill_rect(Rect2i(x,14+bob,3,1),palette["p"])
	if tiny:
		for x in [9,15]:
			img.fill_rect(Rect2i(x,13+bob,3,3),palette["#"] if frame!=4 else palette["o"])
			if frame==4:
				img.fill_rect(Rect2i(x,15+bob,3,1),palette["#"])
			else:
				img.set_pixel(x,13+bob,Color.WHITE)
		img.fill_rect(Rect2i(7,16+bob,3,1),palette["p"])
		img.fill_rect(Rect2i(18,16+bob,3,1),palette["p"])
	if not tiny and role>=0:
		dress(img,id,role,frame,bob)
	sprites[cache_key]=ImageTexture.create_from_image(img)
	return sprites[cache_key]

# Outfit stamps are baked into each sprite frame; weapons belong to the menu only.
static func dress(img: Image,id: String,role: int,frame: int,bob: int) -> void:
	var cat := id=="cat"
	var ink := Color("#261e32")
	var accents := ["48d8b1","ff7380","ffb546","b48dff","54eafa","61f4cc"] if cat else ["289c91","ce394b","d68736","956aff","36afdf","9ef9ee"]
	var a := Color(accents[role])
	var dark := Color("#454365") if cat else Color("#263143")
	var gold := Color("#ffdb70")
	var light := Color("#fff5d9")
	var colors := {"x":ink,"d":dark,"a":a,"g":gold,"w":light,"s":Color("#92a7c8"),"p":Color("#ff8da4"),"b":Color("#4b7d9c"),"t":Color("#cb7433")}
	if cat:
		for x in [9,15]:
			if frame!=4:
				img.fill_rect(Rect2i(x,10+bob,4,4),ink)
				img.fill_rect(Rect2i(x,10+bob,2,2),Color.WHITE)
				img.set_pixel(x+2,13+bob,Color("#ad785c"))
			img.fill_rect(Rect2i(x-1,14+bob,3,1),colors.p)
		stamp(img,12,14+bob,["wppw","wxxw","xwwx"],colors)
		stamp(img,8,18+bob,["xaaaaaaaaaax",".waaagg aaaw.".replace(" ",""),"..wwggggww..","...wwggww..."],colors)
	else:
		stamp(img,7,10+bob,["ttttt.ww.ttttt","txxxttwwttxxxt","ttwxxxtwtxxxwt","ttxxxtwwwtxxxt","tttwwwxxwwwttt","twwwwxxxxwwwwt","..wwwwxxwwww..","...wwxxxxww..."],colors)
		if frame==4:
			for x in [9,16]:
				img.fill_rect(Rect2i(x,12+bob,3,1),colors.t)
		stamp(img,7,18+bob,["xxaaaaaaaaaaxx","xsdxaag gaaxdsx".replace(" ",""),"xsdxdxggxdxdsx",".xxddxssxddxx.","...xddddddx..."],colors)
	match role:
		5:
			# Jade hairpin, crossing lapels and windblown silk
			stamp(img,7,bob,["......gg......","....g.ga.g....","....xgaagx....","...xxgwwgxx...","..xwwwaawwwx..",".xwswwggwwswx.","xwwswwwwwwswwx","xwswwsggswwswx","xswss.aa.ssswx","xsx........xsx"],colors)
			stamp(img,4,17+bob,["..xxx..........xxx..",".xaawwwaa..aawwwaax.","xaawwswwaggaawwswwax","xawwsxawwaawwaxswwax","xwwgx.xaagggax.xgwwx",".xggx.xggwaggx.xggx.","..xx.xwwaagaawx.xx..","....xwwaawwgaawx....","...xwsaawwawwsawx...","...xggggggggggggx..."],colors)
			stamp(img,0,14+frame%3,["aw.....","gaw..aa",".waaaaw","..www.."],colors)
			stamp(img,21,13+(frame+1)%3,[".....ag","....aaw","..aaaw.","aaww..."],colors)
		4:
			stamp(img,4,4+bob,["..xggx........xggx..","..xwgx........xwgx..","...xaaxxxxxxxxaax...","xxxaaccccccccccaaxxx","xaawwaaaxxxxaaawwaax","xawwwgaaxxxxagwwwaax",".xxxxxxx....xxxxxxx."],colors.merged({"c":Color("#71fbff")}))
			stamp(img,6,18+bob,["xaaaddggggddaaax",".xaaadgggddaaax.","..xxxddgggxxxx..","......gg........"],colors)
		0:
			stamp(img,6,5+bob,["...xxxxxxxxxx...","..xaaaaaaaaaax..",".xaaaawaaaaaaax.","xddddddggddddddx","...xxxxggxxxx..."],colors)
			stamp(img,3,2+bob,["wa....",".wa...","..wa..","..awa.","...agg"],colors)
			stamp(img,3,18+bob,["...aaa","..aaax","aaaxx.","ax...."],colors)
		1:
			stamp(img,6,6+bob,["..xxxxxxxxxxxx..","xaaaaaaggaaaaaax","xaaaaagwwgaaaaax",".xxxxxxggxxxxxx."],colors)
			stamp(img,2,6+bob,["aa..","xaa.","..aa","..xa",".aa.","aa.."],colors)
			for x in [6,18]:
				stamp(img,x,18+bob,[".xxxx","xgggx","xdddx",".aaa."],colors)
		2:
			stamp(img,4,3+bob,[".....xxxxxxxxxx.....","....xddssssddddx....","...xddddddddddddx...","...xaaaaggggaaaax...","...xddddgwwgddddx...","xxxxxxxxxggxxxxxxxxx",".xxddddddddddddddxx."],colors)
			stamp(img,8,19+bob,["xdd.......","..xdd.....","....xgg...","......xdd."],colors)
		3:
			stamp(img,4,0+bob,["..........xxxx......",".........xggwx......","........xaaxx.......",".......xaaaaax......","......xaawaaaax.....",".....xaaaaaaaadx....","....xddddggdddddx...","..xaaaaagwwgaaaaaax.","xxxxxxxxxggxxxxxxxxx"],colors)
			stamp(img,5,18+bob,["xaaaax......xaaaax","xdaaaxx....xxaaadx",".xdaaax....xaaadx.","..xxaax....xaaxx.."],colors)
	if cat:
		stamp(img,17,6+bob,[".pp.pp.","pppgppp",".pgwgp.",".pp.pp."],colors)
	else:
		stamp(img,4,9+bob,["gs.","sg.","..g"],colors)

static func stamp(img: Image,x: int,y: int,rows: Array,palette: Dictionary) -> void:
	for j in range(rows.size()):
		for i in range(rows[j].length()):
			var code: String = rows[j][i]
			if code!=".":
				img.set_pixel(x+i,y+j,palette[code])

