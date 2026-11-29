class_name ShopScreen
extends Control

const ITEMS: Array = [
	{"id": "hint", "ar": "تلميح إضافي", "en": "Extra hint", "cost": 30},
	{"id": "skip", "ar": "تخطي مرحلة", "en": "Skip level", "cost": 80},
	{"id": "time", "ar": "+30 ثانية", "en": "+30 seconds", "cost": 50},
	{"id": "skin", "ar": "لون باب فاخر", "en": "Fancy door skin", "cost": 200},
]

func _ready() -> void:
	add_child(UI.bg(Color(0.02, 0.025, 0.06, 1)))
	add_child(UI.top_bar(Game.txt("المتجر والشحن", "Shop / Top-up"), SaveData.gems()))
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 30
	scroll.offset_right = -30
	scroll.offset_top = 145
	scroll.offset_bottom = -25
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 24)
	v.add_child(UI.label(Game.txt("شحن جواهر (تجريبي - بدون دفع حقيقي)", "Gem top-up (demo - no real payment)"), 34, Color(1, 0.85, 0.35)))
	var packs := IAP.catalog()
	var pg := GridContainer.new()
	pg.columns = 2
	pg.add_theme_constant_override("h_separation", 20)
	pg.add_theme_constant_override("v_separation", 20)
	for pack in packs:
		var text := "%s\n%s → 💎 %d\n%s" % [
			str(pack["ar"] if Game.lang_arabic() else pack["en"]),
			str(pack["price"]),
			int(pack["gems"]),
			Game.txt("اضغط للشحن التجريبي", "Tap for demo top-up"),
		]
		var b := UI.button(text, Callable(self, "_buy_pack").bind(str(pack["id"])), 500, 180)
		pg.add_child(b)
	v.add_child(pg)
	v.add_child(UI.label(Game.txt("أشياء تُشترى بالجواهر", "Items bought with gems"), 34, Color(0.5, 0.85, 1)))
	var ig := GridContainer.new()
	ig.columns = 2
	ig.add_theme_constant_override("h_separation", 20)
	ig.add_theme_constant_override("v_separation", 20)
	for item in ITEMS:
		var count := SaveData.inventory_count(str(item["id"]))
		var text := "%s\n💎 %d  |  ×%d" % [
			str(item["ar"] if Game.lang_arabic() else item["en"]),
			int(item["cost"]),
			count,
		]
		var b := UI.button(text, Callable(self, "_buy_item").bind(str(item["id"]), int(item["cost"])), 500, 170)
		ig.add_child(b)
	v.add_child(ig)
	v.add_child(UI.button(Game.txt("استعادة المشتريات (تجريبي)", "Restore purchases (demo)"), Callable(IAP, "restore_mock"), 520, 100))
	scroll.add_child(v)
	add_child(scroll)

func _buy_pack(id: String) -> void:
	IAP.purchase_pack(id)
	_rebuild()

func _buy_item(id: String, cost: int) -> void:
	if SaveData.buy_item(id, cost):
		Sound.play("gem")
	_rebuild()

func _rebuild() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_ready()
