extends RefCounted
const NAVY:=Color("#1c1d3a")
const TEXT:=Color("#fff4d9")
const SOFT:=Color("#bfc7e9")
const HONEY:=Color("#ffce75")
const SEA:=Color("#82efda")
static func panel(parent:Node,r:Rect2,color:Color=Color("#191a35f5"),edge:Color=Color("#594f79")) -> Panel:
	var p:=Panel.new()
	p.position=r.position
	p.size=r.size
	p.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var box:=StyleBoxFlat.new()
	box.bg_color=color
	box.border_color=edge
	box.set_border_width_all(3)
	box.set_corner_radius_all(10)
	box.shadow_size=5
	box.shadow_offset=Vector2(0,5)
	box.shadow_color=Color("#0d0d2066")
	p.add_theme_stylebox_override("panel",box)
	parent.add_child(p)
	return p
static func words(parent:Node,t:String,r:Rect2,px:int,col:Color=TEXT,center:=false) -> Label:
	var l:=Label.new()
	l.text=t
	l.position=r.position
	l.size=r.size
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",col)
	parent.add_child(l)
	return l
static func style(b:Button,active:bool,px:int,accent:Color=HONEY) -> void:
	b.begin_bulk_theme_override()
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size",px)
	b.add_theme_color_override("font_focus_color",NAVY if active else TEXT)
	for state in ["normal","hover","pressed","disabled","focus"]:
		var s:=StyleBoxFlat.new()
		var hot:bool=state in ["hover","pressed"]
		var c:=accent if active else Color("#353556")
		s.bg_color=c.lightened(0.13) if hot else c
		s.border_color=accent if hot else c.darkened(0.32) if active else Color("#57567b")
		s.set_corner_radius_all(8)
		s.set_border_width_all(2)
		s.border_width_bottom=2 if state=="pressed" else 6
		if state=="disabled":
			s.bg_color=Color("#24253e")
			s.border_color=Color("#3b3959")
		if state=="focus":
			s.draw_center=false
			s.border_color=TEXT
			s.set_border_width_all(3)
		else:
			b.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",Color("#9092ac") if state=="disabled" else NAVY if active else TEXT)
		b.add_theme_stylebox_override(state,s)
	b.end_bulk_theme_override()
static func icon(parent:Node,tex:Texture2D,r:Rect2) -> TextureRect:
	var pic:=TextureRect.new()
	pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	pic.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pic.position=r.position
	pic.size=r.size
	pic.texture=tex
	parent.add_child(pic)
	return pic
