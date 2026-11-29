class_name HowToScreen
extends Control

func _ready() -> void:
	add_child(UI.bg(Color(0.02, 0.025, 0.06, 1)))
	add_child(UI.top_bar(Game.txt("كيفية اللعب", "How to play"), SaveData.gems()))
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 60
	scroll.offset_right = -60
	scroll.offset_top = 150
	scroll.offset_bottom = -40
	var l := UI.label(_text(), 34, Color(0.88, 0.9, 0.96), HORIZONTAL_ALIGNMENT_LEFT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scroll.add_child(l)
	add_child(scroll)

func _text() -> String:
	if Game.lang_arabic():
		return """
١) اضغط على الأشياء داخل الغرفة بالإصبع.
٢) المفاتيح: اضغط حتى تصبح كلها خضراء حسب التلميح.
٣) لوحة الأرقام: اضغط الأرقام ثم OK.
٤) المفتاح المخفي: اضغط على الشيء المذكور في التلميح ثم اضغط الباب.
٥) الصناديق: اضغط الصندوق لنقله بين الأطباق حتى يطابق الرقم.
٦) المرايا: دوّر المرايا حتى يصل الشعاع إلى المستشعر.
٧) الذاكرة: تذكّر ترتيب الأضواء ثم اضغطها بالترتيب.
٨) التلميح يكلف ٣٠ جوهرة، والجواهر تُكسب بعد كل مرحلة.
٩) الفصول تُفتح بعد إكمال ١٠ مراحل من الفصل السابق.
١٠) الشحن في هذا الإصدار تجريبي ولا يوجد دفع حقيقي.
"""
	return """
1) Tap objects inside the room.
2) Switches: toggle until all match the clue.
3) Keypad: enter the digits then press OK.
4) Hidden key: tap the item in the clue, then tap the door.
5) Crates: tap a crate to move it between numbered plates.
6) Mirrors: rotate until the beam reaches the sensor.
7) Memory: remember the light order, then tap in order.
8) A hint costs 30 gems; gems are earned after each level.
9) Chapters unlock after completing 10 levels of the previous chapter.
10) Top-up in this build is a demo with no real payment.
"""
