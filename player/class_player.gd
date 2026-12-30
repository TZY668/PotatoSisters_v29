extends CharacterBody2D

class_name Player

#基础伤害叠加
var basic_hurt = 0

#基础伤害倍数
var basic_hurt_multiple = 1

#速度
var speed = 1000

#当前血量
var now_hp = 10

#最大血量
var max_hp = 10

#当前等级
var level = 1

#最大经验
var max_exp = 5

#当前经验
var now_exp = 0

#经验获取叠加
var exp_get = 0

#当前金币
var gold = 0

#金币获取叠加
var gold_get = 0

#当前武器数量
var weapon_count = 1

#武器上限数量
const MAX_WEAPON_COUNT = 6

#当前武器等级
var weapon_level = 1

#武器上限等级
const MAX_WEAPON_LEVEL = 5


#已解锁武器类型
var owned_weapon_types = ["pistol"]

# 宠物被动属性（由 Main 根据所选宠物配置）
var pet_id: String = "none"
var pet_crit_chance: float = 0.0
var pet_crit_multiplier: float = 2.0
var pet_damage_multiplier: float = 1.0
var pet_gold_bonus: int = 0
var pet_exp_bonus: int = 0
var pet_speed_bonus: float = 0.0
