extends Node

var music: AudioStreamPlayer
var sfx: AudioStreamPlayer
var streams: Dictionary = {}

func _ready() -> void:
	music = AudioStreamPlayer.new()
	music.name = "Music"
	add_child(music)
	sfx = AudioStreamPlayer.new()
	sfx.name = "Sfx"
	add_child(sfx)
	for n in ["ambient", "click", "success", "fail", "pickup", "door", "step", "keypad", "hint"]:
		var s: Variant = load("res://assets/audio/%s.wav" % n)
		if s != null:
			if n == "ambient" and s is AudioStreamWAV:
				s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			streams[n] = s
	apply()
	play_music()

func apply() -> void:
	if music == null or sfx == null:
		return
	music.volume_db = -16.0 if Save.setting("music") else -80.0
	sfx.volume_db = -8.0 if Save.setting("sfx") else -80.0
	if not Save.setting("music"):
		music.stop()
	elif not music.playing:
		play_music()

func play_music() -> void:
	if music == null or not Save.setting("music") or not streams.has("ambient"):
		return
	music.stream = streams["ambient"]
	music.play()

func play(name: String) -> void:
	if not Save.setting("sfx") or not streams.has(name):
		return
	sfx.stream = streams[name]
	sfx.pitch_scale = 1.0
	sfx.play()

func step() -> void:
	if not Save.setting("sfx") or not streams.has("step"):
		return
	sfx.stream = streams["step"]
	sfx.pitch_scale = randf_range(0.88, 1.12)
	sfx.play()
