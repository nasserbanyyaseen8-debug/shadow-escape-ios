class_name WinMenu
extends Control

func _ready() -> void:
	add_child(UI.bg(Color(0.01, 0.04, 0.05, 1)))
	var box := UI.panel()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.offset_left = -620
	box.offset_right = 620
	box.offset_top = -380
	box.offset_bottom = 380
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	v.add_child(UI.label(Game.txt("هربت!", "ESCAPED!"), 70, Color(0.35, 1, 0.55)))
	v.add_child(UI.label("⭐".repeat(Game.last_stars) + " ☆".repeat(3 - Game.last_stars), 54, Color(1, 0.85, 0.3)))
	v.add_child(UI.label("%s +%d 💎" % [Game.txt("المكافأة", "Reward"), Game.last_reward], 34, Color(1, 0.9, 0.4)))
	v.add_child(UI.button(Game.txt("التالي", "NEXT"), Callable(self, "_next"), 800, 96))
	v.add_child(UI.button(Game.txt("إعادة", "Replay"), Callable(self, "_replay"), 800, 84))
	v.add_child(UI.button(Game.txt("الفصول", "Chapters"), Callable(Game, "go").bind("chapters"), 800, 84))
	v.add_child(UI.button(Game.txt("المتجر", "Shop"), Callable(Game, "go").bind("shop"), 800, 84))
	box.add_child(v)
	add_child(box)
	Sound.play("door")

func _next() -> void:
	if Game.daily:
		Game.go("chapters")
	else:
		Game.next()

func _replay() -> void:
	Game.start_level(Game.chapter, Game.level)
