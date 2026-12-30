extends RefCounted

const PALETTE={"x":"12152c","d":"35385b","s":"7183a6","w":"fff7dc","o":"e48946","g":"ffcf6c","r":"f6545b","p":"b08152","i":"6fb8de","t":"43a68a","m":"a0e983","c":"72ffee"}
const ART={
"crystal":[".....xx.....","....xwwx....","...xwccax...","..xwwccatx..",".xwwacaatdx.","xwwacaaattdx","xwcacaaattdx",".xcaaattddx.","..xaatdddx..","...xctddx...","....xtdx....",".....xx....."],
"jade":["....g..................","...xgx.................","..xgagxxxxxxxxxxxx.....","xxxxgwwwwwwwwwwwwwxxx..","gaagcccccccccccccccccwx","xxxxgaaaaaaaaaaaaaxxx..","..xgagxxxxxxxxxxxx.....","...xgx.................","....g.................."],
"volt":["............xx....","..........xxcx....",".........xgcxxxx..","...xxxxxxgwwcccgxx","xxxsaaaaaxgggxxxx.","xggwwwwwgcgcx.....","xxxdssssxccx......","...xxxxxxcx.......","........xx........"],
"bag":[".....xxxxxx.....","....xoggggox....","..xxxoxxxxoxxx..",".xggggggggggggx.",".xowwwwwwwwwgox.","xoggggggggggggox","xodoooooooooodox","xooxxxxxxxxxxoox","xooxggggggggxoox","xooxoooagoooxoox","xooxoooaaoooxoox","xooxooooooooxoox",".xoxxxxxxxxxxox.",".xddddddddddddx.","..xxxxxxxxxxxx.."],
"staff":["..................xxx....","................xxgagxx..","...............xgaawaagx.","...............xawwcwwax.","xxxxxxxxxxxxxxxxaacccaax.","xggddgaagggddggxawwcwwax.","xxxxxxxxxxxxxxxxgaawaagx.","................xxgagxx..","..................xxx...."],
"map":[
"..................",".....xx.......xx..","...xxwwxx...xxwx..",".xxwwwwwwxxxwwwxx.",".xwwwmmwwwggwmmwx.",".xwmmtmmwiggmmmwx.",".xwmtmtwwiggwwwgx.",".xwwwwwwiggrwrwgx.",".xwppwwiiggwrrwgx.",".xwpwwiwwggrwrwgx.",".xwwwiiwwggwwwggx.",".xwmiwwmwggwmmtgx.",".xwmwwxmwgwmmtxgx.",".xwwxx.xxgwtxx.xx.",".xxx.....xxx......",".................."],
"glass":[
"xxxxxxxxxxxxx","xwgggggggggox",".xxdddddddxx.",".xwcaaaaaasx.","..xwcaaaasx..","...xwcaasx...","....xdasx....",".....xax.....","....xsadx....","...xs.a.sx...","..xs.aaa.sx..",".xscaaaaaasx.",".xxcccccccxx.","xwgggggggggox","xxxxxxxxxxxxx"],
"sword":[
"........xx..............",".......xggx.............",".......xgwx.....xxxxxx..","........xgx.xxxxwwwwwxx.","........xgxxwwwwwwwwwwxx","xx..xxxxogxaaaaaaaaaaaax","xgxxooooacxassssssssxxx.","xwggddddogxdddddxxxx....","xx..xxxxggxxxxxx........",".......xgwx.............",".......xggx.............","........xx.............."],
"bow":[
"...xxx...........","....xgxx.........",".....xsaxx.......",".....xdwawx......","......xxsgx......","......x.xagx.....",".......x.xax..x..","xxx....x.xgx..xx.",".xawxxxxxxgxxxwxx","..xwwwwwwwwwwwwax",".xasxxxxxxgxxxwxx","xxx....x.xgx..xx.",".......x.xax..x..","......x.xagx.....","......xxsgx......",".....xdwawx......",".....xsaxx.......","....xgxx.........","...xxx..........."],
"pistol":[
"...xx.......xx....","..xggxxxxxxxggxxx.","xxwwwwwwwwwwwwwwxx","xssaaaaaaaaddddggx","xdsdddddddsssssggx","xxggggxxxxxxxxxxx.","..xosx..xdx.......","..xggxxxxx........",".xodgx............",".xggsx............","xxxxx............."],
"smg":[
".....xxx......xx.....","....xcccxxxxxxggxx...","xxxxxdxxxxxxxxxdxxxxx","xwwwssaaaaaawsssssggx","xdssddddgggggdddddgox","xxddxxdxxxxxxgxxxxxxx",".xggxxx.x.xaax.......",".xgox.xxx.xsax.......","xggsx......xsax......","xxxx.......xsox......","............xxx......"],
"shotgun":[
"..............xx......xx..","......xxxxxxxxxxxxxxxxxxxx","..xxxxwwwwwwwwwwwwwwwwwggx","xxaaaaassddddssssssssssggx","xwgggggaaaagggggggggdddxxx","xgooooxxdxxoooooooooxxxx..","xgooox.x..xgggggggggx.....","xgoxx..xxxx.xxxxxxxx......","xxx......................."],
"sniper":[
"......xxx.....xxx...........","......xcxxxxxxccx...........","......xwwwwswssdx...........",".......xxgxddxxx........xxx.","xxxxxxxxxxxxxxxxxxxxxxxxxxxx","xwwaaawwwaaaaasssssssssswggx","xsooooggggddggdddddddddddoox","xoooxxxxddxxsxxxxxxxxxxxxxxx","xoxx..xgx..xsx..............","xx....xgx..xax..............","......xxx..xxx.............."]}
static var cache:Dictionary={}
static func texture(key:String,accent:Color=Color("#63eddd")) -> Texture2D:
	var code:=key+accent.to_html()
	if cache.has(code): return cache[code]
	var rows:Array=ART[key]
	var width:=0
	for row in rows:
		width=maxi(width,row.length())
	var img:=Image.create(width,rows.size(),false,Image.FORMAT_RGBA8)
	for y in range(rows.size()):
		for x in range(rows[y].length()):
			var k:String=rows[y][x]
			if k!=".":
				img.set_pixel(x,y,accent if k=="a" else Color(PALETTE[k]))
	cache[code]=ImageTexture.create_from_image(img)
	return cache[code]

static func plate(node:CanvasItem,r:Rect2,edge:Color) -> void:
	for i in range(3):
		var b:=r.grow(-2*i)
		var c:Color=[Color("#0b0c21"),edge,Color("#141831f1")][i]
		node.draw_rect(Rect2(b.position+Vector2(6,0),b.size-Vector2(12,0)),c)
		node.draw_rect(Rect2(b.position+Vector2(0,6),Vector2(b.size.x, b.size.y-12)),c)
	node.draw_rect(Rect2(r.position+Vector2(9,4),Vector2(r.size.x-18,3)),Color(edge,0.38))
