class_name GameWorld
extends Node3D

signal message(text: String)
signal timer_changed(seconds: int)
signal keypad_requested
signal door_ready
signal key_changed(has_key: bool)
signal memory_playback(busy: bool)

var cfg: Dictionary
var room_type: String = "switches"
var time_left: float = 180.0
var paused: bool = false
var expired: bool = false
var solved: bool = false
var has_key: bool = false
var hints_used: int = 0
var last_time: int = -1

var player: Player
var door: Interactable
var interactions: Array[Interactable] = []
var switches: Array[Interactable] = []
var spots: Array[Interactable] = []
var crates: Array[Interactable] = []
var plates: Array[Vector3] = []
var crate_plate: Array[int] = []
var mirrors: Array[Interactable] = []
var orbs: Array[Interactable] = []
var sequence: Array[int] = []
var memory_input: Array[int] = []
var memory_busy: bool = false
var beam_nodes: Array[MeshInstance3D] = []
var font: Font

func _init(config: Dictionary) -> void:
	cfg = config
	room_type = str(cfg.get("type", "switches"))
	time_left = float(cfg.get("time", 180))

func _ready() -> void:
	var f: Variant = load("res://assets/fonts/NotoSansArabic.ttf")
	if f != null:
		font = f
	_build_room()
	_build_furniture()
	_build_player()
	_build_door()
	_match(room_type)
	last_time = int(ceil(time_left))
	timer_changed.emit(last_time)

func _process(delta: float) -> void:
	if paused or expired or solved:
		return
	time_left -= delta
	var now := int(ceil(time_left))
	if now != last_time:
		last_time = now
		timer_changed.emit(maxi(0, now))
	if time_left <= 0.0:
		expired = true
		Game.fail()

func set_paused(v: bool) -> void:
	paused = v
	if player != null:
		player.enabled = not v

func is_solved() -> bool:
	return solved

func show_hint() -> void:
	hints_used += 1
	message.emit(Levels.clue(cfg, Game.arabic()))
	Sound.play("hint")

func add_time(sec: int) -> void:
	time_left += float(sec)
	last_time = int(ceil(time_left))
	timer_changed.emit(maxi(0, last_time))
	message.emit(Game.txt("أضيف ٦٠ ثانية", "+60 seconds added"))

func skip_level() -> void:
	if not expired:
		expired = true
		Game.finish(1)

func _match(t: String) -> void:
	match t:
		"switches": setup_switches()
		"keypad": setup_keypad()
		"hidden": setup_hidden()
		"crate": setup_crates()
		"laser": setup_laser()
		"memory": setup_memory()
		_: setup_switches()

func _mat(c: Color, emission: Color = Color.BLACK, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metallic
	m.roughness = 0.62
	m.emission = emission
	m.emission_energy = 1.0 if emission != Color.BLACK else 0.0
	return m

func _make_static(n: String, size: Vector3, pos: Vector3, c: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = n
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 1
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = _mat(c)
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	add_child(body)
	return body

func _make_box(n: String, size: Vector3, pos: Vector3, c: Color, emission: Color = Color.BLACK) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n
	mi.position = pos
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = _mat(c, emission)
	add_child(mi)
	return mi

func _attach_label(parent: Node, n: String, text: String, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> Label3D:
	var l := Label3D.new()
	l.name = n
	l.text = text
	if font != null:
		l.font = font
	l.font_size = 64
	l.pixel_size = 0.012
	l.position = pos
	l.rotation_degrees = rot
	parent.add_child(l)
	return l

func _make_area_mesh(n: String, kind: String, idx: int, pos: Vector3, mesh: Mesh, shape_size: Vector3, c: Color, label: String) -> Interactable:
	var a := Interactable.new()
	a.name = n
	a.kind = kind
	a.index = idx
	a.label = label
	a.position = pos
	a.collision_layer = 2
	a.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.name = "Shape"
	var sh := BoxShape3D.new()
	sh.size = shape_size
	cs.shape = sh
	a.add_child(cs)
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = mesh
	mi.material_override = _mat(c)
	a.add_child(mi)
	a.register_mesh(mi)
	a.activated.connect(_on_interact)
	add_child(a)
	interactions.append(a)
	return a

func _make_area(n: String, kind: String, idx: int, pos: Vector3, size: Vector3, c: Color, label: String) -> Interactable:
	var box := BoxMesh.new()
	box.size = size
	return _make_area_mesh(n, kind, idx, pos, box, size, c, label)

func _build_room() -> void:
	var wall := Color(0.10, 0.13, 0.20)
	_make_static("Floor", Vector3(14, 0.3, 12), Vector3(0, -0.15, 0), Color(0.10, 0.11, 0.15))
	_make_static("Ceiling", Vector3(14, 0.3, 12), Vector3(0, 4.25, 0), Color(0.05, 0.06, 0.10))
	_make_static("WallBack", Vector3(14, 4.2, 0.3), Vector3(0, 2.0, -6.0), wall)
	_make_static("WallFront", Vector3(14, 4.2, 0.3), Vector3(0, 2.0, 6.0), wall)
	_make_static("WallLeft", Vector3(0.3, 4.2, 12), Vector3(-7.0, 2.0, 0), wall * 0.8)
	_make_static("WallRight", Vector3(0.3, 4.2, 12), Vector3(7.0, 2.0, 0), wall * 0.8)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-42, 28, 0)
	sun.light_energy = 1.0
	add_child(sun)
	var lamp := OmniLight3D.new()
	lamp.name = "RoomLight"
	lamp.position = Vector3(0, 3.5, 0)
	lamp.light_energy = 2.2
	lamp.omni_range = 13.0
	add_child(lamp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.02, 0.05)
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	add_child(we)

func _build_furniture() -> void:
	_make_box("Table", Vector3(2.4, 0.15, 1.2), Vector3(0, 0.85, 2.3), Color(0.28, 0.18, 0.12))
	_make_box("TableLegA", Vector3(0.15, 0.85, 0.15), Vector3(-1.0, 0.42, 1.9), Color(0.18, 0.12, 0.08))
	_make_box("TableLegB", Vector3(0.15, 0.85, 0.15), Vector3(1.0, 0.42, 2.7), Color(0.18, 0.12, 0.08))
	_make_box("Shelf", Vector3(2.6, 2.2, 0.35), Vector3(-4.5, 1.4, 5.4), Color(0.16, 0.20, 0.28))
	_make_box("Cabinet", Vector3(1.4, 1.5, 0.8), Vector3(4.8, 0.75, 4.9), Color(0.20, 0.16, 0.24))
	var painting := _make_box("Painting", Vector3(1.6, 1.1, 0.10), Vector3(-2.4, 2.2, -5.72), Color(0.35, 0.20, 0.30), Color(0.10, 0.03, 0.08))
	_attach_label(painting, "Art", "◆", Vector3(0, 0, -0.08), Vector3(0, 180, 0))

func _build_player() -> void:
	player = Player.new()
	player.name = "Player"
	player.position = Vector3(0, 0.05, 3.8)
	player.collision_layer = 1
	player.collision_mask = 1
	var cs := CollisionShape3D.new()
	cs.name = "Collision"
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	cs.shape = cap
	cs.position = Vector3(0, 0.9, 0)
	player.add_child(cs)
	var cam := Camera3D.new()
	cam.name = "Camera3D"
	cam.position = Vector3(0, 1.55, 0)
	cam.fov = 74.0
	player.add_child(cam)
	add_child(player)

func _build_door() -> void:
	_make_box("DoorFrame", Vector3(2.6, 3.5, 0.28), Vector3(0, 1.75, -5.86), Color(0.08, 0.09, 0.13))
	door = _make_area("Door", "door", 0, Vector3(0, 1.55, -5.60), Vector3(2.1, 3.0, 0.35), Color(0.30, 0.13, 0.08), Game.txt("الباب", "Door"))

func _on_interact(it: Interactable) -> void:
	if paused or expired or not is_instance_valid(it):
		return
	if solved and it.kind != "door":
		return
	Sound.play("click")
	match it.kind:
		"switch": _toggle_switch(it)
		"keypad": keypad_requested.emit()
		"spot": _check_spot(it)
		"crate": _push_crate(it)
		"mirror": _toggle_mirror(it)
		"orb": _press_orb(it)
		"door": _try_door()
		_: message.emit(Game.txt("لا يوجد تفاعل هنا", "Nothing to do here"))

func setup_switches() -> void:
	var sol: Array = cfg.get("switch_solution", [])
	var n: int = mini(int(cfg.get("switch_count", 4)), maxi(1, sol.size()))
	for i in range(n):
		var x := -3.2 + i * (6.4 / float(maxi(1, n - 1)))
		var a := _make_area("Switch%d" % i, "switch", i, Vector3(x, 1.8, -5.42), Vector3(0.68, 0.68, 0.24), Color(0.22, 0.06, 0.07), Game.txt("مفتاح %d" % (i + 1), "Switch %d" % (i + 1)))
		a.state = 1 - int(sol[i])
		switches.append(a)
		_update_switch_visual(a)

func _update_switch_visual(a: Interactable) -> void:
	if a.state == 1:
		a.set_color(Color(0.12, 0.75, 0.34))
		a.set_emission(Color(0.05, 0.55, 0.20), 1.2)
	else:
		a.set_color(Color(0.24, 0.07, 0.08))
		a.set_emission(Color.BLACK, 0.0)

func _toggle_switch(a: Interactable) -> void:
	a.state = 1 - a.state
	_update_switch_visual(a)
	Sound.play("keypad")
	var sol: Array = cfg.get("switch_solution", [])
	var ok := true
	for i in range(switches.size()):
		if switches[i].state != int(sol[i]):
			ok = false
			break
	if ok:
		unlock_door()
	else:
		message.emit(Game.txt("اقلب المفاتيح حتى تطابق التلميح", "Toggle switches to match the clue"))

func setup_keypad() -> void:
	var a := _make_area("Keypad", "keypad", 0, Vector3(3.8, 1.7, -5.40), Vector3(0.95, 1.25, 0.24), Color(0.06, 0.24, 0.40), Game.txt("لوحة الأرقام", "Keypad"))
	a.set_emission(Color(0.03, 0.18, 0.30), 1.0)
	_attach_label(a, "PadLabel", "#", Vector3(0, 0, -0.15), Vector3(0, 180, 0))

func keypad_solved() -> void:
	unlock_door()

func setup_hidden() -> void:
	var spots_pos := [
		Vector3(-5.5, 1.7, -4.4), Vector3(-3.4, 1.2, -5.35), Vector3(-1.2, 2.3, -5.35),
		Vector3(1.2, 1.6, -5.35), Vector3(3.4, 1.2, -5.35), Vector3(5.5, 2.0, -4.4),
		Vector3(-5.7, 1.4, 1.0), Vector3(5.7, 1.5, 1.2),
	]
	var ar: Array = Levels.SPOTS_AR
	var en: Array = Levels.SPOTS_EN
	for i in range(spots_pos.size()):
		var nm: String = str(ar[i]) if Game.arabic() else str(en[i])
		var a := _make_area("Spot%d" % i, "spot", i, spots_pos[i], Vector3(0.70, 0.70, 0.70), Color(0.24, 0.26, 0.34), str(nm))
		spots.append(a)

func _check_spot(a: Interactable) -> void:
	if has_key:
		message.emit(Game.txt("المفتاح معك، افتح الباب", "You have the key, open the door"))
		return
	if a.index == int(cfg.get("hidden_index", 0)):
		has_key = true
		key_changed.emit(true)
		a.set_color(Color(1.0, 0.85, 0.25))
		a.set_emission(Color(0.8, 0.6, 0.1), 1.4)
		Sound.play("pickup")
		message.emit(Game.txt("وجدت المفتاح! اذهب إلى الباب", "Key found! Go to the door"))
		unlock_door()
	else:
		message.emit(Game.txt("لا يوجد شيء هنا", "Nothing here"))

func _palette(i: int) -> Color:
	var colors := [Color(0.85, 0.25, 0.28), Color(0.22, 0.62, 0.95), Color(0.95, 0.75, 0.20), Color(0.25, 0.80, 0.45), Color(0.68, 0.38, 0.90)]
	return colors[i % colors.size()]

func setup_crates() -> void:
	var n: int = mini(int(cfg.get("crate_count", 3)), 5)
	var target: Array = cfg.get("crate_target", [])
	for i in range(n):
		var px := -3.6 + i * (7.2 / float(maxi(1, n - 1)))
		plates.append(Vector3(px, 0.08, 0.8))
		var c := _palette(i)
		_make_box("Plate%d" % i, Vector3(1.25, 0.08, 1.25), plates[i], c * 0.45, c * 0.18)
		_attach_label(self, "PlateNumber%d" % i, str(i + 1), plates[i] + Vector3(0, 0.10, 0), Vector3(-90, 0, 0))
	for i in range(n):
		var start := i
		if i < target.size():
			start = int(target[i]) % n
		crate_plate.append(start)
		var c := _palette(i)
		var sphere := false
		if sphere:
			var sph := SphereMesh.new()
			sph.radius = 0.45
			sph.height = 0.9
			var a0 := _make_area_mesh("Crate%d" % i, "crate", i, plates[start] + Vector3(0, 0.55, 0), sph, Vector3(0.9, 0.9, 0.9), c, Game.txt("صندوق %d" % (i + 1), "Crate %d" % (i + 1)))
			crates.append(a0)
		else:
			var box := BoxMesh.new()
			box.size = Vector3(0.9, 0.9, 0.9)
			var a := _make_area_mesh("Crate%d" % i, "crate", i, plates[start] + Vector3(0, 0.55, 0), box, Vector3(0.9, 0.9, 0.9), c, Game.txt("صندوق %d" % (i + 1), "Crate %d" % (i + 1)))
			a.state = start
			crates.append(a)
		_attach_label(crates[i], "CrateNumber%d" % i, str(i + 1), Vector3(0, 0.52, 0.47), Vector3(0, 180, 0))
	_check_crates()

func _push_crate(a: Interactable) -> void:
	var n := plates.size()
	if n == 0:
		return
	var next := (a.state + 1) % n
	a.state = next
	crate_plate[a.index] = next
	Sound.step()
	var tw := create_tween()
	tw.tween_property(a, "position", plates[next] + Vector3(0, 0.55, 0), 0.32)
	tw.tween_callback(_check_crates)

func _check_crates() -> void:
	if not is_instance_valid(self) or solved:
		return
	for i in range(crate_plate.size()):
		if crate_plate[i] != i:
			message.emit(Game.txt("ضع كل صندوق على طبقه بنفس الرقم", "Put each crate on the plate with its number"))
			return
	unlock_door()

func setup_laser() -> void:
	var sol: Array = cfg.get("mirror_solution", [])
	var n: int = mini(int(cfg.get("mirror_count", 3)), maxi(1, sol.size()))
	for i in range(n):
		var x := -3.5 + i * (7.0 / float(maxi(1, n - 1)))
		var a := _make_area("Mirror%d" % i, "mirror", i, Vector3(x, 2.15, -3.8), Vector3(0.55, 0.85, 0.45), Color(0.30, 0.55, 0.85), Game.txt("مرآة %d" % (i + 1), "Mirror %d" % (i + 1)))
		a.state = 1 - int(sol[i])
		mirrors.append(a)
		_update_mirror_visual(a)
	_make_box("Emitter", Vector3(0.5, 0.5, 0.5), Vector3(-5.6, 2.15, -3.8), Color(0.80, 0.20, 0.12), Color(0.6, 0.05, 0.02))
	update_beam()

func _update_mirror_visual(a: Interactable) -> void:
	var mi := a.get_node_or_null("Mesh") as MeshInstance3D
	if mi != null:
		mi.rotation_degrees.y = 45.0 if a.state == 1 else 0.0
	if a.state == 1:
		a.set_color(Color(0.18, 0.85, 0.42))
		a.set_emission(Color(0.05, 0.55, 0.18), 1.1)
	else:
		a.set_color(Color(0.30, 0.55, 0.85))
		a.set_emission(Color(0.03, 0.16, 0.30), 0.8)

func _toggle_mirror(a: Interactable) -> void:
	a.state = 1 - a.state
	_update_mirror_visual(a)
	Sound.play("keypad")
	update_beam()
	var sol: Array = cfg.get("mirror_solution", [])
	var ok := true
	for i in range(mirrors.size()):
		if mirrors[i].state != int(sol[i]):
			ok = false
			break
	if ok:
		unlock_door()
	else:
		message.emit(Game.txt("دوّر المرايا حتى يصبح الشعاع أخضر", "Rotate mirrors until the beam turns green"))

func _beam(a: Vector3, b: Vector3, c: Color) -> MeshInstance3D:
	var d := b - a
	if d.length() < 0.02:
		return null
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.035
	cyl.bottom_radius = 0.035
	cyl.height = d.length()
	mi.mesh = cyl
	mi.material_override = _mat(c, c * 0.7)
	mi.position = (a + b) * 0.5
	mi.quaternion = Quaternion(Vector3.UP, d.normalized())
	add_child(mi)
	return mi

func update_beam() -> void:
	for b in beam_nodes:
		if is_instance_valid(b):
			b.queue_free()
	beam_nodes.clear()
	var pts: Array[Vector3] = [Vector3(-5.6, 2.15, -3.8)]
	for m in mirrors:
		pts.append(m.position)
	pts.append(Vector3(0.0, 2.15, -5.55))
	var c := Color(0.20, 1.0, 0.35) if solved else Color(1.0, 0.42, 0.08)
	for i in range(pts.size() - 1):
		var b := _beam(pts[i], pts[i + 1], c)
		if b != null:
			beam_nodes.append(b)

func setup_memory() -> void:
	var arr: Array = cfg.get("sequence", [])
	for i in range(arr.size()):
		sequence.append(int(arr[i]))
		var ang := TAU * float(i) / float(arr.size())
		var pos := Vector3(cos(ang) * 2.2, 1.4 + sin(ang * 2.0) * 0.25, 0.6 + sin(ang) * 1.5)
		var sph := SphereMesh.new()
		sph.radius = 0.34
		sph.height = 0.68
		var a := _make_area_mesh("Orb%d" % i, "orb", i, pos, sph, Vector3(0.8, 0.8, 0.8), Color(0.12, 0.20, 0.38), Game.txt("ضوء %d" % (i + 1), "Light %d" % (i + 1)))
		a.set_emission(Color(0.02, 0.08, 0.18), 0.8)
		orbs.append(a)
	call_deferred("play_sequence")

func play_sequence() -> void:
	if not is_inside_tree() or room_type != "memory" or solved:
		return
	memory_busy = true
	memory_input.clear()
	memory_playback.emit(true)
	for o in orbs:
		o.enabled = false
	message.emit(Game.txt("تذكّر ترتيب الأضواء", "Remember the light order"))
	for idx in sequence:
		if not is_instance_valid(self) or idx < 0 or idx >= orbs.size():
			return
		_flash_orb(idx, Color(0.20, 0.90, 1.0), 2.0)
		await get_tree().create_timer(0.52).timeout
		if not is_instance_valid(self):
			return
		_flash_orb(idx, Color(0.02, 0.08, 0.18), 0.8)
		await get_tree().create_timer(0.18).timeout
	if not is_instance_valid(self):
		return
	for o in orbs:
		o.enabled = true
	memory_busy = false
	memory_playback.emit(false)
	message.emit(Game.txt("الآن اضغط الأضواء بالترتيب", "Now press the lights in order"))

func _flash_orb(i: int, c: Color, energy: float) -> void:
	if i >= 0 and i < orbs.size() and is_instance_valid(orbs[i]):
		orbs[i].set_color(c)
		orbs[i].set_emission(c, energy)

func _press_orb(a: Interactable) -> void:
	if memory_busy or solved:
		return
	if memory_input.size() >= sequence.size():
		return
	var expected := int(sequence[memory_input.size()])
	if a.index == expected:
		Sound.play("click")
		_flash_orb(a.index, Color(0.20, 1.0, 0.40), 2.0)
		memory_input.append(a.index)
		if memory_input.size() == sequence.size():
			unlock_door()
	else:
		Sound.play("fail")
		message.emit(Game.txt("ترتيب خاطئ، إعادة العرض", "Wrong order, replaying"))
		memory_input.clear()
		memory_busy = true
		memory_playback.emit(true)
		call_deferred("_replay_memory")

func _replay_memory() -> void:
	await get_tree().create_timer(0.7).timeout
	if is_instance_valid(self):
		play_sequence()

func _try_door() -> void:
	if room_type == "hidden" and not has_key:
		message.emit(Game.txt("الباب مقفل، ابحث عن المفتاح", "Locked, find the key"))
		Sound.play("fail")
		return
	if not solved:
		message.emit(Game.txt("الباب مقفل: %s" % Levels.clue(cfg, Game.arabic()), "Locked: %s" % Levels.clue(cfg, Game.arabic())))
		Sound.play("fail")
		return
	Game.finish(_stars())

func _stars() -> int:
	var ratio := time_left / maxf(1.0, float(cfg.get("time", 180)))
	if hints_used == 0 and ratio > 0.60:
		return 3
	if ratio > 0.25:
		return 2
	return 1

func unlock_door(silent: bool = false) -> void:
	if solved:
		return
	solved = true
	if door != null and is_instance_valid(door):
		door.set_color(Color(0.10, 0.62, 0.28))
		door.set_emission(Color(0.05, 0.50, 0.20), 1.3)
		door.label = Game.txt("الباب مفتوح - اهرب!", "Door open - escape!")
	if room_type == "laser":
		update_beam()
	if not silent:
		Sound.play("door")
	door_ready.emit()
	message.emit(Game.txt("الباب مفتوح! اضغط عليه للهروب", "Door open! Press it to escape"))
