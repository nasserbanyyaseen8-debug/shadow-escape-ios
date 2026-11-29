class_name PauseScreen
extends Control

var on_resume: Callable = Callable()
var on_restart: Callable = Callable()
var on_settings: Callable = Callable()
var on_menu: Callable = Callable()

func _ready() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.78)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var v := UI.vbox(520, 520)
	v.add_child(UI.label(Game.txt("إيقاف مؤقت", "PAUSED"), 66, Color(0.55, 0.86, 1)))
	v.add_child(UI.button(Game.txt("متابعة", "Resume"), Callable(self, "_resume"), 560, 115))
	v.add_child(UI.button(Game.txt("إعادة المرحلة", "Restart level"), Callable(self, "_restart"), 560, 115))
	v.add_child(UI.button(Game.txt("الإعدادات", "Settings"), Callable(self, "_settings"), 560, 115))
	v.add_child(UI.button(Game.txt("القائمة الرئيسية", "Main menu"), Callable(self, "_menu"), 560, 115))
	add_child(v)

func _resume() -> void:
	if on_resume.is_valid():
		on_resume.call()

func _restart() -> void:
	if on_restart.is_valid():
		on_restart.call()

func _settings() -> void:
	if on_settings.is_valid():
		on_settings.call()
	else:
		Game.goto("settings")

func _menu() -> void:
	if on_menu.is_valid():
		on_menu.call()
	else:
		Game.goto("main")
