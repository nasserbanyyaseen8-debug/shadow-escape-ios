extends Node

signal purchase_done(id: String, gems: int)

const PACKS: Array = [
	{"id": "pack_small", "ar": "حزمة صغيرة", "en": "Small pack", "gems": 60, "price": "$0.99"},
	{"id": "pack_medium", "ar": "حزمة متوسطة", "en": "Medium pack", "gems": 150, "price": "$1.99"},
	{"id": "pack_big", "ar": "حزمة كبيرة", "en": "Big pack", "gems": 420, "price": "$4.99"},
	{"id": "pack_ultra", "ar": "حزمة أسطورية", "en": "Ultra pack", "gems": 1000, "price": "$9.99"},
]

func catalog() -> Array:
	return PACKS.duplicate(true)

func purchase_pack(id: String) -> bool:
	for pack in PACKS:
		if str(pack["id"]) == id:
			var amount := int(pack["gems"])
			SaveData.add_gems(amount)
			var purchases: Array = SaveData.data["purchases"]
			if not purchases.has(id):
				purchases.append(id)
			SaveData.save_data()
			purchase_done.emit(id, amount)
			Sound.play("gem")
			return true
	return false

func restore_mock() -> void:
	Sound.play("click")
