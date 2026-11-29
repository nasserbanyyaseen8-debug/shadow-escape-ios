extends Node

const SAVE_PATH := "user://shadow_escape_save.json"

var data: Dictionary = {}

func _ready() -> void:
	load_data()

func default_data() -> Dictionary:
	return {
		"gems": 150,
		"completed": {},
		"stars": {},
		"inventory": {"hint": 2, "skip": 0, "time": 1, "skin": 0},
		"purchases": [],
		"settings": {"arabic": true, "music": true, "sfx": true},
		"last_daily": "",
		"total_played": 0,
	}

func load_data() -> void:
	var defaults := default_data()
	data = defaults.duplicate(true)
	if FileAccess.file_exists(SAVE_PATH):
		var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			f.close()
			if parsed is Dictionary:
				for k in defaults.keys():
					if parsed.has(k):
						data[k] = parsed[k]
	var inv: Dictionary = data.get("inventory", {})
	for k in defaults["inventory"].keys():
		if not inv.has(k):
			inv[k] = defaults["inventory"][k]
	data["inventory"] = inv
	var setts: Dictionary = data.get("settings", {})
	for k in defaults["settings"].keys():
		if not setts.has(k):
			setts[k] = defaults["settings"][k]
	data["settings"] = setts
	if not data.has("completed") or not (data["completed"] is Dictionary):
		data["completed"] = {}
	if not data.has("stars") or not (data["stars"] is Dictionary):
		data["stars"] = {}
	if not data.has("purchases") or not (data["purchases"] is Array):
		data["purchases"] = []

func save_data() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data))
		f.close()

func level_key(ch: int, lv: int) -> String:
	return "%d_%d" % [ch, lv]

func has_completed(ch: int, lv: int) -> bool:
	return bool(data["completed"].get(level_key(ch, lv), false))

func is_chapter_unlocked(ch: int) -> bool:
	if ch <= 0:
		return true
	var done := 0
	for lv in range(1, 51):
		if has_completed(ch - 1, lv):
			done += 1
	return done >= 10

func is_level_unlocked(ch: int, lv: int) -> bool:
	if not is_chapter_unlocked(ch):
		return false
	if lv <= 1:
		return true
	return has_completed(ch, lv - 1)

func stars_for(ch: int, lv: int) -> int:
	return int(data["stars"].get(level_key(ch, lv), 0))

func complete_level(ch: int, lv: int, stars: int, reward: int) -> void:
	var k := level_key(ch, lv)
	var first := not bool(data["completed"].get(k, false))
	data["completed"][k] = true
	if int(data["stars"].get(k, 0)) < stars:
		data["stars"][k] = stars
	if first:
		add_gems(reward, false)
	data["total_played"] = int(data.get("total_played", 0)) + 1
	save_data()

func gems() -> int:
	return int(data.get("gems", 0))

func add_gems(amount: int, do_save: bool = true) -> void:
	data["gems"] = maxi(0, gems() + amount)
	if do_save:
		save_data()

func spend_gems(amount: int) -> bool:
	if gems() < amount:
		return false
	data["gems"] = gems() - amount
	save_data()
	return true

func inventory_count(id: String) -> int:
	return int(data["inventory"].get(id, 0))

func buy_item(id: String, cost: int) -> bool:
	if not spend_gems(cost):
		return false
	data["inventory"][id] = inventory_count(id) + 1
	save_data()
	return true

func consume_item(id: String) -> bool:
	if inventory_count(id) <= 0:
		return false
	data["inventory"][id] = inventory_count(id) - 1
	save_data()
	return true

func is_arabic() -> bool:
	return bool(data["settings"].get("arabic", true))

func set_setting(key: String, value: bool) -> void:
	data["settings"][key] = value
	save_data()

func reset_all() -> void:
	data = default_data()
	save_data()
