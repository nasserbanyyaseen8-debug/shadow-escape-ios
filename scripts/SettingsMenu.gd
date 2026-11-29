class_name SettingsMenu
extends Control

var armed := false
var note: Label

func _ready() -> void:
	add_child(UI.bg(Color(0.015, 0.022, 0.055, 1)))
	add_child(UI.top(Game.txt("الإعدادات", "Settings")))
	var box := UI.panel()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.offset_left = -520
	box.offset_right = 520
	box.offset_top = -380
	box.offset_bottom = 380
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	v.add_child(UI.button(Game.txt("اللغة: عربي / English", "Language: Arabic / English"), Callable(self, "_lang"), 900, 86))
	v.add_child(UI.button(_on("music", Game.txt("الموسيقى", "Music")), Callable(self, "_music"), 900, 86))
	v.add_child(UI.button(_on("sfx", Game.txt("المؤثرات", "SFX")), Callable(self, "_sfx"), 900, 86))
	note = UI.label(Game.txt("اضغط مرتين لمسح التقدم", "Press twice to reset"), 26, Color(0.9, 0.7, 0.6))
	v.add_child(note)
	v.add_child(UI.button(Game.txt("مسح التقدم", "Reset progress"), Callable(self, "_reset"), 900, 86))
	box.add_child(v)
	add_child(box)

func _on(k: String, title: String) -> String:
	return "%s: %s" % [title, ("ON" if Save.setting(k) else "OFF")]

func _lang() -> void:
	Game.toggle_lang()

func _music() -> void:
	Save.set_setting("music", not Save.setting("music"))
	Sound.apply()
	_rebuild()

func _sfx() -> void:
	Save.set_setting("sfx", not Save.setting("sfx"))
	Sound.apply()
	_rebuild()

func _reset() -> void:
	if not armed:
		armed = true
		note.text = Game.txt("اضغط مرة ثانية للتأكيد", "Press again to confirm")
		return
	Save.reset()
	Game.lang_ar = true
	Sound.apply()
	Game.go("main")

func _rebuild() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	armed = false
	_ready()
