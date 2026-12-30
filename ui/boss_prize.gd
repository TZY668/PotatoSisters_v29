extends CanvasLayer
signal accepted(note:String)
const GRADES=["精良","稀有","史诗","传说"]
const TINT=["79e9ad","73caff","cba2ff","ffd26d"]
const DATA={
	"jade":["太白剑穗","仙专属","飞剑第三击主目标伤害 +15%",4],
	"storm":["导雷铜环","巡雷师专属","两段连锁各增加 6% 基础伤害",2],
	"orbit":["彗尾星砂","星术师专属","星杖爆炸半径 +24",3],
	"pace":["云绒短靴","闪避","闪避冷却缩短 0.2 秒",2],
	"rush":["风筝丝带","机动","每波开场疾跑 +2 秒",3],
	"salve":["蜂蜜松饼","恢复","升级时额外回复 2 点生命",1],
	"coil":["蓄星线圈","星灵","击败敌人额外充能 2 点",2],
	"drift":["月光羽","闪避","闪避结束的冲击半径 +40",3],
	"shield":["贝壳护符","保护","每波开场保护 +1 秒",1],
	"rescue":["救援铃铛","救援","救援成功额外回复 2 点生命",1],
	"ignite":["流火余烬","闪避","闪避冲击基础伤害 +2",4],
	"frost":["薄冰结晶","控制","每波开场冻结敌人 +1 秒",0],
	"tempo":["追光节拍","连击","连击计时延长 0.5 秒",2],
	"luck23":["寻宝星盘","探索","宝箱概率增加 4 个百分点",3],
	"mastery":["职业精通","右键技能升级","",3],
	"sight":["先见","角色被动","可预知下组卡牌与升级选项",2],
	"edge":["星核刀锋","技能强化","右键技能基础伤害 +%d",0],
	"swift":["逆时齿轮","技能强化","右键技能冷却缩短 0.5 秒",2],
	"wide":["星环增幅器","技能强化","右键技能射程 +35",3],
	"ward":["守星结界","新增被动","右键技能附带短暂无敌",1],
	"life":["双国徽章","生存属性","最大生命与当前生命 +%d",1],
	"power":["星火结晶","攻击属性","基础伤害 +%d",0],
	"weapon":["星锻核心","武器强化","全武器升一级，基础伤害 +50%",4],
	"extra":["双生武装","新增武器","额外装备 1 把独立武器",5],
	"wind":["天隼弓弦","游侠专属","光束攻击间隔再缩短 7%",3],
	"moon":["弦月刀镡","剑士专属","挥斩半径 +28",4],
	"pierce":["彗星弹匣","枪手专属","每枚子弹额外穿透 1 次",5]
}
const ICONS=[
["....g....","...gwg...","..gwwag..",".gwwaaag.","gwwaaaabg",".gaaaabg.","..gaabg..","...gbg...","....g...."],
[".gg...gg.","gwwg.gwag","gwwwgaaag","gwaaaaaag","gaaaaaabg",".gaaaabg.","..gaabg..","...gbg...","....g...."],
["..ggggg..",".gaaaaag.","gawwwwaag","gawawaabg","gawawwabg","gaaaaaabg","gaaaaabbg",".gabbbbg.","..ggggg.."],
["....g....","...gwg...","...gag...","gggwwwggg","gwawwwawg",".ggaaagg.","..ga.ag..",".gbg.gbg.","gg.....gg"],
[".......gg","......gwg",".....gwag","....gwag.","g..gwag..",".ggwag...","..ggg....",".gbg.g...","gg....g.."],
["....ggg..","...gwwag.","..gwwaag.","..gaaaag.","..gabbbg.","..gaaaag.","..gaaabg.",".gggggggg",".gbbbbbbg"]]
var wave:=0
var player
var options:Array=[]
var tiles:Array[Button]=[]
var clock:=0.0
var picked:=-1
var note:=""
var board:=Control.new()

func text_at(parent:Control,value:String,y:int,sz:int,col:Color) -> Label:
	var l:=Label.new()
	l.position.y=y
	l.size.x=parent.size.x
	l.text=value
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size",sz)
	l.modulate=col
	parent.add_child(l)
	return l

func build_options() -> Array:
	var kit:String=["wind","moon","pierce","orbit","storm","jade"][Main.job]
	var pool:=["edge","wide","life","power","pace","rush","salve","coil","drift","shield","rescue","ignite","frost","tempo","luck23"]
	if Main.skill_level()<5: pool.append("mastery")
	if not Main.foresight(): pool.append("sight")
	if Main.skill_cd(Main.skill_level())>2.5: pool.append("swift")
	if Main.relic("ward")<5: pool.append("ward")
	if Main.relic(kit)<8: pool.append(kit)
	if player.weapon_count<player.MAX_WEAPON_COUNT: pool.append("extra")
	if player.now_weapons.can_upgrade(): pool.append("weapon")
	for entry in ["pace","rush","salve","coil","drift","shield","rescue","ignite","frost","tempo","luck23"]:
		if Main.relic(entry)>=3: pool.erase(entry)
	if player.dash_period()<=1.2: pool.erase("pace")
	if Main.chest_rate(wave+1)>=0.4: pool.erase("luck23")
	# Shuffle within distinct roles. Each lane always has one uncapped fallback.
	var lanes:=[["power","weapon","extra",kit,"ignite"],["life","pace","ward","shield","salve","rescue","frost"],["edge","mastery","wide","swift","sight","rush","coil","tempo","drift","luck23"]]
	var types:Array=[]
	for lane in range(3):
		var eligible:Array=[]
		for key in lanes[lane]:
			if pool.has(key): eligible.append(key)
		var order:=Main.shuffled_ids(range(eligible.size()),wave,341+lane)
		var chosen:String=eligible[order[0]]
		if eligible.size()>1 and Main.relics.get("previous_lane_"+str(lane),"")==chosen:
			chosen=eligible[order[1]]
		types.append(chosen)
	var grades:=Main.shuffled_ids([0,1,2] if wave<10 else [1,2,3],wave,303)
	var result: Array=[]
	for i in range(3):
		var key:String=types[i]
		var grade:int=grades[i]
		var amount:int=grade+1
		var desc:String=DATA[key][2]
		if key=="mastery":
			var lv:=maxi(Main.skill_level(),1)
			desc="%s %d → %d    威力 %d%% → %d%%\n冷却 %.2f → %.2f 秒"%[["箭宽","半径","弹束","半径","半径","剑宽"][Main.job],Main.skill_stat(lv),Main.skill_stat(lv+1),100+20*(lv-1),100+20*lv,Main.skill_cd(lv),Main.skill_cd(lv+1)]
		if key=="life":
			amount*=3
		if key in ["life","power","edge"]:
			desc=desc % amount
		if key=="ward":
			desc="施放后保护 %.2f 秒" % (0.6+0.15*Main.relic("ward"))
		var coins:=3*(grade+1)
		if key in ["rush","salve","rescue","frost","tempo","sight","coil"]: coins+=6
		result.append({"coins":coins,"id":key,"grade":grade,"amount":amount,"desc":desc})
	return result

func _ready() -> void:
	layer=125
	process_mode=Node.PROCESS_MODE_WHEN_PAUSED
	player=get_parent().player
	wave=Main.reward_due
	options=build_options()
	board.size=Vector2(1920,1080)
	add_child(board)
	board.draw.connect(paint)
	text_at(board,("西大陆联合军" if Main.endless else "界桥临时守军")+"   /   第 %d 波首领已击败" % wave,125,26,Color("#98ffed"))
	text_at(board,"星港补给机",163,56,Color("#ffedb8"))
	if wave==5:
		text_at(board,"额外解锁   ·   右键  %s    /    %s"%[Main.ACTIVE_NAMES[Main.job],Main.ACTIVE_HELP[Main.job]],246,28,Color("#85ffcb"))
	for i in range(3):
		var entry:Dictionary=options[i]
		var data:Array=DATA[entry.id]
		var tint:=Color(TINT[entry.grade])
		var b:=Button.new()
		b.size=Vector2(432,492)
		b.position=Vector2(276+468*i,306)
		b.pivot_offset=b.size/2
		b.disabled=true
		b.visible=false
		for state in ["normal","disabled","hover","focus","pressed"]:
			var skin:=StyleBoxFlat.new()
			skin.bg_color=Color("#1d233f") if state in ["normal","disabled"] else Color("#34345e")
			skin.border_color=tint
			skin.set_border_width_all(7 if state in ["focus","hover"] else 3)
			b.add_theme_stylebox_override(state,skin)
		board.add_child(b)
		tiles.append(b)
		b.pressed.connect(take.bind(i))
		text_at(b,["进攻","生存","技巧"][i]+"   ·   "+GRADES[entry.grade]+"   /   "+data[1],32,25,tint)
		var im:=Image.create(9,9,false,Image.FORMAT_RGBA8)
		preload("res://player/critters.gd").stamp(im,0,0,ICONS[data[3]],{"w":Color.WHITE,"g":Color("#ffdf9d"),"a":tint,"b":tint.darkened(0.4)})
		var art:=TextureRect.new()
		art.texture=ImageTexture.create_from_image(im)
		art.position=Vector2(144,102)
		art.scale=Vector2(16,16)
		art.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
		art.mouse_filter=Control.MOUSE_FILTER_IGNORE
		b.add_child(art)
		if entry.id=="mastery":
			var lv:=maxi(1,Main.skill_level())
			var icon:=AtlasTexture.new()
			icon.atlas=preload("res://player/player.gd").POSES[Main.job]
			icon.region=Rect2(3*64+32,16,32,32)
			art.texture=icon
			art.scale=Vector2(4.5,4.5)
			if Main.job==5:
				art.texture=preload("res://ui/ink.gd").texture("jade")
				art.scale=Vector2(3.2,3.2)
				art.position=Vector2(133,143)
			text_at(b,"%s  Lv.%d → %d"%[Main.ACTIVE_NAMES[Main.job],lv,lv+1],269,32,Color("#fff5de"))
			text_at(b,entry.desc,329,21,tint)
		else:
			text_at(b,data[0],269,39,Color("#fff5de"))
			text_at(b,entry.desc,338,25,tint)
		text_at(b,Main.money("附赠 %d 金币   ·   选择") % entry.coins,413,24,Color("#ffdf9d"))
	text_at(board,Main.money("免费选择一件  ·  品质越高，附赠金币越多  ·  数字键 1 / 2 / 3 或点击选择"),862,25,Color("#c5c9ea"))
	SoundManager.play_sfx("charge",-11)

func paint() -> void:
	board.draw_rect(Rect2(0,0,1920,1080),Color("#080c22f9"))
	for i in range(2):
		board.draw_rect(Rect2(180+16*i,78+16*i,1560-32*i,902-32*i),Color("#474373") if i==0 else Color("#141933"))
	for i in range(44):
		var c:=Color("#ffcf68") if (i+int(clock*5))%5<2 else Color("#504365")
		for y in [102,938]:
			board.draw_rect(Rect2(238+i*33,y,20,13),c)
	for x in [220,1688]:
		for j in range(12):
			board.draw_rect(Rect2(x,320+j*40,12,20),Color("#78eed8") if j<int(clock*19) else Color("#414161"))

func _process(delta:float) -> void:
	var before:=clock
	clock+=delta
	board.queue_redraw()
	if picked>=0:
		return
	for i in range(3):
		var t:=clampf((clock-i*0.15)/0.36,0,1)
		tiles[i].visible=t>0
		tiles[i].scale.y=maxf(0.01,1-pow(1-t,3))
		tiles[i].modulate.a=t
	if before<0.7 and clock>=0.7:
		for b in tiles:
			b.disabled=false
		tiles[0].grab_focus()
		SoundManager.play_sfx("ready",-10)

func _input(event:InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var index: int=[KEY_1,KEY_2,KEY_3].find(event.keycode)
		if index>=0:
			get_viewport().set_input_as_handled()
			take(index)

func take(i:int) -> void:
	if clock<0.7 or picked>=0 or Main.reward_due!=wave or wave<=0 or i<0 or i>=3:
		return
	picked=i
	var entry:Dictionary=options[i]
	var key:String=entry.id
	var amount:int=entry.amount
	Main.reward_due=0
	for slot in range(3): Main.relics["previous_lane_"+str(slot)]=options[slot].id
	match key:
		"life":
			player.max_hp+=amount
			player.now_hp+=amount
		"power":
			player.basic_hurt+=amount
		"weapon":
			player.now_weapons.upgrade_all()
		"extra":
			player.weapon_count+=1
			player.now_weapons.sync_weapon_count(player.weapon_count)
		_:
			Main.relics[key]=Main.relic(key)+(amount if key=="edge" else 1)
	player.now_weapons.refresh_weapon_level()
	player.gold+=entry.coins
	note=GRADES[entry.grade]+" · "+DATA[key][0]
	if key=="mastery": note=Main.ACTIVE_NAMES[Main.job]+" Lv.%d"%Main.skill_level()
	Main.reward_history.append(note)
	var saved:=Main.save_game(player,wave+1,false)
	if not saved:
		note+=" · 请手动存档"
	for n in range(3):
		tiles[n].disabled=true
		tiles[n].modulate.a=1.0 if n==i else 0.22
	tiles[i].get_child(-1).text="已获得"
	SoundManager.play_sfx("equip",-7)
	await get_tree().create_timer(0.58,true).timeout
	accepted.emit(note)
