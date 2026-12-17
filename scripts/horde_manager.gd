class_name HordeManager
extends Node3D

var quest_manager: QuestManager
var _spawn_timer: float = 0.0
var _boss_spawned: bool = false
var _relics: Array[Dictionary] = []

const RELIC_POSITIONS := [
	Vector3(-9.5, 0.0, 11.0),
	Vector3(8.8, 0.0, 13.5),
	Vector3(-3.0, 0.0, 17.5),
]


func _ready() -> void:
	add_to_group("horde_manager")
	if quest_manager:
		quest_manager.boss_requested.connect(_on_boss_requested)
	_spawn_initial_wave()
	_spawn_relics()


func _process(delta: float) -> void:
	for r in _relics:
		if r["collected"]:
			continue
		var orb: Node3D = r["orb"]
		orb.rotation.y += delta * 2.2
		orb.position.y = 1.05 + sin(Time.get_ticks_msec() * 0.004 + float(r["id"])) * 0.12

	if quest_manager and quest_manager.story_stage >= 1:
		_spawn_timer += delta
		if _spawn_timer >= 5.5:
			_spawn_timer = 0.0
			var active := get_tree().get_nodes_in_group("zombies").size()
			if active < 6:
				_spawn_zombie(_random_meadow_pos(), false)


func _random_meadow_pos() -> Vector3:
	return Vector3(randf_range(-12.5, 12.5), 0.85, randf_range(9.5, 19.5))


func _spawn_initial_wave() -> void:
	var spots := [
		Vector3(-6.0, 0.85, 10.5),
		Vector3(5.5, 0.85, 11.2),
		Vector3(-1.5, 0.85, 14.5),
		Vector3(8.2, 0.85, 15.8),
		Vector3(-9.0, 0.85, 16.0),
	]
	for p in spots:
		_spawn_zombie(p, false)


func _spawn_zombie(pos: Vector3, boss: bool) -> void:
	var z := ZombieEnemy.new()
	z.is_boss = boss
	z.quest_manager = quest_manager
	z.position = pos
	add_child(z)


func _on_boss_requested() -> void:
	if _boss_spawned:
		return
	_boss_spawned = true
	_spawn_zombie(Vector3(0.0, 0.85, 14.5), true)


func _spawn_relics() -> void:
	var ped_mat := StandardMaterial3D.new()
	ped_mat.albedo_color = Color(0.28, 0.28, 0.30)

	var orb_mat := StandardMaterial3D.new()
	orb_mat.albedo_color = Color(1.0, 0.78, 0.12)
	orb_mat.emission_enabled = true
	orb_mat.emission = Color(1.0, 0.72, 0.08)
	orb_mat.emission_energy_multiplier = 3.2

	var beam_mat := StandardMaterial3D.new()
	beam_mat.albedo_color = Color(1.0, 0.82, 0.20, 0.35)
	beam_mat.emission_enabled = true
	beam_mat.emission = Color(1.0, 0.75, 0.12)
	beam_mat.emission_energy_multiplier = 2.0
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	for idx in range(RELIC_POSITIONS.size()):
		var root := Node3D.new()
		root.position = RELIC_POSITIONS[idx]
		add_child(root)

		var ped := MeshInstance3D.new()
		var pmesh := CylinderMesh.new()
		pmesh.top_radius = 0.38
		pmesh.bottom_radius = 0.48
		pmesh.height = 0.55
		ped.mesh = pmesh
		ped.material_override = ped_mat
		ped.position = Vector3(0.0, 0.28, 0.0)
		ped.layers = 2
		root.add_child(ped)

		var orb := MeshInstance3D.new()
		var omesh := BoxMesh.new()
		omesh.size = Vector3(0.28, 0.28, 0.28)
		orb.mesh = omesh
		orb.material_override = orb_mat
		orb.position = Vector3(0.0, 1.05, 0.0)
		orb.rotation_degrees = Vector3(35.0, 45.0, 0.0)
		orb.layers = 2
		root.add_child(orb)

		var beam := MeshInstance3D.new()
		var bmesh := CylinderMesh.new()
		bmesh.top_radius = 0.07
		bmesh.bottom_radius = 0.14
		bmesh.height = 3.2
		beam.mesh = bmesh
		beam.material_override = beam_mat
		beam.position = Vector3(0.0, 1.8, 0.0)
		beam.layers = 2
		root.add_child(beam)

		_relics.append({
			"id": idx,
			"root": root,
			"orb": orb,
			"beam": beam,
			"pos": RELIC_POSITIONS[idx],
			"collected": false,
		})


func get_nearest_relic(from_pos: Vector3, max_dist: float) -> int:
	var best_id := -1
	var best_d := max_dist
	for r in _relics:
		if r["collected"]:
			continue
		var d := from_pos.distance_to(r["pos"])
		if d < best_d:
			best_d = d
			best_id = r["id"]
	return best_id


func collect_relic(relic_id: int) -> void:
	for r in _relics:
		if r["id"] == relic_id and not r["collected"]:
			r["collected"] = true
			(r["orb"] as Node3D).visible = false
			(r["beam"] as Node3D).visible = false
			if quest_manager:
				quest_manager.register_relic_collected()
			return
