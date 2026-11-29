class_name DailyMenu
extends Control

func _ready() -> void:
	add_child(UI.bg(Color(0.015, 0.022, 0.055, 1)))
	add_child(UI.top(Game.txt("التحدي اليومي", "Daily Challenge")))
	var d := Time.get_date_dict_from_system()
	var seed := int(d["year"]) * 10000 + int(d["month"]) * 100 + int(d["day"])
	var ch := seed % 6
	var lv := int(seed / 6.0) % 50 + 1
	var box := UI.panel()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.offset_left = -560
	box.offset_right = 560
	box.offset_top = -330
	box.offset_bottom = 330
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 20)
	v.add_child(UI.label(Levels.name(ch, Game.arabic()) + " • %d" % lv, 48, Color(0.55, 0.88, 1)))
	v.add_child(UI.label(Game.txt("مكافأة مضاعفة ×2", "Double reward x2"), 34, Color(1, 0.85, 0.35)))
	v.add_child(UI.button(Game.txt("ابدأ", "START"), Callable(self, "_start").bind(ch, lv), 700, 100))
	v.add_child(UI.button(Game.txt("رجوع", "Back"), Callable(Game, "go").bind("main"), 700, 88))
	box.add_child(v)
	add_child(box)

func _start(ch: int, lv: int) -> void:
	Game.start_daily(ch, lv)
