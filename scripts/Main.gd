extends Control

var current: Control = null

func _ready() -> void:
	var theme := Theme.new()
	var font: Variant = load("res://assets/fonts/NotoSansArabic.ttf")
	if font != null:
		theme.default_font = font
	theme.default_font_size = 30
	self.theme = theme
	Game.screen_changed.connect(_on_screen_changed)
	_show_screen()

func _on_screen_changed() -> void:
	_show_screen()

func _show_screen() -> void:
	if current != null:
		remove_child(current)
		current.queue_free()
		current = null
	match Game.screen:
		"main": current = MainMenuScreen.new()
		"chapters": current = ChapterSelectScreen.new()
		"levels": current = LevelSelectScreen.new()
		"shop": current = ShopScreen.new()
		"settings": current = SettingsScreen.new()
		"howto": current = HowToScreen.new()
		"credits": current = CreditsScreen.new()
		"game": current = GameScreen.new()
		"pause": current = PauseScreen.new()
		"win": current = WinScreen.new()
		"fail": current = FailScreen.new()
		"daily": current = DailyScreen.new()
		_: current = MainMenuScreen.new()
	add_child(current)
