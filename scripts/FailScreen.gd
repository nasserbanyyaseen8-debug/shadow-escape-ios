class_name FailScreen
extends Control

func _ready() -> void:
	add_child(UI.bg(Color(0.05, 0.015, 0.025, 1)))
	var v := UI.vbox(320, 180)
	v.add_child(UI.label(Game.txt("انتهى الوقت!", "TIME UP!"), 72, Color(1, 0.35, 0.4)))
	v.add_child(UI.label(Game.txt("جرّب مرة ثانية، أو استخدم تلميحًا من المتجر", "Try again, or buy a hint in the shop"), 34, Color(0.85, 0.8, 0.8)))
	v.add_child(UI.button(Game.txt("إعادة المحاولة", "Retry"), Callable(self, "_retry"), 600, 118))
	v.add_child(UI.button(Game.txt("الفصول", "Chapters"), Callable(Game, "goto").bind("chapters"), 600, 110))
	v.add_child(UI.button(Game.txt("المتجر", "Shop"), Callable(Game, "goto").bind("shop"), 600, 110))
	add_child(v)

func _retry() -> void:
	Game.start_level(Game.current_chapter, Game.current_level)
