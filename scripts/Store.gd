extends Node

signal purchased(id: String, amount: int)

const PACKS: Array = [
	{"id": "g1", "ar": "حزمة المبتدئ", "en": "Starter pack", "price": "$0.99", "gems": 80},
	{"id": "g2", "ar": "حزمة القوية", "en": "Power pack", "price": "$2.99", "gems": 260},
	{"id": "g3", "ar": "حزمة الأسطورة", "en": "Legend pack", "price": "$6.99", "gems": 700},
	{"id": "g4", "ar": "حزمة الخزانة", "en": "Vault pack", "price": "$12.99", "gems": 1500},
]
const FEATURES: Array = [
	{"id": "premium", "ar": "المميزات الكاملة", "en": "Full premium", "price": "$4.99", "desc_ar": "+10 تلميحات وخريطة دائمة", "desc_en": "+10 hints and permanent map"},
	{"id": "map", "ar": "خريطة الغرف", "en": "Room map", "price": "$1.99", "desc_ar": "تلميح تلقائي في كل غرفة", "desc_en": "Auto hint in every room"},
	{"id": "skins", "ar": "ثيمات الأبواب", "en": "Door skins", "price": "$2.99", "desc_ar": "ألوان وأشكال إضافية", "desc_en": "Extra colors and styles"},
]

func catalog() -> Array:
	return PACKS.duplicate(true)

func features() -> Array:
	return FEATURES.duplicate(true)

func buy_gems(id: String) -> bool:
	for p in PACKS:
		if str(p["id"]) == id:
			var amount := int(p["gems"])
			Save.add_gems(amount)
			purchased.emit(id, amount)
			Sound.play("pickup")
			return true
	return false

func buy_feature(id: String) -> bool:
	for f in FEATURES:
		if str(f["id"]) == id:
			Save.grant(id)
			purchased.emit(id, 0)
			Sound.play("pickup")
			return true
	return false

func restore() -> void:
	Sound.play("click")
