class_name MainMenuScreen
extends Control

func _ready() -> void:
	add_child(UI.bg(Color(0.018, 0.026, 0.065, 1)))
	var glow := ColorRect.new()
	glow.color = Color(0.05, 0.22, 0.42, 0.22)
	glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	glow.position = Vector2(0, -400)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glow)
	var v := UI.vbox(340, 150)
	v.add_child(UI.label(Game.txt("ظل الهروب", "SHADOW ESCAPE"), 78, Color(0.55, 0.86, 1)))
	v.add_child(UI.label(Game.txt("300 غرفة .. 6 فصول .. ألغاز هروب وفيزياء", "300 rooms .. 6 chapters .. escape and physics puzzles"), 33, Color(0.72, 0.78, 0.9)))
	v.add_child(UI.label("💎 %d" % SaveData.gems(), 42, Color(1, 0.85, 0.3)))
	v.add_child(UI.button(Game.txt("اللعب", "PLAY"), Callable(Game, "goto").bind("chapters"), 620, 118))
	v.add_child(UI.button(Game.txt("التحدي اليومي", "DAILY CHALLENGE"), Callable(Game, "goto").bind("daily"), 620, 110))
	v.add_child(UI.button(Game.txt("المتجر والشحن", "SHOP / TOP-UP"), Callable(Game, "goto").bind("shop"), 620, 110))
	v.add_child(UI.button(Game.txt("الإعدادات", "SETTINGS"), Callable(Game, "goto").bind("settings"), 620, 110))
	v.add_child(UI.button(Game.txt("كيفية اللعب", "HOW TO PLAY"), Callable(Game, "goto").bind("howto"), 620, 110))
	v.add_child(UI.button(Game.txt("الشكر والتقدير", "CREDITS"), Callable(Game, "goto").bind("credits"), 620, 110))
	add_child(v)
