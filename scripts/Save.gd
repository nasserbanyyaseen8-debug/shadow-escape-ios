extends Node

const PATH := "user://shadow_escape_fp_save.json"

var data: Dictionary = {}

func _ready() -> void:
	load_data()

func defaults() -> Dictionary:
	return {
		"gems": 200,
		"completed": {},
		"stars": {},
		"inventory": {"hint": 3, "skip": 1, "time": 2, "map": 1},
		"features": [],
		"settings": {"arabic": true, "music": true, "sfx": true, "sensitivity": 1.0},
		"last_daily": "",
	}

func load_data() -> void:
	var d := defaults()
	data = d.duplicate(true)
	if FileAccess.file_exists(PATH):
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			f.close()
			if parsed is Dictionary:
				for k in d.keys():
					if parsed.has(k):
						data[k] = parsed[k]
	for key in d["inventory"].keys():
		if not data["inventory"].has(key):
			data["inventory"][key] = d["inventory"][key]
	for key in d["settings"].keys():
		if not data["settings"].has(key):
			data["settings"][key] = d["settings"][key]
	if not (data["completed"] is Dictionary):
		data["completed"] = {}
	if not (data["stars"] is Dictionary):
		data["stars"] = {}
	if not (data["features"] is Array):
		data["features"] = []

func save_data() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data))
		f.close()

func key(ch: int, lv: int) -> String:
	return "%d_%d" % [ch, lv]

func gems() -> int:
	return int(data.get("gems", 0))

func add_gems(amount: int, save: bool = true) -> void:
	data["gems"] = maxi(0, gems() + amount)
	if save:
		save_data()

func spend(amount: int) -> bool:
	if gems() < amount:
		return false
	data["gems"] = gems() - amount
	save_data()
	return true

func done(ch: int, lv: int) -> bool:
	return bool(data["completed"].get(key(ch, lv), false))

func stars(ch: int, lv: int) -> int:
	return int(data["stars"].get(key(ch, lv), 0))

func chapter_open(ch: int) -> bool:
	if ch <= 0:
		return true
	var n := 0
	for lv in range(1, 51):
		if done(ch - 1, lv):
			n += 1
	return n >= 8

func level_open(ch: int, lv: int) -> bool:
	if not chapter_open(ch):
		return false
	return lv <= 1 or done(ch, lv - 1)

func complete(ch: int, lv: int, star_count: int, reward: int) -> void:
	var k := key(ch, lv)
	var first := not bool(data["completed"].get(k, false))
	data["completed"][k] = true
	if stars(ch, lv) < star_count:
		data["stars"][k] = star_count
	if first:
		add_gems(reward, false)
	save_data()

func item(id: String) -> int:
	return int(data["inventory"].get(id, 0))

func buy_item(id: String, cost: int) -> bool:
	if not spend(cost):
		return false
	data["inventory"][id] = item(id) + 1
	save_data()
	return true

func use_item(id: String) -> bool:
	if item(id) <= 0:
		return false
	data["inventory"][id] = item(id) - 1
	save_data()
	return true

func owns(feature: String) -> bool:
	return bool(data["features"].has(feature))

func grant(feature: String) -> void:
	if not owns(feature):
		data["features"].append(feature)
		data["inventory"]["hint"] = item("hint") + 10
	save_data()

func setting(name: String) -> bool:
	return bool(data["settings"].get(name, true))

func set_setting(name: String, value: bool) -> void:
	data["settings"][name] = value
	save_data()

func reset() -> void:
	data = defaults()
	save_data()
