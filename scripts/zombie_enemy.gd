class_name ZombieEnemy
extends CharacterBody3D

@export var is_boss: bool = false

var max_hp: float = 45.0
var hp: float = 45.0
var move_speed: float = 2.65
var attack_damage: float = 12.0
var aggro_range: float = 22.0

var quest_manager: QuestManager
var _player: Node3D
var _visual_root: Node3D
var _left_arm: Node3D
var _right_arm: Node3D
var _hit_flash_timer: float = 0.0
var _attack_cd: float = 0.0
var _swing_timer: float = 0.0
var _knockback_vel: Vector3 = Vector3.ZERO
var _shamble_phase: float = 0.0
var _hit_particles: GPUParticles3D
var _body_mats: Array[StandardMaterial3D] = []


func _ready() -> void:
	add_to_group("zombies")
	_shamble_phase = randf_range(0.0, TAU)
	if is_boss:
		max_hp = 160.0
		hp = 160.0
		move_speed = 3.2
		attack_damage = 24.0
		aggro_range = 40.0

	var col := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.55 if is_boss else 0.4
	shape.height = 2.1 if is_boss else 1.55
	col.shape = shape
	col.position = Vector3(0.0, 0.85, 0.0)
	add_child(col)

	_build_visual()
	_build_hit_particles()
	_set_layer_recursive(_visual_root, 2)
	_player = get_tree().get_first_node_in_group("player")
	if not _player:
		_player = get_node_or_null("/root/Main/Player")


func _set_layer_recursive(node: Node, layer_mask: int) -> void:
	if node is VisualInstance3D and not (node is Light3D):
		(node as VisualInstance3D).layers = layer_mask
	for child in node.get_children():
		_set_layer_recursive(child, layer_mask)


func _make_mat(color: Color, roughness: float = 0.8, emission: Color = Color.BLACK, emission_energy: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = emission_energy
	_body_mats.append(mat)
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
	_visual_root = Node3D.new()
	var s := 1.45 if is_boss else 1.05
	_visual_root.scale = Vector3(s, s, s)
	add_child(_visual_root)

	var armor_dark := _make_mat(Color(0.14, 0.14, 0.16), 0.85)
	var armor_mid := _make_mat(Color(0.36, 0.36, 0.39), 0.72)
	var skin_undead := _make_mat(Color(0.45, 0.48, 0.46), 0.8)
	var eye_glow := _make_mat(Color(1.0, 0.10, 0.15), 0.2, Color(1.0, 0.08, 0.12), 3.4)
	var talisman_gold := _make_mat(Color(1.0, 0.72, 0.08), 0.3, Color(1.0, 0.65, 0.05), 2.6)
	var blade_rust := _make_mat(Color(0.65, 0.65, 0.68), 0.55)

	# Hunched tattered samurai torso
	var torso := BoxMesh.new()
	torso.size = Vector3(0.52, 0.72, 0.32)
	_add_part(_visual_root, torso, armor_dark, Vector3(0.0, 0.92, 0.05), Vector3(14.0, 0.0, 0.0))

	# Armor shoulder plates (Sode)
	var sode := BoxMesh.new()
	sode.size = Vector3(0.76, 0.22, 0.36)
	_add_part(_visual_root, sode, armor_mid, Vector3(0.0, 1.24, 0.06), Vector3(12.0, 0.0, 0.0))

	# Lower hakama / legs
	var skirt := CylinderMesh.new()
	skirt.top_radius = 0.24
	skirt.bottom_radius = 0.32
	skirt.height = 0.62
	_add_part(_visual_root, skirt, armor_dark, Vector3(0.0, 0.38, 0.0))

	# Undead head + glowing crimson eyes
	var head := SphereMesh.new()
	head.radius = 0.18
	head.height = 0.36
	_add_part(_visual_root, head, skin_undead, Vector3(0.0, 1.44, 0.12))

	var eye := BoxMesh.new()
	eye.size = Vector3(0.06, 0.05, 0.06)
	_add_part(_visual_root, eye, eye_glow, Vector3(-0.07, 1.46, 0.27))
	_add_part(_visual_root, eye, eye_glow, Vector3(0.07, 1.46, 0.27))

	if is_boss:
		# Kabuto samurai helmet + golden crescent crest + Ofuda seal
		var kabuto := CylinderMesh.new()
		kabuto.top_radius = 0.22
		kabuto.bottom_radius = 0.34
		kabuto.height = 0.22
		_add_part(_visual_root, kabuto, armor_mid, Vector3(0.0, 1.62, 0.08))

		var crest_l := BoxMesh.new()
		crest_l.size = Vector3(0.06, 0.32, 0.05)
		_add_part(_visual_root, crest_l, talisman_gold, Vector3(-0.12, 1.78, 0.22), Vector3(0.0, 0.0, 28.0))
		_add_part(_visual_root, crest_l, talisman_gold, Vector3(0.12, 1.78, 0.22), Vector3(0.0, 0.0, -28.0))

		var ofuda := BoxMesh.new()
		ofuda.size = Vector3(0.12, 0.28, 0.04)
		_add_part(_visual_root, ofuda, talisman_gold, Vector3(0.0, 0.96, 0.24), Vector3(14.0, 0.0, 0.0))
	else:
		# Conical Ashigaru Jingasa war hat
		var jingasa := CylinderMesh.new()
		jingasa.top_radius = 0.06
		jingasa.bottom_radius = 0.42
		jingasa.height = 0.18
		_add_part(_visual_root, jingasa, armor_mid, Vector3(0.0, 1.62, 0.08))

	# Outstretched arms + rusted weapon
	var arm := BoxMesh.new()
	arm.size = Vector3(0.13, 0.13, 0.54)

	_left_arm = Node3D.new()
	_left_arm.position = Vector3(-0.32, 1.18, 0.08)
	_visual_root.add_child(_left_arm)
	_add_part(_left_arm, arm, armor_mid, Vector3(0.0, 0.0, 0.24))

	_right_arm = Node3D.new()
	_right_arm.position = Vector3(0.32, 1.18, 0.08)
	_visual_root.add_child(_right_arm)
	_add_part(_right_arm, arm, armor_mid, Vector3(0.0, 0.0, 0.24))

	var weapon := BoxMesh.new()
	weapon.size = Vector3(0.05, 0.04, 1.25 if is_boss else 0.95)
	_add_part(_right_arm, weapon, blade_rust, Vector3(0.0, 0.06, 0.72), Vector3(-18.0, 0.0, 0.0))


func _build_hit_particles() -> void:
	_hit_particles = GPUParticles3D.new()
	_hit_particles.position = Vector3(0.0, 1.0, 0.0)
	_hit_particles.amount = 14
	_hit_particles.lifetime = 0.35
	_hit_particles.one_shot = true
	_hit_particles.explosiveness = 0.95
	_hit_particles.emitting = false
	_hit_particles.layers = 2

	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pmat.emission_sphere_radius = 0.25
	pmat.spread = 180.0
	pmat.initial_velocity_min = 2.0
	pmat.initial_velocity_max = 4.5
	pmat.gravity = Vector3(0.0, -4.0, 0.0)
	_hit_particles.process_material = pmat

	var spark := BoxMesh.new()
	spark.size = Vector3(0.09, 0.09, 0.09)
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_color = Color(1.0, 0.12, 0.18)
	spark.material = smat
	_hit_particles.draw_pass_1 = spark
	add_child(_hit_particles)


func _physics_process(delta: float) -> void:
	_attack_cd = maxf(_attack_cd - delta, 0.0)
	_swing_timer = maxf(_swing_timer - delta, 0.0)
	_shamble_phase += delta * (5.2 if is_boss else 4.2)

	if _hit_flash_timer > 0.0:
		_hit_flash_timer = maxf(_hit_flash_timer - delta, 0.0)
		if _hit_flash_timer <= 0.0:
			for m in _body_mats:
				m.emission_energy_multiplier = 3.4 if m.albedo_color.r > 0.9 else (2.6 if m.albedo_color.g > 0.7 else 0.0)

	_knockback_vel = _knockback_vel.lerp(Vector3.ZERO, delta * 9.0)

	if _player:
		var to_player := _player.global_position - global_position
		to_player.y = 0.0
		var dist := to_player.length()

		if dist <= aggro_range and dist > 1.55:
			var dir := to_player.normalized()
			velocity.x = dir.x * move_speed + _knockback_vel.x
			velocity.z = dir.z * move_speed + _knockback_vel.z
			_visual_root.rotation.y = lerp_angle(_visual_root.rotation.y, atan2(dir.x, dir.z), delta * 8.0)
			_visual_root.rotation.z = sin(_shamble_phase) * 0.09
			_visual_root.position.y = absf(sin(_shamble_phase)) * 0.06
		else:
			velocity.x = _knockback_vel.x
			velocity.z = _knockback_vel.z
			_visual_root.rotation.z = lerpf(_visual_root.rotation.z, 0.0, delta * 6.0)
			if dist <= 1.85 and _attack_cd <= 0.0:
				_attack_cd = 1.3
				_swing_timer = 0.25
				if _player.has_method("take_damage"):
					_player.call("take_damage", attack_damage)
	else:
		velocity = _knockback_vel

	if _swing_timer > 0.0:
		_right_arm.rotation.x = lerpf(_right_arm.rotation.x, 1.1, delta * 24.0)
	else:
		_right_arm.rotation.x = lerpf(_right_arm.rotation.x, sin(_shamble_phase) * 0.18, delta * 8.0)
		_left_arm.rotation.x = -sin(_shamble_phase) * 0.18

	move_and_slide()


func take_damage(amount: float, knockback_dir: Vector3) -> void:
	hp -= amount
	_knockback_vel = knockback_dir.normalized() * (6.5 if is_boss else 10.5)
	_hit_flash_timer = 0.12
	for m in _body_mats:
		m.emission_enabled = true
		m.emission = Color(1.0, 1.0, 1.0)
		m.emission_energy_multiplier = 2.5

	_hit_particles.restart()
	_hit_particles.emitting = true

	if hp <= 0.0:
		if quest_manager:
			quest_manager.register_zombie_kill(is_boss)
		queue_free()
