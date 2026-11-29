class_name EscapeRoom3D
extends Node3D

signal solved
signal failed
signal status_changed(text: String)

const KEYPAD_LABELS: Array = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "C", "0", "OK"]

var cfg: Dictionary = {}
var chapter: int = 0
var level: int = 0
var time_limit: float = 180.0
var time_left: float = 180.0
var elapsed: float = 0.0
var paused: bool = false
var finished: bool = false
var failed_once: bool = false
var camera: Camera3D = null
var door_mesh: MeshInstance3D = null
var key_mesh: MeshInstance3D = null
var beam_mesh: MeshInstance3D = null

var switches: Array[bool] = []
var switch_meshes: Array[MeshInstance3D] = []
var code_entered: String = ""
var key_taken: bool = false
var hidden_meshes: Array[MeshInstance3D] = []
var crate_slots: Array[int] = []
var crate_meshes: Array[MeshInstance3D] = []
var plate_meshes: Array[MeshInstance3D] = []
var mirror_states: Array[int] = []
var mirror_meshes: Array[MeshInstance3D] = []
var orb_meshes: Array[MeshInstance3D] = []
var orb_labels: Array[Label3D] = []
var memory_progress: int = 0
var memory_hidden: bool = false
var reveal_left: float = 0.0
var click_areas: Array[Area3D] = []

func setup(ch: int, lv: int) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	cfg = LevelGen.config(ch, lv)
	chapter = int(cfg["chapter"])
	level = int(cfg["level"])
	time_limit = float(cfg["time"])
	time_left = time_limit
	elapsed = 0.0
	paused = false
	finished = false
	failed_once = false
	key_taken = false
	code_entered = ""
	memory_progress = 0
	memory_hidden = false
	reveal_left = 0.0
	switches.clear()
	switch_meshes.clear()
	hidden_meshes.clear()
	crate_slots.clear()
	crate_meshes.clear()
	plate_meshes.clear()
	mirror_states.clear()
	mirror_meshes.clear()
	orb_meshes.clear()
	orb_labels.clear()
	click_areas.clear()
	door_mesh = null
	key_mesh = null
	beam_mesh = null
	build_room()
	build_puzzle()
	status_changed.emit(LevelGen.clue(cfg, Game.lang_arabic()))

func _process(delta: float) -> void:
	if memory_hidden == false and reveal_left > 0.0:
		reveal_left -= delta
		if reveal_left <= 0.0:
			hide_memory()
	if finished or paused:
		return
	elapsed += delta
	time_left = maxf(0.0, time_limit - elapsed)
	if time_left <= 0.0 and not failed_once:
		failed_once = true
		failed.emit()

func mat(color: Color, glow: Color = Color(0, 0, 0, 1), energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = 0.12
	m.roughness = 0.48
	if energy > 0.0:
		m.emission_enabled = true
		m.emission = glow
		m.emission_energy_multiplier = energy
	return m

func make_box(name: String, size: Vector3, pos: Vector3, material: Material, solid: bool = false) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.name = name
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	add_child(node)
	if solid:
		var body := StaticBody3D.new()
		body.name = name + "_body"
		body.position = pos
		var shape := BoxShape3D.new()
		shape.size = size
		var cs := CollisionShape3D.new()
		cs.shape = shape
		body.add_child(cs)
		add_child(body)
	return node

func make_cyl(name: String, radius: float, height: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	var node := MeshInstance3D.new()
	node.name = name
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	add_child(node)
	return node

func add_click(target: MeshInstance3D, size: Vector3, kind: String, idx: int, label: String) -> Area3D:
	var area := Area3D.new()
	area.name = target.name + "_click"
	area.position = target.position
	area.rotation = target.rotation
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	area.add_child(cs)
	area.set_meta("kind", kind)
	area.set_meta("index", idx)
	area.set_meta("label", label)
	add_child(area)
	click_areas.append(area)
	return area

func add_label3d(text: String, pos: Vector3, font_size: int = 42) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.position = pos
	l.font_size = font_size
	l.pixel_size = 0.008
	l.modulate = Color.WHITE
	add_child(l)
	return l

func build_room() -> void:
	var accent := LevelGen.chapter_color(chapter)
	camera = Camera3D.new()
	camera.name = "RoomCamera"
	add_child(camera)
	camera.position = Vector3(0, 3.2, 7.8)
	camera.look_at(Vector3(0, 1.5, -1.5))
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.02, 0.03, 0.06)
	e.ambient_light_color = Color(0.45, 0.5, 0.65)
	e.ambient_light_energy = 1.1
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 24, 0)
	sun.light_energy = 1.5
	add_child(sun)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 3.4, -4.2)
	lamp.light_color = accent
	lamp.light_energy = 9.0
	add_child(lamp)
	var base := mat(Color(0.055, 0.065, 0.10))
	var wall := mat(Color(0.10, 0.13, 0.22))
	make_box("floor", Vector3(12, 0.3, 12), Vector3(0, -0.15, 0), base, true)
	make_box("ceiling", Vector3(12, 0.2, 12), Vector3(0, 4.6, 0), base)
	make_box("wall_back", Vector3(12, 4.5, 0.3), Vector3(0, 2.2, -6), wall, true)
	make_box("wall_left", Vector3(0.3, 4.5, 12), Vector3(-6, 2.2, 0), wall, true)
	make_box("wall_right", Vector3(0.3, 4.5, 12), Vector3(6, 2.2, 0), wall, true)
	make_box("door_frame", Vector3(2.5, 3.5, 0.3), Vector3(0, 1.75, -5.72), mat(accent * 0.55, accent, 0.45))
	door_mesh = make_box("door", Vector3(1.9, 3.0, 0.14), Vector3(0, 1.5, -5.5), mat(Color(0.24, 0.04, 0.07), Color(1, 0.12, 0.18), 0.7))
	add_click(door_mesh, Vector3(2.3, 3.2, 0.6), "door", -1, Game.txt("الباب", "Door"))
	make_box("table", Vector3(4.8, 1.0, 1.6), Vector3(0, 0.5, -3.1), mat(Color(0.13, 0.09, 0.07)), true)
	make_box("rug", Vector3(6, 0.04, 3.4), Vector3(0, 0.02, -1.8), mat(accent * 0.35, accent, 0.12))
	make_box("shelf", Vector3(5, 0.16, 0.8), Vector3(0, 3.0, -5.55), mat(Color(0.09, 0.10, 0.16)))
	for i in range(4):
		var p := Vector3(-4.2 + i * 2.8, 1.5, -5.6)
		make_cyl("decor_%d" % i, 0.12, 3.0, p, mat(accent * 0.7, accent, 0.25))

func build_puzzle() -> void:
	var mech := str(cfg.get("mechanic", ""))
	if mech == "switches":
		build_switches()
	elif mech == "keypad":
		build_keypad()
	elif mech == "hidden":
		build_hidden()
	elif mech == "crate":
		build_crates()
	elif mech == "laser":
		build_laser()
	elif mech == "memory":
		build_memory()

func build_switches() -> void:
	var count := int(cfg["switch_count"])
	var sol: Array = cfg["switch_solution"]
	for i in range(count):
		var target := int(sol[i]) == 1
		switches.append(not target)
		var x := -2.4 + float(i) * (4.8 / float(maxi(1, count - 1)))
		var m := make_box("switch_%d" % i, Vector3(0.55, 0.75, 0.22), Vector3(x, 2.45, -5.32), mat(Color(0.4, 0.05, 0.08)))
		switch_meshes.append(m)
		add_click(m, Vector3(0.85, 1.05, 0.45), "switch", i, Game.txt("مفتاح %d" % (i + 1), "Switch %d" % (i + 1)))
		update_switch(i)

func build_keypad() -> void:
	for i in range(KEYPAD_LABELS.size()):
		var col := i % 3
		var row := int(i / 3)
		var x := -1.7 + float(col) * 1.7
		var y := 3.35 - float(row) * 0.78
		var m := make_box("key_%d" % i, Vector3(1.35, 0.62, 0.22), Vector3(x, y, -5.3), mat(Color(0.08, 0.16, 0.26), Color(0.1, 0.4, 0.8), 0.2))
		add_click(m, Vector3(1.5, 0.8, 0.45), "key", i, KEYPAD_LABELS[i])
		add_label3d(KEYPAD_LABELS[i], Vector3(x, y, -5.1), 38)

func build_hidden() -> void:
	var positions: Array = [
		Vector3(-2.0, 2.5, -5.25), Vector3(-1.2, 1.25, -3.0), Vector3(-0.4, 1.25, -3.0),
		Vector3(0.4, 1.3, -3.0), Vector3(1.2, 1.4, -3.0), Vector3(2.0, 1.25, -3.0),
		Vector3(-2.8, 1.25, -3.0), Vector3(2.8, 1.25, -3.0),
	]
	var names_ar: Array = LevelGen.HIDDEN_AR
	var names_en: Array = LevelGen.HIDDEN_EN
	for i in range(8):
		var m: MeshInstance3D
		if i == 1 or i == 5:
			m = make_cyl("hidden_%d" % i, 0.28, 0.55, positions[i], mat(Color(0.30, 0.26, 0.20), Color(0.2, 0.15, 0.05), 0.1))
		else:
			m = make_box("hidden_%d" % i, Vector3(0.55, 0.65, 0.35), positions[i], mat(Color(0.22, 0.20, 0.28), Color(0.12, 0.12, 0.2), 0.15))
		hidden_meshes.append(m)
		var label := str(names_ar[i]) if Game.lang_arabic() else str(names_en[i])
		add_click(m, Vector3(0.8, 0.9, 0.6), "hidden", i, label)
	key_mesh = make_box("key", Vector3(0.45, 0.12, 0.18), Vector3(0, 1.16, -3.0), mat(Color(1, 0.8, 0.2), Color(1, 0.7, 0.1), 1.2))
	key_mesh.visible = false

func build_crates() -> void:
	var count := int(cfg["crate_count"])
	var target: Array = cfg["crate_target"]
	for i in range(count):
		var plate := make_box("plate_%d" % i, Vector3(1.45, 0.08, 1.45), plate_pos(i), mat(Color(0.12, 0.15, 0.2), Color(0.1, 0.3, 0.5), 0.3))
		plate_meshes.append(plate)
		add_label3d(str(i + 1), plate_pos(i) + Vector3(0, 0.12, 0), 34)
		crate_slots.append((i + 1) % count)
		var crate := make_box("crate_%d" % i, Vector3(1.0, 1.0, 1.0), slot_pos(crate_slots[i]), mat(Color(0.42, 0.27, 0.12)))
		crate_meshes.append(crate)
		add_click(crate, Vector3(1.2, 1.2, 1.2), "crate", i, Game.txt("صندوق %d" % (i + 1), "Crate %d" % (i + 1)))
	if _same_ints(crate_slots, target):
		crate_slots[0] = count - 1
	update_crates()

func build_laser() -> void:
	var count := int(cfg["mirror_count"])
	var sol: Array = cfg["mirror_solution"]
	for i in range(count):
		mirror_states.append(1 - int(sol[i]))
		var x := -2.4 + float(i) * (4.8 / float(maxi(1, count - 1)))
		var m := make_box("mirror_%d" % i, Vector3(0.16, 1.1, 1.05), Vector3(x, 2.2, -4.4), mat(Color(0.2, 0.6, 0.9)))
		mirror_meshes.append(m)
		add_click(m, Vector3(0.6, 1.3, 1.3), "mirror", i, Game.txt("مرآة %d" % (i + 1), "Mirror %d" % (i + 1)))
		update_mirror(i)
	make_box("emitter", Vector3(0.4, 0.6, 0.6), Vector3(-5.2, 2.2, -4.4), mat(Color(0.9, 0.1, 0.05), Color(1, 0.05, 0), 1.0))
	make_box("sensor", Vector3(0.4, 0.8, 0.6), Vector3(5.2, 2.2, -4.4), mat(Color(0.1, 0.5, 0.2), Color(0.1, 1, 0.2), 0.6))
	beam_mesh = make_box("beam", Vector3(10.0, 0.05, 0.05), Vector3(0, 2.2, -4.4), mat(Color(1, 0.1, 0.05), Color(1, 0.05, 0), 1.2))

func build_memory() -> void:
	var count := int(cfg["orb_count"])
	for i in range(count):
		var x := -2.6 + float(i) * (5.2 / float(maxi(1, count - 1)))
		var m := make_cyl("orb_%d" % i, 0.34, 0.18, Vector3(x, 2.45, -5.2), mat(Color(0.9, 0.75, 0.2), Color(1, 0.85, 0.2), 1.0))
		orb_meshes.append(m)
		add_click(m, Vector3(0.9, 0.9, 0.6), "orb", i, Game.txt("ضوء %d" % (i + 1), "Light %d" % (i + 1)))
		orb_labels.append(add_label3d(str(i + 1), Vector3(x, 2.45, -4.95), 40))
	reveal_memory(4.0)

func plate_pos(i: int) -> Vector3:
	return Vector3(-3.0 + float(i) * 2.0, 0.06, -2.9)

func slot_pos(i: int) -> Vector3:
	return Vector3(-3.0 + float(i) * 2.0, 0.6, -2.9)

func _same_ints(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in range(a.size()):
		if int(a[i]) != int(b[i]):
			return false
	return true

func _switch_ints() -> Array:
	var out: Array = []
	for v in switches:
		out.append(1 if v else 0)
	return out

func update_switch(i: int) -> void:
	if i < 0 or i >= switch_meshes.size():
		return
	var target := int(cfg["switch_solution"][i]) == 1
	var ok := switches[i] == target
	var c := Color(0.1, 0.85, 0.25) if ok else Color(0.5, 0.06, 0.08)
	switch_meshes[i].material_override = mat(c, c, 0.45)

func update_crates() -> void:
	var target: Array = cfg["crate_target"]
	for i in range(crate_meshes.size()):
		crate_meshes[i].position = slot_pos(crate_slots[i])
		var ok := crate_slots[i] == int(target[i])
		var c := Color(0.16, 0.7, 0.25) if ok else Color(0.42, 0.27, 0.12)
		crate_meshes[i].material_override = mat(c, c, 0.25 if ok else 0.0)
	for i in range(plate_meshes.size()):
		var c := Color(0.12, 0.7, 0.25) if int(target[i]) == crate_slots[i] else Color(0.12, 0.15, 0.2)
		plate_meshes[i].material_override = mat(c, c, 0.3)

func update_mirror(i: int) -> void:
	if i < 0 or i >= mirror_meshes.size():
		return
	var target := int(cfg["mirror_solution"][i])
	var ok := mirror_states[i] == target
	mirror_meshes[i].rotation.y = deg_to_rad(45.0 if mirror_states[i] == 1 else -45.0)
	var c := Color(0.15, 0.85, 0.3) if ok else Color(0.2, 0.6, 0.9)
	mirror_meshes[i].material_override = mat(c, c, 0.55)

func reveal_memory(seconds: float) -> void:
	memory_hidden = false
	reveal_left = seconds
	for i in range(orb_meshes.size()):
		var c := Color(1, 0.85, 0.2)
		orb_meshes[i].material_override = mat(c, c, 1.1)
		if i < orb_labels.size():
			orb_labels[i].visible = true

func hide_memory() -> void:
	memory_hidden = true
	reveal_left = 0.0
	for i in range(orb_meshes.size()):
		var c := Color(0.18, 0.2, 0.28)
		orb_meshes[i].material_override = mat(c, c, 0.05)
		if i < orb_labels.size():
			orb_labels[i].visible = false

func _unhandled_input(event: InputEvent) -> void:
	if finished or paused:
		return
	var pressed := false
	var pos := Vector2.ZERO
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			pressed = true
			pos = event.position
	elif event is InputEventScreenTouch:
		if event.pressed:
			pressed = true
			pos = event.position
	if not pressed or camera == null:
		return
	var from := camera.project_ray_origin(pos)
	var dir := camera.project_ray_normal(pos)
	var query := PhysicsRayQueryParameters3D.create(from, from + dir * 100.0)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or not (hit["collider"] is Area3D):
		return
	var area: Area3D = hit["collider"]
	if not area.has_meta("kind"):
		return
	interact(str(area.get_meta("kind")), int(area.get_meta("index")))

func interact(kind: String, idx: int) -> void:
	if finished:
		return
	Sound.play("click")
	if kind == "door":
		var mech := str(cfg.get("mechanic", ""))
		if mech == "hidden" and not key_taken:
			status_changed.emit(Game.txt("الباب مقفل.. ابحث عن المفتاح", "Door locked. Find the key"))
		else:
			solve()
		return
	if kind == "switch":
		switch_sw(idx)
	elif kind == "key":
		key_press(idx)
	elif kind == "hidden":
		hidden_click(idx)
	elif kind == "crate":
		crate_click(idx)
	elif kind == "mirror":
		mirror_click(idx)
	elif kind == "orb":
		orb_click(idx)

func switch_sw(idx: int) -> void:
	if idx < 0 or idx >= switches.size():
		return
	switches[idx] = not switches[idx]
	update_switch(idx)
	if _same_ints(_switch_ints(), cfg["switch_solution"]):
		solve()
	else:
		status_changed.emit(Game.txt("مفتاح %d تم تبديله" % (idx + 1), "Switch %d toggled" % (idx + 1)))

func key_press(idx: int) -> void:
	var label := str(KEYPAD_LABELS[idx])
	var code := str(cfg["code"])
	if label == "C":
		code_entered = ""
		status_changed.emit(Game.txt("تم المسح", "Cleared"))
	elif label == "OK":
		if code_entered == code:
			solve()
		else:
			code_entered = ""
			status_changed.emit(Game.txt("رمز خاطئ!", "Wrong code!"))
	else:
		if code_entered.length() < int(cfg["code_len"]):
			code_entered += label
		status_changed.emit(Game.txt("الرمز: %s" % code_entered, "Code: %s" % code_entered))

func hidden_click(idx: int) -> void:
	if idx != int(cfg["hidden_index"]):
		status_changed.emit(Game.txt("لا يوجد شيء هنا", "Nothing here"))
		return
	if idx < hidden_meshes.size():
		hidden_meshes[idx].material_override = mat(Color(0.1, 0.85, 0.3), Color(0.1, 1, 0.3), 0.6)
	key_taken = true
	key_mesh.visible = true
	Sound.play("gem")
	status_changed.emit(Game.txt("أخذت المفتاح! اضغط الباب", "Key found! Tap the door"))

func crate_click(idx: int) -> void:
	if idx < 0 or idx >= crate_slots.size():
		return
	var count := int(cfg["crate_count"])
	crate_slots[idx] = (crate_slots[idx] + 1) % count
	update_crates()
	if _same_ints(crate_slots, cfg["crate_target"]):
		solve()
	else:
		status_changed.emit(Game.txt("تم نقل الصندوق %d" % (idx + 1), "Crate %d moved" % (idx + 1)))

func mirror_click(idx: int) -> void:
	if idx < 0 or idx >= mirror_states.size():
		return
	mirror_states[idx] = 1 - mirror_states[idx]
	update_mirror(idx)
	if _same_ints(mirror_states, cfg["mirror_solution"]):
		solve()
	else:
		status_changed.emit(Game.txt("تم تدوير المرآة %d" % (idx + 1), "Mirror %d rotated" % (idx + 1)))

func orb_click(idx: int) -> void:
	var seq: Array = cfg["sequence"]
	if idx == int(seq[memory_progress]):
		memory_progress += 1
		status_changed.emit(Game.txt("صحيح %d/%d" % [memory_progress, seq.size()], "Correct %d/%d" % [memory_progress, seq.size()]))
		if memory_progress >= seq.size():
			solve()
	else:
		memory_progress = 0
		reveal_memory(2.5)
		status_changed.emit(Game.txt("خطأ! تذكّر من جديد", "Wrong! Remember again"))

func add_time(seconds: float) -> void:
	if finished:
		return
	time_limit += seconds
	time_left += seconds
	status_changed.emit(Game.txt("+%d ثانية" % int(seconds), "+%d seconds" % int(seconds)))

func apply_hint() -> void:
	if finished:
		return
	var mech := str(cfg.get("mechanic", ""))
	if mech == "switches":
		var sol: Array = cfg["switch_solution"]
		for i in range(switches.size()):
			var want := int(sol[i]) == 1
			if switches[i] != want:
				switches[i] = want
				update_switch(i)
				break
		if _same_ints(_switch_ints(), sol):
			solve()
	elif mech == "keypad":
		code_entered = str(cfg["code"]).substr(0, 1)
	elif mech == "hidden":
		hidden_click(int(cfg["hidden_index"]))
	elif mech == "crate":
		var target: Array = cfg["crate_target"]
		for i in range(crate_slots.size()):
			if crate_slots[i] != int(target[i]):
				crate_slots[i] = int(target[i])
				update_crates()
				break
		if _same_ints(crate_slots, target):
			solve()
	elif mech == "laser":
		var sol: Array = cfg["mirror_solution"]
		for i in range(mirror_states.size()):
			if mirror_states[i] != int(sol[i]):
				mirror_states[i] = int(sol[i])
				update_mirror(i)
				break
		if _same_ints(mirror_states, sol):
			solve()
	elif mech == "memory":
		memory_progress = 0
		reveal_memory(5.0)
	status_changed.emit(Game.txt("تلميح: أكمل ما ظهر لك", "Hint: follow what appeared"))

func solve() -> void:
	if finished:
		return
	finished = true
	if door_mesh != null:
		door_mesh.material_override = mat(Color(0.1, 0.9, 0.25), Color(0.1, 1, 0.2), 1.4)
	if beam_mesh != null:
		beam_mesh.material_override = mat(Color(0.1, 1, 0.2), Color(0.1, 1, 0.2), 1.6)
	Sound.play("success")
	status_changed.emit(Game.txt("تم فتح الباب!", "Door opened!"))
	solved.emit()
