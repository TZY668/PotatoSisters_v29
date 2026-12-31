extends Button
# One source of truth for the E key, the main meter and the thumb shortcut.
const FACE=preload("res://art/tianwai.res")
const JADE=Color("#7ef5d6")
const GOLD=Color("#ffce71")
const ICE=Color("#fff5d8")
const BLACK=Color("#07192b")
var qi:=-1
var lamps:=0
var total:=0
var left:=0
var active:=false
var dual:=false
var ready_now:=false
var audible:=true
var title:=""
var readout:=""
var hint:=""
var spirit:=""
var beat:=0.0
var decline:=false
var lamp_icon:Texture2D
func _ready() -> void:
	texture_filter=TEXTURE_FILTER_NEAREST
	lamp_icon=preload("res://ui/ink.gd").texture("ferry_lamp")
	var none:=StyleBoxEmpty.new()
	for state in ["normal","hover","focus","pressed","disabled","hover_pressed"]:
		add_theme_stylebox_override(state,none)
	set_process(false)
func update_state(points:int,lights:int,busy:bool,duet:bool,waves:int,remaining:int,realm:String,root:String) -> void:
	var was:=ready_now
	var prior:=qi
	var flash:=remaining!=left or busy!=active or lights!=lamps
	qi=points
	lamps=lights
	active=busy
	dual=duet if active else lamps==3
	total=waves
	left=remaining
	ready_now=not active and points>=100
	title="同舟" if dual else "万剑归宗"
	if active:
		readout="剑雨 %d/%d"%[total-left,total] if left>0 else "合璧" if dual else "终剑"
	else:
		readout="剑意 %d"%qi if not ready_now else "可以开阵"
	hint=realm
	spirit=root
	decline=false
	if audible and ready_now and not was and prior>=0: SoundManager.play_sfx("charged",-13,1.0)
	if flash or ready_now!=was: pulse(false)
	queue_redraw()
func pulse(missing:bool) -> void:
	decline=missing
	beat=0.42 if missing else 0.32
	set_process(true)
	queue_redraw()
func _process(dt:float) -> void:
	var tick:=int(beat*24)
	beat=maxf(0.0,beat-dt/Engine.time_scale)
	if tick!=int(beat*24) or beat<=0: queue_redraw()
	if beat<=0:
		decline=false
		set_process(false)
func label(s:String,x:int,y:int,w:int,px:int,c:Color) -> void:
	draw_string(FACE,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_CENTER,w,px,c)
func _draw() -> void:
	var accent:=GOLD if dual or active else JADE
	var pulse_power:=sin(PI*clampf(beat/0.42,0,1))
	var ready_or_cast:=active or ready_now
	var x:=4.0*sin(beat*45) if decline and Main.shake_level()>0 else 0.0
	draw_set_transform(Vector2(x,0))
	draw_rect(Rect2(6,5,648,83),Color("#040c1ad9"))
	draw_rect(Rect2(0,5,660,74),Color("#0a2032f5"))
	draw_rect(Rect2(6,0,648,83),Color("#0a2032fb"))
	var trim:=Color("#ff9585") if decline else accent
	draw_rect(Rect2(10,0,640,3),Color(trim,(0.86 if ready_or_cast else 0.44)+pulse_power*0.14))
	for side in [0,1]:
		draw_rect(Rect2(2+652*side,9,6,64),Color(trim,0.82))
		draw_rect(Rect2(9+635*side,5,7,7),ICE)
	var fill:=trim if ready_now else Color("#17354b")
	draw_rect(Rect2(18,13,64,52),fill)
	draw_rect(Rect2(18,13,64,52),trim,false,3)
	label("阵" if active else "开" if Main.mobile_lite else "E",18,51,64,33,BLACK if ready_now else trim)
	label(title,90,49,155,32,ICE)
	label(readout,244,48,139,26,trim)
	draw_rect(Rect2(391,14,2,46),Color(accent,0.45))
	label(hint,399,31,148,24,ICE)
	label(spirit,396,57,154,21,JADE)
	for i in range(3):
		var at:=Vector2(568+i*31,39)
		var lit:=dual and active or i<lamps
		if lit: draw_circle(at,16+3*pulse_power,Color(GOLD,0.18+0.14*pulse_power))
		draw_texture_rect(lamp_icon,Rect2(at-Vector2(15,19),Vector2(30,38)),false,Color.WHITE if lit else Color(0.62,0.67,0.85,0.47))
	var count:=maxi(total,1) if active else 10
	var stride:=628.0/count
	for n in range(count):
		var progress:=clampf(float(total-left-n) if active else qi*0.1-n,0.0,1.0)
		var bar:=Rect2(17+stride*n,71,stride-4,8)
		draw_rect(bar,Color("#28465c"))
		if progress>0:
			bar.size.x*=progress
			draw_rect(bar,trim.lerp(ICE,pulse_power*0.6))
			bar.size.y=2
			draw_rect(bar,Color(ICE,0.78))
	draw_set_transform(Vector2.ZERO)
