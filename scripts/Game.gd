extends Node

signal screen_changed
signal gems_changed

var screen := "main"
var chapter := 0
var level := 1
var lang_ar := true
var last_reward := 0
var last_stars := 0
var finished := false
var daily := false

func _ready() -> void:
	lang_ar = Save.setting("arabic")

func arabic() -> bool:
	return lang_ar

func txt(ar: String, en: String) -> String:
	return ar if lang_ar else en

func go(s: String) -> void:
	screen = s
	screen_changed.emit()

func open_chapter(ch: int) -> void:
	chapter = clampi(ch, 0, 5)
	go("levels")

func start_level(ch: int, lv: int) -> void:
	chapter = clampi(ch, 0, 5)
	level = clampi(lv, 1, 50)
	finished = false
	daily = false
	go("play")

func start_daily(ch: int, lv: int) -> void:
	chapter = clampi(ch, 0, 5)
	level = clampi(lv, 1, 50)
	finished = false
	daily = true
	go("play")

func finish(stars: int) -> void:
	if finished:
		return
	finished = true
	last_stars = clampi(stars, 1, 3)
	last_reward = Levels.reward(chapter, level) * (2 if daily else 1)
	Save.complete(chapter, level, last_stars, last_reward)
	gems_changed.emit()
	Sound.play("success")
	go("win")

func fail() -> void:
	Sound.play("fail")
	go("fail")

func next() -> void:
	if level < 50:
		start_level(chapter, level + 1)
	elif chapter < 5:
		start_level(chapter + 1, 1)
	else:
		go("chapters")

func toggle_lang() -> void:
	lang_ar = not lang_ar
	Save.set_setting("arabic", lang_ar)
	screen_changed.emit()
