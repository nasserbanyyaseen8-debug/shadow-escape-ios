extends Control

var current: Control = null

func _ready() -> void:
	var theme := Theme.new()
	var font: Variant = load("res://assets/fonts/NotoSansArabic.ttf")
	if font != null:
		theme.default_font = font
	theme.default_font_size = 26
	self.theme = theme
	Game.screen_changed.connect(_show)
	_show()

func _show() -> void:
	if current != null:
		remove_child(current)
		current.queue_free()
		current = null
	match Game.screen:
		"main": current = MainMenu.new()
		"chapters": current = ChapterMenu.new()
		"levels": current = LevelMenu.new()
		"shop": current = ShopMenu.new()
		"settings": current = SettingsMenu.new()
		"howto": current = HowMenu.new()
		"credits": current = CreditsMenu.new()
		"daily": current = DailyMenu.new()
		"play": current = PlayScreen.new()
		"win": current = WinMenu.new()
		"fail": current = FailMenu.new()
		_: current = MainMenu.new()
	add_child(current)
