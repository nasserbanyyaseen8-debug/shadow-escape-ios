class_name FailMenu
extends Control

func _ready() -> void:
	add_child(UI.bg(Color(0.05, 0.015, 0.025, 1)))
	var box := UI.panel()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.offset_left = -620
	box.offset_right = 620
	box.offset_top = -340
	box.offset_bottom = 340
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	v.add_child(UI.label(Game.txt("انتهى الوقت!", "TIME UP!"), 66, Color(1, 0.38, 0.4)))
	v.add_child(UI.button(Game.txt("إعادة المحاولة", "Retry"), Callable(self, "_retry"), 800, 100))
	v.add_child(UI.button(Game.txt("الفصول", "Chapters"), Callable(Game, "go").bind("chapters"), 800, 88))
	v.add_child(UI.button(Game.txt("المتجر", "Shop"), Callable(Game, "go").bind("shop"), 800, 88))
	box.add_child(v)
	add_child(box)

func _retry() -> void:
	Game.start_level(Game.chapter, Game.level)
