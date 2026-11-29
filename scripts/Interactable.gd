class_name Interactable
extends Area3D

signal activated(who: Interactable)

@export var kind: String = "generic"
@export var index: int = 0
@export var label: String = ""
@export var state: int = 0
@export var enabled: bool = true

var mesh_node: MeshInstance3D
var material: StandardMaterial3D
var base_color: Color = Color.WHITE
var base_emission: Color = Color.BLACK

func _ready() -> void:
	collision_layer = 2
	collision_mask = 0

func register_mesh(node: MeshInstance3D) -> void:
	mesh_node = node
	var src: Material = node.material_override
	if src is StandardMaterial3D:
		material = (src as StandardMaterial3D).duplicate() as StandardMaterial3D
	else:
		material = StandardMaterial3D.new()
	node.material_override = material
	base_color = material.albedo_color
	base_emission = material.emission

func set_color(c: Color) -> void:
	if material != null:
		material.albedo_color = c
		base_color = c

func set_emission(c: Color, energy: float = 1.0) -> void:
	if material != null:
		material.emission = c
		material.emission_energy = energy
		base_emission = c

func set_highlight(on: bool) -> void:
	if material == null:
		return
	if on:
		material.emission = Color(0.25, 0.80, 1.0)
		material.emission_energy = 1.8
	else:
		material.emission = base_emission
		material.emission_energy = 1.0 if base_emission != Color.BLACK else 0.0

func activate() -> void:
	if not enabled:
		return
	activated.emit(self)
