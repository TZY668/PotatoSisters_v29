extends Node2D

# One canvas item for the entire arena. Only decorative effects are bounded.
# Packed events store x, y, elapsed seconds and variant, with no child Nodes or Tweens.
const Vis=preload("res://ui/visions.gd")
const SPARKS:=preload("res://art/sparks38.png")
const FALL:=preload("res://art/fall38.png")
const FONT:=preload("res://art/tianwai.res")
var flashes:=PackedVector4Array()
var falls:=PackedVector4Array()
var labels:=PackedVector4Array()
var next_draw:=0.0

func _ready() -> void:
	z_index=36
	texture_filter=TEXTURE_FILTER_NEAREST
	set_process(false)

func clear() -> void:
	flashes.clear()
	falls.clear()
	labels.clear()
	set_process(false)
	queue_redraw()

func hit(pos:Vector2,critical:bool,burst:bool) -> void:
	var level:int=Main.phone.detail
	if critical and labels.size()<[3,5,8][level]:
		labels.append(Vector4(pos.x,pos.y,0,0))
	if burst or flashes.size()<[6,12,19][level]:
		flashes.append(Vector4(pos.x,pos.y,0,2 if burst else int(critical)))
	else: return
	wake()

func fall(pos:Vector2,boss:bool) -> void:
	if not boss and falls.size()>=[9,15,24][Main.phone.detail]: return
	falls.append(Vector4(pos.x,pos.y,0,1.1 if boss else 0.7))
	wake()

func wake() -> void:
	if not is_processing(): set_process(true)
	next_draw=0
	queue_redraw()

func advance(events:PackedVector4Array,dt:float,limit:float) -> void:
	for i in range(events.size()-1,-1,-1):
		var e:=events[i]
		e.z+=dt
		if e.z>=limit: events.remove_at(i)
		else: events[i]=e

func _process(dt:float) -> void:
	advance(flashes,dt,0.32)
	advance(falls,dt,16.0/30.0)
	advance(labels,dt,0.48)
	if flashes.is_empty() and falls.is_empty() and labels.is_empty():
		clear()
		return
	next_draw-=dt
	if next_draw<=0:
		next_draw+=1.0/30.0
		if next_draw<0: next_draw=0
		queue_redraw()

func _draw() -> void:
	for e in falls:
		var f:=mini(15,int(e.z*30))
		var edge:=512*e.w
		draw_texture_rect_region(FALL,Rect2(e.x-edge/2,e.y-edge/2,edge,edge),Rect2(192*(f%4),192*(f>>2),192,192))
	for e in flashes:
		if e.w<2:
			Vis.impact(self,Main.job,Vector2(e.x,e.y),e.z/0.29,248 if e.w>0 else 151)
			continue
		var tile:=mini(9,int(e.z*31.25))
		var span:=int([20,28,44][int(e.w)])
		draw_texture_rect_region(SPARKS,Rect2(e.x-span*5,e.y-span*5,span*10,span*10),Rect2(tile*96+48-span,e.w*96+48-span,span*2,span*2),Color(1,1,1,1-e.z/0.32))
	for e in labels:
		var p:=Vector2(e.x-35,e.y-67-e.z*84)
		var opacity:=1.0-e.z/0.48
		draw_string_outline(FONT,p,"暴击!",HORIZONTAL_ALIGNMENT_LEFT,-1,25,4,Color(0.23,0.08,0.09,opacity))
		draw_string(FONT,p,"暴击!",HORIZONTAL_ALIGNMENT_LEFT,-1,25,Color(1,0.91,0.41,opacity))
