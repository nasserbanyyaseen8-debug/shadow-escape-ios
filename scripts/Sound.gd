extends Node

var players: Dictionary = {}
var streams: Dictionary = {}

func _ready() -> void:
	var music := AudioStreamPlayer.new()
	music.name = "Music"
	add_child(music)
	players["music"] = music
	var sfx := AudioStreamPlayer.new()
	sfx.name = "Sfx"
	add_child(sfx)
	players["sfx"] = sfx
	_load_streams()
	apply_settings()
	play_music()

func _load_streams() -> void:
	for name in ["ambient", "click", "success", "fail", "gem", "hint"]:
		var stream: Variant = load("res://assets/audio/%s.wav" % name)
		if stream == null:
			continue
		if name == "ambient" and stream is AudioStreamWAV:
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		streams[name] = stream

func apply_settings() -> void:
	var setts: Dictionary = SaveData.data.get("settings", {})
	var music_on := bool(setts.get("music", true))
	var sfx_on := bool(setts.get("sfx", true))
	var music: AudioStreamPlayer = players.get("music")
	var sfx: AudioStreamPlayer = players.get("sfx")
	if music != null:
		music.volume_db = -12.0 if music_on else -80.0
		if not music_on:
			music.stop()
		elif not music.playing:
			play_music()
	if sfx != null:
		sfx.volume_db = -6.0 if sfx_on else -80.0

func play_music() -> void:
	var music: AudioStreamPlayer = players.get("music")
	if music == null or not bool(SaveData.data["settings"].get("music", true)):
		return
	if streams.has("ambient"):
		music.stream = streams["ambient"]
		music.play()

func play(name: String) -> void:
	if name == "ambient":
		play_music()
		return
	if not bool(SaveData.data["settings"].get("sfx", true)):
		return
	var p: AudioStreamPlayer = players.get("sfx")
	if p == null or not streams.has(name):
		return
	p.stream = streams[name]
	p.play()
