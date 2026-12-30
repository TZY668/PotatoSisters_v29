extends CanvasLayer
signal finished
const UI=preload("res://ui/sky.gd")
var elapsed:=0.0
var done:=false
var title:Label
var root:=Control.new()
func _ready() -> void:
	layer=142
	process_mode=Node.PROCESS_MODE_WHEN_PAUSED
	add_child(root)
	root.size=Vector2(1920,1080)
	var sky:=preload("res://ui/west.gd").new()
	var art:=sky.landscape(true)
	sky.border_scene(8)
	var bg:=TextureRect.new()
	bg.texture=load("res://art/xian.png") if Main.job==5 else ImageTexture.create_from_image(art)
	bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	bg.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	bg.size=root.size
	root.add_child(bg)
	var shade:=ColorRect.new()
	shade.color=Color("#07142680") if Main.job==5 else Color("#0f1027c9")
	shade.size=root.size
	root.add_child(shade)
	for x in [354,1170]:
		for i in range(8):
			var stripe:=ColorRect.new()
			stripe.color=Color("#e1ad6e")
			stripe.position=Vector2(x+i*50,389)
			stripe.size=Vector2(46,4)
			root.add_child(stripe)
	UI.words(root,"仙 传    ◆    初 幕" if Main.job==5 else "第一章    ◆    初幕",Rect2(560,344,800,86),40,UI.SEA,true)
	title=UI.words(root,"借月还山" if Main.job==5 else "天外来客",Rect2(160,432,1600,181),131,UI.HONEY,true)
	title.add_theme_constant_override("outline_size",15)
	title.add_theme_color_override("font_outline_color",Color("#351c43"))
	UI.words(root,"剑名照夜     /     满剑意按 E，万剑归宗。" if Main.job==5 else "界桥西岸     /     守住桥头，护送第一批伤员。",Rect2(225,665,1470,72),32,UI.TEXT,true)
	UI.words(root,"空格或点击继续",Rect2(666,944,588,56),23,UI.SOFT,true)
func _process(dt:float) -> void:
	elapsed+=dt
	title.position.y=432+floorf(35*pow(maxf(0,1-elapsed*1.7),3))
	title.modulate.a=minf(1,elapsed*3)
	root.modulate.a=clampf((3.1-elapsed)*3,0,1)
	if elapsed>=3.1: finish()
func finish() -> void:
	if done: return
	done=true
	finished.emit()
func _input(e:InputEvent) -> void:
	if (e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ENTER,KEY_SPACE,KEY_ESCAPE]) or (e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT):
		get_viewport().set_input_as_handled()
		if elapsed>0.2: finish()
