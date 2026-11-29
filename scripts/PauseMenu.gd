class_name PauseMenu
extends Control

signal resume_requested
signal restart_requested
signal chapters_requested
signal language_requested

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.0, 0.0, 0.78)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	var box := UI.panel()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.offset_left = -520.0
	box.offset_right = 520.0
	box.offset_top = -400.0
	box.offset_bottom = 400.0
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	v.add_child(UI.label(Game.txt("إيقاف مؤقت", "PAUSED"), 58, Color(0.55, 0.88, 1.0)))
	v.add_child(UI.button(Game.txt("متابعة", "Resume"), Callable(self, "_resume"), 800, 90))
	v.add_child(UI.button(Game.txt("إعادة الغرفة", "Restart room"), Callable(self, "_restart"), 800, 90))
	v.add_child(UI.button(Game.txt("اللغة عربي / English", "Language Arabic / English"), Callable(self, "_lang"), 800, 90))
	v.add_child(UI.button(Game.txt("الفصول", "Chapters"), Callable(self, "_chapters"), 800, 90))
	box.add_child(v)
	add_child(box)

func _resume() -> void:
	resume_requested.emit()

func _restart() -> void:
	restart_requested.emit()

func _chapters() -> void:
	chapters_requested.emit()

func _lang() -> void:
	language_requested.emit()
