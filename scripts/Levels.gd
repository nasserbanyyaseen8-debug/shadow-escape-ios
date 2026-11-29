class_name Levels
extends RefCounted

const CHAPTERS: Array = [
	{"ar": "الظلال", "en": "Shadows", "desc_ar": "مفاتيح وأقفال مخفية", "desc_en": "Hidden keys and locks", "rgb": [0.18, 0.36, 0.66]},
	{"ar": "المختبر", "en": "Lab", "desc_ar": "أضواء ومرايا وأكواد", "desc_en": "Lights, mirrors, codes", "rgb": [0.12, 0.62, 0.60]},
	{"ar": "المخزن", "en": "Warehouse", "desc_ar": "صناديق وأطباق", "desc_en": "Crates and plates", "rgb": [0.65, 0.43, 0.18]},
	{"ar": "المتحف", "en": "Museum", "desc_ar": "قطع أثرية وتسلسلات", "desc_en": "Artifacts and sequences", "rgb": [0.54, 0.26, 0.68]},
	{"ar": "القبو", "en": "Vault", "desc_ar": "أقفال مختلطة", "desc_en": "Mixed locks", "rgb": [0.16, 0.58, 0.34]},
	{"ar": "البرج", "en": "Tower", "desc_ar": "أصعب الغرف", "desc_en": "Hardest rooms", "rgb": [0.76, 0.22, 0.27]},
]
const TYPES: Array = ["switches", "keypad", "hidden", "crate", "laser", "memory"]
const SPOTS_AR: Array = ["اللوحة", "المزهرية", "الكتاب", "الساعة", "المصباح", "النبتة", "الدرج", "الصندوق الصغير"]
const SPOTS_EN: Array = ["painting", "vase", "book", "clock", "lamp", "plant", "drawer", "small box"]

static func color(ch: int) -> Color:
	var c: Array = CHAPTERS[clampi(ch, 0, 5)]["rgb"]
	return Color(float(c[0]), float(c[1]), float(c[2]))

static func name(ch: int, ar: bool) -> String:
	var c: Dictionary = CHAPTERS[clampi(ch, 0, 5)]
	return str(c["ar"] if ar else c["en"])

static func desc(ch: int, ar: bool) -> String:
	var c: Dictionary = CHAPTERS[clampi(ch, 0, 5)]
	return str(c["desc_ar"] if ar else c["desc_en"])

static func type_label(t: String, ar: bool) -> String:
	match t:
		"switches": return "مفاتيح" if ar else "Switches"
		"keypad": return "رقمي" if ar else "Keypad"
		"hidden": return "مفتاح مخفي" if ar else "Hidden key"
		"crate": return "صناديق" if ar else "Crates"
		"laser": return "مرايا" if ar else "Mirrors"
		"memory": return "ذاكرة" if ar else "Memory"
	return t

static func reward(ch: int, lv: int) -> int:
	return 16 + ch * 4 + int(lv / 2)

static func config(ch: int, lv: int) -> Dictionary:
	ch = clampi(ch, 0, 5)
	lv = clampi(lv, 1, 50)
	var rng := RandomNumberGenerator.new()
	rng.seed = ch * 99173 + lv * 7919 + 31
	var t := str(TYPES[(lv - 1) % 6])
	var d := {
		"chapter": ch, "level": lv, "type": t,
		"time": maxi(110, 260 - ch * 12 - int(lv * 1.7)),
		"reward": reward(ch, lv),
	}
	var code := ""
	var code_len := mini(3 + int(ch / 2) + int(lv / 30), 5)
	for i in range(code_len):
		code += str(rng.randi_range(0, 9))
	d["code"] = code
	d["code_len"] = code_len
	var sc := mini(3 + ch + int(lv / 15), 6)
	var ss: Array[int] = []
	for i in range(sc):
		ss.append(rng.randi_range(0, 1))
	d["switch_count"] = sc
	d["switch_solution"] = ss
	d["hidden_index"] = rng.randi_range(0, 7)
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
	var ms: Array[int] = []
	for i in range(mc):
		ms.append(rng.randi_range(0, 1))
	d["mirror_count"] = mc
	d["mirror_solution"] = ms
	var oc := mini(3 + ch + int(lv / 18), 6)
	var seq: Array[int] = []
	for i in range(oc):
		seq.append(rng.randi_range(0, oc - 1))
	d["orb_count"] = oc
	d["sequence"] = seq
	return d

static func clue(cfg: Dictionary, ar: bool) -> String:
	var t := str(cfg.get("type", ""))
	if t == "switches":
		var s := ""
		for v in cfg["switch_solution"]:
			s += str(int(v))
		return ("اقلب المفاتيح حسب الرمز: %s (1=mضاء)" % s) if ar else ("Set switches to %s (1=on)" % s)
	if t == "keypad":
		return ("الرمز: %s" % str(cfg["code"])) if ar else ("Code: %s" % str(cfg["code"]))
	if t == "hidden":
		var i := int(cfg["hidden_index"])
		var a: Array = SPOTS_AR if ar else SPOTS_EN
		return ("المفتاح مخفي في: %s" % a[i]) if ar else ("Key hidden in: %s" % a[i])
	if t == "crate":
		return "ادفع كل صندوق إلى الطبق الذي يحمل رقمه" if ar else "Push each crate onto its numbered plate"
	if t == "laser":
		return "دوّر المرايا حتى يصل الشعاع إلى الباب" if ar else "Rotate mirrors until the beam reaches the door"
	if t == "memory":
		return "تذكّر ترتيب الأضواء ثم اضغطها" if ar else "Remember the light order, then press them"
	return ""

static func title(ch: int, lv: int, ar: bool) -> String:
	var c := config(ch, lv)
	return "%s • %d • %s" % [name(ch, ar), lv, type_label(str(c["type"]), ar)]
