class_name PlayScreen
extends Control

var world: GameWorld
var touch: TouchControls
var hud: Control
var time_label: Label
var message_label: Label
var status_label: Label
var focus_label: Label
var interact_button: Button
var hint_button: Button
var time_button: Button
var skip_button: Button
var pause_menu: PauseMenu = null
var keypad: Control = null
var keypad_display: Label
var keypad_buffer: String = ""
var paused: bool = false

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var cfg: Dictionary = Levels.config(Game.chapter, Game.level)
	world = GameWorld.new(cfg)
	world.name = "GameWorld"
	add_child(world)
	touch = TouchControls.new()
	touch.name = "TouchControls"
	add_child(touch)
	touch.set_player(world.player)
	touch.interact_requested.connect(_interact)
	_build_hud()
	world.message.connect(_on_message)
	world.timer_changed.connect(_on_timer)
	world.keypad_requested.connect(_open_keypad)
	world.door_ready.connect(_on_door_ready)
	world.key_changed.connect(_on_key)
	world.memory_playback.connect(_on_memory_busy)
	_on_message(Levels.clue(cfg, Game.arabic()))
	_on_timer(int(cfg.get("time", 180)))
	_on_key(false)

func _build_hud() -> void:
	hud = Control.new()
	hud.name = "HUD"
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)
	var bar := ColorRect.new()
	bar.color = Color(0.02, 0.03, 0.08, 0.82)
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_top = 0.0
	bar.offset_bottom = 100.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(bar)
	var title := UI.label(Levels.title(Game.chapter, Game.level, Game.arabic()), 30, Color(0.62, 0.86, 1.0), HORIZONTAL_ALIGNMENT_LEFT)
	title.set_anchors_preset(Control.PRESET_TOP_LEFT)
	title.offset_left = 26.0
	title.offset_right = 850.0
	title.offset_top = 12.0
	title.offset_bottom = 88.0
	hud.add_child(title)
	time_label = UI.label("⏱ 0", 34, Color(1.0, 0.88, 0.35))
	time_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	time_label.offset_left = 850.0
	time_label.offset_right = -850.0
	time_label.offset_top = 10.0
	time_label.offset_bottom = 90.0
	hud.add_child(time_label)
	var pause := UI.button(Game.txt("إيقاف", "Pause"), Callable(self, "_open_pause"), 150, 74)
	pause.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pause.offset_left = -185.0
	pause.offset_right = -24.0
	pause.offset_top = 10.0
	pause.offset_bottom = 90.0
	_block(pause)
	hud.add_child(pause)
	status_label = UI.label("🔒", 34, Color(1.0, 0.86, 0.35))
	status_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	status_label.offset_left = -430.0
	status_label.offset_right = -205.0
	status_label.offset_top = 100.0
	status_label.offset_bottom = 170.0
	hud.add_child(status_label)
	var utils := HBoxContainer.new()
	utils.set_anchors_preset(Control.PRESET_TOP_LEFT)
	utils.offset_left = 24.0
	utils.offset_right = 900.0
	utils.offset_top = 106.0
	utils.offset_bottom = 184.0
	utils.add_theme_constant_override("separation", 12)
	hud.add_child(utils)
	hint_button = UI.button(_util_text(Game.txt("تلميح", "Hint"), "hint"), Callable(self, "_hint"), 250, 72)
	time_button = UI.button(_util_text(Game.txt("+60 ث", "+60s"), "time"), Callable(self, "_extra_time"), 250, 72)
	skip_button = UI.button(_util_text(Game.txt("تخطي", "Skip"), "skip"), Callable(self, "_skip"), 250, 72)
	_block(hint_button)
	_block(time_button)
	_block(skip_button)
	utils.add_child(hint_button)
	utils.add_child(time_button)
	utils.add_child(skip_button)
	interact_button = UI.button(Game.txt("تفاعل", "INTERACT"), Callable(self, "_interact"), 280, 146)
	interact_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	interact_button.offset_left = -340.0
	interact_button.offset_right = -36.0
	interact_button.offset_top = -192.0
	interact_button.offset_bottom = -38.0
	_block(interact_button)
	hud.add_child(interact_button)
	message_label = UI.label("", 29, Color(0.92, 0.95, 1.0))
	message_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	message_label.offset_left = 430.0
	message_label.offset_right = -430.0
	message_label.offset_top = -156.0
	message_label.offset_bottom = -66.0
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud.add_child(message_label)
	focus_label = UI.label("", 24, Color(0.65, 0.88, 1.0))
	focus_label.set_anchors_preset(Control.PRESET_CENTER)
	focus_label.offset_left = -420.0
	focus_label.offset_right = 420.0
	focus_label.offset_top = 48.0
	focus_label.offset_bottom = 104.0
	hud.add_child(focus_label)
	var cross := UI.label("✛", 44, Color(1.0, 1.0, 1.0, 0.75))
	cross.set_anchors_preset(Control.PRESET_CENTER)
	cross.offset_left = -36.0
	cross.offset_right = 36.0
	cross.offset_top = -40.0
	cross.offset_bottom = 36.0
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(cross)
	_refresh_focus()

func _block(b: Control) -> void:
	if b != null:
		touch.block(b)

func _util_text(base: String, id: String) -> String:
	return "%s ×%d" % [base, Save.item(id)]

func _on_message(t: String) -> void:
	message_label.text = t

func _on_timer(sec: int) -> void:
	time_label.text = "⏱ %d" % sec
	time_label.add_theme_color_override("font_color", Color(1.0, 0.42, 0.40) if sec < 30 else Color(1.0, 0.88, 0.35))

func _on_key(has: bool) -> void:
	if has:
		status_label.text = "🔑"
	elif world != null and world.solved:
		status_label.text = "🔓"
	else:
		status_label.text = "🔒"

func _on_door_ready() -> void:
	status_label.text = "🔓"

func _on_memory_busy(busy: bool) -> void:
	interact_button.disabled = busy
	message_label.text = Game.txt("تذكّر الترتيب…", "Watch the order…") if busy else Game.txt("الآن اضغط بالترتيب", "Now press in order")

func _process(_delta: float) -> void:
	_refresh_focus()

func _refresh_focus() -> void:
	if world == null or world.player == null:
		return
	var f := world.player.focus_text()
	focus_label.text = ("◎ " + f) if f != "" else ""
	interact_button.text = Game.txt("تفاعل", "INTERACT") if f == "" else f

func _interact() -> void:
	if paused or keypad != null:
		return
	world.player.interact()

func _hint() -> void:
	if world == null or world.is_solved():
		return
	if Save.item("hint") > 0:
		Save.use_item("hint")
	elif Save.gems() >= 30:
		Save.spend(30)
	else:
		_on_message(Game.txt("تحتاج تلميحاً أو ٣٠ جوهرة", "Need a hint or 30 gems"))
		return
	hint_button.text = _util_text(Game.txt("تلميح", "Hint"), "hint")
	world.show_hint()

func _extra_time() -> void:
	if world == null or world.is_solved():
		return
	if Save.item("time") > 0:
		Save.use_item("time")
	elif Save.gems() >= 45:
		Save.spend(45)
	else:
		_on_message(Game.txt("تحتاج ٤٥ جوهرة", "Need 45 gems"))
		return
	time_button.text = _util_text(Game.txt("+60 ث", "+60s"), "time")
	world.add_time(60)

func _skip() -> void:
	if world == null or world.is_solved():
		return
	if Save.item("skip") > 0:
		Save.use_item("skip")
	elif Save.gems() >= 90:
		Save.spend(90)
	else:
		_on_message(Game.txt("تحتاج ٩٠ جوهرة", "Need 90 gems"))
		return
	skip_button.text = _util_text(Game.txt("تخطي", "Skip"), "skip")
	world.skip_level()

func _open_keypad() -> void:
	if paused or keypad != null or world == null:
		return
	touch.enabled = false
	keypad_buffer = ""
	keypad = Control.new()
	keypad.name = "Keypad"
	keypad.set_anchors_preset(Control.PRESET_FULL_RECT)
	keypad.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(keypad)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.72)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	keypad.add_child(shade)
	var panel := UI.panel()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -430.0
	panel.offset_right = 430.0
	panel.offset_top = -410.0
	panel.offset_bottom = 410.0
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	keypad_display = UI.label("____", 60, Color(0.55, 0.90, 1.0))
	v.add_child(keypad_display)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	for d in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "C", "0", "OK"]:
		var cb: Callable
		if d == "C":
			cb = Callable(self, "_keypad_clear")
		elif d == "OK":
			cb = Callable(self, "_keypad_ok")
		else:
			cb = Callable(self, "_digit").bind(d)
		grid.add_child(UI.button(d, cb, 240, 120))
	v.add_child(grid)
	v.add_child(UI.button(Game.txt("إغلاق", "Close"), Callable(self, "_close_keypad"), 480, 76))
	panel.add_child(v)
	keypad.add_child(panel)
	_update_keypad_display()

func _update_keypad_display() -> void:
	if keypad_display == null or world == null:
		return
	var n := int(world.cfg.get("code_len", 4))
	var shown := keypad_buffer
	while shown.length() < n:
		shown += "_"
	keypad_display.text = shown

func _digit(d: String) -> void:
	var n := int(world.cfg.get("code_len", 4))
	if keypad_buffer.length() < n:
		keypad_buffer += d
		Sound.play("keypad")
		_update_keypad_display()

func _keypad_clear() -> void:
	keypad_buffer = ""
	Sound.play("click")
	_update_keypad_display()

func _keypad_ok() -> void:
	if str(world.cfg.get("code", "")) == keypad_buffer:
		Sound.play("success")
		_close_keypad()
		world.keypad_solved()
	else:
		Sound.play("fail")
		keypad_buffer = ""
		keypad_display.text = Game.txt("رمز خاطئ", "Wrong code")
		await get_tree().create_timer(0.7).timeout
		_update_keypad_display()

func _close_keypad() -> void:
	if keypad != null:
		keypad.queue_free()
		keypad = null
	keypad_display = null
	touch.enabled = true

func _open_pause() -> void:
	if paused or keypad != null:
		return
	paused = true
	touch.enabled = false
	world.set_paused(true)
	pause_menu = PauseMenu.new()
	pause_menu.resume_requested.connect(_close_pause)
	pause_menu.restart_requested.connect(_restart)
	pause_menu.chapters_requested.connect(_chapters)
	pause_menu.language_requested.connect(_change_lang)
	add_child(pause_menu)

func _close_pause() -> void:
	if pause_menu != null:
		pause_menu.queue_free()
		pause_menu = null
	paused = false
	touch.enabled = true
	world.set_paused(false)

func _restart() -> void:
	Game.start_level(Game.chapter, Game.level)

func _chapters() -> void:
	Game.go("chapters")

func _change_lang() -> void:
	Game.toggle_lang()
