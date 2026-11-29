class_name TouchControls
extends Control

signal interact_requested

const STICK_R := 130.0
const MOUSE_ID := 99

var player: Player
var enabled := true
var move_id := -1
var look_id := -1
var move_center := Vector2.ZERO
var move_now := Vector2.ZERO
var look_last := Vector2.ZERO
var blocked_controls: Array[Control] = []

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_player(p: Player) -> void:
	player = p

func block(c: Control) -> void:
	if c != null and not blocked_controls.has(c):
		blocked_controls.append(c)

func blocked_at(pos: Vector2) -> bool:
	for c in blocked_controls:
		if is_instance_valid(c) and c.visible:
			if c.get_global_rect().has_point(pos):
				return true
	return false

func _input(event: InputEvent) -> void:
	if not enabled or player == null:
		return
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		if e.pressed:
			_start(e.position, e.index)
		else:
			_end(e.index)
	elif event is InputEventScreenDrag:
		var e := event as InputEventScreenDrag
		_drag(e.index, e.position, e.relative)
	elif event is InputEventMouseButton:
		var e := event as InputEventMouseButton
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_start(e.position, MOUSE_ID)
			else:
				_end(MOUSE_ID)
	elif event is InputEventMouseMotion:
		var e := event as InputEventMouseMotion
		if e.button_mask & MOUSE_BUTTON_MASK_LEFT != 0:
			if look_id == MOUSE_ID:
				player.add_look(e.relative)
			if move_id == MOUSE_ID:
				_update_stick(e.position)

func _start(pos: Vector2, id: int) -> void:
	if blocked_at(pos):
		return
	var center := size * 0.5
	var stick := Vector2(190.0, size.y - 190.0)
	if pos.x < size.x * 0.42 and pos.y > size.y * 0.42 and move_id == -1:
		move_id = id
		move_center = pos
		move_now = Vector2.ZERO
		player.set_move(Vector2.ZERO)
		queue_redraw()
		return
	if (pos - center).length() < 110.0:
		interact_requested.emit()
		return
	if look_id == -1:
		look_id = id
		look_last = pos

func _end(id: int) -> void:
	if id == move_id:
		move_id = -1
		move_now = Vector2.ZERO
		player.clear_move()
		queue_redraw()
	if id == look_id:
		look_id = -1

func _drag(id: int, pos: Vector2, relative: Vector2) -> void:
	if id == move_id:
		_update_stick(pos)
	elif id == look_id:
		player.add_look(relative)
		look_last = pos

func _update_stick(pos: Vector2) -> void:
	move_now = (pos - move_center).limit_length(STICK_R)
	player.set_move(move_now / STICK_R)
	queue_redraw()

func _draw() -> void:
	var stick := Vector2(190.0, size.y - 190.0)
	draw_circle(stick, STICK_R + 10.0, Color(0, 0, 0, 0.30))
	draw_circle(stick, STICK_R, Color(0.35, 0.75, 1.0, 0.10))
	draw_arc(stick, 0.0, TAU, 56, STICK_R, Color(0.65, 0.90, 1.0, 0.55), 2.0)
	draw_circle(stick + move_now, 44.0, Color(0.55, 0.90, 1.0, 0.48))
	var center := size * 0.5
	draw_arc(center, 0.0, TAU, 40, 26.0, Color(0.9, 0.95, 1.0, 0.28), 2.0)
