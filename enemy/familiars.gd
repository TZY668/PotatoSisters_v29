extends RefCounted

const HATS = {
"melee":[".......xx.......",".....xxggxxx....","....xwwggggx....",".....xxggxx.....",".......xx......."],
"runner":["..xxx......xxx..",".xwwpx....xpwwx.",".xwwpx....xpwwx.","..xwpx....xpwx..","..xwwxxxxxxwwx.."],
"ranged":[".......xx.......","......xwwx......",".....xwaasx.....","......xssx......",".......xx......."],
"guard":[".......xx.......","......xggx......","...xxxgwwgxxx...","..xwwssggssssx..",".xwsssxxxxssssx.","xssssxggggxssssx","xxxxxggwwggxxxxx"],
"medic":["......xxxx......",".....xwwwwx.....","....xwwppwwx....","...xwwppppwwx...","..xwwwwppwwwwx..","..xwwwwwwwwwwx..","..xxxxxxxxxxxx.."],
"mage":[".........xxx....","........xaasx...",".......xawwasx..","......xaaaaaxx..",".....xaggggax...","..xxxgggwwggxxx.",".xssssssggssssssx","..xxxxxxxxxxxx.."]
}
const COLORS = {"melee":["96ebaa","459f81"],"runner":["ffac97","da596f"],"ranged":["85daff","5574d0"],"guard":["88acdb","48598c"],"medic":["83f1da","3898a6"],"mage":["c3a1ff","7149b5"]}
const BODY = [
".....xxxxxx.....",
"...xxwwaaaaxx...",
"..xwwaaaaaaasx..",
".xwaaaaaaaaaasx.",
".xaaaaaaaaaaasx.",
"xaaaaaaaaaaaaasx",
"xaaaxxaaaaxxaasx",
"xaaawxaaaawxaasx",
"xaaaxxaaaaxxaasx",
"xappaaaxxaaappsx",
".xaaaaawwaaaasx.",
".xsaawwwwwwassx.",
"..xsswwggwwssx..",
"...xxssssssxx...",
".....xxxxxx....."]
static func texture(kind: String,f: int) -> Texture2D:
	if kind in ["melee","guard"]:
		return cub(kind=="guard",f)
	var im := Image.create(40,40,false,Image.FORMAT_RGBA8)
	var pal := {"x":Color("#241d39"),"w":Color("#fff8e3"),"p":Color("#ff7293"),"g":Color("#ffca55"),"a":Color(COLORS[kind][0]),"s":Color(COLORS[kind][1])}
	var y: int = 13+[0,-1,-2,-1,0,1][f]
	var stamp := preload("res://player/critters.gd")
	for x in [13,21]:
		stamp.stamp(im,x,26+int(f==2),[".xxxx.","xsaasx",".xxxx."],pal)
	stamp.stamp(im,12,y,BODY,pal)
	if f==5:
		for x in [16,22]:
			stamp.stamp(im,x,y+6,["aa","xx","aa"],pal)
	stamp.stamp(im,12,y-HATS[kind].size()+2,HATS[kind],pal)
	for x in [9,26]:
		stamp.stamp(im,x,y+8+int(f==3),[".xxx.","xwaax","xassx",".xxx."],pal)
	if kind=="guard":
		stamp.stamp(im,22,y+7,[".xxxxxxx.","xgggggggx","xgsswssgx","xgswwwsgx","xgsswssgx",".xgsssgx.","..xgggx..","...xxx..."],pal)
	elif kind=="mage" or kind=="medic":
		stamp.stamp(im,27,y+4,["..xxx..",".xgwgx.","xgwwwgx",".xgwgx.","..xxx..","..xgx..","..xgx..","..xgx..","..xxx.."],pal)
	elif kind=="ranged":
		stamp.stamp(im,9,y+10,[".xxxxx.","xgggggx",".xxwxx.","..xgx..","...x..."],pal)
	return ImageTexture.create_from_image(im)

static func cub(lion: bool,f: int) -> Texture2D:
	var im := Image.create(40,40,false,Image.FORMAT_RGBA8)
	var pal := {"x":Color("#261a36"),"w":Color("#fff4d6"),"p":Color("#ff827d"),"a":Color("#ffcb61" if lion else "#ff9b3e"),"s":Color("#d36333"),"b":Color("#733641"),"m":Color("#b74735"),"t":Color("#48d4be")}
	var y: int = 10+[0,-1,-2,-1,0,1][f]
	var art := preload("res://player/critters.gd")
	if lion:
		for j in range(16):
			var d := Vector2.from_angle(TAU*j/16)*9
			art.stamp(im,16+roundi(d.x),y+4+roundi(d.y),["..xxxx..",".xssssx.","xssmmm mx".replace(" ",""),"xsmmmmmx","xmmmmmmx","xmmmmmbx",".xmbbbx.","..xxxx.."],pal)
	else:
		art.stamp(im,26,y+10+int(f==1),[".....xxx","....xssx","....xaxx","....xax.","...xbax.","xxxasx..","xssxx..."],pal)
	for x in [10,24]:
		art.stamp(im,x,y-2,[".xxxx.","xaaaax","xwppax","xappax",".xxxx."],pal)
	for x in [13,21]:
		art.stamp(im,x,26+int((x==13)==(f<3)),[".xxxx.","xaaaax","xwwwwx",".xxxx."],pal)
	art.stamp(im,10,y,["......xxxxxxxx......","...xxxaaaaaaaa xxx...".replace(" ",""),"..xaaaaaaaaaaaaaax..",".xaaaaaaaaaaaaaaaax.",".xaaaaaaaaaaaaaaaax.","xaaaaaaaaaaaaaaaaaax","xaaaaaaaaaaaaaaaaaax","xaaaaaaaaaaaaaaaaaax","xaaaaaaaaaaaaaaaaaax","xaaaaaaaaaaaaaaaaaax","xaappaaawwwwaaappaax",".xaaaawwwxxwwwaaaax.",".xsaaawwxwwxwwaaasx.","..xsswwwwppwwwwssx..","...xxssssssssssxx...","....xttttttttttx....",".....xxxtwwtxxx.....","........xxxx........"],pal)
	for x in [14,23]:
		art.stamp(im,x,y+6,["...","xxx","...","..."] if f==5 else ["xxx","wxx","xxx",".bx"],pal)
	if not lion:
		art.stamp(im,16,y+1,["bb.bb.bb",".b.bb.b.","...bb..."],pal)
		for x in [11,27]:
			art.stamp(im,x,y+5,["bb","..","bb"],pal)
	else:
		art.stamp(im,16,y-2,["..xx.xx.","xxaaxax.","xaaaaaax",".xsaaax.","..xssx.."],pal)
	if f==5:
		art.stamp(im,18,y+12,["xxxx","xppx"],pal)
	return ImageTexture.create_from_image(im)
