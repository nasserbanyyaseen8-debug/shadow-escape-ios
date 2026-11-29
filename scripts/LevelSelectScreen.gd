class_name LevelSelectScreen
extends Control

func _ready() -> void:
	add_child(UI.bg(Color(0.02, 0.025, 0.06, 1)))
	var bar := UI.top_bar("%s • 1-50" % LevelGen.chapter_name(Game.current_chapter, Game.lang_arabic()), SaveData.gems())
	add_child(bar)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 25
	scroll.offset_right = -25
	scroll.offset_top = 145
	scroll.offset_bottom = -25
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	for lv in range(1, 51):
		var unlocked := SaveData.is_level_unlocked(Game.current_chapter, lv)
		var stars := SaveData.stars_for(Game.current_chapter, lv)
		var text := "%d\n%s" % [lv, "⭐".repeat(stars) if stars > 0 else ("🔒" if not unlocked else "•")]
		var b := UI.button(text, Callable(Game, "start_level").bind(Game.current_chapter, lv), 190, 135)
		b.disabled = not unlocked
		grid.add_child(b)
	scroll.add_child(grid)
	add_child(scroll)
