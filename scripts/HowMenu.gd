class_name HowMenu
extends Control

func _ready() -> void:
	add_child(UI.bg(Color(0.015, 0.022, 0.055, 1)))
	add_child(UI.top(Game.txt("كيفية اللعب", "How to play")))
	var p := UI.panel()
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	p.offset_left = 120
	p.offset_right = -120
	p.offset_top = 120
	p.offset_bottom = -60
	var scroll := ScrollContainer.new()
	var l := UI.label(_text(), 29, Color(0.9, 0.92, 0.97), HORIZONTAL_ALIGNMENT_LEFT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scroll.add_child(l)
	p.add_child(scroll)
	add_child(p)

func _text() -> String:
	if Game.arabic():
		return """
١) العصا اليسرى: تحرّك. اسحب يمين الشاشة: تنظر حولك.
٢) زر "تفاعل" أو الضغط على وسط الشاشة: يتفاعل مع الشيء الذي تنظر إليه.
٣) اجمع المفاتيح والأشياء، وافتح الباب للهروب من الغرفة.
٤) المفاتيح: اضغطها حتى تطابق الرمز في التلميح.
٥) لوحة الأرقام: اكتب الرمز واضغط OK.
٦) الصناديق: اضغط الصندوق لدفعه إلى الطبق المطلوب.
٧) المرايا: دوّرها حتى يصل الشعاع إلى الباب.
٨) الذاكرة: تذكّر ترتيب الأضواء ثم اضغطها بالترتيب.
٩) التلميح يكلف ٣٠ جوهرة، والجواهر تُكسب بعد كل غرفة.
١٠) الشحن هنا تجريبي ويضيف الجواهر مباشرة.
"""
	return """
1) Left stick: move. Drag the right side: look around.
2) Use INTERACT or tap the center to use what you look at.
3) Pick up keys/items and open the door to escape.
4) Switches: toggle until they match the clue.
5) Keypad: type the code and press OK.
6) Crates: interact to push them onto matching plates.
7) Mirrors: rotate until the beam reaches the door.
8) Memory: remember the light order, then press in order.
9) Hint costs 30 gems; gems are earned after each room.
10) Top-up here is demo and adds gems instantly.
"""
