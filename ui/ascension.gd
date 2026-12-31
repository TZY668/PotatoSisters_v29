extends Control
const Vis=preload("res://ui/visions.gd")
# The result has already been committed in dao_apply. This scene only reads it.
const FX=preload("res://ui/blade_light.gd")
const Ink=preload("res://ui/ink.gd")
const SERIF=preload("res://art/zhengdao.res")
const SANS=preload("res://art/tianwai.res")
const SKY=[preload("res://art/sky38_0.png"),preload("res://art/sky38_1.png"),preload("res://art/sky38_2.png"),preload("res://art/sky38_3.png")]
const FIRST=["假天地之奇","窥天地之法","夺天地之精","抽天地之髓"]
const ENDING=["以筑道基","以炼金丹","以成元婴","以得其神"]
const SEAL=["玉台筑基","九转丹成","莲开化婴","神游太虚"]
const FAIL=["道基未稳","丹火未凝","元婴未醒","神魂未定"]
const HUES=["#71ffe1","#ffbb58","#f3a9ef","#81ddff"]
const PALE=["#d2ffeb","#fff3bc","#ffe0ee","#d8fbff"]
const WHITE=Color("#fff9e6")
const GOLD=Color("#ffda85")
const INK=Color("#060e20")
const C=Vector2(960,418)
const HIT:=1.58
var age:=0.0
var success:=false
var golden:=false
var tone:=Color.WHITE
var paper:=Color.WHITE
var note:=""
var stage:=0
var length:=4.0
var force:=0.0
var previous:Control
var level:=10
var previewing:=false
var retry:=0
var target:=""
var source:=""
var display_tick:=-1
var min_input:=0.35
var actor:Texture2D
var flight:Texture2D
var lights:Texture2D
var mini:=false
var gains:=PackedStringArray()

func start(ok:bool,full:bool,msg:String,preview:int=-1,from_layer:int=0) -> void:
	process_mode=PROCESS_MODE_ALWAYS
	size=Vector2(1920,1080)
	texture_filter=TEXTURE_FILTER_NEAREST
	mouse_filter=MOUSE_FILTER_STOP
	focus_mode=FOCUS_ALL
	previous=get_viewport().gui_get_focus_owner()
	grab_focus()
	age=0.0
	min_input=0.35
	display_tick=-1
	success=ok
	golden=full and ok
	previewing=preview>=0
	stage=clampi(preview if previewing else Main.relic("cult")-int(ok),0,3)
	level=12 if full else clampi(from_layer,10,11)
	source=Main.REALMS[stage]+Main.LAYERS[level]+"层"
	target=Main.REALMS[stage+1]
	tone=Color(HUES[stage]) if ok else Color("#a2bdd4")
	paper=Color(PALE[stage]) if ok else Color("#cedce7")
	note=msg
	retry=Main.chance() if not ok else 0
	gains=PackedStringArray(["生命上限  +%d"%Main.breakthrough_hp(stage,golden),"基础伤害  +%d"%(stage+1),"下波剑意  +%d"%Main.SPIRIT_GAIN[stage]])
	if golden: gains.append("伤害倍率  ×%.2f"%Main.PERFECT_POWER[stage])
	length=5.38 if golden else 4.94 if ok else 4.18
	force=[0.0,0.35,0.7,1.0][Main.shake_level()]
	actor=preload("res://player/critters.gd").sprite("cat" if Main.selected_character=="player1" else "dog",0,false,5)
	flight=Ink.texture("jade",Color("#ffcf73"))
	lights=Ink.texture("ferry_lamp")
	mini=Main.mobile_lite and Main.phone.detail==0
	SoundManager.play_sfx("charge",-11,0.74+0.04*stage)
	queue_redraw()

func finish() -> void:
	if is_queued_for_deletion(): return
	if is_instance_valid(previous) and previous.is_visible_in_tree(): previous.grab_focus()
	queue_free()

func _input(event:InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventMouseButton or event is InputEventKey:
		get_viewport().set_input_as_handled()
		if event is InputEventMouseButton and event.device==InputEvent.DEVICE_ID_EMULATION: return
		if not event.is_pressed() or event.is_echo() or age<min_input: return
		if event.is_action_pressed("ui_cancel") or age>=HIT+0.8:
			finish()
		else:
			age=HIT+1.32
			min_input=age+0.29
			SoundManager.play_sfx("bell",-14,1.15 if success else 0.67)
			queue_redraw()

func _process(dt:float) -> void:
	if age<0.84 and age+dt>=0.84: SoundManager.play_sfx("sword",-11,0.7+0.045*stage)
	if age<HIT and age+dt>=HIT: SoundManager.play_sfx("heaven",-7,0.82+stage*0.05 if success else 0.57)
	if success and age<2.08 and age+dt>=2.08: SoundManager.play_sfx("bell",-12,0.90+stage*0.09)
	if golden and age<2.64 and age+dt>=2.64: SoundManager.play_sfx("bell",-14,1.42)
	age+=dt
	modulate.a=1-smoothstep(length-0.32,length,age)
	if age>=length:
		finish()
		return
	# Preserve all key moments. Only the ornamental hold is sampled at 24/30 on mobile.
	var tick:=int(age*(24 if mini else 30))
	if not Main.mobile_lite or age>1.22 and age<2.24 or tick!=display_tick:
		display_tick=tick
		queue_redraw()

func text_at(s:String,x:float,y:float,px:int,col:Color,a:float,brush:bool=false) -> void:
	if a<0.012: return
	var font:=SERIF if brush else SANS
	var pos:=Vector2(roundf(x)-920,roundf(y+px*0.36))
	if brush:
		draw_string(font,pos+Vector2(3,5),s,HORIZONTAL_ALIGNMENT_CENTER,1840,px,Color("#041125",a))
	draw_string(font,pos,s,HORIZONTAL_ALIGNMENT_CENTER,1840,px,Color(col,a))

func jewel(at:Vector2,rad:float,col:Color) -> void:
	draw_colored_polygon(PackedVector2Array([at-Vector2(0,rad),at+Vector2(rad*0.7,0),at+Vector2(0,rad),at-Vector2(rad*0.7,0)]),col)

func sky(at:Vector2,t:float,u:float) -> void:
	var offset:=(at-C)*0.40
	draw_texture_rect(SKY[stage],Rect2(offset-Vector2(16,9),Vector2(1952,1098)),false,Color(0.89,0.91,0.99) if success or u<=0 else Color(0.49,0.61,0.73))
	for i in range(16 if mini else 29 if Main.mobile_lite else 49):
		var v:=fposmod(i*0.618+t*(0.07+0.014*(i%4)),1)
		var pt:=Vector2(fposmod(137*i+sin(t+i)*34+40,1920),836-764*v).snapped(Vector2(3,3))
		var light:=Color(GOLD if i%3 else tone,sin(PI*v)*0.88)
		draw_rect(Rect2(pt,Vector2(4,5+i%3*3)),light)
		if i%4==0: draw_rect(Rect2(pt+Vector2(-5,1),Vector2(14,2)),light)
	for side in [-1,1]:
		var pos:=Vector2(960+side*164,650)+offset
		draw_texture_rect(lights,Rect2(pos-Vector2(23,28+6*sin(t*3+side)),Vector2(46,52)),false)
		if mini: continue
		for i in range(7):
			var v:=fposmod(t*0.13+i*0.15,1)
			var p:=Vector2(960+side*(222+i*78+46*v),696+i%4*19)
			draw_line(p,p+Vector2(9+64*v,0),Color(paper,0.61*sin(PI*v)),3)

func _draw() -> void:
	if not actor: return
	var t:=age
	var gather:=smoothstep(0.23,HIT,t)
	var u:=maxf(0,t-HIT)
	var spread:=1.0-pow(1-minf(1,u*1.67),4)
	var shake:=force*(42 if golden else 29)*exp(-u*6.5) if u>0 else force*gather*7.0
	if golden and u>1.06: shake+=force*14*exp(-(u-1.06)*9.0)
	var hub:=C+Vector2(sin(t*66),cos(t*79))*shake
	sky(hub,t,u)
	if success: Vis.ascent(self,stage,u,golden,level==11)
	var rad:=275.0-171.0*gather+spread*(165.0 if success else -93.0)
	var fade:=1.0 if success else 1.0-spread
	var edge:=Color(tone,0.74*fade)
	if fade>0.01:
		draw_circle(hub,rad+12,Color(INK,0.76*fade))
		draw_arc(hub,rad,0,TAU,64,edge,4)
		draw_arc(hub,rad+13,0,TAU,64,Color(paper,0.54*fade),2)
		dial(hub,rad,t,spread,fade)
		if t<HIT: invocation(hub,t,gather,rad)
		if success and u>0.04:
			vision(hub,rad,u)
	if u<0.49:
		var inward:=1-smoothstep(0.10,0.46,u)
		var head:=hub+Vector2(0,96+180*gather)
		var power:=0.5+0.5*smoothstep(0.1,1,t)
		draw_set_transform(head,-PI/2)
		draw_texture_rect(Ink.texture("great",Color("#ffda82")),Rect2(-103,-110,505,222),false,Color(1,1,1,inward*power))
		draw_set_transform(Vector2.ZERO)
		for k in range(5 if golden else 3):
			var v:=t-(0.82+0.265*k if k<3 else 1.48+(k-3)*0.12)
			if v<=0 or v>=0.38: continue
			FX.bolt(self,Vector2(960+(1 if k%2 else -1)*(280+k*114),0),hub,k*5+floor(v*14),tone,sin(v*PI/0.38),7+k*1.7)
	if u>0 and u<0.73:
		var power:=1-smoothstep(0.07,0.72,u)
		draw_arc(hub,109+spread*980,0,TAU,64,Color(WHITE,power),11)
		draw_arc(hub,90+spread*860,0,TAU,64,Color(tone,power),5)
		for i in range(17 if mini else 32):
			var d:=Vector2.from_angle(2.4*i)
			var p:=hub+d*(94+spread*(334+64*(i%9)))
			draw_line(p,p+d*(14+power*86),Color(GOLD if i%2 else WHITE,power),3+i%5)
	var step:=Vector2(960,720)+(hub-C)*0.5
	var bob:=sin(t*3.3)*4+gather*6+(sin(u*4.6)*9+34)*spread if success else 0.0
	draw_set_transform(step+Vector2(0,54),0,Vector2(1,0.16))
	draw_arc(Vector2.ZERO,117+14*sin(t*3),0,TAU,40,Color(tone,0.8),6)
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect(actor,Rect2(step-Vector2(86,94+bob),Vector2(172,172)),false)
	if t<HIT+0.13:
		var a:=1-smoothstep(HIT-0.30,HIT+0.11,t)
		for k in range(3):
			var v:=smoothstep(0.18+k*0.18,0.53+k*0.18,t)
			var p:=step+Vector2((k-1)*109,-68).lerp(hub-step,0.90*v)
			draw_texture_rect(lights,Rect2(p-Vector2(28,32),Vector2(56,64)),false,Color(1,1,1,a))
	if u>0: result(u,hub)
	chrome(u)

func dial(p:Vector2,r:float,t:float,spread:float,a:float) -> void:
	var n:=12 if level==12 else 8
	for i in range(n):
		var angle:=TAU*i/n+t*0.29+2.3*smoothstep(0.1,HIT,t)+0.75*spread
		var d:=Vector2.from_angle(angle)
		var pos:=p+d*(r+92-65*spread)
		draw_arc(p,r*0.94,angle,angle+TAU/n*0.70,9,Color(tone,a*0.51),4)
		draw_set_transform(pos,angle+PI*(1-spread))
		draw_texture_rect(flight,Rect2(-56,-17,121,39),false,Color(1,1,1,a))
		draw_set_transform(Vector2.ZERO)
		jewel(p+d*(r+8),9,Color(GOLD,a))
		if spread<1:
			draw_line(p+d*r*0.90,p+d.rotated(3*TAU/n)*r*0.90,Color(tone,a*0.34*(1-spread)),2)
	if golden and t>HIT+1.06:
		var q:=smoothstep(HIT+1.06,HIT+1.61,t)
		if q<1: draw_arc(p,r+210*q,0,TAU,56,Color(GOLD,1-q),7)

# Each realm keeps a different silhouette after the lightning has subsided.
func vision(p:Vector2,r:float,u:float) -> void:
	var a:=smoothstep(0.04,0.63,u)
	var center:=p-Vector2(0,146)
	match stage:
		0:
			for side in [-1,1]:
				for j in range(4):
					var h:float=74+j*12
					var pos:=p+Vector2(side*(165+j*16),114-j*34+44*(1-a))
					draw_line(pos,pos+Vector2(0,h),Color(tone,0.55*a),6)
			for j in range(3):
				var span:=92.0-j*18
				draw_line(center+Vector2(-span,28-25*j),center+Vector2(span,28-25*j),Color(tone,a),9)
			jewel(center-Vector2(0,42),17,Color(WHITE,a))
		1:
			for j in range(3):
				draw_set_transform(center,u*0.65+j*PI/3,Vector2(1,0.50))
				draw_arc(Vector2.ZERO,92,0,TAU,32,Color(GOLD,0.64*a),4)
			draw_set_transform(Vector2.ZERO)
			draw_circle(center,50+5*sin(u*5),Color(tone,0.21*a))
			draw_circle(center,34,Color(tone,a))
			draw_circle(center-Vector2(4,5),23,Color(WHITE,a))
			for i in range(9):
				jewel(center+Vector2.from_angle(TAU*i/9-u*0.6)*67,7,Color(WHITE,a))
		2:
			for j in range(-3,4):
				var tip:=center+Vector2(0,48)
				var d:=Vector2.from_angle(-PI/2+j*(0.15+0.28*a))
				var edge:=d.orthogonal()*19
				var span:=90-8*absf(j)
				var poly:=PackedVector2Array([tip,tip+d*38-edge,tip+d*span,tip+d*39+edge,tip])
				draw_colored_polygon(poly,Color("#b075bf",a*0.62))
				draw_polyline(poly,Color(paper,a),3)
			var spirit:=center-Vector2(0,19+24*a+sin(u*4)*5)
			draw_texture_rect(actor,Rect2(spirit-Vector2(44,44),Vector2(88,88)),false,Color(1.4,1.2,1.6,0.94*a))
		3:
			var stars:=PackedVector2Array()
			for j in range(7):
				var pt:=center+Vector2(-133+45*j,[-31,-16,18,33,14,-19,-8][j])
				stars.append(pt)
				jewel(pt,10+4*sin(u*5+j),Color(WHITE,a))
			draw_polyline(stars,Color(tone,a),3)
			for j in range(3):
				var anchor:=Vector2(1530-590*fposmod(u*0.2,1)+67*j,201+j*31)
				var lift:=sin(u*5+j)*18
				draw_polyline(PackedVector2Array([anchor+Vector2(-36,lift),anchor-Vector2(11,4),anchor+Vector2(0,2),anchor+Vector2(9,-4),anchor+Vector2(34,lift-3)]),Color(paper,a),5)
	if not mini:
		for k in range(8):
			var angle:=PI*k/4+u*0.16
			var d:=Vector2.from_angle(angle)
			var base:=p+d*r*0.84
			for j in range(3):
				var pos:=base+d*(6*j)
				if (k>>j)&1:
					draw_line(pos-d.orthogonal()*18,pos+d.orthogonal()*18,Color(tone,0.46*a),3)
				else:
					for side in [-1,1]:
						draw_line(pos+d.orthogonal()*5*side,pos+d.orthogonal()*18*side,Color(tone,0.46*a),3)

func verse(s:String,x:float,u:float,delay:float) -> void:
	var a:=smoothstep(delay,delay+0.38,u)
	if a<=0: return
	var h:=s.length()*84+52
	var top:=419.0-h/2.0
	draw_rect(Rect2(x-53,top,106,h),Color(INK,0.72*a))
	for side in [-1,1]:
		draw_line(Vector2(x+side*48,top+7),Vector2(x+side*48,top+h-7),Color(GOLD,0.41*a),2)
		jewel(Vector2(x,419.0+side*(h*0.5+6)),9,Color(GOLD,a))
	for j in range(s.length()):
		var amt:=smoothstep(delay+0.085*j,delay+0.27+0.085*j,u)
		text_at(s[j],x,top+65+j*84-13*(1-amt),64,WHITE,amt,true)

func result(u:float,hub:Vector2) -> void:
	var a:=smoothstep(0.14,0.51,u)
	if success:
		verse(FIRST[stage],1462,u,0.27)
		verse(ENDING[stage],458,u,0.55)
		var scale_in:=1.0+0.62*(1.0-a)
		draw_set_transform(hub,0,Vector2.ONE*scale_in)
		text_at(target,0,26,146,WHITE,a,true)
		draw_set_transform(Vector2.ZERO)
		text_at("第 一 层",960,545,34,paper,a)
		if golden:
			var stamp:=smoothstep(0.94,1.11,u)
			draw_set_transform(Vector2(1143,448),-0.09,Vector2.ONE*(1+0.7*(1-stamp)))
			draw_rect(Rect2(-28,-57,56,114),Color("#be382c",stamp))
			draw_rect(Rect2(-24,-53,48,106),Color(WHITE,stamp*0.86),false,2)
			text_at("无",0,-25,37,WHITE,stamp,true)
			text_at("瑕",0,23,37,WHITE,stamp,true)
			draw_set_transform(Vector2.ZERO)
	else:
		draw_rect(Rect2(534,306,852,208),Color(INK,0.87*a))
		text_at(FAIL[stage],960,384,90,WHITE,a,true)
		text_at("仍在"+source+"    ·    丹药效果保留",960,468,30,paper,a)

func chrome(u:float) -> void:
	draw_rect(Rect2(0,0,1920,78),INK)
	draw_line(Vector2(0,77),Vector2(1920,77),Color(tone,0.58),2)
	text_at("破 境 试 演" if previewing else "照 夜 剑 诀",185,39,28,GOLD,1)
	var heading:=source+"    →    "+target+("一层" if u>0.31 and success else "境")
	if not success and u>0.31: heading=source+"    ·    修为未损"
	text_at(heading,960,39,33,WHITE,1)
	var tap:="轻触" if Main.mobile_lite else "点击"
	text_at(tap+("查看结果" if u<0.8 else "继续"),1735,39,25,paper,0.93)
	draw_rect(Rect2(0,850,1920,230),INK)
	draw_line(Vector2(160,850),Vector2(1760,850),Color(tone,0.7),2)
	if u<0.29:
		text_at(SEAL[stage],960,939,58,paper,1,true)
		for j in range(12):
			jewel(Vector2(718+j*44,1025),10,Color(GOLD if j>=10 else tone,1.0 if j<level and age>0.065*j else 0.19))
		return
	var a:=smoothstep(0.29,0.55,u)
	if not success:
		text_at("下波可再试    ·    成功率上限为 100%" if previewing else "下波结算可再试    ·    当前成功率  %d%%"%retry,960,935,43,WHITE,a)
		text_at("修为、灵根与丹效均已保留",960,1010,30,tone,a)
		return
	var badge:="十二层无瑕" if golden else "破境所得"
	text_at(badge+"     /     "+Main.REALM_ART[stage],960,915,39,GOLD if golden else paper,a)
	var n:=gains.size()
	var pitch:=1520.0/n
	for i in range(n):
		if i>0: jewel(Vector2(200+i*pitch,1000),8,Color(tone,a*0.7))
		text_at(gains[i],200+(i+0.5)*pitch,999,34,WHITE,smoothstep(0.40+0.085*i,0.67+0.085*i,u))

func invocation(hub:Vector2,t:float,gather:float,r:float) -> void:
	var a:=smoothstep(0.05,0.33,t)*(1.0-smoothstep(1.25,HIT,t))
	if a<=0: return
	var n:int=[8,9,7,7][stage]
	var stars:=PackedVector2Array()
	for i in range(n):
		var angle:=TAU*i/n-1.25*gather+t*0.35
		var d:=Vector2.from_angle(angle)
		var normal:=d.orthogonal()
		var p:=hub+d*(r+154.0*(1-gather)+17)
		var color:=Color(tone,a)
		match stage:
			0:
				for j in range(3):
					var pos:=p+d*j*10
					draw_line(pos-normal*25,pos+normal*25,color,5)
			1:
				draw_circle(p,18,Color(GOLD,a*0.28))
				draw_circle(p,9,Color(WHITE,a))
				draw_arc(hub,p.distance_to(hub),angle,angle+0.43,9,color,3)
			2:
				draw_polyline(PackedVector2Array([p-d*46,p-normal*22,p+d*66,p+normal*22,p-d*46]),color,4)
			3:
				var star:=hub+Vector2((i-3)*166,[-126,-67,12,63,41,-22,-66][i])*(1.0-gather)
				jewel(star,17,Color(WHITE,a))
				stars.append(star)
	if stars.size()>1: draw_polyline(stars,Color(tone,a*0.86),3)
