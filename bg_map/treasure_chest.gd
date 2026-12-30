extends Area2D
const Art = preload("res://bg_map/loot_art.gd")
const TITLES = ["琥珀宝箱","霜晶宝箱","星辉宝箱"]
var opened := false
var kind := 0
var wave := 1
var age := 0.0
var elapsed := 0.0
var path: Array[Vector2] = []
var count := 0
var hero: Node2D
var completed := false

func _ready() -> void:
	z_index=12
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	body_entered.connect(_on_body_entered)

func _draw() -> void:
	var bright:=Color(Art.THEMES[kind][3])
	draw_rect(Rect2(-54,38,108,13),Color("#17153088"))
	var step:=clampi(ceili(elapsed*14),0,3)
	var bounce:=roundf(3*sin(age*3)) if not opened else 0.0
	draw_texture_rect(Art.chest(kind,step),Rect2(-64,-78+bounce,128,128),false)
	if not opened:
		for i in range(4):
			var t:=fmod(age*0.7+i*0.25,1.0)
			var p:=Vector2((-1 if i%2 else 1)*(53+i*3),16-96*t).snapped(Vector2(4,4))
			draw_rect(Rect2(p,Vector2(4,12)),Color(bright,sin(t*PI)))
			draw_rect(Rect2(p-Vector2(4,-4),Vector2(12,4)),Color(bright,sin(t*PI)))
		return
	if elapsed<0.7:
		for i in range(18):
			var v:=Vector2.from_angle(TAU*i/18.0)*elapsed*(190+60*(i%3))
			v.y+=350*elapsed*elapsed-220*elapsed
			draw_rect(Rect2(v.snapped(Vector2(4,4)),Vector2(8,8)),Color(bright,1-elapsed/0.7))
	for i in range(count,path.size()):
		var point:=to_local(path[i])
		var prev:=to_local(path[i-1]) if i>0 else Vector2.ZERO
		for j in range(1,9):
			var pos:=prev.lerp(point,j/9.0).snapped(Vector2(4,4))
			draw_rect(Rect2(pos,Vector2(6,6)),Color(bright,0.75 if i==count else 0.22))
		var side:=63 if i==count else 36
		var offset:=Vector2.ONE*side*0.5+Vector2(0,roundf(6*sin(age*5+i)))
		draw_texture_rect(Art.star(),Rect2(point-offset,Vector2.ONE*side),false,Color.WHITE if i==count else Color("#c7c9ff88"))

func _process(delta:float) -> void:
	age+=delta
	if opened:
		elapsed+=delta
		if count<path.size() and hero.global_position.distance_to(path[count])<82:
			count+=1
			Main.star_index=count
			SoundManager.play_sfx("ready",-10,1.0+count*0.2)
			hero.dash_cooldown=0
			if count==path.size():
				completed=true
				Main.star_wave=wave
				Main.star_total+=1
				Main.record_stat("stars",1)
				Main.save_profile()
				hero.grace_time=maxf(float(count),hero.grace_time)
				hero.gold+=count*3
				get_tree().call_group("hostile_shots","queue_free")
				var pulse:=preload("res://player/pulse.gd").new()
				pulse.radius=520
				get_parent().add_child(pulse)
				pulse.global_position=hero.global_position
				var extra:=""
				match Main.star_bonus:
					0:
						hero.basic_hurt+=count
						extra="伤害 +%d" % count
					1:
						hero.max_hp+=count*2
						extra="生命上限 +%d" % (count*2)
					2:
						hero.speed+=count*12
						extra="移速 +%d" % (count*12)
					3:
						hero.gold+=count*4
						extra=Main.money("额外金币 +%d") % (count*4)
				popup(Main.money("%d 星  ·  +%d 金币  ·  %s") % [count,count*3,extra])
				SoundManager.play_sfx("wave_complete",-10)
	queue_redraw()

func _on_body_entered(body:Node) -> void:
	if opened or not body.is_in_group("player") or body.is_dead:
		return
	hero=body
	opened=true
	Main.chest_wave=wave
	set_deferred("monitoring",false)
	SoundManager.play_sfx("equip",-7)
	match kind:
		0:
			hero.gold+=18
			popup(Main.money("琥珀宝箱   +18 金币"))
		1:
			get_tree().current_scene.freeze_time+=2.5
			popup("霜晶宝箱   冻结 2.5 秒")
		2:
			hero.rush+=4
			hero.grace_time=maxf(2.0,hero.grace_time)
			popup("星辉宝箱   疾风 4 秒 · 护盾 2 秒")

func popup(msg:String) -> void:
	var l:=Label.new()
	l.text=msg
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.size.x=620
	l.z_index=52
	l.add_theme_font_size_override("font_size",28)
	l.add_theme_constant_override("outline_size",8)
	l.modulate=Color("#ffe39b")
	get_parent().add_child(l)
	l.global_position=hero.global_position-Vector2(310,110)
	var tw:=l.create_tween()
	tw.tween_property(l,"position:y",l.position.y-95,1.15)
	tw.parallel().tween_property(l,"modulate:a",0.0,0.55).set_delay(0.6)
	tw.tween_callback(l.queue_free)
