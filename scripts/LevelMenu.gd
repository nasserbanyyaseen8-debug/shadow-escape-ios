class_name LevelMenu
extends Control

func _ready() -> void:
	add_child(UI.bg(Color(0.015, 0.022, 0.055, 1)))
	add_child(UI.top(Levels.name(Game.chapter, Game.arabic()), "chapters"))
	var grid := GridContainer.new()
	grid.set_anchors_preset(Control.PRESET_FULL_RECT)
	grid.offset_left = 70
	grid.offset_right = -70
	grid.offset_top = 120
	grid.offset_bottom = -60
	grid.columns = 10
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	for lv in range(1, 51):
		var open := Save.level_open(Game.chapter, lv)
		var s := Save.stars(Game.chapter, lv)
		var txt := "%d\n%s" % [lv, "⭐".repeat(s) if s > 0 else ("🔒" if not open else "•")]
		var b := UI.button(txt, Callable(Game, "start_level").bind(Game.chapter, lv), 220, 160)
		b.disabled = not open
		grid.add_child(b)
	add_child(grid)
