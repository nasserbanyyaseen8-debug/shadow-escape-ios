class_name MainMenu
extends Control

func _ready() -> void:
	add_child(UI.bg(Color(0.015, 0.022, 0.055, 1)))
	var root := HBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 70
	root.offset_right = -70
	root.offset_top = 70
	root.offset_bottom = -70
	root.add_theme_constant_override("separation", 60)
	var left := UI.panel(Color(0.03, 0.05, 0.12, 0.92))
	left.custom_minimum_size = Vector2(1020, 0)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 22)
	lv.add_child(UI.label(Game.txt("ظل الهروب", "SHADOW ESCAPE"), 76, Color(0.55, 0.88, 1)))
	lv.add_child(UI.label(Game.txt("منظور أول • 300 غرفة • هروب كامل", "First person • 300 rooms • full escape"), 34, Color(0.75, 0.82, 0.95)))
	lv.add_child(UI.label("💎 %d" % Save.gems(), 42, Color(1, 0.85, 0.3)))
	lv.add_child(UI.label(Game.txt("جميع الحقوق محفوظة لـ ناصر بني ياسين", "All rights reserved to Nasser Bany Yaseen"), 24, Color(0.55, 0.65, 0.8)))
	left.add_child(lv)
	root.add_child(left)
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(900, 0)
	right.add_theme_constant_override("separation", 16)
	right.add_child(UI.button(Game.txt("اللعب", "PLAY"), Callable(Game, "go").bind("chapters"), 700, 96))
	right.add_child(UI.button(Game.txt("التحدي اليومي", "DAILY"), Callable(Game, "go").bind("daily"), 700, 88))
	right.add_child(UI.button(Game.txt("المتجر والشحن", "SHOP / TOP-UP"), Callable(Game, "go").bind("shop"), 700, 88))
	right.add_child(UI.button(Game.txt("الإعدادات", "SETTINGS"), Callable(Game, "go").bind("settings"), 700, 88))
	right.add_child(UI.button(Game.txt("كيفية اللعب", "HOW TO PLAY"), Callable(Game, "go").bind("howto"), 700, 88))
	right.add_child(UI.button(Game.txt("الشكر والتقدير", "CREDITS"), Callable(Game, "go").bind("credits"), 700, 88))
	root.add_child(right)
	add_child(root)
