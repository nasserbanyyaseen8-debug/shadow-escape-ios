class_name DailyScreen
extends Control

func _ready() -> void:
	add_child(UI.bg(Color(0.02, 0.025, 0.06, 1)))
	add_child(UI.top_bar(Game.txt("التحدي اليومي", "Daily Challenge"), SaveData.gems()))
	var d := Time.get_date_dict_from_system()
	var seed := int(d["year"]) * 10000 + int(d["month"]) * 100 + int(d["day"])
	var ch := seed % 6
	var lv := int(seed / 6) % 50 + 1
	var key := str(d["year"]) + "-" + str(d["month"]) + "-" + str(d["day"])
	var v := UI.vbox(280, 180)
	v.add_child(UI.label(Game.txt("تحدي اليوم", "Today's challenge"), 62, Color(0.55, 0.86, 1)))
	v.add_child(UI.label("%s • %d" % [LevelGen.chapter_name(ch, Game.lang_arabic()), lv], 40))
	v.add_child(UI.label(Game.txt("المكافأة مضاعفة ×2", "Double reward x2"), 34, Color(1, 0.85, 0.35)))
	v.add_child(UI.button(Game.txt("ابدأ التحدي", "Start challenge"), Callable(self, "_start").bind(ch, lv), 600, 118))
	v.add_child(UI.button(Game.txt("رجوع", "Back"), Callable(Game, "goto").bind("main"), 600, 105))
	add_child(v)
	if str(SaveData.data.get("last_daily", "")) != key:
		SaveData.data["last_daily"] = key
		SaveData.save_data()

func _start(ch: int, lv: int) -> void:
	Game.start_daily(ch, lv)
