extends Control
var item := -1
const TINT=["ff8595","6cddf5","ffca61","cc9bff","ffd161","79ffeb","64e4bf","8fb4ff","cbacff"]
const SHEET=preload("res://art/market.png")
static var cache:Dictionary={}
static func tile(id:int) -> Texture2D:
	if id<0 or id>=18: return null
	if not cache.has(id):
		var tex:=AtlasTexture.new()
		tex.atlas=SHEET
		tex.region=Rect2((id%9)*24,(id/9)*24,24,24)
		tex.filter_clip=true
		cache[id]=tex
	return cache[id]
static func picture(id:int) -> Texture2D:
	return tile(13 if id==8 and Main.job==Main.XIAN else id)
func _draw() -> void:
	if item>=0: draw_texture_rect(picture(item),Rect2(0,0,32,32),false)
