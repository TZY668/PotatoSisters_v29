extends Control
const UI=preload("res://ui/sky.gd")
var age:=0.0
var success:=false
var golden:=false
var tone:=Color("#94ffea")
var result:Label
var detail:Label
func start(ok:bool,full:bool,note:String) -> void:
	process_mode=PROCESS_MODE_ALWAYS
	size=Vector2(1920,1080)
	mouse_filter=MOUSE_FILTER_STOP
	focus_mode=FOCUS_ALL
	grab_focus()
	success=ok
	golden=full and ok
	if golden: tone=Color("#ffda81")
	if not ok: tone=Color("#b4c4ee")
	result=UI.words(self,("无瑕道基" if golden else "破境") if ok else "气息未稳",Rect2(500,404,920,142),90,tone,true)
	detail=UI.words(self,note,Rect2(80,828,1760,90),32,Color.WHITE,true)
	result.modulate.a=0
	detail.modulate.a=0
	SoundManager.play_sfx("charge",-11,0.9)
func _input(event:InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventMouseButton or event is InputEventKey:
		get_viewport().set_input_as_handled()
		if age>0.64 and event.is_pressed(): queue_free()
func _process(dt:float) -> void:
	if age<0.48 and age+dt>=0.48: SoundManager.play_sfx("heaven",-9,1.16 if success else 0.74)
	age+=dt
	result.modulate.a=clampf((age-0.48)*5,0,1)
	detail.modulate.a=clampf((age-0.6)*5,0,1)
	modulate.a=clampf((2.1-age)*4,0,1)
	if age>=2.1: queue_free()
	queue_redraw()
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("#04121bf5"))
	var c:=Vector2(960,477)
	var u:=clampf((age-0.48)*2,0,1)
	var r:float=190+320*pow(maxf(0,1-age/0.48),2)+95*(1-pow(1-u,3))*(1 if success else -0.5)
	var n:=12 if golden else 8
	for i in range(n):
		var a:=TAU*i/n+age*0.55
		var d:=Vector2.from_angle(a)
		draw_arc(c,r,a,a+TAU/n*0.88,16,Color(tone,0.7),4)
		draw_line(c+r*d,c+r*Vector2.from_angle(a+TAU*3/n),Color(tone,0.19),2)
		draw_set_transform(c+d*(r+29),a+PI*u,Vector2.ONE*1.25)
		draw_texture_rect(preload("res://ui/ink.gd").texture("jade"),Rect2(-84,-18,102,36),false,tone)
		draw_set_transform(Vector2.ZERO)
		draw_arc(c,r*0.75,a-age*1.3,a-age*1.3+TAU/n*0.72,14,tone,2)
	if age>0.48:
		draw_arc(c,180+u*680,0,TAU,80,Color(tone,1-u),9)
		for i in range(n*4):
			var d:=Vector2.from_angle(i*2.4)
			var p:=c+d*(170+u*(230+i%7*76))
			draw_line(p,p+d*(38-32*u),Color(tone,1-u),4)
		for j in [-1,1]:
			var bolt:=PackedVector2Array()
			for k in range(13):
				bolt.append(c+Vector2(j*(12-k)*29+sin(k*57+floor(age*20))*45,(k-12)*42))
			draw_polyline(bolt,Color(tone,0.28*(1-u)),20)
			draw_polyline(bolt,Color(Color.WHITE,1-u),4)
