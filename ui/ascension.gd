extends Control
const FX=preload("res://ui/blade_light.gd")
const FIRST=["假天地之奇","窥天地之法","夺天地之精","抽天地之髓"]
const LAST=["一剑立道基","炉中结金丹","破丹生元婴","神游九霄外"]
const VERSE=FIRST
const ENDING=["以筑道基","以炼金丹","以成元婴","以得其神"]
const SEAL=["道基天成","丹成九转","元婴出窍","神游太虚"]
const FAIL=["道基未稳","丹火未凝","元婴未醒","神魂未定"]
const HUES=["#74ffe0","#ffd26e","#c6a5ff","#79dfff"]
const WHITE=Color("#fff9e6")
const GOLD=Color("#ffcf71")
const C=Vector2(960,491)
var age:=0.0
var success:=false
var golden:=false
var tone:=Color.WHITE
var note:=""
var stage:=0
var length:=4.0
var force:=0.0
var ridges:Array[PackedVector2Array]=[]
var script_font:=SystemFont.new()
var previous:Control
func start(ok:bool,full:bool,msg:String,preview:int=-1) -> void:
	process_mode=PROCESS_MODE_ALWAYS
	size=Vector2(1920,1080)
	mouse_filter=MOUSE_FILTER_STOP
	focus_mode=FOCUS_ALL
	previous=get_viewport().gui_get_focus_owner()
	grab_focus()
	success=ok
	golden=full and ok
	stage=clampi(Main.relic("cult")-int(ok) if preview<0 else preview,0,3)
	tone=Color(HUES[stage]).lerp(GOLD,0.30 if golden else 0.0) if ok else Color("#9eb3ce")
	note=msg
	length=4.65 if golden else 4.12 if ok else 2.95
	force=[0.0,0.35,0.7,1.0][Main.shake_level()]
	script_font.font_names=PackedStringArray(["STKaiti","KaiTi","Noto Serif CJK SC","Songti SC","Noto Sans CJK SC"])
	script_font.font_weight=700
	for j in range(3):
		var m:=PackedVector2Array([Vector2(-42,1130)])
		for i in range(65):
			var x:=i*32.0-42
			var y:=810+j*83-absf(x-960)*0.36+sin(i*0.4+j*3)*57+cos(i*1.65+j)*17+sin(i*4+j)*28
			m.append(Vector2(x,y))
		m.append(Vector2(2006,1130))
		ridges.append(m)
	SoundManager.play_sfx("charge",-10,0.74)
func finish() -> void:
	if is_instance_valid(previous) and previous.is_visible_in_tree(): previous.grab_focus()
	queue_free()
func _input(event:InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventMouseButton or event is InputEventKey:
		get_viewport().set_input_as_handled()
		if age>0.52 and event.is_pressed() and not event.is_echo(): finish()
func _process(dt:float) -> void:
	if age<0.86 and age+dt>=0.86: SoundManager.play_sfx("sword",-10,0.72)
	if age<1.48 and age+dt>=1.48: SoundManager.play_sfx("heaven",-7,0.82 if success else 0.58)
	if success and age<2.04 and age+dt>=2.04: SoundManager.play_sfx("bell",-11,1.2 if golden else 0.96)
	age+=dt
	modulate.a=1-smoothstep(length-0.33,length,age)
	if age>=length: finish()
	queue_redraw()
func caption(s:String,x:float,y:float,px:int,col:Color,a:float) -> void:
	if a<0.01: return
	var point:=Vector2(x-925,y+px*0.36)
	draw_string(script_font,point+Vector2(2,4),s,HORIZONTAL_ALIGNMENT_CENTER,1850,px,Color("#020818",a))
	draw_string(script_font,point,s,HORIZONTAL_ALIGNMENT_CENTER,1850,px,Color(col,a))
func _draw() -> void:
	var t:=age
	var collapse:=smoothstep(0.25,1.48,t)
	var impact:=maxf(0,t-1.48)
	var surge:float=1.0-pow(1.0-minf(1,impact*1.72),4)
	var jolt:=force*(44 if golden else 30)*exp(-impact*5.8) if impact>0 else force*collapse*8
	if golden and impact>0.9: jolt+=force*18*exp(-(impact-0.9)*9)
	var center:=C+Vector2(sin(t*61),cos(t*75))*jolt
	draw_rect(Rect2(0,0,1920,1080),Color("#050c1a"))
	var bands:=6 if Main.mobile_lite else 12
	for j in range(bands):
		draw_circle(center,880-j*648.0/bands,Color(tone,(0.216+0.108*surge)/bands))
	for j in range(3):
		draw_colored_polygon(ridges[j],Color("#243951").lerp(Color("#050c17"),j*0.49))
	for i in range(2):
		var ink:=Color("#101c30")
		var base:=Vector2(86,562) if i==0 else Vector2(1803,579)
		draw_rect(Rect2(base-Vector2(15,133),Vector2(30,183)),ink)
		for j in range(5):
			var eave:=base-Vector2(0,j*26)
			var span:=53-j*5
			draw_colored_polygon(PackedVector2Array([eave+Vector2(-span,-6),eave+Vector2(-20,-12),eave+Vector2(0,-32),eave+Vector2(20,-12),eave+Vector2(span,-6),eave+Vector2(36,1),eave+Vector2(-36,1)]),ink)
			draw_rect(Rect2(eave+Vector2(-5,2),Vector2(10,6)),Color(tone,0.67))
		draw_line(base-Vector2(0,128),base-Vector2(0,159),ink,3)
	for k in range(42 if Main.mobile_lite else 84):
		var drift:=fmod(k*0.618+t*0.08,1.0)
		var pos:=Vector2(fmod(31+k*473+sin(t+k)*34,1920),940-drift*910)
		draw_line(pos,pos+Vector2(2,4+k%7),Color(tone,sin(PI*drift)*0.59),1+k%3)
	var r:=310.0-154.0*collapse+surge*(202.0 if success else -90.0)
	var fade:=1.0 if success else 1-surge*0.86
	draw_circle(center,r*0.96,Color("#060d1e",0.87*fade))
	if success and impact>0.1:
		insignia(center,r,impact,stage)
	for i in range(3):
		draw_arc(center,r*(1+i*0.052),0,TAU,96,Color(tone,fade*(0.87 if i==0 else 0.38)),3 if i==0 else 1)
	for k in range(48):
		var a:=k*TAU/48-t*0.23-collapse*1.6
		var d:=Vector2.from_angle(a)
		draw_line(center+d*r*1.05,center+d*r*(1.14 if k%4==0 else 1.08),Color(tone,fade*0.78),4 if k%4==0 else 2)
	var n:=12 if golden else 8
	for k in range(n):
		var a:=k*TAU/n+t*0.24+collapse*2.2+surge*0.88
		var d:=Vector2.from_angle(a)
		draw_arc(center,r*0.89,a,a+TAU/n*0.74,14,Color(tone,fade*0.68),4)
		draw_line(center+d*r*0.96,center+d.rotated(TAU*3/n)*r*0.96,Color(tone,fade*0.16),2)
		var base:=center+d*(r+144-128*surge)
		FX.blade(self,base,a+PI*(1-surge),103+27*collapse-26*surge,7,tone,fade)
	if t<1.9:
		FX.blade(self,center+Vector2(0,180-745*collapse),-PI/2,266,17,tone,0.8*(1-collapse))
	if impact>0:
		var a:=maxf(0,1-impact*1.6)
		draw_arc(center,180+980*surge,0,TAU,96,Color(WHITE,a),10)
		draw_arc(center,120+805*surge,0,TAU,96,Color(tone,a*0.8),3)
		if success: draw_line(center-Vector2(0,520),center+Vector2(0,480),Color(tone,a*0.36),110*(1-a)+4)
		for i in range(32 if Main.mobile_lite else 64):
			var d:=Vector2.from_angle(i*2.4)
			var start:=center+d*(130+surge*(260+i%9*66))
			draw_line(start,start+d*(14+85*a),Color(tone,a),2+i%4)
	for i in range(5 if golden else 3):
		var u:=t-(0.88+i*0.23 if i<3 else 1.5+(i-3)*0.09)
		if u<0 or u>0.43: continue
		var side:=1 if i%2 else -1
		FX.bolt(self,Vector2(960+side*(330+i*106),0),center,7*i+floor(u*11),tone,1-u/0.43,6 if i<2 else 12)
	draw_rect(Rect2(0,0,1920,84),Color("#030814"))
	draw_rect(Rect2(0,998,1920,82),Color("#030814"))
	caption("剑 仙    /    "+Main.REALMS[stage]+"    ◆    "+Main.REALMS[stage+1],960,42,29,tone,1)
	caption("轻触跳过",960,1038,23,WHITE,0.65)
	if t<1.74:
		var a:=1-smoothstep(1.42,1.73,t)
		for i in range(4):
			var half:=465+i*38
			var h:=147+i*15
			var wash:=PackedVector2Array()
			for k in range(25):
				wash.append(Vector2(960+cos(k*TAU/25)*half,497+sin(k*TAU/25)*h+sin(3*k+i)*6))
			draw_colored_polygon(wash,Color("#020818",0.32*a))
		for i in range(5):
			caption(FIRST[stage][i],640+i*160,439,121,WHITE,a*smoothstep(i*0.076,i*0.076+0.21,t))
		if success: caption("  ".join(PackedStringArray(LAST[stage].split(""))),960,602,66,tone,smoothstep(0.62,0.92,t)*a)
	if impact>0:
		var a:=smoothstep(0.08,0.37,impact)
		var title:String=Main.REALMS[stage+1] if success else FAIL[stage]
		caption(title,960,465,int((146 if success else 90)+60*(1-a)),WHITE,a)
		caption(["无 瑕 道 基","无 瑕 金 丹","无 瑕 元 婴","无 瑕 化 神"][stage] if golden else SEAL[stage] if success else Main.REALMS[stage]+" · 再炼",960,618,42,tone,a)
		if success:
			var calligraphy:=GOLD if golden else tone
			for i in range(5):
				caption(VERSE[stage][i],1552,260+i*106,86,calligraphy,smoothstep(0.34+i*0.075,0.55+i*0.075,impact))
			for i in range(4):
				caption(ENDING[stage][i],368,308+i*108,86,calligraphy,smoothstep(0.84+i*0.08,1.08+i*0.08,impact))
		draw_rect(Rect2(0,895,1920,90),Color("#071021",0.92*a))
		caption(note,960,938,32,WHITE,a)

func insignia(hub:Vector2,r:float,t:float,kind:int) -> void:
	var a:=smoothstep(0.1,0.62,t)
	for i in range(12):
		var angle:=i*TAU/12+t*0.28
		var d:=Vector2.from_angle(angle)
		var n:=d.orthogonal()
		var root:=hub+d*r*0.64
		var tip:=hub+d*r*0.89
		match kind:
			0:
				for k in range(3):
					var x:=root+d*k*26
					draw_line(x-n*22,x+n*22,Color(tone,a*0.66),7)
			1:
				draw_arc(hub,r*0.76,angle,angle+0.46,12,Color(GOLD,a*0.55),9)
				draw_circle(tip,10,Color(WHITE,a))
			2:
				draw_polyline(PackedVector2Array([root,root+d*48+n*32,tip,root+d*48-n*32,root]),Color(tone,a*0.72),5)
			3:
				var length:=58+sin(t*5+i*1.4)*22
				FX.blade(self,root,angle,length,6,tone,a)
