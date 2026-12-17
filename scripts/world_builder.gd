extends Node3D

const FOLIAGE_SHADER := preload("res://shaders/foliage_wind.gdshader")
const COURTYARD_SHADER := preload("res://shaders/courtyard_stone.gdshader")
const MEADOW_SHADER := preload("res://shaders/meadow_ground.gdshader")

var _flicker_lights: Array[Dictionary] = []
var _time: float = 0.0
var quest_manager: QuestManager


func _ready() -> void:
	_setup_environment()
	_setup_lighting()
	_build_ground_and_courtyard()
	_build_oriental_temple()
	_build_torii_gate()
	_build_oriental_fence()
	_build_grass_field()
	_build_wildflower_patches()
	_build_meadow_hollow()

	for tree_pos in [
		Vector3(-10.2, 0.0, -4.0),
		Vector3(11.8, 0.0, -5.5),
		Vector3(-13.5, 0.0, -11.0),
	]:
		_build_tree(tree_pos)

	_setup_gameplay_managers()


func _setup_gameplay_managers() -> void:
	quest_manager = QuestManager.new()
	quest_manager.add_to_group("quest_manager")
	add_child(quest_manager)

	var sensei := NpcSensei.new()
	sensei.add_to_group("npc_sensei")
	sensei.position = Vector3(4.5, 0.0, -2.8)
	add_child(sensei)

	var horde := HordeManager.new()
	horde.quest_manager = quest_manager
	add_child(horde)


func _process(delta: float) -> void:
	_time += delta
	for entry in _flicker_lights:
		var light: OmniLight3D = entry["light"]
		var base_energy: float = entry["base_energy"]
		var phase: float = entry["phase"]
		var flicker := sin(_time * 7.3 + phase) * 0.14 + sin(_time * 13.7 + phase * 1.9) * 0.08
		light.light_energy = base_energy + flicker


func _make_mat(color: Color, roughness: float = 0.85, emission: Color = Color.BLACK, emission_energy: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = emission_energy
	return mat


func _make_foliage_mat(base_col: Color, tip_col: Color, is_grass: bool, strength: float, speed: float = 2.0) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = FOLIAGE_SHADER
	mat.set_shader_parameter("albedo_color", base_col)
	mat.set_shader_parameter("tip_color", tip_col)
	mat.set_shader_parameter("is_grass", is_grass)
	mat.set_shader_parameter("wind_strength", strength)
	mat.set_shader_parameter("wind_speed", speed)
	return mat


func _add_box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, with_collision: bool = false) -> MeshInstance3D:
	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_inst.mesh = box
	mesh_inst.material_override = mat
	mesh_inst.position = pos
	mesh_inst.rotation_degrees = rot_deg
	parent.add_child(mesh_inst)

	if with_collision:
		var body := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		body.position = pos
		body.rotation_degrees = rot_deg
		body.add_child(col)
		parent.add_child(body)

	return mesh_inst


func _setup_environment() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.0, 0.0, 0.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.75, 0.78)
	env.ambient_light_energy = 0.52
	env.fog_enabled = false
	world_env.environment = env
	add_child(world_env)


func _setup_lighting() -> void:
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.95, 0.96, 1.0)
	moon.light_energy = 1.55
	moon.shadow_enabled = true
	moon.rotation_degrees = Vector3(-48.0, 35.0, 0.0)
	add_child(moon)


func _build_ground_and_courtyard() -> void:
	var ground_mat := ShaderMaterial.new()
	ground_mat.shader = MEADOW_SHADER
	ground_mat.set_shader_parameter("dark_col", Color(0.20, 0.20, 0.21, 1.0))
	ground_mat.set_shader_parameter("light_col", Color(0.38, 0.38, 0.40, 1.0))
	_add_box(self, Vector3(0.0, -0.25, 0.0), Vector3(70.0, 0.5, 70.0), ground_mat, Vector3.ZERO, true)

	# Calm dark stone courtyard terrace
	var stone_mat := ShaderMaterial.new()
	stone_mat.shader = COURTYARD_SHADER
	stone_mat.set_shader_parameter("base_col", Color(0.055, 0.055, 0.06, 1.0))
	stone_mat.set_shader_parameter("var_strength", 0.015)
	_add_box(self, Vector3(0.0, 0.03, -0.5), Vector3(23.0, 0.08, 11.5), stone_mat)


func _build_oriental_temple() -> void:
	var temple := Node3D.new()
	temple.position = Vector3(0.0, 0.0, -8.8)
	add_child(temple)

	var wall_mat := _make_mat(Color(0.22, 0.22, 0.24), 0.9)
	var wood_dark := _make_mat(Color(0.14, 0.14, 0.15), 0.85)
	var pillar_mat := _make_mat(Color(0.56, 0.56, 0.60), 0.78)
	var roof_mat := _make_mat(Color(0.26, 0.26, 0.28), 0.76)
	var eave_mat := _make_mat(Color(0.68, 0.68, 0.72), 0.70)
	var shoji_glow := _make_mat(Color(0.98, 0.96, 0.92), 0.3, Color(0.98, 0.96, 0.92), 3.4)
	var lattice_mat := _make_mat(Color(0.05, 0.05, 0.06), 0.85)
	var banner_red := _make_mat(Color(0.88, 0.12, 0.15), 0.6, Color(0.85, 0.10, 0.12), 0.5)

	# Raised stone foundation & wooden veranda (Engawa)
	_add_box(temple, Vector3(0.0, 0.35, 0.4), Vector3(22.4, 0.7, 8.6), wood_dark, Vector3.ZERO, true)
	_add_box(temple, Vector3(0.0, 0.20, 5.1), Vector3(4.2, 0.4, 1.4), pillar_mat, Vector3.ZERO, true)

	# Main temple hall body + collision
	_add_box(temple, Vector3(0.0, 2.9, 0.0), Vector3(21.0, 4.4, 6.8), wall_mat, Vector3.ZERO, true)

	# Lower overhanging Pagoda Roof Tier with upturned corner eaves
	_add_box(temple, Vector3(0.0, 5.45, 2.1), Vector3(23.6, 0.32, 5.6), roof_mat, Vector3(26.0, 0.0, 0.0))
	_add_box(temple, Vector3(0.0, 5.45, -2.1), Vector3(23.6, 0.32, 5.6), roof_mat, Vector3(-26.0, 0.0, 0.0))
	for cx in [-11.8, 11.8]:
		_add_box(temple, Vector3(cx, 5.15, 4.4), Vector3(1.4, 0.28, 1.4), eave_mat, Vector3(-16.0, 0.0, 14.0 if cx > 0 else -14.0))

	# Upper Pagoda Tier
	_add_box(temple, Vector3(0.0, 6.9, 0.0), Vector3(14.5, 1.8, 4.8), wall_mat)
	_add_box(temple, Vector3(0.0, 8.35, 1.5), Vector3(16.8, 0.30, 4.2), roof_mat, Vector3(30.0, 0.0, 0.0))
	_add_box(temple, Vector3(0.0, 8.35, -1.5), Vector3(16.8, 0.30, 4.2), roof_mat, Vector3(-30.0, 0.0, 0.0))

	# Ridge beam & Shibi horn ornaments
	_add_box(temple, Vector3(0.0, 9.45, 0.0), Vector3(17.2, 0.38, 0.45), eave_mat)
	for rx in [-8.4, 8.4]:
		_add_box(temple, Vector3(rx, 9.95, 0.0), Vector3(0.42, 0.95, 0.42), eave_mat, Vector3(0.0, 0.0, -15.0 if rx < 0 else 15.0))

	# Lacquered veranda pillars
	for px in [-9.8, -6.2, -2.6, 1.0, 4.6, 8.2, 10.2]:
		_add_box(temple, Vector3(px, 2.8, 3.65), Vector3(0.38, 4.6, 0.38), pillar_mat)

	# Illuminated Shoji lattice sliding screens
	var idx := 0
	for wx in [-8.0, -4.4, -0.8, 6.4]:
		_add_shoji_screen(temple, Vector3(wx, 2.55, 3.45), shoji_glow, lattice_mat, float(idx) * 2.1)
		idx += 1

	# Crimson shrine banners flanking main entrance
	_add_box(temple, Vector3(1.5, 2.9, 3.88), Vector3(0.48, 2.1, 0.08), banner_red)
	_add_box(temple, Vector3(4.1, 2.9, 3.88), Vector3(0.48, 2.1, 0.08), banner_red)
	_add_box(temple, Vector3(2.8, 2.1, 3.45), Vector3(2.2, 3.0, 0.25), wood_dark)


func _add_shoji_screen(parent: Node3D, pos: Vector3, glow_mat: Material, lattice_mat: Material, phase: float) -> void:
	_add_box(parent, pos, Vector3(2.4, 2.8, 0.14), glow_mat)
	for mx in [-0.8, -0.25, 0.25, 0.8]:
		_add_box(parent, pos + Vector3(mx, 0.0, 0.08), Vector3(0.08, 2.8, 0.08), lattice_mat)
	for my in [-0.8, 0.0, 0.8]:
		_add_box(parent, pos + Vector3(0.0, my, 0.08), Vector3(2.4, 0.08, 0.08), lattice_mat)

	var light := OmniLight3D.new()
	light.position = pos + Vector3(0.0, 0.2, 1.4)
	light.light_color = Color(0.98, 0.96, 0.92)
	light.light_energy = 2.8
	light.omni_range = 9.5
	light.shadow_enabled = true
	parent.add_child(light)
	_flicker_lights.append({"light": light, "base_energy": 2.8, "phase": phase})


func _build_torii_gate() -> void:
	var torii := Node3D.new()
	torii.position = Vector3(0.0, 0.0, 5.2)
	add_child(torii)

	var vermilion := _make_mat(Color(0.90, 0.14, 0.14), 0.55, Color(0.82, 0.10, 0.10), 0.45)
	var base_stone := _make_mat(Color(0.24, 0.24, 0.26), 0.85)
	var cap_dark := _make_mat(Color(0.14, 0.14, 0.16), 0.75)

	# Two main Torii pillars (Hashira) + stone bases (Kamebara)
	for px in [-2.1, 2.1]:
		_add_box(torii, Vector3(px, 0.35, 0.0), Vector3(0.65, 0.7, 0.65), base_stone, Vector3.ZERO, true)
		var col_mesh := CylinderMesh.new()
		col_mesh.top_radius = 0.22
		col_mesh.bottom_radius = 0.26
		col_mesh.height = 4.2
		var inst := MeshInstance3D.new()
		inst.mesh = col_mesh
		inst.material_override = vermilion
		inst.position = Vector3(px, 2.4, 0.0)
		torii.add_child(inst)

	# Lower tie beam (Nuki) & upper curved lintel (Kasagi)
	_add_box(torii, Vector3(0.0, 3.65, 0.0), Vector3(5.6, 0.28, 0.28), vermilion)
	_add_box(torii, Vector3(0.0, 4.45, 0.0), Vector3(6.6, 0.36, 0.46), vermilion)
	_add_box(torii, Vector3(0.0, 4.68, 0.0), Vector3(6.8, 0.18, 0.52), cap_dark)
	for ex in [-3.4, 3.4]:
		_add_box(torii, Vector3(ex, 4.60, 0.0), Vector3(0.75, 0.30, 0.48), vermilion, Vector3(0.0, 0.0, 14.0 if ex > 0 else -14.0))
	# Central tablet (Gakuzuka)
	_add_box(torii, Vector3(0.0, 4.05, 0.05), Vector3(0.55, 0.65, 0.22), cap_dark)


func _build_oriental_fence() -> void:
	var fence := Node3D.new()
	fence.position = Vector3(0.0, 0.0, 5.2)
	add_child(fence)

	var curb_mat := _make_mat(Color(0.42, 0.42, 0.45), 0.82)
	var bamboo_mat := _make_mat(Color(0.56, 0.56, 0.60), 0.68)
	var lantern_stone := _make_mat(Color(0.66, 0.66, 0.70), 0.72)
	var lantern_glow := _make_mat(Color(1.0, 0.85, 0.35), 0.2, Color(1.0, 0.78, 0.22), 3.0)

	for seg_x in [-7.1, 7.1]:
		_add_box(fence, Vector3(seg_x, 0.17, 0.0), Vector3(9.0, 0.34, 0.32), curb_mat, Vector3.ZERO, true)
		_add_box(fence, Vector3(seg_x, 0.55, 0.0), Vector3(8.9, 0.14, 0.14), bamboo_mat)
		_add_box(fence, Vector3(seg_x, 1.05, 0.0), Vector3(8.9, 0.14, 0.14), bamboo_mat)
		_add_box(fence, Vector3(seg_x, 1.50, 0.0), Vector3(8.9, 0.14, 0.14), bamboo_mat)

	for i in range(-22, 23):
		var px := float(i) * 0.52
		if absf(px) < 2.3:
			continue
		_add_box(fence, Vector3(px, 0.98, 0.0), Vector3(0.11, 1.68, 0.11), bamboo_mat)

	# Stone Tōrō lanterns
	var idx := 0
	for gx in [-3.1, 3.1, -7.2, 7.2, -11.5, 11.5]:
		_add_box(fence, Vector3(gx, 0.95, 0.0), Vector3(0.36, 1.9, 0.36), lantern_stone, Vector3.ZERO, true)
		_add_box(fence, Vector3(gx, 2.05, 0.0), Vector3(0.30, 0.30, 0.30), lantern_glow)
		_add_box(fence, Vector3(gx, 2.32, 0.0), Vector3(0.62, 0.18, 0.62), lantern_stone)
		var lantern_light := OmniLight3D.new()
		lantern_light.position = Vector3(gx, 2.15, 0.0)
		lantern_light.light_color = Color(0.98, 0.95, 0.88)
		lantern_light.light_energy = 1.25
		lantern_light.omni_range = 5.2
		fence.add_child(lantern_light)
		_flicker_lights.append({"light": lantern_light, "base_energy": 1.25, "phase": 4.0 + float(idx) * 1.7})
		idx += 1


func _create_grass_tuft_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var angles := [0.0, 2.094, 4.188]
	for a in angles:
		var ca := cos(a)
		var sa := sin(a)
		var w := 0.075
		var h := 0.62
		var lean := 0.12

		st.set_normal(Vector3(sa, 0.3, -ca).normalized())
		st.add_vertex(Vector3(-w * ca, 0.0, -w * sa))
		st.add_vertex(Vector3(w * ca, 0.0, w * sa))
		st.add_vertex(Vector3(-lean * sa, h, lean * ca))

	return st.commit()


func _build_grass_field() -> void:
	var tuft_mesh := _create_grass_tuft_mesh()
	var grass_mat := _make_foliage_mat(
		Color(0.10, 0.10, 0.10),
		Color(0.36, 0.36, 0.36),
		true,
		0.34,
		2.2
	)

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = tuft_mesh

	var rng := RandomNumberGenerator.new()
	rng.seed = 42069
	var transforms: Array[Transform3D] = []

	for _i in range(9500):
		var gx := rng.randf_range(-26.0, 26.0)
		var gz := rng.randf_range(-22.0, 24.0)
		if absf(gx) < 11.6 and gz > -6.5 and gz < 5.4:
			continue
		if absf(gx) < 11.5 and gz <= -4.8 and gz >= -12.5:
			continue
		if Vector2(gx + 1.5, gz - 11.5).length() < 3.7:
			continue

		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU))
		var s := rng.randf_range(0.75, 1.55)
		basis = basis.scaled(Vector3(s, s * rng.randf_range(0.8, 1.35), s))
		transforms.append(Transform3D(basis, Vector3(gx, 0.0, gz)))
		if transforms.size() >= 6000:
			break

	mm.instance_count = transforms.size()
	for idx in range(transforms.size()):
		mm.set_instance_transform(idx, transforms[idx])

	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = grass_mat
	add_child(mmi)


func _build_wildflower_patches() -> void:
	var tuft_mesh := _create_grass_tuft_mesh()
	var flower_mat := _make_foliage_mat(
		Color(0.55, 0.55, 0.55),
		Color(0.85, 0.85, 0.85),
		true,
		0.25,
		2.0
	)

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = tuft_mesh

	var patch_centers := [
		Vector3(-4.5, 0.0, 8.2),
		Vector3(3.2, 0.0, 9.8),
		Vector3(6.8, 0.0, 7.6),
		Vector3(-8.2, 0.0, 10.4),
	]

	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var transforms: Array[Transform3D] = []
	for center in patch_centers:
		for _j in range(18):
			var offset := Vector3(rng.randf_range(-0.65, 0.65), 0.0, rng.randf_range(-0.65, 0.65))
			var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(0.75, 0.65, 0.75))
			transforms.append(Transform3D(basis, center + offset))

	mm.instance_count = transforms.size()
	for idx in range(transforms.size()):
		mm.set_instance_transform(idx, transforms[idx])

	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = flower_mat
	add_child(mmi)


func _build_meadow_hollow() -> void:
	var rim_inst := MeshInstance3D.new()
	var rim := CylinderMesh.new()
	rim.top_radius = 3.55
	rim.bottom_radius = 3.75
	rim.height = 0.05
	rim.radial_segments = 24
	rim_inst.mesh = rim
	rim_inst.material_override = _make_mat(Color(0.10, 0.10, 0.11), 0.92)
	rim_inst.position = Vector3(-1.5, 0.015, 11.5)
	add_child(rim_inst)

	var pool_inst := MeshInstance3D.new()
	var pool := CylinderMesh.new()
	pool.top_radius = 3.25
	pool.bottom_radius = 3.25
	pool.height = 0.06
	pool.radial_segments = 24
	pool_inst.mesh = pool
	pool_inst.material_override = _make_mat(Color(0.03, 0.03, 0.035), 0.25)
	pool_inst.position = Vector3(-1.5, 0.025, 11.5)
	add_child(pool_inst)


func _build_tree(pos: Vector3) -> void:
	var tree := Node3D.new()
	tree.position = pos
	add_child(tree)

	var trunk_mat := _make_mat(Color(0.10, 0.09, 0.09), 0.95)
	var leaf_mat := _make_foliage_mat(
		Color(0.14, 0.14, 0.15),
		Color(0.76, 0.76, 0.80),
		false,
		0.18,
		1.6
	)

	_add_box(tree, Vector3(0.0, 1.8, 0.0), Vector3(0.55, 3.6, 0.55), trunk_mat, Vector3.ZERO, true)
	_add_box(tree, Vector3(-0.7, 3.2, 0.4), Vector3(0.24, 1.8, 0.24), trunk_mat, Vector3(22.0, 0.0, 32.0))
	_add_box(tree, Vector3(0.75, 3.4, -0.3), Vector3(0.24, 1.8, 0.24), trunk_mat, Vector3(-18.0, 0.0, -34.0))
	_add_box(tree, Vector3(0.1, 3.5, -0.6), Vector3(0.22, 1.6, 0.22), trunk_mat, Vector3(-28.0, 0.0, 10.0))

	var leaf_mesh := SphereMesh.new()
	leaf_mesh.radius = 0.42
	leaf_mesh.height = 0.72
	leaf_mesh.radial_segments = 6
	leaf_mesh.rings = 4

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = leaf_mesh
	mm.instance_count = 70

	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(pos.x * 100.0 + pos.z * 17.0)) + 13
	for i in range(70):
		var theta := rng.randf_range(0.0, TAU)
		var phi := rng.randf_range(-0.4, 1.2)
		var r := rng.randf_range(0.5, 2.35)
		var offset := Vector3(
			cos(theta) * cos(phi) * r,
			4.3 + sin(phi) * r * 0.78,
			sin(theta) * cos(phi) * r
		)
		var s := rng.randf_range(0.65, 1.35)
		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(s, s, s))
		mm.set_instance_transform(i, Transform3D(basis, offset))

	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = leaf_mat
	tree.add_child(mmi)
