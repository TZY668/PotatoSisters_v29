extends RefCounted
# The landscape is painted on a 320 x 180 pixel grid.
var img:Image
var rng:=RandomNumberGenerator.new()
func block(x:int,y:int,w:int,h:int,c:Color) -> void:
	var r:=Rect2i(x,y,w,h).intersection(Rect2i(0,0,320,180))
	if r.has_area():
		img.fill_rect(r,c)

func castle(x:int,y:int,k:int) -> void:
	var flag:=Color("#ff8b63") if k==0 else Color("#52dfd5")
	var roof:=Color("#a74661") if k==0 else Color("#317491")
	var shade:=Color("#26203f")
	var wall:=Color("#735074") if k==0 else Color("#42517c")
	for i in range(-2,3):
		var cx:=x+13*i
		var top:=y+absi(i)*6
		block(cx-6,top,14,45,shade)
		block(cx-5,top,9,39,wall)
		block(cx-5,top,2,35,wall.lightened(0.27))
		for j in range(9):
			block(cx-j,top-10+j,j*2+1,2,shade)
			block(cx-j+1,top-10+j,j,1,roof)
		block(cx-8,top-2,17,1,flag)
		for z in range(3):
			block(cx-2,top+3+7*z,2,4,Color("#ffe4a0"))
			block(cx+3,top+4+7*z,1,3,Color("#ff987c"))
		if i==0:
			block(x,top-23,1,14,shade)
			block(x+1,top-22,10,6,flag)
			block(x+10,top-21,3,4,flag)
			block(x+4,top-21,3,3,Color("#fff1cc"))
	for j in range(15):
		block(x-38+j*5,y+22,3,4,shade)
	block(x-39,y+25,78,16,shade)
	for j in range(9):
		block(x-34+j*8,y+28,2,2,flag)
	block(x-4,y+28,9,10,Color("#ffb073"))
	block(x-3,y+27,7,2,Color("#ffe993"))

func ship(x:int,y:int,k:int) -> void:
	var art: Array=["........xxxxxxx........","......xxhmmmmmmxx......",".....xhmmwwmmmmm mx.....".replace(" ",""),"....xhmmmwwmmmmmssx....","...xxxssssssssss sxxx...".replace(" ",""),".xxgggxxxxxxxxxxxgggxx.","xggsssmmsssssssmms ssggx".replace(" ",""),"xxwwxxwwxxwwwxxwwxxwwxx","..xxxxssmmmmm mssxxxx...".replace(" ",""),"......xxxwww xxx........".replace(" ","")]
	for j in range(art.size()):
		for i in range(art[j].length()):
			var t:String=art[j][i]
			if t!=".":
				block(x+(i-11)*k,y+j*k,k,k,{"x":Color("#211835"),"h":Color("#ffffff"),"m":Color("#d459ac"),"w":Color("#affff6"),"s":Color("#503772"),"g":Color("#ffcb76")}[t])

func landscape(invasion:bool) -> Image:
	img=Image.create(320,180,false,Image.FORMAT_RGBA8)
	rng.seed=301
	for j in range(60):
		var mix:=minf(1.0,j/34.0)
		block(0,j*3,320,3,Color("#12133a").lerp(Color("#ac5492") if invasion else Color("#535bac"),mix).lerp(Color("#ffae76"),pow(mix,4)))
	for i in range(160):
		var sx:=rng.randi_range(0,319)
		var sy:=rng.randi_range(0,70)
		block(sx,sy,1,1,Color("#c9bde5"))
		if i%17==0:
			block(sx-1,sy,3,1,Color("#fff5d1"))
			block(sx,sy-1,1,3,Color("#fff5d1"))
	for j in range(-26,27):
		var span:=roundi(sqrt(676-j*j))
		if j<13 or j%4!=0:
			block(169-span,52+j,span*2,1,Color("#fff2b9").lerp(Color("#ff8969"),(j+26)/52.0))
	for i in range(28):
		var x:=rng.randi_range(0,300)
		var y:=rng.randi_range(36,78)
		block(x,y,rng.randi_range(5,40),1,Color("#f8959b"))
	for k in range(2):
		for x in range(320):
			var top:=roundi(78+9*k+sin(x*0.08+k)*7+cos(x*0.22)*3+sin(x*0.56)*2)
			block(x,top,1,50,Color("#5c467d") if k==0 else Color("#392f63"))
	castle(60,55,0)
	castle(259,55,1)
	for i in range(320):
		var h:=roundi(98+4*cos(i*0.1)+3*sin(i*0.18))
		block(i,h,1,100,Color("#181833"))
		if i%4==0:
			block(i,h-3,1,6,Color("#181833"))
	if invasion:
		for i in range(44):
			var w:=5+floori(i*0.24)
			for x in range(160-w,161+w):
				var col:=img.get_pixel(x,56+i)
				img.set_pixel(x,56+i,col.lerp(Color("#5affe7"),0.7 if abs(x-160)==w else 0.32))
		ship(159,26,3)
		ship(103,45,1)
		ship(214,40,1)
		ship(285,13,1)
		ship(33,22,1)
	return img

func signal_icon(pulse:bool) -> Texture2D:
	img=Image.create(320,180,false,Image.FORMAT_RGBA8)
	ship(13,7,1)
	for i in range(3):
		var y:=18+i*3
		var half:=3+2*i
		block(14-half,y,2*half,1,Color("#ff9fca") if pulse else Color("#8ae4ff"))
	return ImageTexture.create_from_image(img.get_region(Rect2i(0,0,28,28)))

func border_scene(stage:int) -> void:
	var ink:=Color("#16152e")
	var stone:=Color("#74618a")
	# The two watch posts face each other across the border.
	for x in range(98,222):
		block(x,95,1,12,Color("#211e46"))
		if x%5==0:
			block(x,98+x%4,4,1,Color("#7376b5"))
	block(96,89,128,5,ink)
	block(96,89,128,1,Color("#c49798"))
	for x in range(100,222,12):
		block(x,93,4,9,ink)
		block(x-2,94,8,2,stone)
	for i in [0,1]:
		var x:=108 if i==0 else 211
		var d:=1 if i==0 else -1
		var col:=Color("#ff996b" if i==0 else "#6cdad7")
		block(x-9,81,19,8,ink)
		block(x-7,82,15,3,stone)
		block(x-3,75,7,8,ink)
		for j in range(14):
			var y:=75-floori(j*(0.8 if stage>=6+i else 0.15))
			block(x+d*j,y,2,4,ink)
			block(x+d*j,y,2,1,col)
		if stage in [2,3]:
			for j in range(3):
				block(x-6-j*3 if i==0 else x+6+j*3,71-j,1,5+2*j,Color("#ffce7d"))
	block(153,80,5,9,ink)
	block(154,81,3,4,Color("#f2d298"))
	for i in range(3):
		var x:=161+i*14-maxi(0,stage-5)*12
		block(x,82,11,5,Color("#d9b091"))
		block(x+2,80,7,3,Color("#ffebbf"))
		block(x,86,11,2,ink)
		block(x+1,87,2,2,ink)
		block(x+8,87,2,2,ink)
		block(x+5,81,1,5,Color("#d15664"))
		block(x+3,83,5,1,Color("#d15664"))
	if stage==4:
		for i in range(3):
			for j in range(-26,27):
				block(160+j,59+5*i-floori(j*j/120.0),1,1,Color("#fff3c2"))
	if stage>=5:
		for i in range(12):
			var x:=75+(i*37)%175
			var y:=40+(i*13+stage*5)%31
			block(x,y,1,6,Color("#e186bb"))
			block(x-1,y+6,3,3,Color("#81fff7"))

func dawn(page:int) -> void:
	for y in range(65):
		for x in range(320):
			var c:=img.get_pixel(x,y)
			img.set_pixel(x,y,c.lerp(Color("#ffa579"),0.36*y/65.0+0.14))
	for x in [132,186]:
		block(x,78,6,11,Color("#292143"))
		block(x+1,79,4,9,Color("#ffd7a0"))
		for i in range(3):
			block(x+1,80+i*2,3,1,Color("#915576"))
	for i in range(4):
		var x:=68+i*14+page*3
		var y:=33+i%3*5-page
		for j in range(-3,4):
			block(x+j,y-floori(absi(j)*0.5),1,1,Color("#362543"))

func convoy(act:int,page:int) -> void:
	for i in range(6):
		var x:=124+i*14-page*4
		block(x,78,1,11,Color("#291e43"))
		block(x-1,77,3,4,Color("#ff9545"))
		block(x,78,1,2,Color("#fff9a8"))
	if act==2:
		for i in range(26):
			block(104+i*4,27+absi(i-13)/5,3,1,Color("#94f6ef"))
	if act==3:
		for i in range(5):
			var x:=158+i*5-page*4
			block(x,83,3,6,Color("#26304c"))
			block(x,83,3,2,Color("#ff9e6c" if i%2 else "#83d5e9"))
