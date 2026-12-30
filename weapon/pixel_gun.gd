extends RefCounted
const SHAPES = {
"pistol":["..xx....x...","xxxxxxxxxxxx","xwwwaaaaassx","xsssggggdddx","xxddxxxxxxx.",".xggxxx.....",".xgsx.......","xxxx........"],
"smg":["..xx....xx.....",".xxxxxxxxxxxxxx","xwwwaaasssssggx","xsssgggdddxxxxx","xxddxxxsxx.....",".xgxx.xasx.....",".xxx..xasx.....",".......xxx....."],
"shotgun":["..xx...........xx.","xxxxxxxxxxxxxxxxxx","xwwwaaaasssssssssx","xsssggggdddddddddx","xxddxxxggggggxxxxx","xggxx.xssssssx....","xgsx...xxxxxx.....","xxx..............."],
"sniper":["....xxxxxxx.........","....xgwwwgx.........","xxxxxddddxxxxxxxxxxx","xwwwaaaaaasssssssggx","xsssggggdddddddddddx","xxddxxxsxxxxxxxxxxxx","xggxx.xsx...........","xxxx..xxx..........."]}
static func paint(node: Node2D,model: String,accent: Color,fire: bool) -> void:
	var colors := {"x":Color("#1c1830"),"w":Color("#fff9da"),"a":accent,"g":Color("#ffb94d"),"s":Color("#8496ba"),"d":Color("#42415e")}
	var rows: Array = SHAPES.get(model,SHAPES.pistol)
	var x0: int = 8-rows[0].length()-int(fire)
	for y in range(rows.size()):
		for x in range(rows[y].length()):
			var k: String = rows[y][x]
			if k!=".":
				node.draw_rect(Rect2(x0+x,y-3,1,1),colors[k])
	if fire:
		node.draw_rect(Rect2(7,-1,5,2),colors.g)
		node.draw_rect(Rect2(8,-2,2,4),colors.g)
		node.draw_rect(Rect2(7,-1,3,2),colors.w)
