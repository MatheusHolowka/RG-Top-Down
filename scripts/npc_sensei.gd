class_name NpcSensei
extends Node3D

@export var interact_radius: float = 3.2

var _marker_pivot: Node3D
var _time: float = 0.0


func _ready() -> void:
	_build_visual()
	_set_layer_recursive(self, 2)


func _process(delta: float) -> void:
	_time += delta
	if _marker_pivot:
		_marker_pivot.position.y = 2.55 + sin(_time * 3.0) * 0.12
		_marker_pivot.rotation.y += delta * 1.8


func _set_layer_recursive(node: Node, layer_mask: int) -> void:
	if node is VisualInstance3D and not (node is Light3D):
		(node as VisualInstance3D).layers = layer_mask
	for child in node.get_children():
		_set_layer_recursive(child, layer_mask)


func _make_mat(color: Color, roughness: float = 0.75, emission: Color = Color.BLACK, emission_energy: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = emission_energy
	return mat


func _add_part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var inst := MeshInstance3D.new()
	inst.mesh = mesh
	inst.material_override = mat
	inst.position = pos
	inst.rotation_degrees = rot_deg
	parent.add_child(inst)
	return inst


func _build_visual() -> void:
	var robe_mat := _make_mat(Color(0.24, 0.24, 0.26), 0.85)
	var sash_mat := _make_mat(Color(0.88, 0.88, 0.92), 0.65)
	var skin_mat := _make_mat(Color(0.75, 0.75, 0.78), 0.65)
	var hat_mat := _make_mat(Color(0.85, 0.85, 0.88), 0.75)
	var staff_mat := _make_mat(Color(0.45, 0.45, 0.48), 0.8)
	var marker_mat := _make_mat(Color(1.0, 0.80, 0.10), 0.2, Color(1.0, 0.72, 0.05), 3.0)

	# Monk robe
	var robe := CylinderMesh.new()
	robe.top_radius = 0.22
	robe.bottom_radius = 0.36
	robe.height = 1.35
	_add_part(self, robe, robe_mat, Vector3(0.0, 0.68, 0.0))

	# White stole / kesa
	var stole := BoxMesh.new()
	stole.size = Vector3(0.14, 0.95, 0.38)
	_add_part(self, stole, sash_mat, Vector3(0.06, 0.92, 0.02), Vector3(0.0, 0.0, -18.0))

	# Head & conical straw kasa hat
	var head := SphereMesh.new()
	head.radius = 0.17
	head.height = 0.34
	_add_part(self, head, skin_mat, Vector3(0.0, 1.50, 0.0))

	var hat := CylinderMesh.new()
	hat.top_radius = 0.05
	hat.bottom_radius = 0.46
	hat.height = 0.22
	_add_part(self, hat, hat_mat, Vector3(0.0, 1.72, 0.0))

	# Wooden shakujo staff
	var staff := CylinderMesh.new()
	staff.top_radius = 0.03
	staff.bottom_radius = 0.03
	staff.height = 1.85
	_add_part(self, staff, staff_mat, Vector3(-0.36, 0.92, 0.12))

	# Floating golden quest marker '!'
	_marker_pivot = Node3D.new()
	_marker_pivot.position = Vector3(0.0, 2.55, 0.0)
	add_child(_marker_pivot)

	var ex_top := BoxMesh.new()
	ex_top.size = Vector3(0.12, 0.42, 0.12)
	_add_part(_marker_pivot, ex_top, marker_mat, Vector3(0.0, 0.18, 0.0))

	var ex_dot := BoxMesh.new()
	ex_dot.size = Vector3(0.12, 0.12, 0.12)
	_add_part(_marker_pivot, ex_dot, marker_mat, Vector3(0.0, -0.16, 0.0))
