extends Node

# 动效管理
var animation_scene:PackedScene
var animation_scene_obj = null

var duplicate_node = null

var selected_character = "player1"
var selected_difficulty = "normal"
var selected_pet: String = "none"
var owned_pets: Array[String] = []
var last_reward_round: int = 0
var tarot: Array = []
const TIME_CARD := 5
const ZERO_ITEM := 5
const ZERO_CHARGE := 20.0
var shop_page:=0
var sold:Array=[]
var upgrade_page:=0
var copies:Array=[]
var star_bonus:=0
const XIAN=5
func shake_level() -> int:
	return clampi(int(ranks.get_value("settings","shake32",2)),0,3)
const ACTIVE_NAMES=["穿云箭","满月斩","霰星齐射","星陨结界","雷霆回路","一剑开天"]
const ACTIVE_HELP=["直线贯穿并清弹","环形斩击并清弹","七束扇形火力并清弹","指向落星，范围伤害并清弹","环形清弹并重置闪避","召唤巨剑斩落清弹，回复 25 剑意"]
func active_ready() -> bool:
	return debug_skill or last_reward_round>=5

func foresight() -> bool:
	return relic("sight")>0

var relics: Dictionary = {}
var reward_due := 0
var reward_history: Array = []
func relic(key:String) -> int:
	return int(relics.get(key,0))

var energy := 20.0
var draw_seed := 0

func drain_rate() -> float:
	return 5.0 - (0.5*equipped_power(TIME_CARD))

func shuffled_ids(pool:Array,wave:int,offset:int) -> Array:
	var rng:=RandomNumberGenerator.new()
	rng.seed=draw_seed+wave*317+offset
	var out:=pool.duplicate()
	for i in range(out.size()-1,0,-1):
		var j:=rng.randi_range(0,i)
		var tmp:int=out[j]
		out[j]=out[i]
		out[i]=tmp
	return out

var loot_wave := 0
var loot_route := PackedVector2Array()
var star_index := 0
var star_total := 0
var chest_wave := 0
var star_wave := 0
var tarot_wave := 0
var card_wave: int = 0
var card_note: String = ""
var card_saved: bool = true

const PET_CONFIG: Dictionary = {
	"none": {"name": "无伙伴", "description": "尚未装备宠物"},
	"cat": {"price": 12, "name": "猫咪", "emoji": "🐱", "description": "灵巧直觉：暴击概率 +12%，暴击伤害为普通伤害的 2 倍。", "crit_chance": 0.12, "crit_multiplier": 2.0, "damage_multiplier": 1.0, "gold_bonus": 0, "exp_bonus": 0, "speed_bonus": 0.0},
	"dog": {"price": 15, "name": "田园犬", "emoji": "🐶", "description": "忠诚伙伴：所有攻击伤害提高 15%。", "crit_chance": 0.0, "crit_multiplier": 2.0, "damage_multiplier": 1.15, "gold_bonus": 0, "exp_bonus": 0, "speed_bonus": 0.0},
	"mouse": {"price": 18, "name": "老鼠", "emoji": "🐭", "description": "寻宝专家：每次拾取金币额外获得 2 枚金币。", "crit_chance": 0.0, "crit_multiplier": 2.0, "damage_multiplier": 1.0, "gold_bonus": 2, "exp_bonus": 0, "speed_bonus": 0.0},
	"rabbit": {"price": 12, "name": "兔子", "emoji": "🐰", "description": "敏捷学习：每次拾取经验额外获得 1 点经验。", "crit_chance": 0.0, "crit_multiplier": 2.0, "damage_multiplier": 1.0, "gold_bonus": 0, "exp_bonus": 1, "speed_bonus": 0.0},
	"fox": {"price": 12, "name": "狐狸", "emoji": "🦊", "description": "迅捷身手：移动速度提高 60 点。", "crit_chance": 0.0, "crit_multiplier": 2.0, "damage_multiplier": 1.0, "gold_bonus": 0, "exp_bonus": 0, "speed_bonus": 60.0}
}

# 单机本地存档：保存于 Godot user:// 目录。
const SAVE_PATH = "user://potato_run_save.cfg"
const SAVE_SCHEMA_VERSION: int = 3
var pending_save: Dictionary = {}
var pending_resume_round: int = 0
var pending_resume_direct: bool = false

# Enemy HP, movement, spawn delay, growth per wave, hit protection and boss scale.
const DIFFICULTY_CONFIG = {
	"easy": {"name":"简单", "enemy_hp_multiplier":0.78, "enemy_speed_multiplier":0.85, "spawn_interval_multiplier":1.14, "growth":0.085, "grace":0.95, "boss":17.0, "hp_bonus":4, "damage_step":14},
	"normal": {"name":"普通", "enemy_hp_multiplier":1.18, "enemy_speed_multiplier":1.12, "spawn_interval_multiplier":0.86, "growth":0.15, "grace":0.65, "boss":27.0, "hp_bonus":0, "damage_step":10},
	"hard": {"name":"困难", "enemy_hp_multiplier":1.42, "enemy_speed_multiplier":1.26, "spawn_interval_multiplier":0.73, "growth":0.19, "grace":0.45, "boss":32.0, "hp_bonus":0, "damage_step":8}
}

const WEAPON_TYPE_CONFIG = {
	"pistol": {
		"name": "手枪",
		"shoot_interval": 0.22,
		"bullet_speed": 2000.0,
		"damage_mul": 1.0,
		"pellet_count": 1,
		"spread_deg": 0.0,
		"range_radius": 145.0,
		"bullet_scale": 0.50,
		"penetration": 1,
		"bullet_tint": "ffffff",
	},
	"smg": {
		"name": "冲锋枪",
		"shoot_interval": 0.12,
		"bullet_speed": 1850.0,
		"damage_mul": 0.62,
		"pellet_count": 1,
		"spread_deg": 8.0,
		"range_radius": 135.0,
		"bullet_scale": 0.40,
		"penetration": 1,
		"bullet_tint": "86efac",
	},
	"shotgun": {
		"name": "霰弹枪",
		"shoot_interval": 0.55,
		"bullet_speed": 1600.0,
		"damage_mul": 0.78,
		"pellet_count": 4,
		"spread_deg": 18.0,
		"range_radius": 125.0,
		"bullet_scale": 0.42,
		"penetration": 1,
		"bullet_tint": "ffd166",
	},
	"sniper": {
		"name": "狙击枪",
		"shoot_interval": 0.9,
		"bullet_speed": 2800.0,
		"damage_mul": 2.8,
		"pellet_count": 1,
		"spread_deg": 0.0,
		"range_radius": 220.0,
		"bullet_scale": 0.68,
		"penetration": 2,
		"bullet_tint": "7dd3fc",
	},
}

# Called when the node enters the scene tree for the first time.
var phone:=preload("res://bg_map/mobile_frames.gd").new()
var mobile_lite:bool=OS.has_feature("mobile") or "--mobile-test" in OS.get_cmdline_user_args()
func _ready():
	get_window().title="喵汪守界录  V41"
	print("Tianwai V41 | ",ProjectSettings.globalize_path("res://project.godot"))
	ranks.load(PROFILE)
	if mobile_lite:
		phone.configure(get_window(),int(ranks.get_value("settings","detail38",0)),30 if ranks.get_value("settings","battery34",false) else 60)
	if copies.is_empty():
		init_copies()
	if not ranks.has_section_key("progress","points"):
		var credit := 0
		for title in JOBS:
			credit += 5 * int(ranks.get_value("rank", title, 0))
		ranks.set_value("progress","points",credit)
		ranks.save(PROFILE)
	init_duplicate_node()
	if not mobile_lite:
		animation_scene = load("res://animations/animations.tscn")
		animation_scene_obj = animation_scene.instantiate()
		add_child(animation_scene_obj)

func _notification(what:int) -> void:
	if not mobile_lite: return
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_APPLICATION_PAUSED:
		phone.reset_clock()
		if since_flush>0: save_profile()
	elif what==NOTIFICATION_APPLICATION_RESUMED or what==NOTIFICATION_APPLICATION_FOCUS_IN:
		phone.reset_clock()

func get_difficulty_config() -> Dictionary:
	if selected_difficulty in DIFFICULTY_CONFIG:
		return DIFFICULTY_CONFIG[selected_difficulty]
	return DIFFICULTY_CONFIG["normal"]

func get_difficulty_name() -> String:
	return get_difficulty_config().get("name", "普通")

func outgoing_damage(hero:Player,base:float) -> float:
	var flat_scale:=1.0/(1.0+0.22*maxi(0,int(hero.weapon_count)-1))
	# Fast weapons used to multiply each point of flat damage on every pellet.
	if job==2: flat_scale*=0.30
	elif job==5: flat_scale*=0.74
	elif job==4: flat_scale*=0.68
	elif job==1: flat_scale*=0.91
	var raw:float=(base+hero.basic_hurt*flat_scale)*hero.basic_hurt_multiple*hero.pet_damage_multiplier
	return raw

func get_weapon_config(weapon_type: String) -> Dictionary:
	if weapon_type in WEAPON_TYPE_CONFIG:
		return WEAPON_TYPE_CONFIG[weapon_type]
	return WEAPON_TYPE_CONFIG["pistol"]

var active_slot:=1
func run_file(infinite:bool,slot:int=active_slot) -> String:
	var base:String=SAVE_PATH if infinite else "user://potato_story_save.cfg"
	return base if slot==1 else base.get_basename()+"_"+str(slot)+".cfg"

func first_slot(infinite:bool) -> int:
	for i in range(1,4):
		if has_saved_game(infinite,i): return i
	return 0

func has_saved_game(infinite:bool=endless,slot:int=active_slot) -> bool:
	# 仅将当前版本写入且包含关键进度字段的存档视为有效存档。
	# 旧版本或损坏/空白的配置文件不会再让主菜单误报“有存档”。
	var config := ConfigFile.new()
	if config.load(run_file(infinite,slot)) != OK:
		return false
	if int(config.get_value("run", "schema_version", 0)) != SAVE_SCHEMA_VERSION:
		return false
	if not config.has_section_key("run", "data"):
		return false
	var raw_data: Variant = config.get_value("run", "data", null)
	if typeof(raw_data) != TYPE_DICTIONARY:
		return false
	var data: Dictionary = raw_data
	if data.is_empty():
		return false
	for required_key in ["character", "difficulty", "next_round", "gold", "level", "max_hp", "now_hp", "pet_id", "owned_pets", "last_reward_round"]:
		if not data.has(required_key):
			return false
	if not data["next_round"] is int or not data["gold"] is int or not data["now_hp"] is int:
		return false
	if not data["owned_pets"] is Array or not data["pet_id"] is String:
		return false
	if data["character"] not in ["player1", "player2"] or not DIFFICULTY_CONFIG.has(data["difficulty"]):
		return false
	if int(data["next_round"]) < 1 or int(data["gold"]) < 0 or int(data["now_hp"]) <= 0:
		return false
	return true

func save_game(player_node: Player, next_round: int, resume_direct: bool = false) -> bool:
	if testing(): return true
	if player_node == null:
		return false
	var data := {
		"endless":endless,"path_id":path_id,"path_end":path_end,
		"shop_page":shop_page,"sold":sold.duplicate(),"upgrade_page":upgrade_page,"copies":copies.duplicate(true),"star_bonus":star_bonus,
		"relics":relics.duplicate(),"reward_due":reward_due,"reward_history":reward_history.duplicate(),
		"energy":energy,"draw_seed":draw_seed,
		"loot_wave":loot_wave,"loot_route":loot_route,"star_index":star_index,"star_total":star_total,
		"chest_wave":chest_wave,"star_wave":star_wave,"tarot":tarot.duplicate(),"tarot_wave":tarot_wave,"deck":deck.duplicate(), "levels":levels.duplicate(), "capacity":capacity,
		"pack": pack.duplicate(), "talents": talents.duplicate(),
		"character": selected_character,
		"job": job, "rank": run_rank, "stock": stock.duplicate(), "ticket": pet_ticket,
		"pet_levels":pet_levels.duplicate(), "pet_id": selected_pet,
		"owned_pets": owned_pets.duplicate(),
		"last_reward_round": last_reward_round, "card_wave": card_wave, "card_note": card_note,
		"difficulty": selected_difficulty,
		"next_round": max(1, next_round),
		"resume_direct": resume_direct,
		"basic_hurt": player_node.basic_hurt,
		"basic_hurt_multiple": player_node.basic_hurt_multiple,
		"speed": player_node.speed,
		"now_hp": player_node.now_hp,
		"max_hp": player_node.max_hp,
		"max_exp": player_node.max_exp,
		"now_exp": player_node.now_exp,
		"level": player_node.level,
		"gold": player_node.gold,
		"gold_get": player_node.gold_get,
		"exp_get": player_node.exp_get,
		"weapon_count": player_node.weapon_count,
		"weapon_level": player_node.weapon_level,
		"gun_types":player_node.now_weapons.slot_types.duplicate(),
		"gun_levels":player_node.now_weapons.slot_levels.duplicate(),
		"owned_weapon_types": player_node.owned_weapon_types.duplicate(),
		"level_add_num": player_node.level_add_num
	}
	var config := ConfigFile.new()
	config.set_value("run", "schema_version", SAVE_SCHEMA_VERSION)
	config.set_value("run", "data", data)
	var path:=run_file(endless)
	var temp:=path+".tmp"
	if config.save(temp)!=OK: return false
	var check:=ConfigFile.new()
	if check.load(temp)!=OK or not check.has_section_key("run","data"): return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(path))==OK

func load_saved_game() -> bool:
	if not has_saved_game():
		return false
	pending_resume_round = 0
	pending_resume_direct = false
	var config := ConfigFile.new()
	if config.load(run_file(endless)) != OK:
		return false
	if int(config.get_value("run", "schema_version", 0)) != SAVE_SCHEMA_VERSION:
		return false
	if not config.has_section_key("run", "data"):
		return false
	pending_save = config.get_value("run", "data", {})
	if not pending_save is Dictionary or pending_save.is_empty():
		pending_save = {}
		return false
	endless=bool(pending_save.get("endless",true))
	path_id=clampi(int(pending_save.get("path_id",-1)),-1,3)
	path_end=int(pending_save.get("path_end",0))
	job = clampi(int(pending_save.get("job", 0)), 0, JOBS.size()-1)
	run_rank = clampi(int(pending_save.get("rank", 0)), 0, 2)
	settled = false
	pack = pending_save.get("pack",[-1,-1,-1]).duplicate()
	if pack.size()>5: pack.resize(5)
	while pack.size()<3: pack.append(-1)
	for idx in range(pack.size()):
		if pack[idx] is not int or pack[idx]<-1 or pack[idx]>=GOODS.size() or pack[idx]==4: pack[idx]=-1
	talents = pending_save.get("talents",[0,0,run_rank if job==2 else 0]).duplicate()
	while talents.size()<5:
		talents.append(0)
	tarot = pending_save.get("tarot",[]).duplicate()
	shop_page=int(pending_save.get("shop_page",0))
	sold=pending_save.get("sold",[]).duplicate()
	upgrade_page=int(pending_save.get("upgrade_page",0))
	star_bonus=int(pending_save.get("star_bonus",0))
	relics=pending_save.get("relics",{}).duplicate()
	reward_due=int(pending_save.get("reward_due",0))
	reward_history=pending_save.get("reward_history",[]).duplicate()
	energy=clampf(float(pending_save.get("energy",20.0)),0.0,100.0)
	draw_seed=int(pending_save.get("draw_seed",0))
	loot_wave=int(pending_save.get("loot_wave",0))
	loot_route=pending_save.get("loot_route",PackedVector2Array())
	star_index=clampi(int(pending_save.get("star_index",0)),0,3)
	star_total=maxi(0,int(pending_save.get("star_total",0)))
	chest_wave=int(pending_save.get("chest_wave",0))
	star_wave=int(pending_save.get("star_wave",0))
	tarot_wave = int(pending_save.get("tarot_wave",0))
	deck = pending_save.get("deck",[]).duplicate()
	levels = pending_save.get("levels",[0,0,0,0,0]).duplicate()
	while levels.size()<9:
		levels.append(0)
	copies=pending_save.get("copies",[]).duplicate(true)
	if copies.size()==6:
		copies.append([0,0,0,0,0])
		copies.append([0,0,0,0,0])
	if copies.size()==8:
		copies.append([0,0,0,0,0])
	if copies.size()!=9:
		init_copies()
		for id in range(9):
			if levels[id]>0:
				copies[id][levels[id]-1]=1
	capacity = clampi(int(pending_save.get("capacity",3)),3,5)
	stock = pending_save.get("stock", {}).duplicate()
	pet_ticket = bool(pending_save.get("ticket", false))
	selected_character = str(pending_save.get("character", "player1"))
	owned_pets.clear()
	for id in pending_save.get("owned_pets", []):
		if id != "none" and PET_CONFIG.has(id) and not owned_pets.has(id):
			owned_pets.append(str(id))
	selected_pet = str(pending_save.get("pet_id", "none"))
	pet_levels.clear()
	var saved_levels: Dictionary = pending_save.get("pet_levels",{})
	for id in owned_pets:
		pet_levels[id]=clampi(int(saved_levels.get(id,1)),1,5)
	if not owned_pets.has(selected_pet):
		selected_pet = "none"
	card_wave = int(pending_save.get("card_wave", 0))
	card_note = str(pending_save.get("card_note", ""))
	card_saved = true
	last_reward_round = int(pending_save.get("last_reward_round", 0))
	init_dao(last_reward_round)
	if job==XIAN and not relics.has("dao34"):
		# Merge the two legacy balances once, before applying the pending snapshot.
		pending_save["gold"]=int(pending_save.get("gold",0))+maxi(0,relic("stone"))
		relics.erase("stone")
		relics.dao34=1
		relics.practice=clampi(relic("practice")+int(pending_save.get("now_exp",0)),0,9*int(OLD_STEP[relic("cult")]))
	migrate_practice()
	selected_difficulty = str(pending_save.get("difficulty", "normal"))
	pending_resume_round = int(pending_save.get("next_round", 1))
	pending_resume_direct = bool(pending_save.get("resume_direct", false))
	return true

func delete_saved_game() -> bool:
	if testing(): return true
	pending_save.clear()
	pending_resume_round = 0
	pending_resume_direct = false
	if FileAccess.file_exists(run_file(endless)):
		return DirAccess.remove_absolute(ProjectSettings.globalize_path(run_file(endless))) == OK
	return true

func apply_pending_save(player_node: Player) -> void:
	if pending_save.is_empty() or player_node == null:
		return
	var data := pending_save
	for key in ["basic_hurt", "basic_hurt_multiple", "speed", "now_hp", "max_hp", "max_exp", "now_exp", "level", "gold", "gold_get", "exp_get", "weapon_count", "weapon_level", "level_add_num"]:
		if data.has(key):
			player_node.set(key, data[key])
	if data.has("owned_weapon_types"):
		player_node.owned_weapon_types = Array(data["owned_weapon_types"]).duplicate()
	if player_node.has_node("now_weapons"):
		var weapon_node = player_node.get_node("now_weapons")
		weapon_node.slot_types=data.get("gun_types",[]).duplicate()
		weapon_node.slot_levels=data.get("gun_levels",[]).duplicate()
		while weapon_node.slot_levels.size()<player_node.weapon_count:
			weapon_node.slot_levels.append(player_node.weapon_level)
		weapon_node.sync_weapon_count(player_node.weapon_count)
		weapon_node.sync_weapon_loadout()
	pending_save.clear()


func apply_pet_to_player(player_node: Player) -> void:
	if player_node == null:
		return
	var pet_id: String = selected_pet if owned_pets.has(selected_pet) and PET_CONFIG.has(selected_pet) else "none"
	var pet_data: Dictionary = get_pet_config(pet_id)
	player_node.pet_id = pet_id
	player_node.pet_crit_chance = float(pet_data.get("crit_chance", 0.0))
	player_node.pet_crit_multiplier = float(pet_data.get("crit_multiplier", 2.0))
	player_node.pet_damage_multiplier = float(pet_data.get("damage_multiplier", 1.0))
	player_node.pet_gold_bonus = int(pet_data.get("gold_bonus", 0))
	player_node.pet_exp_bonus = int(pet_data.get("exp_bonus", 0))
	player_node.pet_speed_bonus = float(pet_data.get("speed_bonus", 0.0))

func get_pet_config(pet_id: String) -> Dictionary:
	if PET_CONFIG.has(pet_id):
		if pet_id=="none":
			return PET_CONFIG["none"]
		return pet_stats(pet_id,maxi(1,pet_level(pet_id)))
	return PET_CONFIG["none"]

var job: int = 0
var ranks := ConfigFile.new()
var run_rank: int = 0
var stock: Dictionary = {}
var pet_ticket: bool = false
var pet_levels: Dictionary = {}
const JOBS = ["游侠", "剑士", "枪手","星术师","巡雷师","仙"]
const MAPS = ["苔原营地","冰晶峡谷","赤沙遗迹","月光林地","樱风庭院","潮汐灯港","熔火炉心","幻莲星池"]
const RANKS = [["游侠", "巡林者", "星弦猎手"], ["剑士", "剑卫", "破晓剑圣"], ["枪手", "疾风射手", "星火枪王"],["星术师","观星使","繁星贤者"],["巡雷师","引雷使","雷霆守望者"],["仙","青冥剑仙","太虚剑尊"]]
const PROFILE = "user://careers.cfg"

var pack: Array = [-1,-1,-1]
var talents: Array = [0,0,0,0,0]
var deck: Array = []
var levels: Array = [0,0,0,0,0,0,0,0,0]
var capacity := 3
const TITLES = ["焰心晶体","生命果实","黄金齿轮","疾风羽翼","星光手册","时隙沙漏","轻羽步","回响印","星图残卷"]
const BONUSES = ["伤害","最大生命","拾金","移速","经验","子弹时间节能"]
const FIELDS = ["basic_hurt","max_hp","gold_get","speed","exp_get"]
const UNITS = [1,3,1,25,1]

func modify_card(p: Player,id: int,steps: int) -> void:
	if id>=TIME_CARD:
		return
	p[FIELDS[id]] += steps*int(UNITS[id])
	p.now_hp = mini(p.now_hp,p.max_hp)

func grades_for(id:int) -> Array:
	var result:Array=[]
	for grade in range(4,-1,-1):
		for i in range(copies[id][grade]):
			result.append(grade+1)
	return result

func equipped_power(id:int) -> int:
	if not deck.has(id):
		return 0
	var sorted:=grades_for(id)
	var total:=0
	for i in range(mini(deck.count(id),sorted.size())):
		total+=int(sorted[i])
	return total if id<TIME_CARD else mini(5,total)

func equip_card(p:Player,id:int,remove:bool=false) -> bool:
	var old:=equipped_power(id)
	if remove:
		if not deck.has(id):
			return false
		deck.remove_at(deck.rfind(id))
	elif deck.count(id)<grades_for(id).size() and deck.size()<capacity:
		deck.append(id)
	else:
		return false
	modify_card(p,id,equipped_power(id)-old)
	return true

const QUALITIES=["普通","精良","稀有","史诗","传说"]
const HUES=["e6eafa","70e59c","62c4ff","cd91ff","ff896c"]
func init_copies() -> void:
	copies=[]
	for i in range(9):
		copies.append([0,0,0,0,0])

func sync_grade(p:Player,id:int,old:int) -> void:
	var sorted:=grades_for(id)
	levels[id]=0 if sorted.is_empty() else sorted[0]
	while deck.count(id)>sorted.size():
		deck.remove_at(deck.rfind(id))
	modify_card(p,id,equipped_power(id)-old)

func add_copy(p:Player,id:int,grade:int) -> void:
	var old:=equipped_power(id)
	copies[id][grade]+=1
	if deck.size()<capacity:
		deck.append(id)
	sync_grade(p,id,old)

func combine(p:Player,grade:int,ids:Array) -> bool:
	if grade<0 or grade>=4 or ids.size()!=3:
		return false
	for id in ids:
		if id<0 or id>=9 or copies[id][grade]<ids.count(id):
			return false
	var before:Array=[]
	for id in range(9):
		before.append(equipped_power(id))
	for id in ids:
		copies[id][grade]-=1
	copies[ids[0]][grade+1]+=1
	for id in range(9):
		sync_grade(p,id,before[id])
	record_stat("merge",1)
	save_profile()
	return true

func expand_price() -> int:
	return 20 if capacity==3 else 35

var settled := false
var earned := 0
# Numeric IDs are stable for pre-41 saves. Slot 4 unlocks space and is never carried.
const GOODS = [
	["蜜桃果汁","恢复 5 点生命",6],
	["星光护盾","免受伤害 4 秒",10],
	["疾风糖","移速 +180，持续 6 秒",7],
	["冰晶钟","冻结敌人和敌弹 3 秒",14],
	["旅行背包","增加 1 个快捷格",22],
	["流沙瓶","子弹时间能量 +20%",12],
	["回风符","立即重置闪避冷却",8],
	["净空雷","清除半径 520 内的敌弹",9],
	["聚星露","职业技能冷却减 5 秒",13]]
const BELL:=11
const SPIKE:=12
const LINK:=13
const SPECIAL_IDS:=[4,5,6,8,9,10]
func good_title(n:int) -> String:
	return "剑意露" if n==8 and job==XIAN else GOODS[n][0]
func good_effect(n:int) -> String:
	return "回复 35 点剑意" if n==8 and job==XIAN else GOODS[n][1]

# Both the actual weapon and the shop preview use these functions.
func arm_interval(kind:String,count:int) -> float:
	match job:
		0: return maxf(0.26,0.79*pow(0.93,relic("wind"))*(1.0-0.08*count))
		1: return 0.52
		2: return maxf(0.04,float(get_weapon_config(kind).shoot_interval)*0.71*(1.0-0.05*int(talents[2])-0.06*count))
		3: return 0.84
		4: return 0.66
	return 0.62*(1.0-0.05*count)

func arm_reach(count:int) -> float:
	match job:
		1: return 290.0+28*relic("moon")+18*int(talents[2])+32*count
		3: return 140.0+10*int(talents[2])+12*count+24*relic("orbit")
		4: return 285.0+18*int(talents[2])+26*count
	return 0.0

func burst_radius(count:int) -> float:
	var fire:=deck.has(0) and deck.has(1)
	return (240.0 if fire else 155.0)+(65 if tarot.has(18) and tarot.has(19) else 0)+(80 if job==1 else 0)+40*relic("drift")+45*count

func points() -> int:
	return int(ranks.get_value("progress","points",0))

func build(id: int) -> Array:
	var values: Array = ranks.get_value("build", JOBS[id], [0,0,0,0]).duplicate()
	while values.size()<5:
		values.append(0)
	return values

func rank_for(id: int) -> int:
	var a := build(id)
	return mini(2, floori((a[0]+a[1]+a[2]+a[3]+a[4])/5.0))

func spend(id: int, branch: int, change: int) -> bool:
	var old := build(id)
	var updated := old.duplicate()
	var balance := points()
	if change > balance or abs(change)!=1 or old[branch]+change not in range(6):
		return false
	updated[branch] += change
	ranks.set_value("build",JOBS[id],updated)
	ranks.set_value("progress","points",balance-change)
	if testing() or ranks.save(PROFILE)==OK:
		return true
	ranks.set_value("build",JOBS[id],old)
	ranks.set_value("progress","points",balance)
	return false

func settle() -> void:
	if settled:
		return
	settled = true
	earned = 1 + floori(last_reward_round/3.0) + floori(last_reward_round/5.0)
	ranks.set_value("progress","points",points()+earned)
	if not testing() and ranks.save(PROFILE)!=OK:
		push_warning("点数未写入磁盘")

const PATH_NAMES=["熔金矿脉","疾风草原","霜弓峡谷","月光林地"]
const STORY_END:=20
var endless:=false
func mode_label() -> String:
	return "无限模式" if endless else "断剑归舟" if job==XIAN else "天外来客"

func finale(wave:int) -> bool:
	return not endless and wave>=STORY_END and wave%5==0

func next_caption(wave:int) -> String:
	if pet_ticket:
		return "选伙伴"
	if finale(wave):
		return "看结局"
	return "选路线" if wave%5==0 else "继续"

var path_id:int=-1
var path_end:int=0
func path_for(wave:int) -> int:
	return path_id if wave>path_end-5 and wave<=path_end else -1

func luck_parts(wave:int) -> Array:
	return [2*int(talents[4]),3*int(stock.get(7,0))+4*relic("luck23"),2*equipped_power(8),10 if path_for(wave)==2 else 0,4 if tarot.has(10) and tarot.has(11) else 0]

func chest_rate(wave:int) -> float:
	var parts:=luck_parts(wave)
	return mini(40,5+int(parts[0])+int(parts[1])+int(parts[2])+int(parts[3])+int(parts[4]))/100.0

func route_region(id:int, wave:int) -> int:
	var block:=maxi(0,wave-1)/5
	return int([2,0,1,3][id]) + 4*(block%2)

func region(wave: int) -> int:
	if debug_zone>=0: return debug_zone
	if path_for(wave)>=0:
		return route_region(path_id,wave)
	return [0,4,5,6,7,1,2,3][(maxi(wave-1,0)/5)%8]

func auto_pet() -> bool:
	return bool(ranks.get_value("settings","auto_pet",false))

func equip(p: Player, id: String) -> bool:
	if id == "none" or not PET_CONFIG.has(id):
		return false
	if pet_ticket:
		if pet_level(id)>=5:
			return false
		var next_rank := pet_level(id)+1
		if not owned_pets.has(id):
			owned_pets.append(id)
		pet_levels[id]=next_rank
		pet_ticket=false
		if selected_pet!="none" and selected_pet!=id and not auto_pet():
			return true
	elif not owned_pets.has(id):
		return false
	selected_pet = id
	apply_pet_to_player(p)
	p.call("_setup_pet_visual")
	return true

func reset_run() -> void:
	path_id=-1
	path_end=0
	init_copies()
	shop_page=0
	sold=[]
	upgrade_page=0
	star_bonus=0
	relics={"qi":60.0} if job==XIAN else {}
	reward_due=0
	reward_history=[]
	energy=20.0
	draw_seed=randi()
	stock.clear()
	settled = false
	earned = 0
	pack = [-1,-1,-1]
	talents = build(job)
	deck = []
	levels = [0,0,0,0,0,0,0,0,0]
	capacity = 3
	pet_ticket = false
	pet_levels.clear()
	run_rank = rank_for(job)
	pending_save.clear()
	pending_resume_round = 0
	pending_resume_direct = false
	selected_pet = "none"
	owned_pets.clear()
	last_reward_round = 0
	init_dao()
	if job==XIAN:
		relics.erase("stone")
		relics.dao34=1
		relics.dao36=1
	tarot = equipped_tarot().duplicate()
	loot_wave=0
	loot_route=PackedVector2Array()
	star_index=0
	star_total=0
	chest_wave = 0
	star_wave = 0
	tarot_wave = 0
	card_wave = 0
	card_note = ""
	card_saved = true

# 每波完成即发放固定奖励，无需消费金币，不含随机奖品。
func grant_wave_reward(player_node: Player, wave: int) -> bool:
	if wave <= last_reward_round or wave < 1:
		return false
	shop_page=0
	sold=[]
	upgrade_page=0
	record_stat("wave",wave,true)
	save_profile()
	player_node.gold += wave_reward_amount(wave)
	last_reward_round = wave
	if wave % 5 == 0:
		reward_due=wave
		pet_ticket = false
		for id in ["cat","dog","mouse","rabbit","fox"]:
			if pet_level(id)<5:
				pet_ticket=true
				break
	return true

func wave_reward_amount(wave: int) -> int:
	var base:int=25 if wave % 5 == 0 else 12
	match path_for(wave):
		0: return base+10
		3: return base-4
	return base

# 初始化拷贝对象容器
func init_duplicate_node():
	if duplicate_node != null:
		duplicate_node.queue_free()
	var node2d = Node2D.new()
	node2d.name = "duplicate_node"
	get_window().add_child.call_deferred(node2d)
	duplicate_node = node2d

func pet_level(id: String) -> int:
	return int(pet_levels.get(id,1)) if owned_pets.has(id) else 0

func pet_stats(id: String,lv: int) -> Dictionary:
	var cfg: Dictionary=PET_CONFIG[id].duplicate()
	match id:
		"cat":
			cfg.crit_chance=(12+5*(lv-1))/100.0
			cfg.description="暴击率 +%d%%" % (12+5*(lv-1))
		"dog":
			cfg.damage_multiplier=1.0+(15+8*(lv-1))/100.0
			cfg.description="伤害 +%d%%" % (15+8*(lv-1))
		"mouse":
			cfg.gold_bonus=1+lv
			cfg.description=money("每次拾金 +%d") % (1+lv)
		"fox":
			cfg.speed_bonus=60+30*(lv-1)
			cfg.description="移动速度 +%d" % cfg.speed_bonus
		"rabbit":
			cfg.exp_bonus=lv
			cfg.description=money("每次拾取经验 +%d") % lv
	return cfg

var time_acc:=0.0
var since_flush:=0.0
func record_stat(key:String,n:int,best:=false) -> void:
	var old:=stat(key)
	ranks.set_value("achievements",key,maxi(old,n) if best else old+n)
func stat(key:String) -> int:
	return int(ranks.get_value("achievements",key,0))
func record_play(dt:float) -> void:
	time_acc+=dt
	since_flush+=dt
	if time_acc>=1:
		var whole:=floori(time_acc)
		record_stat("seconds",whole)
		time_acc-=whole
	# Mobile flushes at pause, background, settlement, and exit, outside combat.
	if not mobile_lite and since_flush>=10:
		save_profile()
func save_profile() -> bool:
	if testing(): return true
	if ranks.save(PROFILE)!=OK: return false
	since_flush=0
	return true
func equipped_tarot() -> Array:
	var ids:Array=[]
	for id in ranks.get_value("achievements","equipped",[]):
		if id is int and id>=0 and id<22 and not ids.has(id): ids.append(id)
		if ids.size()==3: break
	return ids
func _exit_tree() -> void:
	save_profile()

func skill_level() -> int:
	return 1+clampi(relic("mastery"),0,4) if active_ready() else 0

func skill_stat(rank:int) -> int:
	return int([128,380+35*relic("wide"),7,268,360+35*relic("wide"),220+35*relic("wide")][job])+int([24,32,2,28,30,34][job])*maxi(0,rank-1)

func skill_cd(rank:int) -> float:
	return maxf(2.5,float([6.0,5.5,7.0,6.5,8.0,7.5][job])-0.5*relic("swift")-0.25*maxi(0,rank-1)-(0.55 if tarot.has(13) and tarot.has(20) else 0.0))

const SPIRITS=["闪电团","雪绒鸟","烤栗熊"]
const STINT=["ffda68","8ce8ff","ff9778"]
const TRIALS=["急行军","流星雨","追猎者"]
const CAST=["连锁电弧","冰羽护体","余烬哨塔"]
const ALT=["集中雷击","霜冻新星","三重落火"]
func spirit_id() -> int:
	return clampi(relic("spirit"),0,2)
func trials() -> int:
	return clampi(relic("trials"),0,7)
func stars(mask:int) -> int:
	return (mask&1)+((mask>>1)&1)+((mask>>2)&1)
func best_key(infinite:bool,difficulty:String,mask:int) -> String:
	return "voyage_%d_%s_%d"%[int(infinite),difficulty,mask]
func advance_score(wave:int,unhurt:bool,saved:bool) -> void:
	var value:=100+(200 if wave%5==0 else 0)+(50 if unhurt else 0)+(30 if saved else 0)
	relics["points22"]=relic("points22")+roundi(value*(1+0.25*stars(trials())))
	if unhurt: relics["clean22"]=relic("clean22")+1
	record_stat(best_key(endless,selected_difficulty,trials()),relic("points22"),true)
	for i in range(3):
		if trials()&(1<<i): record_stat("trial22_"+str(i),wave,true)
	save_profile()

# Keep the live profile intact while testing, including on exit or defeat.
var live_profile:ConfigFile
var debug_god:=false
var debug_skill:=false
var debug_zone:=-1
func testing() -> bool:
	return live_profile!=null

func begin_test() -> void:
	if testing(): return
	live_profile=ranks
	ranks=ConfigFile.new()
	for section in live_profile.get_sections():
		for k in live_profile.get_section_keys(section):
			var v:Variant=live_profile.get_value(section,k)
			if v is Dictionary or v is Array: v=v.duplicate(true)
			ranks.set_value(section,k,v)

func end_test() -> void:
	if not testing(): return
	ranks=live_profile
	live_profile=null
	debug_god=false
	debug_skill=false
	debug_zone=-1
	reset_run()

const CHAPTERS=["天外来客","护送车队","引开护航舰","最后一辆车"]
const DISPATCHES=[
	"两岸正在清路障。\n守住桥头，护送伤员过河。",
	"担架上了车，后门绑在车顶。\n护送车队赶到桥头。",
	"车队已经熄灯。\n引开护航舰，掩护车队上桥。",
	"最后一辆车陷进了弹坑。\n拖住母舰，给车夫争取时间。"]

# 修为、灵石、本命根与临租凭证均随当局 relics 保存。
const REALMS=["炼气","筑基","金丹","元婴","化神"]
const ROOTS=["未种灵根","人灵根","地灵根","天灵根","神灵根","仙灵根"]
const ROOT_FEES=[16,28,44,62,88]
const ELEMENTS=["金","木","水","火","土"]
const ROOT_COLORS=["ffda81","91f198","80dfff","ff9672","e1bb9b"]
const ELEMENT_HELP=["飞剑威力 +12%","开阵回血 2 点","每秒剑意 +2","剑雨威力 +18%","踏云保护 +0.25 秒"]
func init_dao(old_wave:int=0) -> void:
	if job!=XIAN or relics.has("dao33"): return
	var former:=clampi(maxi(relic("realm")-1,int(old_wave/5.0)),0,4)
	relics.merge({"dao33":1,"cult":former,"root33":former,"stone":8+old_wave%5*10,"practice":old_wave%5*18,"element":-1,"rent":0,"trade":0,"study":0,"income":0,"gained":0})
	if former>0: relics.element=0

func root_grade(wave:int) -> int:
	return maxi(relic("root33"),3 if wave>0 and relic("rent")==wave else 0)

func element_is(id:int) -> bool:
	return job==XIAN and relic("element")==id and root_grade(last_reward_round+1)>0

const PILL=["筑基丹","凝金丹","结婴丹","化神丹"]
const LAYERS=["","一","二","三","四","五","六","七","八","九","十","十一","十二"]
const OLD_STEP=[10,13,16,19,22]
# Each entry is the cost from the indicated layer to the next.
const COSTS=[
	[6,7,8,9,10,11,12,13,14,16,18],
	[19,20,21,22,23,24,25,26,27,30,33],
	[34,35,36,37,38,39,40,41,42,46,50],
	[51,52,53,54,55,56,57,58,59,64,69],
	[70,72,74,76,78,80,82,84,86,92,98]]
const VITAL=[2,4,6,8]
const PERFECT_HP=[6,8,10,12]
const PERFECT_POWER=[1.30,1.35,1.40,1.45]
const SPIRIT_GAIN=[40,50,60,70]
const REALM_ART=["吐纳   每秒额外恢复 1 剑意","剑雨   万剑归宗追加一轮","护体   开阵保护延长 0.5 秒","返照   开阵返还 20 剑意"]
func breakthrough_hp(idx:int,full:bool) -> int:
	return VITAL[idx]+(PERFECT_HP[idx] if full else 0)
func breakthrough_text(idx:int,full:bool) -> String:
	var hp:=breakthrough_hp(idx,full)
	return "生命上限 +%d    基础伤害 +%d    下波剑意 +%d"%[hp,idx+1,SPIRIT_GAIN[idx]]+("    伤害倍率 ×%.2f"%PERFECT_POWER[idx] if full else "")
func threshold(idx:int,lv:int) -> int:
	var total:=0
	for i in range(clampi(lv-1,0,11)): total+=COSTS[idx][i]
	return total
func layer_at(idx:int,xp:int,cap:int) -> int:
	var lv:=1
	while lv<cap and xp>=COSTS[idx][lv-1]:
		xp-=COSTS[idx][lv-1]
		lv+=1
	return lv
func migrate_practice() -> void:
	if job!=XIAN or relic("dao36")>0: return
	var st:=clampi(relic("cult"),0,4)
	var xp:=maxi(0,relic("practice"))
	var old:int=OLD_STEP[st]
	var cap:=layer_limit()
	var lv:=mini(cap,1+floori(float(xp)/old))
	var part:=0
	if lv<cap: part=floori(float(xp%old)*COSTS[st][lv-1]/old)
	relics.practice=threshold(st,lv)+part
	relics.dao36=1
func money(s:String) -> String:
	return s.replace("金币","灵石").replace("拾金","拾灵").replace("经验","修为").replace("%d 金 ","%d 灵石 ").replace("%d金","%d灵石") if job==XIAN else s
func step_cost() -> int:
	var lv:=layer()
	return COSTS[relic("cult")][lv-2 if lv==layer_limit() else lv-1]
func layer_limit() -> int:
	return 12 if relic("opened34")!=0 else 10
func layer() -> int:
	return layer_at(relic("cult"),relic("practice"),layer_limit())
func realm_title() -> String:
	return REALMS[relic("cult")]+LAYERS[layer()]+"层"
func saved_title(data:Dictionary) -> String:
	if int(data.get("job",0))!=XIAN: return "等级 %d"%data.level
	var r:Dictionary=data.get("relics",{})
	var idx:=clampi(int(r.get("cult",maxi(0,int(r.get("realm",1))-1))),0,4)
	var cap:=12 if r.get("opened34",0) else 10
	var n:=layer_at(idx,int(r.get("practice",0)),cap) if r.has("dao36") else clampi(1+floori(float(r.get("practice",0))/OLD_STEP[idx]),1,cap)
	return REALMS[idx]+LAYERS[n]+"层"
func sync_dao(p:Player) -> void:
	p.level=layer()
	p.max_exp=step_cost()
	p.now_exp=step_cost() if layer()==layer_limit() else relic("practice")-threshold(relic("cult"),layer())
func add_practice(p:Player,amount:int) -> int:
	if job!=XIAN or amount<=0: return 0
	var old:=relic("practice")
	var before:=layer()
	relics.practice=mini(threshold(relic("cult"),layer_limit()),old+amount)
	sync_dao(p)
	if layer()>before:
		for i in range(before+1,layer()+1):
			if i in [4,7,10]:
				p.level_add_num+=1
				var gain:=ceili(p.max_hp*0.2)+2*relic("salve")+(1 if tarot.has(12) and tarot.has(14) else 0)
				if get_tree().paused: p.now_hp=mini(p.max_hp,p.now_hp+gain)
				else: p.heal(gain)
		if not get_tree().paused and p.get_parent().has_node("Arts"):
			p.get_parent().arts.ascend_layer()
	return relic("practice")-old
func settle_dao(n:int,clean:bool,p:Player) -> void:
	if job!=XIAN: return
	var cash:=10+(5 if clean else 0)+(10 if n%5==0 else 0)
	relics.income=cash+wave_reward_amount(n)
	p.gold+=cash
	relics.gained=add_practice(p,16+root_grade(n)*2+(10 if n%5==0 else 0))
	relics.rent=0
func chance() -> int:
	var st:=relic("cult")
	if st>=4: return 0
	var base:int=[70,60,50,40][st]
	return mini(100,base+maxi(0,layer()-10)*10+maxi(0,relic("root33")-st-1)*5+relic("pity34")*20+relic("pill34")*30)
func barrier() -> String:
	var st:=relic("cult")
	if st>=4: return "化神为最高境界，仍可修至十二层"
	if layer()<10: return "十层可突破，尚差 %d 修为"%(threshold(st,10)-relic("practice"))
	if relic("root33")<=st: return "需自有"+ROOTS[st+1]+"或更高品级"
	if relic("failed34")==last_reward_round and last_reward_round>0: return "本波已尝试，下波结算可重试"
	return ""
const TASSELS=["素绳","绯梅结","听潮铃","白鸥翎"]
const KNOT_KEYS=["knot","chime","plume"]
const KNOT_EFFECTS=["施展后留一盏剑灯","施展后回复 18 剑意","施展时清除身边飞弹，护体 1 秒"]
const KNOT_FEE=18
func knot_price(id:int) -> int:
	return 0 if relic("knot_bits") & (1<<id) else KNOT_FEE
func price34(op:String) -> int:
	match op:
		"plant": return ROOT_FEES[mini(4,relic("root33"))]
		"element": return 0 if relic("element")==-1 else 8
		"rent": return 6
		"study": return 10
		"open": return 24+6*relic("cult")
		"pill": return 16+6*relic("cult")
	return 0
func dao_block(op:String,gold:int,wave:int,id:int=-1) -> String:
	var grade:=relic("root33")
	match op:
		"knot":
			if id<0 or id>2: return "无效剑穗"
			if relic("knot")==id+1: return "已佩戴"
			var cost:=knot_price(id)
			return "差 %d 灵石"%(cost-gold) if cost>gold else ""
		"plant":
			if grade==5: return "已至仙品"
			if relic("rent")==wave+1 and grade==2: return "正在租用"
		"rent":
			if grade>=3: return "已有天品"
			if relic("rent")==wave+1: return "已租"
		"element":
			if id<0 or id>4: return "无效属性"
			if relic("element")==id: return "已选"
		"open":
			if layer_limit()==12: return "已开脉"
		"pill":
			if relic("cult")>=4: return "已化神"
			if relic("pill34")>0: return "已服用"
			if chance()>=100: return "已满"
		"study":
			if layer()==layer_limit(): return "已满层"
			if relic("study")==wave: return "已闭关"
		"advance": return barrier()
		_: return "未知操作"
	if op in ["plant","rent"] and relic("element")==-1: return "先选五行"
	return "差 %d 灵石"%(price34(op)-gold) if price34(op)>gold else ""
func dao_apply(op:String,p:Player,wave:int,id:int=-1) -> bool:
	if job!=XIAN or wave<1 or wave!=last_reward_round or dao_block(op,p.gold,wave,id)!="": return false
	var old:=relics.duplicate(true)
	var fields:Dictionary={}
	for k in ["gold","now_hp","max_hp","basic_hurt","basic_hurt_multiple","level","now_exp","max_exp","level_add_num"]:
		fields[k]=p.get(k)
	p.gold-=knot_price(id) if op=="knot" else price34(op)
	match op:
		"knot":
			relics.knot_bits=relic("knot_bits")|(1<<id)
			relics.knot=id+1
		"element": relics.element=id
		"plant": relics.root33=relic("root33")+1
		"rent": relics.rent=wave+1
		"study":
			add_practice(p,20)
			relics.study=wave
		"open":
			relics.opened34=1
			sync_dao(p)
		"pill": relics.pill34=1
		"advance":
			if randi_range(1,100)>chance():
				relics.failed34=wave
				relics.pity34=relic("pity34")+1
			else:
				var flawless:=layer()==12
				var st:=relic("cult")
				var gain:=breakthrough_hp(st,flawless)
				relics.cult+=1
				p.max_hp+=gain
				p.now_hp=mini(p.max_hp,p.now_hp+gain)
				p.basic_hurt+=st+1
				if flawless:
					relics.perfect34=relic("perfect34")+1
					p.basic_hurt_multiple=float(p.basic_hurt_multiple)*PERFECT_POWER[st]
				for k in ["opened34","practice","pill34","pity34","failed34"]: relics[k]=0
				sync_dao(p)
	if save_game(p,wave+1,false): return true
	relics=old
	for k in fields: p.set(k,fields[k])
	return false
