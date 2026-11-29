class_name CreditsScreen
extends Control

func _ready() -> void:
	add_child(UI.bg(Color(0.02, 0.025, 0.06, 1)))
	add_child(UI.top_bar(Game.txt("الشكر والتقدير", "Credits"), SaveData.gems()))
	var v := UI.vbox(250, 150)
	v.add_child(UI.label(Game.txt("ظل الهروب", "Shadow Escape"), 64, Color(0.55, 0.86, 1)))
	v.add_child(UI.label(Game.txt("لعبة ألغاز هروب وفيزياء - 300 مرحلة", "Escape and physics puzzle game - 300 levels"), 36))
	v.add_child(UI.label(Game.txt("المحرك: Godot 4.7.2", "Engine: Godot 4.7.2"), 32, Color(0.75, 0.8, 0.9)))
	v.add_child(UI.label(Game.txt("الخط: Noto Sans Arabic", "Font: Noto Sans Arabic"), 32, Color(0.75, 0.8, 0.9)))
	v.add_child(UI.label(Game.txt("الصوت: مولّد محليًا", "Audio: generated locally"), 32, Color(0.75, 0.8, 0.9)))
	v.add_child(UI.label(Game.txt("شكرًا للعب!", "Thanks for playing!"), 36, Color(1, 0.85, 0.35)))
	add_child(v)
