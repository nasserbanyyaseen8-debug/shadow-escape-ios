class_name ChapterMenu
extends Control

func _ready() -> void:
	add_child(UI.bg(Color(0.015, 0.022, 0.055, 1)))
	add_child(UI.top(Game.txt("الفصول الستة", "Six Chapters")))
	var grid := GridContainer.new()
	grid.set_anchors_preset(Control.PRESET_FULL_RECT)
	grid.offset_left = 90
	grid.offset_right = -90
	grid.offset_top = 120
	grid.offset_bottom = -70
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 34)
	grid.add_theme_constant_override("v_separation", 34)
	for ch in range(6):
		var open := Save.chapter_open(ch)
		var done := 0
		for lv in range(1, 51):
			if Save.done(ch, lv):
				done += 1
		var txt := "%s\n%s\n%d / 50" % [Levels.name(ch, Game.arabic()), Levels.desc(ch, Game.arabic()), done]
		if not open:
			txt = "🔒\n" + txt
		var b := UI.button(txt, Callable(Game, "open_chapter").bind(ch), 700, 350)
		b.disabled = not open
		var card := UI.panel()
		card.add_child(b)
		grid.add_child(card)
	add_child(grid)
