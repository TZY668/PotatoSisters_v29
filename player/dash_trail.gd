extends Node2D
# A single canvas per run replaces one Sprite2D, Tween and up to three
# ColorRects per sample. Keep only the last six poses, no live target references.
const Vis=preload("res://ui/visions.gd")
const LIMIT:=6
var frames:Array[Texture2D]=[]
var poses:Array[Transform2D]=[]
var times:=PackedFloat32Array()
var next:=0
var begin:=Vector2.ZERO
var finish:=Vector2.ZERO
var active:=false
var landed:=1.0
var radius:=155.0
var hot:=false
var perfect:=false
var glow:=Color.WHITE
var stars:=0
func _ready() -> void:
	z_index=5
	texture_filter=TEXTURE_FILTER_NEAREST
	frames.resize(LIMIT)
	poses.resize(LIMIT)
	times.resize(LIMIT)
	clear()
func clear() -> void:
	active=false
	landed=1
	frames.fill(null)
	times.fill(1)
	next=0
	set_process(false)
	queue_redraw()
func start(at:Vector2) -> void:
	begin=to_local(at)
	finish=begin
	active=true
	landed=0.0
	times.fill(1)
	var skill:=Main.spirit_id()
	var best:=Main.stat("trial22_"+str(skill))
	glow=Color(Main.STINT[skill]) if best>=5 else Vis.ACCENTS[Main.job]
	stars=3 if best>=20 else 1 if best>=10 else 0
	set_process(true)
	queue_redraw()
func sample(sprite:AnimatedSprite2D) -> void:
	if not active: return
	var xform:=global_transform.affine_inverse()*sprite.global_transform
	if sprite.flip_h: xform.x=-xform.x
	finish=xform.origin
	frames[next]=sprite.sprite_frames.get_frame_texture("default",sprite.frame)
	poses[next]=xform
	times[next]=0
	next=(next+1)%LIMIT
	queue_redraw()
func land(at:Vector2,r:float,fire:bool,parried:bool) -> void:
	finish=to_local(at)
	radius=r
	hot=fire
	perfect=parried
	active=false
	landed=0
	set_process(true)
	queue_redraw()
func _process(dt:float) -> void:
	for i in range(LIMIT):
		if times[i]<0.2: times[i]+=dt
	if not active:
		landed+=dt
		if landed>=0.32:
			clear()
			return
	queue_redraw()
func _draw() -> void:
	if not active and landed>=0.32: return
	var low:=Main.mobile_lite and Main.phone.detail==0
	Vis.step(self,Main.job,begin,finish,landed,low)
	for k in range(LIMIT):
		var i:=(k+next)%LIMIT
		if times[i]>=0.2 or frames[i]==null: continue
		var fade:=0.54*(1-times[i]*5.0)
		var tex:=frames[i]
		draw_set_transform_matrix(poses[i])
		draw_texture_rect(tex,Rect2(-tex.get_size()*0.5,tex.get_size()),false,Color(glow,fade))
		for j in range(stars):
			var pt:=Vector2((i*13+j*11)%27-13,(i*5+j*7)%25-12)
			draw_rect(Rect2(pt,Vector2(2.5,2.5)),Color(Vis.GOLD,fade))
	draw_set_transform(Vector2.ZERO)
	if not active: Vis.landing(self,Main.job,finish,landed/0.32,radius,hot,perfect,low)
