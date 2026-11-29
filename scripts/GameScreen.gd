class_name GameScreen
extends Control

var room: EscapeRoom3D
var timer_label: Label
var status_label: Label
var hints_used: int = 0
var fail_handled: bool = false

func _ready() -> void:
	room = EscapeRoom3D.new()
	add_child(room)
	room.solved.connect(_on_solved)
	room.failed.connect(_on_failed)
	room.status_changed.connect(_on_status)
	room.setup(Game.current_chapter, Game.current_level)
	var top := UI.panel(Color(0.02, 0.03, 0.08, 0.86))
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 18
	top.offset_right = -18
	top.offset_top = 14
	top.offset_bottom = 120
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	var p := UI.button("Ⅱ", Callable(self, "_pause"), 115, 88)
	h.add_child(p)
	var title := UI.label(LevelGen.level_title(Game.current_chapter, Game.current_level, Game.lang_arabic()), 31)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(title)
	timer_label = UI.label("⏱ %d" % int(room.time_left), 36, Color(0.5, 0.9, 1))
	h.add_child(timer_label)
	h.add_child(UI.label("💎 %d" % SaveData.gems(), 34, Color(1, 0.85, 0.3)))
	top.add_child(h)
	add_child(top)
	var clue_label := UI.label(LevelGen.clue(room.cfg, Game.lang_arabic()), 28, Color(1, 0.86, 0.42))
	clue_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	clue_label.offset_left = 30
	clue_label.offset_right = -30
	clue_label.offset_top = 125
	clue_label.offset_bottom = 210
	clue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(clue_label)
	var bottom := UI.panel(Color(0.02, 0.03, 0.08, 0.86))
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 18
	bottom.offset_right = -18
	bottom.offset_top = -150
	bottom.offset_bottom = -18
	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 14)
	status_label = UI.label(Game.txt("اضغط على الأشياء لحل اللغز", "Tap objects to solve"), 26, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bh.add_child(status_label)
	bh.add_child(UI.button(Game.txt("تلميح 30", "Hint 30"), Callable(self, "_hint"), 175, 90))
	bh.add_child(UI.button(Game.txt("+وقت 50", "+Time 50"), Callable(self, "_extra_time"), 175, 90))
	bh.add_child(UI.button(Game.txt("إعادة", "Reset"), Callable(self, "_restart"), 150, 90))
	bottom.add_child(bh)
	add_child(bottom)

func _process(_delta: float) -> void:
	if timer_label != null and room != null:
		timer_label.text = "⏱ %d" % int(room.time_left)

func _on_status(text: String) -> void:
	if status_label != null:
		status_label.text = text

func _on_solved() -> void:
	var ratio := 0.0
	if room.time_limit > 0.0:
		ratio = room.time_left / room.time_limit
	var stars := 1
	if ratio > 0.65:
		stars = 3
	elif ratio > 0.30:
		stars = 2
	if hints_used > 0:
		stars = mini(stars, 2)
	if hints_used > 1:
		stars = 1
	Game.finish_level(stars)

func _on_failed() -> void:
	if fail_handled:
		return
	fail_handled = true
	Game.fail_level()

func _pause() -> void:
	room.paused = true
	var p := PauseScreen.new()
	p.on_resume = Callable(self, "_resume")
	p.on_restart = Callable(self, "_restart")
	p.on_settings = Callable(self, "_settings")
	p.on_menu = Callable(self, "_menu")
	add_child(p)

func _resume() -> void:
	room.paused = false

func _restart() -> void:
	Game.start_level(Game.current_chapter, Game.current_level)

func _settings() -> void:
	Game.goto("settings")

func _menu() -> void:
	Game.goto("main")

func _hint() -> void:
	if SaveData.inventory_count("hint") > 0:
		SaveData.consume_item("hint")
	elif SaveData.spend_gems(30):
		pass
	else:
		_on_status(Game.txt("الجواهر غير كافية!", "Not enough gems!"))
		return
	hints_used += 1
	Sound.play("hint")
	room.apply_hint()

func _extra_time() -> void:
	if SaveData.inventory_count("time") > 0:
		SaveData.consume_item("time")
	elif SaveData.spend_gems(50):
		pass
	else:
		_on_status(Game.txt("الجواهر غير كافية!", "Not enough gems!"))
		return
	room.add_time(30)
