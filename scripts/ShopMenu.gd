class_name ShopMenu
extends Control

const ITEMS: Array = [
	{"id": "hint", "ar": "تلميح", "en": "Hint", "cost": 30},
	{"id": "skip", "ar": "تخطي غرفة", "en": "Skip room", "cost": 90},
	{"id": "time", "ar": "+60 ثانية", "en": "+60 seconds", "cost": 45},
	{"id": "map", "ar": "خريطة", "en": "Map", "cost": 60},
]

func _ready() -> void:
	add_child(UI.bg(Color(0.015, 0.022, 0.055, 1)))
	add_child(UI.top(Game.txt("المتجر والشحن", "Shop / Top-up")))
	var root := HBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 50
	root.offset_right = -50
	root.offset_top = 110
	root.offset_bottom = -40
	root.add_theme_constant_override("separation", 30)
	root.add_child(_column(true))
	root.add_child(_column(false))
	add_child(root)

func _column(gems: bool) -> Control:
	var p := UI.panel()
	p.custom_minimum_size = Vector2(1150, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	if gems:
		v.add_child(UI.label(Game.txt("شحن الجواهر", "Gem top-up"), 34, Color(1, 0.85, 0.35)))
		for pack in Store.catalog():
			var txt := "%s | %s → 💎 %d" % [str(pack["ar"] if Game.arabic() else pack["en"]), str(pack["price"]), int(pack["gems"])]
			v.add_child(UI.button(txt, Callable(self, "_gems").bind(str(pack["id"])), 1050, 82))
		v.add_child(UI.label(Game.txt("شراء مميزات", "Buy features"), 34, Color(0.5, 0.88, 1)))
		for f in Store.features():
			var owned := Save.owns(str(f["id"]))
			var txt := "%s | %s\n%s" % [str(f["ar"] if Game.arabic() else f["en"]), str(f["price"]), ("✔ " if owned else "") + str(f["desc_ar"] if Game.arabic() else f["desc_en"])]
			var b := UI.button(txt, Callable(self, "_feature").bind(str(f["id"])), 1050, 100)
			b.disabled = owned
			v.add_child(b)
	else:
		v.add_child(UI.label(Game.txt("أشياء تُشترى بالجواهر", "Items for gems"), 34, Color(0.5, 0.88, 1)))
		for item in ITEMS:
			var txt := "%s | 💎 %d | ×%d" % [str(item["ar"] if Game.arabic() else item["en"]), int(item["cost"]), Save.item(str(item["id"]))]
			v.add_child(UI.button(txt, Callable(self, "_item").bind(str(item["id"]), int(item["cost"])), 1050, 82))
		v.add_child(UI.button(Game.txt("استعادة المشتريات", "Restore purchases"), Callable(Store, "restore"), 1050, 82))
		v.add_child(UI.label(Game.txt("الدفع التجريبي يضيف الجواهر فورًا", "Demo payment adds gems instantly"), 22, Color(0.7, 0.75, 0.85)))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1150, 0)
	scroll.add_child(v)
	p.add_child(scroll)
	return p

func _gems(id: String) -> void:
	Store.buy_gems(id)
	_rebuild()

func _feature(id: String) -> void:
	Store.buy_feature(id)
	_rebuild()

func _item(id: String, cost: int) -> void:
	if Save.buy_item(id, cost):
		Sound.play("pickup")
	_rebuild()

func _rebuild() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_ready()
