extends Node

signal screen_changed
signal gems_changed

var screen: String = "main"
var current_chapter: int = 0
var current_level: int = 1
var is_arabic: bool = true
var last_reward: int = 0
var last_stars: int = 0
var level_finished: bool = false
var daily: bool = false

func _ready() -> void:
	is_arabic = SaveData.is_arabic()

func txt(arabic: String, english: String) -> String:
	return arabic if is_arabic else english

func lang_arabic() -> bool:
	return is_arabic

func goto(target: String) -> void:
	screen = target
	screen_changed.emit()

func open_chapter(ch: int) -> void:
	current_chapter = clampi(ch, 0, 5)
	goto("levels")

func start_level(ch: int, lv: int) -> void:
	current_chapter = clampi(ch, 0, 5)
	current_level = clampi(lv, 1, 50)
	level_finished = false
	daily = false
	goto("game")

func start_daily(ch: int, lv: int) -> void:
	current_chapter = clampi(ch, 0, 5)
	current_level = clampi(lv, 1, 50)
	level_finished = false
	daily = true
	goto("game")

func finish_level(stars: int) -> void:
	if level_finished:
		return
	level_finished = true
	last_stars = clampi(stars, 1, 3)
	var base_reward := int(LevelGen.reward(current_chapter, current_level))
	last_reward = base_reward * (2 if daily else 1)
	SaveData.complete_level(current_chapter, current_level, last_stars, last_reward)
	gems_changed.emit()
	Sound.play("success")
	goto("win")

func fail_level() -> void:
	Sound.play("fail")
	goto("fail")

func next_level() -> void:
	if current_level < 50:
		start_level(current_chapter, current_level + 1)
	elif current_chapter < 5:
		start_level(current_chapter + 1, 1)
	else:
		goto("chapters")

func toggle_language() -> void:
	is_arabic = not is_arabic
	SaveData.set_setting("arabic", is_arabic)
	screen_changed.emit()
