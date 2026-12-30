extends CanvasLayer

@onready var attr_item_chose = $attr_item_chose
@onready var attr_item_template = $attr_item_chose/attr_item_template

@onready var attr_list = $attr/MarginContainer/ScrollContainer/attr_list
@onready var attr_template = $attr/MarginContainer/ScrollContainer/attr_list/attr_template

@onready var reflesh = $reflesh
@onready var update = $update
@onready var continue_btn = $continue
@onready var attr = $attr

const ATTR_GROUP = {
	"attack": {
		"name": "攻击力",
		"type1": {
			"name": "基础伤害叠加",
			"img": "basic_hurt"
		},
		"type2": {
			"name": "基础伤害倍数",
			"img": "basic_hurt"
		},
	},
	"speed": {
		"name": "速度",
		"type1": {
			"name": "移动速度",
			"img": "speed"
		}
	},
	"hp": {
		"name": "血量",
		"type1": {
			"name": "最大血量",
			"img": "max_hp"
		}
	},
	"get_add": {
		"name": "获取叠加",
		"type1": {
			"name": "金币获取叠加",
			"img": "gold_get"
		},
		"type2": {
			"name": "经验获取叠加",
			"img": "exp_get"
		}
	},
	"weapon": {
		"name": "武器",
		"type1": {
			"name": "武器数量",
			"img": "weapon"
		},
		"type2": {
			"name": "武器等级",
			"img": "weapon_count"
		},
		"type3": {
			"name": "解锁冲锋枪",
			"img": "weapon"
		},
		"type4": {
			"name": "解锁霰弹枪",
			"img": "weapon"
		},
		"type5": {
			"name": "解锁狙击枪",
			"img": "weapon"
		}
	},
}

const attr_data = {
	"basic_hurt": {
		"group": ATTR_GROUP.attack,
		"type": "type1",
		"range": "1-2"
	},
	"basic_hurt_multiple": {
		"group": ATTR_GROUP.attack,
		"type": "type2",
		"range": "10-20",
	},
	"speed": {
		"group": ATTR_GROUP.speed,
		"type": "type1",
		"range": "20-50",
	},
	"max_hp": {
		"group": ATTR_GROUP.hp,
		"type": "type1",
		"range": "2-5",
	},
	"gold_get": {
		"group": ATTR_GROUP.get_add,
		"type": "type1",
		"range": "1-2",
	},
	"exp_get": {
		"group": ATTR_GROUP.get_add,
		"type": "type2",
		"range": "1-2",
	},
	"weapon_count": {
		"group": ATTR_GROUP.weapon,
		"type": "type1",
		"range": "1-1",
	},
	"weapon_level": {
		"group": ATTR_GROUP.weapon,
		"type": "type2",
		"range": "1-1",
	},
	"unlock_smg": {
		"group": ATTR_GROUP.weapon,
		"type": "type3",
		"range": "1-1",
	},
	"unlock_shotgun": {
		"group": ATTR_GROUP.weapon,
		"type": "type4",
		"range": "1-1",
	},
	"unlock_sniper": {
		"group": ATTR_GROUP.weapon,
		"type": "type5",
		"range": "1-1",
	},
}

var player
signal continue_game

var reward_button: Button
var pet_button: Button
var save_button: Button
var station: Control
var academy:Button
var viewed:=-1
func refresh_dao() -> void:
	if Main.job!=Main.XIAN: return
	academy.text=("可突破   ◆   " if Main.barrier()=="" else "修行院   ·   ")+Main.realm_title()
	academy.modulate=Color("#ffdb80") if Main.barrier()=="" else Color("#8fffe5")
	summary.text="灵石 %d    结算 +%d    修为 +%d    本命 %s    层数 %d / %d"%[player.gold,Main.relic("income"),Main.relic("gained"),Main.ROOTS[Main.relic("root33")],Main.layer(),Main.layer_limit()]
func open_dao() -> void:
	if Main.job!=Main.XIAN or is_instance_valid(station) or get_parent().pause_layer.visible: return
	viewed=int(get_parent().game_ui.now_round_num)
	station=preload("res://ui/cultivation.gd").new()
	add_child(station)
	station.present(player,viewed)

var summary: Label
var card_button: Button

func _ready():
	player = get_tree().get_first_node_in_group("player")
	attr_item_template.hide()
	attr_template.hide()
	_build_intermission_ui()
	tap_hint.position=Vector2(-38,-41)
	tap_hint.size=Vector2(225,38)
	tap_hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	tap_hint.add_theme_font_size_override("font_size",21)
	tap_hint.mouse_filter=Control.MOUSE_FILTER_IGNORE
	tap_hint.modulate=Color("#ffd786")
	continue_btn.add_child(tap_hint)

func init():
	taps=0
	self.show()
	continue_btn.text = Main.next_caption(get_parent().game_ui.now_round_num)
	attr.show()
	attr_item_chose.show()
	reflesh.show()
	update.show()
	continue_btn.show()
	summary.text = ""
	reward_button.text = "道具与背包"
	reward_button.disabled = false
	save_button.text = "手动存档"
	if player.level_add_num > 0:
		gen_attr_choose()
		continue_btn.hide()
	else:
		attr_item_chose.hide()
		reflesh.hide()
		preview.hide()
		update.hide()
	load_player_attr()
	card_button.disabled=false
	summary.text=Main.money("余额 %d 金币   ·   卡铺每波限选一件") % player.gold
	refresh_dao()

var preview:=Label.new()
var page_choices:Array=[]
func group_at(page:int) -> Array:
	var keys:Array=attr_data.keys()
	for gun in ["smg","shotgun","sniper"]:
		if Main.job!=2 or player.owned_weapon_types.has(gun):
			keys.erase("unlock_"+gun)
	if player.weapon_count>=player.MAX_WEAPON_COUNT:
		keys.erase("weapon_count")
	if not player.now_weapons.can_upgrade():
		keys.erase("weapon_level")
	var choices:Array=[]
	var stage:int=maxi(0,player.level-player.level_add_num+(12*Main.relic("cult") if Main.job==5 else 0))
	for j in range(4):
		var key:String=keys[(stage*5+page*3+j)%keys.size()]
		var spec:Dictionary=attr_data[key]
		var limits:Array=spec.range.split("-")
		var amount:int=int(limits[0])+(stage+j*7+page*5)%(1+int(limits[1])-int(limits[0]))
		var desc:String=spec.group[spec.type].name
		if not key.begins_with("unlock_"):
			desc+=" +%d"%amount+("%" if key=="basic_hurt_multiple" else "")
		choices.append({"key":key,"val":amount,"desc":desc})
	return choices

func refresh_fee() -> int:
	return 0 if Main.upgrade_page==0 else 2+2*Main.upgrade_page

func gen_attr_choose(_refresh: bool = false):
	reflesh.disabled=false
	reflesh.text="首次免费刷新" if Main.upgrade_page==0 else Main.money("刷新 · %d 金币")%refresh_fee()
	reflesh.position.x=530
	reflesh.size.x=360
	update.hide()
	var names:=PackedStringArray()
	for info in group_at(Main.upgrade_page+1):
		names.append(Main.money(info.desc))
	preview.visible=Main.foresight()
	preview.text=("先见  ·  下一组    "+"   /   ".join(names)) if Main.foresight() else ""
	page_choices=group_at(Main.upgrade_page)
	for item in attr_item_chose.get_children():
		if item!=attr_item_template:
			attr_item_chose.remove_child(item)
			item.queue_free()
	for info in page_choices:
		var key:String=info.key
		var attr_item=attr_item_template.duplicate()
		attr_item.show()
		attr_item.get_node("MarginContainer/HBoxContainer/TextureRect").texture = load(
			"res://scenes/scene_update/assets/" + attr_data[key].group[attr_data[key].type].img + ".png"
		)
		attr_item.get_node("MarginContainer/HBoxContainer/VBoxContainer/Label").text = attr_data[key].group.name

		var attr_val:int=info.val
		var rich_text = "[color=green]+" + str(attr_val) + ("%" if key=="basic_hurt_multiple" else "") + "[/color] " + attr_data[key].group[attr_data[key].type].name
		if key.begins_with("unlock_"):
			rich_text = "[color=gold]解锁[/color] " + attr_data[key].group[attr_data[key].type].name.replace("解锁", "")
		if key=="weapon_level":
			rich_text="[color=#83ffd1]全武器 +1 级[/color]\n未满级普攻基础伤害 +50%"
			attr_item.get_node("RichTextLabel").offset_top=0
			attr_item.get_node("RichTextLabel").add_theme_font_size_override("normal_font_size",18)
		attr_item.get_node("RichTextLabel").text = Main.money(rich_text)

		attr_item.get_node("Button").pressed.connect(choose_attr.bind({
			"key": key,
			"attr": attr_data[key],
			"val": attr_val
		}))

		attr_item_chose.add_child(attr_item)

func choose_attr(attr_info):
	if player.level_add_num<=0 or is_instance_valid(station):
		return
	var weapon_node = player.get_node("now_weapons")
	if attr_info.key=="basic_hurt_multiple":
		player.basic_hurt_multiple=snappedf(float(player.basic_hurt_multiple)+attr_info.val/100.0,0.01)
	elif attr_info.key == "weapon_count":
		player.weapon_count = min(player.weapon_count + attr_info.val, player.MAX_WEAPON_COUNT)
		weapon_node.sync_weapon_count(player.weapon_count)
	elif attr_info.key=="weapon_level":
		weapon_node.upgrade_all()
	elif attr_info.key.begins_with("unlock_"):
		var gun:String=attr_info.key.trim_prefix("unlock_")
		if player.weapon_count>=player.MAX_WEAPON_COUNT:
			if not is_instance_valid(station):
				station=preload("res://ui/swap.gd").new()
				add_child(station)
				station.present(player,gun)
			return
		if not weapon_node.unlock_weapon_type(gun):
			return
	else:
		player[attr_info.key] += attr_info.val
	finish_choice()

func finish_choice() -> void:
	Main.upgrade_page=0
	player.level_add_num -= 1
	if player.level_add_num > 0:
		gen_attr_choose()
	else:
		attr_item_chose.hide()
		reflesh.hide()
		preview.hide()
		continue_btn.show()

	load_player_attr()
	if not Main.save_game(player,int(get_parent().game_ui.now_round_num)+1,false):
		save_button.text="存档失败 · 重试"

func load_player_attr():
	get_parent().game_ui.gold.text=str(player.gold)+(" 灵石" if Main.job==5 else "")
	for item in attr_list.get_children():
		if item != attr_template and item.is_visible():
			attr_list.remove_child(item)
			item.queue_free()

	var prop_list = player.get_script().get_base_script().get_script_property_list()
	for prop in prop_list:
		if Main.job==5 and prop.name in ["max_exp","now_exp"]: continue
		if prop.name.rfind(".gd") == -1 and not str(prop.name).begins_with("pet_") and prop.name != "owned_weapon_types":
			var attr_item = attr_template.duplicate()
			attr_item.show()

			attr_item.get_node("name").text = Main.money(tr(prop.name))
			attr_item.get_node("value").text = str(player[prop.name])
			if Main.job==5 and prop.name=="level":
				attr_item.get_node("name").text="境界"
				attr_item.get_node("value").text=Main.realm_title()

			attr_list.add_child(attr_item)

func _on_reflesh_pressed():
	if player.level_add_num<=0 or is_instance_valid(station) or get_parent().pause_layer.visible:
		return
	var cost:=refresh_fee()
	if player.gold<cost:
		summary.text=Main.money("金币不足  ·  余额 %d")%player.gold
		return
	player.gold-=cost
	Main.upgrade_page+=1
	gen_attr_choose(true)
	load_player_attr()
	summary.text=Main.money("刷新 -%d  ·  余额 %d 金币")%[cost,player.gold]
	if not Main.save_game(player,int(get_parent().game_ui.now_round_num)+1,false):
		save_button.text="存档失败 · 重试"

func _on_continue_pressed():
	if Main.pet_ticket:
		get_parent().show_pets()
		return
	if is_instance_valid(station):
		return
	var wave:=int(get_parent().game_ui.now_round_num)
	if Main.job==Main.XIAN and viewed!=wave and (wave==1 or (wave%5==0 and not Main.finale(wave)) or Main.barrier()==""):
		open_dao()
		return
	emit_signal("continue_game")

func _on_manual_save_pressed():
	var wave: int = int(get_tree().current_scene.get_node("game_ui").now_round_num)
	save_button.text = "已存档" if Main.save_game(player, wave + 1, false) else "保存失败"

func _action_button(caption: String, x: float, width: float, callback: Callable) -> Button:
	var btn: Button = Button.new()
	btn.text = caption
	btn.position = Vector2(x, 959)
	btn.size = Vector2(width, 73)
	btn.add_theme_font_size_override("font_size", 27)
	btn.pressed.connect(callback)
	add_child(btn)
	return btn

func _build_intermission_ui() -> void:
	preview.position=Vector2(45,826)
	preview.size=Vector2(1350,55)
	preview.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	preview.add_theme_font_size_override("font_size",23)
	preview.modulate=Color("#ffd986")
	add_child(preview)
	var arcana := _action_button("卡牌合成",550,215,_fusion)
	arcana.modulate = Color("#ffd485")
	pet_button = _action_button("战备商店", 780, 205, _open_pet_shop)
	reward_button = _action_button("道具与背包", 1000, 205, _goods)
	card_button = _action_button("翻牌购买",1220,225,_show_reward)
	save_button = _action_button("手动存档", 1460, 220, _on_manual_save_pressed)
	summary = Label.new()
	summary.position = Vector2(60,978)
	summary.size.x = 470
	summary.clip_text = true
	summary.add_theme_font_size_override("font_size",26)
	summary.add_theme_color_override("font_color",Color("#84ffdf"))
	add_child(summary)
	if Main.job==Main.XIAN:
		academy=_action_button("修行院",43,482,open_dao)
		academy.add_theme_font_size_override("font_size",24)
		summary.position=Vector2(56,891)
		summary.size.x=1280
		summary.add_theme_font_size_override("font_size",22)

func _show_reward() -> void:
	var wave: int = int(get_parent().game_ui.now_round_num)
	if is_instance_valid(station):
		return
	station = preload("res://ui/supply.gd").new()
	add_child(station)
	station.claimed.connect(_refresh_supply)
	station.present(player,wave)

func _refresh_supply(note: String) -> void:
	card_button.disabled = false
	summary.text = "本波补给   ·   " + note
	if not Main.card_saved:
		save_button.text = "存档失败 · 重试"
	load_player_attr()

func _goods() -> void:
	_open_pet_shop()
	get_parent()._tab(1)

func _open_pet_shop() -> void:
	get_tree().current_scene.call("_open_pet_shop")

func _fusion() -> void:
	if is_instance_valid(station):
		return
	station = preload("res://ui/fusion.gd").new()
	add_child(station)
	station.present(player)

var taps:=0
var last_tap:=0
var tap_hint:=Label.new()
func eligible() -> bool:
	var arena=get_parent()
	return visible and continue_btn.visible and not continue_btn.disabled and not is_instance_valid(station) and not arena.pause_layer.visible and not is_instance_valid(arena.dispenser) and not is_instance_valid(arena.junction) and not arena.is_game_over and Main.reward_due==0 and player.level_add_num==0
func _process(_dt:float) -> void:
	if not eligible() or Time.get_ticks_msec()-last_tap>750:
		taps=0
	tap_hint.text="空格连按  %d / 3"%taps
func _input(e:InputEvent) -> void:
	if not e is InputEventKey or e.keycode!=KEY_SPACE or not eligible(): return
	get_viewport().set_input_as_handled()
	if e.echo or not e.pressed: return
	var now:=Time.get_ticks_msec()
	taps=1 if now-last_tap>750 else taps+1
	last_tap=now
	if taps==3:
		taps=0
		_on_continue_pressed()
