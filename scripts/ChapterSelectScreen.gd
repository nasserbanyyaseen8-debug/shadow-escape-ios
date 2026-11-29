class_name ChapterSelectScreen
extends Control

func _ready() -> void:
	add_child(UI.bg(Color(0.02, 0.025, 0.06, 1)))
	add_child(UI.top_bar(Game.txt("الفصول الستة", "Six Chapters"), SaveData.gems()))
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 35
	scroll.offset_right = -35
	scroll.offset_top = 145
	scroll.offset_bottom = -35
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 28)
	for ch in range(6):
		var unlocked := SaveData.is_chapter_unlocked(ch)
		var done := 0
		for lv in range(1, 51):
			if SaveData.has_completed(ch, lv):
				done += 1
		var title := "%s\n%s\n%d / 50" % [
			LevelGen.chapter_name(ch, Game.lang_arabic()),
			LevelGen.chapter_desc(ch, Game.lang_arabic()),
			done,
		]
		if not unlocked:
			title = "🔒\n" + title
		var b := UI.button(title, Callable(Game, "open_chapter").bind(ch), 500, 240)
		b.disabled = not unlocked
		var card := UI.panel()
		card.add_child(b)
		grid.add_child(card)
	scroll.add_child(grid)
	add_child(scroll)
