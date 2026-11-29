class_name Player
extends CharacterBody3D

const SPEED := 3.4
const SENS := 0.0035

var camera: Camera3D
var ray: RayCast3D
var move_input := Vector2.ZERO
var joystick_active := false
var yaw := 0.0
var pitch := 0.0
var step_timer := 0.0
var target: Interactable = null
var enabled := true

func _ready() -> void:
	camera = get_node_or_null("Camera3D") as Camera3D
	if camera == null:
		camera = Camera3D.new()
		camera.name = "Camera3D"
		camera.position = Vector3(0, 1.55, 0)
		add_child(camera)
	yaw = rotation.y
	pitch = camera.rotation.x
	ray = RayCast3D.new()
	ray.name = "InteractRay"
	ray.enabled = true
	ray.collide_with_areas = true
	ray.collide_with_bodies = false
	ray.collision_mask = 2
	ray.target_position = Vector3(0, 0, -5.0)
	camera.add_child(ray)

func _physics_process(delta: float) -> void:
	if not enabled:
		velocity.x = 0.0
		velocity.z = 0.0
		return
	var mv := move_input
	if not joystick_active:
		mv = Vector2(
			float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
			float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)) - float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
		).limit_length(1.0)
	var forward := Vector3(0, 0, -1).rotated(Vector3.UP, yaw)
	var right := Vector3(1, 0, 0).rotated(Vector3.UP, yaw)
	var dir := (forward * mv.y + right * mv.x)
	if dir.length() > 1.0:
		dir = dir.normalized()
	velocity.x = dir.x * SPEED
	velocity.z = dir.z * SPEED
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= 9.8 * delta
	if dir.length() > 0.1:
		step_timer -= delta
		if step_timer <= 0.0:
			Sound.step()
			step_timer = 0.42
	else:
		step_timer = 0.08
	move_and_slide()
	rotation.y = yaw
	camera.rotation.x = pitch
	_update_target()

func add_look(delta: Vector2) -> void:
	if not enabled:
		return
	yaw -= delta.x * SENS
	pitch = clampf(pitch - delta.y * SENS, -1.15, 1.15)

func set_move(v: Vector2) -> void:
	joystick_active = true
	move_input = v.limit_length(1.0)

func clear_move() -> void:
	joystick_active = false
	move_input = Vector2.ZERO

func interact() -> bool:
	if target != null and is_instance_valid(target) and target.enabled:
		target.activate()
		return true
	return false

func focus_text() -> String:
	if target != null and is_instance_valid(target):
		return target.label
	return ""

func _update_target() -> void:
	var next_target: Interactable = null
	if ray != null:
		ray.force_raycast_update()
		var c: Object = ray.get_collider()
		if c is Interactable and (c as Interactable).enabled:
			next_target = c as Interactable
	if next_target != target:
		if target != null and is_instance_valid(target):
			target.set_highlight(false)
		target = next_target
		if target != null and is_instance_valid(target):
			target.set_highlight(true)
