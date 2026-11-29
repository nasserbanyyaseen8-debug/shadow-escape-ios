class_name LevelGen
extends RefCounted

const CHAPTERS: Array = [
	{"ar": "الظلال", "en": "Shadows", "desc_ar": "غرف مظلمة ومفاتيح مخفية", "desc_en": "Dark rooms and hidden keys", "rgb": [0.18, 0.34, 0.62]},
	{"ar": "المختبر", "en": "Laboratory", "desc_ar": "أضواء ومرايا وأكواد", "desc_en": "Lights, mirrors and codes", "rgb": [0.16, 0.62, 0.58]},
	{"ar": "المخزن", "en": "Warehouse", "desc_ar": "صناديق وأطباق ضغط", "desc_en": "Crates and pressure plates", "rgb": [0.62, 0.42, 0.18]},
	{"ar": "المتحف", "en": "Museum", "desc_ar": "قطع أثرية وتسلسلات", "desc_en": "Artifacts and sequences", "rgb": [0.52, 0.24, 0.66]},
	{"ar": "القبو", "en": "Vault", "desc_ar": "أقفال ومزيج من الألغاز", "desc_en": "Locks and mixed puzzles", "rgb": [0.18, 0.56, 0.34]},
	{"ar": "البرج", "en": "Tower", "desc_ar": "أصعب 50 غرفة في اللعبة", "desc_en": "The hardest 50 rooms", "rgb": [0.74, 0.22, 0.26]},
]
const MECHANICS: Array = ["switches", "keypad", "hidden", "crate", "laser", "memory"]
const HIDDEN_AR: Array = ["اللوحة", "المزهرية", "الكتاب", "الساعة", "المصباح", "النبتة", "الدرج", "الجمجمة"]
const HIDDEN_EN: Array = ["painting", "vase", "book", "clock", "lamp", "plant", "drawer", "skull"]

static func chapter_name(ch: int, arabic: bool) -> String:
	var c: Dictionary = CHAPTERS[clampi(ch, 0, 5)]
	return str(c["ar"] if arabic else c["en"])

static func chapter_desc(ch: int, arabic: bool) -> String:
	var c: Dictionary = CHAPTERS[clampi(ch, 0, 5)]
	return str(c["desc_ar"] if arabic else c["desc_en"])

static func chapter_color(ch: int) -> Color:
	var c: Dictionary = CHAPTERS[clampi(ch, 0, 5)]
	var rgb: Array = c["rgb"]
	return Color(float(rgb[0]), float(rgb[1]), float(rgb[2]))

static func mechanic_label(mech: String, arabic: bool) -> String:
	match mech:
		"switches": return "المفاتيح" if arabic else "Switches"
		"keypad": return "لوحة الأرقام" if arabic else "Keypad"
		"hidden": return "المفتاح المخفي" if arabic else "Hidden key"
		"crate": return "الصناديق" if arabic else "Crates"
		"laser": return "المرايا والليزر" if arabic else "Mirrors"
		"memory": return "الذاكرة" if arabic else "Memory"
	return mech

static func reward(ch: int, lv: int) -> int:
	return 12 + ch * 3 + int(lv / 2)

static func config(ch: int, lv: int) -> Dictionary:
	ch = clampi(ch, 0, 5)
	lv = clampi(lv, 1, 50)
	var rng := RandomNumberGenerator.new()
	rng.seed = ch * 100003 + lv * 7919 + 17
	var mech := str(MECHANICS[(lv - 1) % MECHANICS.size()])
	var d := {
		"chapter": ch,
		"level": lv,
		"mechanic": mech,
		"time": maxi(90, 220 - ch * 10 - int(lv * 1.6)),
		"reward": reward(ch, lv),
	}
	var code_len := mini(3 + int(ch / 2) + int(lv / 25), 5)
	var code := ""
	for i in range(code_len):
		code += str(rng.randi_range(0, 9))
	d["code"] = code
	d["code_len"] = code_len
	var sc := mini(3 + ch + int(lv / 12), 6)
	var sol: Array[int] = []
	for i in range(sc):
		sol.append(rng.randi_range(0, 1))
	d["switch_count"] = sc
	d["switch_solution"] = sol
	var hi := rng.randi_range(0, HIDDEN_AR.size() - 1)
	d["hidden_index"] = hi
	var cc := mini(3 + int(ch / 2), 5)
	var target: Array[int] = []
	for i in range(cc):
		target.append(i)
	for i in range(cc):
		var j := rng.randi_range(0, cc - 1)
		var tmp: int = target[i]
		target[i] = target[j]
		target[j] = tmp
	d["crate_count"] = cc
	d["crate_target"] = target
	var mc := mini(3 + ch % 3, 5)
	var msol: Array[int] = []
	for i in range(mc):
		msol.append(rng.randi_range(0, 1))
	d["mirror_count"] = mc
	d["mirror_solution"] = msol
	var oc := mini(3 + ch + int(lv / 15), 6)
	var seq: Array[int] = []
	for i in range(oc):
		seq.append(rng.randi_range(0, oc - 1))
	d["orb_count"] = oc
	d["sequence"] = seq
	return d

static func clue(cfg: Dictionary, arabic: bool) -> String:
	var mech := str(cfg.get("mechanic", ""))
	if mech == "switches":
		var s := ""
		for v in cfg["switch_solution"]:
			s += str(int(v))
		return ("التلميح: (%s) 1 = مضاء، 0 = مطفأ" % s) if arabic else ("Clue: (%s) 1 = on, 0 = off" % s)
	if mech == "keypad":
		return ("التلميح: الرمز %s" % str(cfg["code"])) if arabic else ("Clue: code %s" % str(cfg["code"]))
	if mech == "hidden":
		var idx := int(cfg["hidden_index"])
		var names: Array = HIDDEN_AR if arabic else HIDDEN_EN
		return ("التلميح: المفتاح داخل %s" % names[idx]) if arabic else ("Hint: key is inside the %s" % names[idx])
	if mech == "crate":
		return "التلميح: ضع كل صندوق على الطبق المطابق للرقم" if arabic else "Hint: put each crate on the matching numbered plate"
	if mech == "laser":
		return "التلميح: دوّر المرايا حتى يصل الشعاع إلى المستشعر" if arabic else "Hint: rotate mirrors until the beam reaches the sensor"
	if mech == "memory":
		return "التلميح: تذكّر ترتيب الأضواء قبل أن تختفي" if arabic else "Hint: remember the light order before it fades"
	return ""

static func level_title(ch: int, lv: int, arabic: bool) -> String:
	var cfg := config(ch, lv)
	return "%s • %d • %s" % [chapter_name(ch, arabic), lv, mechanic_label(str(cfg["mechanic"]), arabic)]
