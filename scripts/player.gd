extends CharacterBody3D

const HANBOK_SHADER := preload("res://shaders/hanbok_folds.gdshader")

@export var move_speed: float = 6.2
@export var mount_speed: float = 11.2
@export var dash_speed: float = 20.0
@export var dash_duration: float = 0.17
@export var dash_cooldown: float = 0.60
@export var zoom_step: float = 1.5
@export var min_zoom: float = 6.5
@export var max_zoom: float = 24.0

@onready var camera: Camera3D = $CameraPivot/Camera3D
@onready var ascii_overlay: ColorRect = get_node_or_null("../PostProcessLayer/AsciiOverlay")
@onready var hud: CanvasLayer = get_node_or_null("../HUDLayer")

var max_hp: float = 100.0
var hp: float = 100.0
var max_stamina: float = 100.0
var stamina: float = 100.0
var _invuln_timer: float = 0.0

var _is_mounted: bool = false
var _mount_root: Node3D
var _horse_leg_pivots: Array[Node3D] = []
var _hoof_particles: GPUParticles3D
var _gallop_time: float = 0.0

var _visual_root: Node3D
var _body_pivot: Node3D
var _left_arm_pivot: Node3D
var _right_arm_pivot: Node3D
var _left_leg_pivot: Node3D
var _right_leg_pivot: Node3D
var _coat_panels: Array[Node3D] = []
var _sword_pivot: Node3D
var _sword_blade_mat: StandardMaterial3D
var _sword_particles: GPUParticles3D
var _dash_burst_particles: GPUParticles3D
var _slash_arc: MeshInstance3D
var _slash_mat: StandardMaterial3D
var _aura_light: OmniLight3D

var _ascii_enabled: bool = true
var _walk_time: float = 0.0
var _idle_time: float = 0.0
var _target_zoom: float = 14.0

var _dash_timer: float = 0.0
var _dash_cd_timer: float = 0.0
var _dash_ghost_timer: float = 0.0
var _dash_dir: Vector3 = Vector3.FORWARD
var _charge_hit_ids: Array[int] = []

var _attack_timer: float = 0.0
var _attack_duration: float = 0.20
var _slash_fade_timer: float = 0.0

var _afterimages: Array[Dictionary] = []
var _shockwaves: Array[Dictionary] = []


func _ready() -> void:
	add_to_group("player")
	if camera:
		_target_zoom = camera.size
	_build_character_visual()
	_build_mount_visual()
	_build_sword_particles()
	_build_dash_burst_particles()
	_set_layer_recursive(_visual_root, 2)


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


func _make_hanbok_mat(dark_col: Color, mid_col: Color, rim_col: Color, freq: float = 26.0, rim_pow: float = 1.7) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = HANBOK_SHADER
	mat.set_shader_parameter("dark_col", dark_col)
	mat.set_shader_parameter("mid_col", mid_col)
	mat.set_shader_parameter("rim_col", rim_col)
	mat.set_shader_parameter("fold_freq", freq)
	mat.set_shader_parameter("rim_power", rim_pow)
	return mat


func _add_part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var inst := MeshInstance3D.new()
	inst.mesh = mesh
	inst.material_override = mat
	inst.position = pos
	inst.rotation_degrees = rot_deg
	parent.add_child(inst)
	return inst


func _build_character_visual() -> void:
	_visual_root = Node3D.new()
	_visual_root.scale = Vector3(1.18, 1.24, 1.18)
	add_child(_visual_root)

	_body_pivot = Node3D.new()
	_visual_root.add_child(_body_pivot)

	var robe_mat := _make_hanbok_mat(Color(0.08, 0.08, 0.09), Color(0.34, 0.34, 0.37), Color(0.95, 0.95, 0.98), 26.0, 1.7)
	var skirt_mat := _make_hanbok_mat(Color(0.10, 0.10, 0.11), Color(0.42, 0.42, 0.46), Color(0.96, 0.96, 0.99), 30.0, 1.65)
	var collar_mat := _make_mat(Color(0.88, 0.88, 0.92), 0.55)
	var sash_mat := _make_mat(Color(0.75, 0.75, 0.78), 0.6)
	var skin_pale := _make_mat(Color(0.62, 0.62, 0.65), 0.65)
	var hair_dark := _make_mat(Color(0.06, 0.06, 0.07), 0.88)
	var hat_rim_mat := _make_mat(Color(0.92, 0.92, 0.96), 0.4, Color(0.92, 0.92, 0.96), 0.25)
	var hat_disc_mat := _make_mat(Color(0.24, 0.24, 0.26), 0.78)
	var hat_crown_mat := _make_hanbok_mat(Color(0.08, 0.08, 0.09), Color(0.22, 0.22, 0.24), Color(0.65, 0.65, 0.68), 16.0, 2.2)
	_sword_blade_mat = _make_mat(Color(0.95, 0.95, 0.98), 0.2, Color(0.95, 0.95, 0.98), 0.75)
	var sword_hilt_mat := _make_mat(Color(0.18, 0.18, 0.20), 0.6)

	var leg_box := BoxMesh.new()
	leg_box.size = Vector3(0.11, 0.48, 0.13)
	var boot_box := BoxMesh.new()
	boot_box.size = Vector3(0.13, 0.14, 0.22)

	_left_leg_pivot = Node3D.new()
	_left_leg_pivot.position = Vector3(-0.11, 0.56, 0.0)
	_body_pivot.add_child(_left_leg_pivot)
	_add_part(_left_leg_pivot, leg_box, robe_mat, Vector3(0.0, -0.24, 0.0))
	_add_part(_left_leg_pivot, boot_box, collar_mat, Vector3(0.0, -0.50, 0.04))

	_right_leg_pivot = Node3D.new()
	_right_leg_pivot.position = Vector3(0.11, 0.56, 0.0)
	_body_pivot.add_child(_right_leg_pivot)
	_add_part(_right_leg_pivot, leg_box, robe_mat, Vector3(0.0, -0.24, 0.0))
	_add_part(_right_leg_pivot, boot_box, collar_mat, Vector3(0.0, -0.50, 0.04))

	var upper_robe := CylinderMesh.new()
	upper_robe.top_radius = 0.20
	upper_robe.bottom_radius = 0.25
	upper_robe.height = 0.66
	_add_part(_body_pivot, upper_robe, robe_mat, Vector3(0.0, 1.04, 0.0))

	var shoulders := SphereMesh.new()
	shoulders.radius = 0.26
	shoulders.height = 0.22
	_add_part(_body_pivot, shoulders, robe_mat, Vector3(0.0, 1.32, 0.0))

	var lapel := BoxMesh.new()
	lapel.size = Vector3(0.07, 0.36, 0.24)
	_add_part(_body_pivot, lapel, collar_mat, Vector3(0.04, 1.18, 0.06), Vector3(0.0, 0.0, -22.0))

	var sash := CylinderMesh.new()
	sash.top_radius = 0.245
	sash.bottom_radius = 0.255
	sash.height = 0.09
	_add_part(_body_pivot, sash, sash_mat, Vector3(0.0, 0.74, 0.0))

	var lower_cone := CylinderMesh.new()
	lower_cone.top_radius = 0.24
	lower_cone.bottom_radius = 0.34
	lower_cone.height = 0.62
	_add_part(_body_pivot, lower_cone, skirt_mat, Vector3(0.0, 0.44, 0.0))

	var panel_mesh := BoxMesh.new()
	panel_mesh.size = Vector3(0.22, 0.56, 0.06)
	var panel_configs := [
		[Vector3(0.0, 0.70, -0.20), Vector3(12.0, 0.0, 0.0)],
		[Vector3(-0.20, 0.70, 0.0), Vector3(0.0, 90.0, 10.0)],
		[Vector3(0.20, 0.70, 0.0), Vector3(0.0, -90.0, 10.0)],
		[Vector3(0.0, 0.70, 0.18), Vector3(-8.0, 0.0, 0.0)],
	]
	for idx in range(panel_configs.size()):
		var p_pivot := Node3D.new()
		p_pivot.position = panel_configs[idx][0]
		p_pivot.rotation_degrees = panel_configs[idx][1]
		_body_pivot.add_child(p_pivot)
		_add_part(p_pivot, panel_mesh, skirt_mat, Vector3(0.0, -0.28, 0.0))
		_coat_panels.append(p_pivot)

	var sleeve_mesh := CylinderMesh.new()
	sleeve_mesh.top_radius = 0.08
	sleeve_mesh.bottom_radius = 0.14
	sleeve_mesh.height = 0.50

	_left_arm_pivot = Node3D.new()
	_left_arm_pivot.position = Vector3(-0.25, 1.28, 0.0)
	_body_pivot.add_child(_left_arm_pivot)
	_add_part(_left_arm_pivot, sleeve_mesh, robe_mat, Vector3(0.0, -0.22, 0.0))

	_right_arm_pivot = Node3D.new()
	_right_arm_pivot.position = Vector3(0.25, 1.28, 0.0)
	_body_pivot.add_child(_right_arm_pivot)
	_add_part(_right_arm_pivot, sleeve_mesh, robe_mat, Vector3(0.0, -0.22, 0.0))

	var head := SphereMesh.new()
	head.radius = 0.15
	head.height = 0.32
	_add_part(_body_pivot, head, skin_pale, Vector3(0.0, 1.50, 0.02))

	var hair := BoxMesh.new()
	hair.size = Vector3(0.24, 0.28, 0.14)
	_add_part(_body_pivot, hair, hair_dark, Vector3(0.0, 1.45, -0.08), Vector3(10.0, 0.0, 0.0))

	var brim_torus := TorusMesh.new()
	brim_torus.inner_radius = 0.39
	brim_torus.outer_radius = 0.44
	brim_torus.rings = 24
	brim_torus.ring_segments = 6
	_add_part(_body_pivot, brim_torus, hat_rim_mat, Vector3(0.0, 1.62, 0.0))

	var brim_disc := CylinderMesh.new()
	brim_disc.top_radius = 0.41
	brim_disc.bottom_radius = 0.41
	brim_disc.height = 0.02
	_add_part(_body_pivot, brim_disc, hat_disc_mat, Vector3(0.0, 1.61, 0.0))

	var crown := CylinderMesh.new()
	crown.top_radius = 0.17
	crown.bottom_radius = 0.18
	crown.height = 0.22
	_add_part(_body_pivot, crown, hat_crown_mat, Vector3(0.0, 1.72, 0.0))

	_sword_pivot = Node3D.new()
	_sword_pivot.position = Vector3(0.22, 0.82, 0.04)
	_body_pivot.add_child(_sword_pivot)

	var hilt := CylinderMesh.new()
	hilt.top_radius = 0.03
	hilt.bottom_radius = 0.03
	hilt.height = 0.26
	_add_part(_sword_pivot, hilt, sword_hilt_mat, Vector3(0.0, 0.0, -0.14), Vector3(90.0, 0.0, 0.0))

	var guard := CylinderMesh.new()
	guard.top_radius = 0.08
	guard.bottom_radius = 0.08
	guard.height = 0.025
	_add_part(_sword_pivot, guard, sash_mat, Vector3(0.0, 0.0, 0.0), Vector3(90.0, 0.0, 0.0))

	var blade := BoxMesh.new()
	blade.size = Vector3(0.07, 0.03, 1.62)
	_add_part(_sword_pivot, blade, _sword_blade_mat, Vector3(0.0, 0.0, 0.82))
	_sword_pivot.rotation_degrees = Vector3(24.0, -34.0, 0.0)

	var slash_torus := TorusMesh.new()
	slash_torus.inner_radius = 1.15
	slash_torus.outer_radius = 1.55
	slash_torus.rings = 20
	slash_torus.ring_segments = 6
	_slash_mat = _make_mat(Color(0.95, 0.95, 0.98), 0.2, Color(0.95, 0.95, 0.98), 2.4)
	_slash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_slash_arc = _add_part(_body_pivot, slash_torus, _slash_mat, Vector3(0.0, 0.95, 0.35), Vector3(0.0, 0.0, 8.0))
	_slash_arc.scale = Vector3(1.0, 0.25, 1.0)
	_slash_arc.visible = false

	_aura_light = OmniLight3D.new()
	_aura_light.position = Vector3(0.0, 1.5, 0.0)
	_aura_light.light_color = Color(0.95, 0.96, 1.0)
	_aura_light.light_energy = 1.35
	_aura_light.omni_range = 5.5
	_visual_root.add_child(_aura_light)


func _build_mount_visual() -> void:
	# Warhorse Kurogane inspired by ansenjeo: dark/silver steed, royal-blue saddle, fiery golden hooves
	_mount_root = Node3D.new()
	_mount_root.visible = false
	_visual_root.add_child(_mount_root)

	var horse_body_mat := _make_hanbok_mat(Color(0.10, 0.10, 0.12), Color(0.45, 0.45, 0.48), Color(0.92, 0.92, 0.96), 18.0, 1.8)
	var mane_silver := _make_mat(Color(0.88, 0.88, 0.92), 0.65)
	var saddle_blue := _make_mat(Color(0.10, 0.22, 0.92), 0.5, Color(0.08, 0.18, 0.85), 0.75)
	var gold_trim := _make_mat(Color(0.98, 0.76, 0.14), 0.35, Color(0.95, 0.68, 0.10), 1.4)
	var hoof_fire := _make_mat(Color(1.0, 0.58, 0.08), 0.2, Color(1.0, 0.52, 0.05), 2.8)

	# Horse barrel & chest
	var barrel := CylinderMesh.new()
	barrel.top_radius = 0.36
	barrel.bottom_radius = 0.38
	barrel.height = 1.48
	_add_part(_mount_root, barrel, horse_body_mat, Vector3(0.0, 0.98, 0.0), Vector3(90.0, 0.0, 0.0))

	# Neck & head
	var neck := CylinderMesh.new()
	neck.top_radius = 0.16
	neck.bottom_radius = 0.26
	neck.height = 0.82
	_add_part(_mount_root, neck, horse_body_mat, Vector3(0.0, 1.38, 0.72), Vector3(38.0, 0.0, 0.0))

	var head := BoxMesh.new()
	head.size = Vector3(0.24, 0.28, 0.56)
	_add_part(_mount_root, head, horse_body_mat, Vector3(0.0, 1.66, 1.02), Vector3(26.0, 0.0, 0.0))

	# Flowing silver mane & tail
	var mane := BoxMesh.new()
	mane.size = Vector3(0.10, 0.76, 0.18)
	_add_part(_mount_root, mane, mane_silver, Vector3(0.0, 1.46, 0.62), Vector3(38.0, 0.0, 0.0))

	var tail := CylinderMesh.new()
	tail.top_radius = 0.07
	tail.bottom_radius = 0.16
	tail.height = 0.88
	_add_part(_mount_root, tail, mane_silver, Vector3(0.0, 0.88, -0.88), Vector3(-28.0, 0.0, 0.0))

	# Royal-blue saddlecloth & golden stirrups
	var saddle := BoxMesh.new()
	saddle.size = Vector3(0.78, 0.52, 0.72)
	_add_part(_mount_root, saddle, saddle_blue, Vector3(0.0, 1.05, 0.0))

	var stirrup := BoxMesh.new()
	stirrup.size = Vector3(0.06, 0.34, 0.14)
	_add_part(_mount_root, stirrup, gold_trim, Vector3(-0.42, 0.80, 0.05))
	_add_part(_mount_root, stirrup, gold_trim, Vector3(0.42, 0.80, 0.05))

	# 4 articulated galloping legs + fiery golden hooves
	var leg_mesh := CylinderMesh.new()
	leg_mesh.top_radius = 0.09
	leg_mesh.bottom_radius = 0.06
	leg_mesh.height = 0.74
	var hoof_mesh := CylinderMesh.new()
	hoof_mesh.top_radius = 0.08
	hoof_mesh.bottom_radius = 0.10
	hoof_mesh.height = 0.18

	var leg_offsets := [
		Vector3(-0.22, 0.82, 0.52),
		Vector3(0.22, 0.82, 0.52),
		Vector3(-0.22, 0.82, -0.52),
		Vector3(0.22, 0.82, -0.52),
	]
	for pos in leg_offsets:
		var lp := Node3D.new()
		lp.position = pos
		_mount_root.add_child(lp)
		_add_part(lp, leg_mesh, horse_body_mat, Vector3(0.0, -0.37, 0.0))
		_add_part(lp, hoof_mesh, hoof_fire, Vector3(0.0, -0.74, 0.0))
		_horse_leg_pivots.append(lp)

	# Fiery golden hoof-sparks GPUParticles3D
	_hoof_particles = GPUParticles3D.new()
	_hoof_particles.position = Vector3(0.0, 0.15, 0.0)
	_hoof_particles.amount = 22
	_hoof_particles.lifetime = 0.45
	_hoof_particles.local_coords = false
	_hoof_particles.emitting = false
	_hoof_particles.layers = 2

	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.85, 0.18, 1.0))
	grad.add_point(0.55, Color(1.0, 0.38, 0.05, 0.95))
	grad.set_color(1, Color(0.85, 0.10, 0.0, 0.0))
	var ramp := GradientTexture1D.new()
	ramp.gradient = grad

	var hmat := ParticleProcessMaterial.new()
	hmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	hmat.emission_box_extents = Vector3(0.32, 0.08, 0.62)
	hmat.gravity = Vector3(0.0, 1.2, 0.0)
	hmat.initial_velocity_min = 0.4
	hmat.initial_velocity_max = 1.1
	hmat.color_ramp = ramp
	_hoof_particles.process_material = hmat

	var spark := BoxMesh.new()
	spark.size = Vector3(0.09, 0.09, 0.09)
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.vertex_color_use_as_albedo = true
	spark.material = smat
	_hoof_particles.draw_pass_1 = spark
	_mount_root.add_child(_hoof_particles)


func _build_sword_particles() -> void:
	_sword_particles = GPUParticles3D.new()
	_sword_particles.position = Vector3(0.0, 0.0, 0.82)
	_sword_particles.amount = 18
	_sword_particles.lifetime = 0.65
	_sword_particles.local_coords = false
	_sword_particles.layers = 2

	var grad := Gradient.new()
	grad.set_color(0, Color(0.0, 0.92, 1.0, 1.0))
	grad.add_point(0.38, Color(1.0, 0.15, 0.85, 1.0))
	grad.add_point(0.75, Color(1.0, 0.65, 0.05, 0.95))
	grad.set_color(1, Color(1.0, 0.35, 0.0, 0.0))
	var ramp := GradientTexture1D.new()
	ramp.gradient = grad

	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(0.05, 0.05, 0.72)
	pmat.gravity = Vector3(0.0, 0.65, 0.0)
	pmat.spread = 150.0
	pmat.initial_velocity_min = 0.35
	pmat.initial_velocity_max = 1.05
	pmat.turbulence_enabled = true
	pmat.turbulence_noise_strength = 1.35
	pmat.color_ramp = ramp
	_sword_particles.process_material = pmat

	var spark_mesh := BoxMesh.new()
	spark_mesh.size = Vector3(0.10, 0.10, 0.10)
	var spark_mat := StandardMaterial3D.new()
	spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_mat.vertex_color_use_as_albedo = true
	spark_mesh.material = spark_mat
	_sword_particles.draw_pass_1 = spark_mesh

	_sword_pivot.add_child(_sword_particles)


func _build_dash_burst_particles() -> void:
	_dash_burst_particles = GPUParticles3D.new()
	_dash_burst_particles.position = Vector3(0.0, 0.9, 0.0)
	_dash_burst_particles.amount = 24
	_dash_burst_particles.lifetime = 0.36
	_dash_burst_particles.one_shot = true
	_dash_burst_particles.explosiveness = 0.92
	_dash_burst_particles.emitting = false
	_dash_burst_particles.local_coords = false
	_dash_burst_particles.layers = 2

	var grad := Gradient.new()
	grad.set_color(0, Color(0.0, 0.95, 1.0, 1.0))
	grad.add_point(0.40, Color(1.0, 0.15, 0.85, 1.0))
	grad.add_point(0.75, Color(1.0, 0.68, 0.05, 0.90))
	grad.set_color(1, Color(0.75, 0.10, 0.95, 0.0))
	var ramp := GradientTexture1D.new()
	ramp.gradient = grad

	var dmat := ParticleProcessMaterial.new()
	dmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	dmat.emission_box_extents = Vector3(0.25, 0.55, 0.25)
	dmat.gravity = Vector3(0.0, 0.2, 0.0)
	dmat.spread = 34.0
	dmat.initial_velocity_min = 3.8
	dmat.initial_velocity_max = 7.8
	dmat.color_ramp = ramp
	_dash_burst_particles.process_material = dmat

	var streak_mesh := BoxMesh.new()
	streak_mesh.size = Vector3(0.11, 0.11, 0.22)
	var streak_mat := StandardMaterial3D.new()
	streak_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	streak_mat.vertex_color_use_as_albedo = true
	streak_mesh.material = streak_mat
	_dash_burst_particles.draw_pass_1 = streak_mesh

	add_child(_dash_burst_particles)


func _spawn_dash_afterimage() -> void:
	if not get_parent():
		return
	var ghost := Node3D.new()
	ghost.global_transform = _visual_root.global_transform
	ghost.rotation.y = _visual_root.rotation.y
	get_parent().add_child(ghost)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.82, 0.82, 0.86, 0.72)
	mat.emission_enabled = true
	mat.emission = Color(0.82, 0.82, 0.86)
	mat.emission_energy_multiplier = 1.8
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var cloak := CylinderMesh.new()
	cloak.top_radius = 0.20
	cloak.bottom_radius = 0.32
	cloak.height = 1.25
	_add_part(ghost, cloak, mat, Vector3(0.0, 0.75 + (1.1 if _is_mounted else 0.0), 0.0), Vector3(16.0, 0.0, 0.0))

	_set_layer_recursive(ghost, 2)
	_afterimages.append({"node": ghost, "mat": mat, "life": 0.28, "max_life": 0.28})


func _spawn_dash_ring() -> void:
	if not get_parent():
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.88, 0.88, 0.92, 0.85)
	mat.emission_enabled = true
	mat.emission = Color(0.88, 0.88, 0.92)
	mat.emission_energy_multiplier = 2.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var torus := TorusMesh.new()
	torus.inner_radius = 0.42
	torus.outer_radius = 0.62
	torus.rings = 20
	torus.ring_segments = 6

	var ring := MeshInstance3D.new()
	ring.mesh = torus
	ring.material_override = mat
	ring.layers = 2
	ring.scale = Vector3(0.4, 0.4, 0.4)
	get_parent().add_child(ring)
	ring.global_position = global_position + Vector3(0.0, 0.15, 0.0)

	_shockwaves.append({"node": ring, "mat": mat, "life": 0.22, "max_life": 0.22})


func _update_ephemeral_fx(delta: float) -> void:
	for i in range(_afterimages.size() - 1, -1, -1):
		var item: Dictionary = _afterimages[i]
		item["life"] -= delta
		if item["life"] <= 0.0:
			(item["node"] as Node3D).queue_free()
			_afterimages.remove_at(i)
		else:
			var t: float = item["life"] / item["max_life"]
			(item["mat"] as StandardMaterial3D).albedo_color.a = 0.72 * t
			(item["mat"] as StandardMaterial3D).emission_energy_multiplier = 1.8 * t
			(item["node"] as Node3D).scale = Vector3.ONE * (0.85 + 0.25 * t)

	for i in range(_shockwaves.size() - 1, -1, -1):
		var item: Dictionary = _shockwaves[i]
		item["life"] -= delta
		if item["life"] <= 0.0:
			(item["node"] as Node3D).queue_free()
			_shockwaves.remove_at(i)
		else:
			var progress: float = 1.0 - (item["life"] / item["max_life"])
			var s := lerpf(0.4, 2.2, progress)
			(item["node"] as Node3D).scale = Vector3(s, 0.4, s)
			(item["mat"] as StandardMaterial3D).albedo_color.a = 0.85 * (1.0 - progress)


func toggle_mount() -> void:
	_is_mounted = not _is_mounted
	_mount_root.visible = _is_mounted
	_hoof_particles.emitting = _is_mounted
	_spawn_dash_ring()


func _perform_slash_hit() -> void:
	var qm := get_tree().get_first_node_in_group("quest_manager") as QuestManager
	var dmg := 24.0 + (float(qm.level) * 4.0 if qm else 0.0)
	var forward := Vector3(sin(_visual_root.rotation.y), 0.0, cos(_visual_root.rotation.y)).normalized()

	for z in get_tree().get_nodes_in_group("zombies"):
		if not is_instance_valid(z):
			continue
		var to_z := (z as Node3D).global_position - global_position
		to_z.y = 0.0
		var dist := to_z.length()
		if dist <= 3.3:
			if dist < 0.8 or forward.dot(to_z.normalized()) > -0.15:
				z.call("take_damage", dmg, to_z if dist > 0.1 else forward)


func take_damage(amount: float) -> void:
	if _invuln_timer > 0.0:
		return
	hp = maxf(hp - amount, 0.0)
	_invuln_timer = 0.45
	if hp <= 0.0:
		hp = max_hp
		global_position = Vector3(-1.0, 0.85, 0.5)
		if hud and hud.has_method("show_banner"):
			hud.call("show_banner", "Você retornou ao Santuário!")


func _handle_interact() -> void:
	if hud and hud.has_method("is_dialogue_open") and hud.call("is_dialogue_open"):
		hud.call("advance_dialogue")
		return

	var sensei := get_tree().get_first_node_in_group("npc_sensei") as NpcSensei
	if sensei and global_position.distance_to(sensei.global_position) <= sensei.interact_radius:
		var qm := get_tree().get_first_node_in_group("quest_manager") as QuestManager
		if qm and hud and hud.has_method("open_dialogue"):
			var dlg := qm.on_npc_interact()
			hud.call("open_dialogue", dlg["speaker"], dlg["lines"])
			return

	var hm := get_tree().get_first_node_in_group("horde_manager") as HordeManager
	if hm:
		var relic_id := hm.get_nearest_relic(global_position, 2.8)
		if relic_id >= 0:
			hm.collect_relic(relic_id)
			hp = minf(hp + 20.0, max_hp)


func _update_interact_prompt() -> void:
	if not hud or not hud.has_method("set_interact_prompt"):
		return
	if hud.has_method("is_dialogue_open") and hud.call("is_dialogue_open"):
		hud.call("set_interact_prompt", "")
		return

	var sensei := get_tree().get_first_node_in_group("npc_sensei") as NpcSensei
	if sensei and global_position.distance_to(sensei.global_position) <= sensei.interact_radius:
		hud.call("set_interact_prompt", "Pressione [F] para falar com Monge Kenji")
		return

	var hm := get_tree().get_first_node_in_group("horde_manager") as HordeManager
	if hm and hm.get_nearest_relic(global_position, 2.8) >= 0:
		hud.call("set_interact_prompt", "Pressione [F] para coletar Relíquia Ancestral")
		return

	hud.call("set_interact_prompt", "")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_ascii"):
		_ascii_enabled = not _ascii_enabled
		if ascii_overlay and ascii_overlay.material is ShaderMaterial:
			(ascii_overlay.material as ShaderMaterial).set_shader_parameter("enabled", _ascii_enabled)

	if event.is_action_pressed("interact"):
		_handle_interact()
		return

	if event.is_action_pressed("mount"):
		toggle_mount()
		return

	if hud and hud.has_method("is_dialogue_open") and hud.call("is_dialogue_open"):
		if event.is_action_pressed("dash"):
			hud.call("advance_dialogue")
		return

	if event.is_action_pressed("attack") and _attack_timer <= 0.0:
		_attack_timer = _attack_duration
		_slash_fade_timer = 0.16
		_slash_arc.visible = true
		_slash_mat.albedo_color.a = 0.92
		_perform_slash_hit()

	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_target_zoom = clampf(_target_zoom - zoom_step, min_zoom, max_zoom)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_target_zoom = clampf(_target_zoom + zoom_step, min_zoom, max_zoom)


func _physics_process(delta: float) -> void:
	_dash_cd_timer = maxf(_dash_cd_timer - delta, 0.0)
	_invuln_timer = maxf(_invuln_timer - delta, 0.0)
	_idle_time += delta
	stamina = minf(stamina + 26.0 * delta, max_stamina)
	_update_ephemeral_fx(delta)
	_update_interact_prompt()

	if hud and hud.has_method("update_player_bars"):
		hud.call("update_player_bars", hp, max_hp, stamina, max_stamina, _is_mounted)

	if camera:
		camera.size = lerpf(camera.size, _target_zoom, delta * 9.0)

	_sword_blade_mat.emission = Color(0.95, 0.95, 0.98)
	_sword_blade_mat.emission_energy_multiplier = 1.8 if _attack_timer > 0.0 else 0.75

	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var screen_right := Vector3(1.0, 0.0, -1.0).normalized()
	var screen_down := Vector3(1.0, 0.0, 1.0).normalized()
	var move_dir := (screen_right * input_dir.x + screen_down * input_dir.y).normalized()

	var dialogue_open: bool = hud != null and hud.has_method("is_dialogue_open") and bool(hud.call("is_dialogue_open"))
	if dialogue_open:
		move_dir = Vector3.ZERO

	if not dialogue_open and Input.is_action_just_pressed("dash") and _dash_cd_timer <= 0.0 and _dash_timer <= 0.0 and stamina >= 25.0:
		stamina -= 25.0
		_dash_timer = dash_duration
		_dash_cd_timer = dash_cooldown
		_dash_ghost_timer = 0.0
		_charge_hit_ids.clear()
		if move_dir.length() > 0.01:
			_dash_dir = move_dir
		else:
			_dash_dir = Vector3(sin(_visual_root.rotation.y), 0.0, cos(_visual_root.rotation.y)).normalized()

		if camera:
			camera.size = clampf(_target_zoom - 0.5, min_zoom, max_zoom)
		(_dash_burst_particles.process_material as ParticleProcessMaterial).direction = -_dash_dir + Vector3(0.0, 0.15, 0.0)
		_dash_burst_particles.restart()
		_dash_burst_particles.emitting = true
		_spawn_dash_ring()
		_spawn_dash_afterimage()

	var active_speed := mount_speed if _is_mounted else move_speed
	var mount_y := 1.15 if _is_mounted else 0.0
	var is_moving := false

	if _dash_timer > 0.0:
		_dash_timer -= delta
		_dash_ghost_timer += delta
		if _dash_ghost_timer >= 0.045:
			_dash_ghost_timer = 0.0
			_spawn_dash_afterimage()
		var burst_speed := dash_speed * (1.28 if _is_mounted else 1.0)
		velocity.x = _dash_dir.x * burst_speed
		velocity.z = _dash_dir.z * burst_speed
		_visual_root.rotation.y = atan2(_dash_dir.x, _dash_dir.z)
		_body_pivot.rotation.x = lerpf(_body_pivot.rotation.x, 0.42, delta * 24.0)
		_body_pivot.scale = _body_pivot.scale.lerp(Vector3(0.90, 0.92, 1.24), delta * 22.0)
		_body_pivot.position.y = mount_y
		is_moving = true
		if _is_mounted:
			for z in get_tree().get_nodes_in_group("zombies"):
				if is_instance_valid(z) and not (z.get_instance_id() in _charge_hit_ids):
					var to_z := (z as Node3D).global_position - global_position
					to_z.y = 0.0
					if to_z.length() <= 2.4:
						_charge_hit_ids.append(z.get_instance_id())
						z.call("take_damage", 26.0, _dash_dir)
	elif move_dir.length() > 0.01:
		velocity.x = move_dir.x * active_speed
		velocity.z = move_dir.z * active_speed
		var target_angle := atan2(move_dir.x, move_dir.z)
		_visual_root.rotation.y = lerp_angle(_visual_root.rotation.y, target_angle, delta * 12.0)
		_body_pivot.rotation.x = lerpf(_body_pivot.rotation.x, 0.08, delta * 10.0)
		_body_pivot.scale = _body_pivot.scale.lerp(Vector3.ONE, delta * 14.0)
		_walk_time += delta * (14.0 if _is_mounted else 11.0)
		_body_pivot.position.y = mount_y + absf(sin(_walk_time)) * (0.09 if _is_mounted else 0.06)
		is_moving = true
	else:
		velocity.x = move_toward(velocity.x, 0.0, active_speed * 10.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, active_speed * 10.0 * delta)
		_body_pivot.rotation.x = lerpf(_body_pivot.rotation.x, 0.0, delta * 10.0)
		_body_pivot.scale = _body_pivot.scale.lerp(Vector3.ONE, delta * 14.0)
		_body_pivot.position.y = mount_y + sin(_idle_time * 2.4) * 0.02

	if _is_mounted:
		if is_moving:
			_gallop_time += delta * 15.0
			for idx in range(_horse_leg_pivots.size()):
				var phase := 0.0 if idx < 2 else PI
				_horse_leg_pivots[idx].rotation.x = sin(_gallop_time + phase + float(idx % 2) * 0.3) * 0.68
		else:
			for lp in _horse_leg_pivots:
				lp.rotation.x = lerpf(lp.rotation.x, 0.0, delta * 10.0)

	if _dash_timer > 0.0:
		_left_arm_pivot.rotation.x = lerpf(_left_arm_pivot.rotation.x, 0.75, delta * 20.0)
		_right_arm_pivot.rotation.x = lerpf(_right_arm_pivot.rotation.x, 0.75, delta * 20.0)
		_left_leg_pivot.rotation.x = lerpf(_left_leg_pivot.rotation.x, 0.45, delta * 20.0)
		_right_leg_pivot.rotation.x = lerpf(_right_leg_pivot.rotation.x, -0.45, delta * 20.0)
		for idx in range(_coat_panels.size()):
			_coat_panels[idx].rotation.x = lerpf(_coat_panels[idx].rotation.x, 0.52, delta * 18.0)
	elif is_moving and not _is_mounted:
		var stride := sin(_walk_time) * 0.55
		_left_leg_pivot.rotation.x = stride
		_right_leg_pivot.rotation.x = -stride
		_left_arm_pivot.rotation.x = -stride * 0.7
		_right_arm_pivot.rotation.x = stride * 0.7
		for idx in range(_coat_panels.size()):
			_coat_panels[idx].rotation.x = lerpf(_coat_panels[idx].rotation.x, 0.28 + sin(_walk_time + float(idx)) * 0.08, delta * 12.0)
	else:
		_left_leg_pivot.rotation.x = lerpf(_left_leg_pivot.rotation.x, 0.25 if _is_mounted else 0.0, delta * 10.0)
		_right_leg_pivot.rotation.x = lerpf(_right_leg_pivot.rotation.x, 0.25 if _is_mounted else 0.0, delta * 10.0)
		_left_arm_pivot.rotation.x = lerpf(_left_arm_pivot.rotation.x, sin(_idle_time * 2.0) * 0.04, delta * 8.0)
		_right_arm_pivot.rotation.x = lerpf(_right_arm_pivot.rotation.x, -sin(_idle_time * 2.0) * 0.04, delta * 8.0)
		for idx in range(_coat_panels.size()):
			_coat_panels[idx].rotation.x = lerpf(_coat_panels[idx].rotation.x, 0.06 + sin(_idle_time * 1.8 + float(idx)) * 0.03, delta * 8.0)

	if _attack_timer > 0.0:
		_attack_timer = maxf(_attack_timer - delta, 0.0)
		var progress := 1.0 - (_attack_timer / _attack_duration)
		_sword_pivot.rotation.y = lerpf(-1.9, 1.5, progress)
		_sword_pivot.rotation.x = lerpf(-0.35, 0.25, progress)
		_aura_light.light_energy = 2.6
	elif _dash_timer > 0.0:
		_sword_pivot.rotation.y = lerp_angle(_sword_pivot.rotation.y, deg_to_rad(-65.0), delta * 18.0)
		_sword_pivot.rotation.x = lerpf(_sword_pivot.rotation.x, deg_to_rad(-22.0), delta * 18.0)
		_aura_light.light_energy = 2.4
	else:
		_sword_pivot.rotation.y = lerp_angle(_sword_pivot.rotation.y, deg_to_rad(-34.0), delta * 14.0)
		_sword_pivot.rotation.x = lerpf(_sword_pivot.rotation.x, deg_to_rad(24.0), delta * 14.0)
		var target_aura := 1.35 + sin(_idle_time * 2.4) * 0.08
		_aura_light.light_energy = lerpf(_aura_light.light_energy, target_aura, delta * 10.0)

	if _slash_fade_timer > 0.0:
		_slash_fade_timer = maxf(_slash_fade_timer - delta, 0.0)
		_slash_mat.albedo_color.a = _slash_fade_timer / 0.16
		if _slash_fade_timer <= 0.0:
			_slash_arc.visible = false

	move_and_slide()
