class_name SettingsScreen
extends Control

var reset_armed: bool = false
var status_label: Label = null

func _ready() -> void:
	add_child(UI.bg(Color(0.02, 0.025, 0.06, 1)))
	add_child(UI.top_bar(Game.txt("الإعدادات", "Settings"), SaveData.gems()))
	var v := UI.vbox(220, 120)
	var setts: Dictionary = SaveData.data["settings"]
	v.add_child(UI.button(Game.txt("اللغة: العربية / English", "Language: Arabic / English"), Callable(self, "_toggle_language"), 620, 110))
	v.add_child(UI.button(_on_off("music", true), Callable(self, "_toggle_music"), 620, 110))
	v.add_child(UI.button(_on_off("sfx", true), Callable(self, "_toggle_sfx"), 620, 110))
	status_label = UI.label(Game.txt("اضغط مرتين لمسح التقدم", "Press twice to reset progress"), 30, Color(0.85, 0.7, 0.6))
	v.add_child(status_label)
	v.add_child(UI.button(Game.txt("مسح التقدم", "Reset progress"), Callable(self, "_reset"), 620, 110))
	add_child(v)

func _on_off(key: String, value: bool) -> String:
	var on := bool(SaveData.data["settings"].get(key, value))
	if Game.lang_arabic():
		return "%s: %s" % [("الموسيقى" if key == "music" else "المؤثرات"), ("مفعّل" if on else "متوقف")]
	return "%s: %s" % [("Music" if key == "music" else "SFX"), ("ON" if on else "OFF")]

func _toggle_language() -> void:
	Game.toggle_language()

func _toggle_music() -> void:
	SaveData.set_setting("music", not bool(SaveData.data["settings"]["music"]))
	Sound.apply_settings()
	_rebuild()

func _toggle_sfx() -> void:
	SaveData.set_setting("sfx", not bool(SaveData.data["settings"]["sfx"]))
	Sound.apply_settings()
	_rebuild()

func _reset() -> void:
	if not reset_armed:
		reset_armed = true
		status_label.text = Game.txt("اضغط مرة ثانية للتأكيد", "Press again to confirm")
		return
	SaveData.reset_all()
	Game.is_arabic = true
	Sound.apply_settings()
	Game.goto("main")

func _rebuild() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	reset_armed = false
	_ready()
