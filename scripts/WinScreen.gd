class_name WinScreen
extends Control

func _ready() -> void:
	add_child(UI.bg(Color(0.015, 0.04, 0.055, 1)))
	var v := UI.vbox(280, 180)
	v.add_child(UI.label(Game.txt("تم الهروب!", "ESCAPED!"), 76, Color(0.35, 1, 0.55)))
	v.add_child(UI.label("⭐".repeat(Game.last_stars) + " ☆".repeat(3 - Game.last_stars), 64, Color(1, 0.85, 0.3)))
	v.add_child(UI.label("%s +%d 💎" % [Game.txt("المكافأة", "Reward"), Game.last_reward], 40, Color(1, 0.9, 0.4)))
	v.add_child(UI.label("💎 %d" % SaveData.gems(), 36, Color(1, 0.85, 0.3)))
	v.add_child(UI.button(Game.txt("المرحلة التالية", "Next level"), Callable(self, "_next"), 600, 118))
	v.add_child(UI.button(Game.txt("إعادة اللعب", "Replay"), Callable(self, "_replay"), 600, 110))
	v.add_child(UI.button(Game.txt("الفصول", "Chapters"), Callable(Game, "goto").bind("chapters"), 600, 110))
	v.add_child(UI.button(Game.txt("المتجر", "Shop"), Callable(Game, "goto").bind("shop"), 600, 110))
	add_child(v)

func _next() -> void:
	if Game.daily:
		Game.goto("chapters")
	else:
		Game.next_level()

func _replay() -> void:
	Game.start_level(Game.current_chapter, Game.current_level)
