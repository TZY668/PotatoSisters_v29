extends Control
var item := -1
const INK = Color("#0a142b")
const TINT = ["ff7782","6cddf5","ffca61","b8a6ff","ffd161","79ffeb"]
const ICONS = [
["..####..","...ww...","..#ww#..",".#wwww#.","#w+++++#","#+w++++#","#++++++#",".######."],
["...##...","###ww###","#wwwwww#","#w++++w#","#w++++w#",".#w++w#.","..#ww#..","...##..."],
["......##","....##w#","..##ww+#",".#ww++#.","#ww++#..","#w++###.","##++##..","..##...."],
["...ww...",".#.+w.#.","..++++..","ww+##+ww","ww+##+ww","..++++..",".#.w+.#.","...ww..."],
["..####..",".#....#.","########","#wwwwww#","#++++++#","##wwww##","#++++++#",".######."],
["....####","...#ww+#","..#w++#.","..#+w+#.",".#w++#..","#w++#...","#+##....","##......"]]
static var cache:Dictionary={}
static func picture(id:int) -> Texture2D:
	if cache.has(id): return cache[id]
	var img:=Image.create(8,8,false,Image.FORMAT_RGBA8)
	for y in range(8):
		for x in range(8):
			var c:String=ICONS[id][y][x]
			if c!=".": img.set_pixel(x,y,INK if c=="#" else Color.WHITE if c=="w" else Color(TINT[id]))
	cache[id]=ImageTexture.create_from_image(img)
	return cache[id]

func _draw() -> void:
	if item<0:
		return
	for y in range(8):
		for x in range(8):
			var c: String = ICONS[item][y][x]
			if c!=".":
				draw_rect(Rect2(x*4,y*4,4,4),INK if c=="#" else Color.WHITE if c=="w" else Color(TINT[item]))
