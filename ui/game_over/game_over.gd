extends CanvasLayer

signal restart_requested
signal back_to_menu_requested

@onready var wave_label = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/WaveLabel
@onready var level_label = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/LevelLabel
@onready var gold_label = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/GoldLabel
@onready var restart_button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/ButtonRow/RestartButton
@onready var menu_button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/ButtonRow/MenuButton

func _ready():
	hide()
	restart_button.pressed.connect(_on_restart_pressed)
	menu_button.pressed.connect(_on_menu_pressed)

func show_result(round_num: int, level: int, gold: int, victory:bool=false):
	wave_label.text = "坚持波次：第 %s 波" % str(max(round_num, 1))
	level_label.text = "等级 Lv.%d    ·    追星挑战 %d 次" % [level,Main.star_total]
	if victory:
		var title:Label=wave_label.get_parent().get_node("TitleLabel")
		title.text="断剑归舟  ·  "+preload("res://ui/moon_story.gd").ENDINGS[2 if Main.relic("dao3")==2 else 1] if Main.job==5 else "天外来客  ·  界桥重开"
		title.add_theme_color_override("font_color",Color("#ffda81"))
		wave_label.text="第 %d 波    ·    二十七条粮船已出闸"%round_num if Main.job==5 else "第 %d 波    ·    伤员已送到东岸"%round_num
	else:
		wave_label.text=Main.mode_label()+"   ·   第 %d 波"%round_num
	if Main.job==5: level_label.text=Main.realm_title()+"    ·    无瑕突破 %d 次"%Main.relic("perfect34")
	gold_label.text = Main.money("当前金币：%s") % str(gold) + "\n进阶点数  +%d    可用 %d" % [Main.earned,Main.points()]
	gold_label.text+="\n远征战绩 %d    无伤 %d 波"%[Main.relic("points22"),Main.relic("clean22")]
	show()

func _on_restart_pressed():
	emit_signal("restart_requested")

func _on_menu_pressed():
	emit_signal("back_to_menu_requested")
