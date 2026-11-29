class_name CreditsMenu
extends Control

func _ready() -> void:
	add_child(UI.bg(Color(0.015, 0.022, 0.055, 1)))
	add_child(UI.top(Game.txt("الشكر والتقدير", "Credits")))
	var box := UI.panel()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.offset_left = -650
	box.offset_right = 650
	box.offset_top = -360
	box.offset_bottom = 360
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	v.add_child(UI.label(Game.txt("ظل الهروب - منظور أول", "Shadow Escape - First Person"), 60, Color(0.55, 0.88, 1)))
	v.add_child(UI.label(Game.txt("300 غرفة • 6 فصول • هروب وألغاز", "300 rooms • 6 chapters • escape puzzles"), 34))
	v.add_child(UI.label(Game.txt("التصميم والتطوير: ناصر بني ياسين", "Design & development: Nasser Bany Yaseen"), 32, Color(0.85, 0.88, 0.95)))
	v.add_child(UI.label(Game.txt("جميع الحقوق محفوظة لـ ناصر بني ياسين © 2026", "All rights reserved to Nasser Bany Yaseen © 2026"), 30, Color(1, 0.85, 0.35)))
	v.add_child(UI.label(Game.txt("المحرك: Godot 4.7.2 | الخط: Noto Sans Arabic", "Engine: Godot 4.7.2 | Font: Noto Sans Arabic"), 24, Color(0.65, 0.72, 0.85)))
	box.add_child(v)
	add_child(box)
