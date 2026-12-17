extends CanvasLayer

@onready var ascii_overlay: ColorRect = $AsciiOverlay
@onready var _main_cam: Camera3D = get_node_or_null("../Player/CameraPivot/Camera3D")

var _env_vp: SubViewport
var _env_cam: Camera3D

var _far_atlas: ImageTexture
var _mid_atlas: ImageTexture
var _close_atlas: ImageTexture
var _char_atlas: ImageTexture


func _ready() -> void:
	if _main_cam:
		_main_cam.cull_mask = 3

	_env_vp = SubViewport.new()
	_env_vp.world_3d = get_viewport().world_3d
	_env_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_env_vp.msaa_3d = Viewport.MSAA_DISABLED
	_env_vp.transparent_bg = false
	_env_vp.size = Vector2i(maxi(get_viewport().size.x, 1), maxi(get_viewport().size.y, 1))
	add_child(_env_vp)

	_env_cam = Camera3D.new()
	_env_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_env_cam.cull_mask = 1
	_env_cam.current = true
	_env_vp.add_child(_env_cam)

	if _main_cam:
		_sync_camera()

	_far_atlas = AsciiFont.build_far_atlas()
	_mid_atlas = AsciiFont.build_mid_atlas()
	_close_atlas = AsciiFont.build_close_atlas()
	_char_atlas = AsciiFont.build_char_atlas()

	if ascii_overlay and ascii_overlay.material is ShaderMaterial:
		var mat := ascii_overlay.material as ShaderMaterial
		mat.set_shader_parameter("env_texture", _env_vp.get_texture())
		mat.set_shader_parameter("has_env_texture", true)
		_apply_tier()

	_maybe_capture_previews()


func _process(_delta: float) -> void:
	var vp_size := Vector2i(maxi(get_viewport().size.x, 1), maxi(get_viewport().size.y, 1))
	if _env_vp and _env_vp.size != vp_size:
		_env_vp.size = vp_size
	if _main_cam and _env_cam:
		_sync_camera()
	_apply_tier()


func _apply_tier() -> void:
	if not _main_cam or not ascii_overlay or not (ascii_overlay.material is ShaderMaterial):
		return
	var mat := ascii_overlay.material as ShaderMaterial
	var cam_size := _main_cam.size

	if cam_size >= 15.0:
		# Far zoom: ultra-dense 1:1 4x5 pixels (~320x144 cells)
		mat.set_shader_parameter("glyph_atlas", _far_atlas)
		mat.set_shader_parameter("world_cell_size", Vector2(4.0, 5.0))
		mat.set_shader_parameter("char_glyph_atlas", _far_atlas)
		mat.set_shader_parameter("char_cell_size", Vector2(4.0, 5.0))
	elif cam_size >= 10.5:
		# Mid zoom: crisp 1:1 6x8 world + 4x5 character
		mat.set_shader_parameter("glyph_atlas", _mid_atlas)
		mat.set_shader_parameter("world_cell_size", Vector2(6.0, 8.0))
		mat.set_shader_parameter("char_glyph_atlas", _far_atlas)
		mat.set_shader_parameter("char_cell_size", Vector2(4.0, 5.0))
	else:
		# Close zoom: spacious 1:1 10x14 world + 5x7 micro-font character
		mat.set_shader_parameter("glyph_atlas", _close_atlas)
		mat.set_shader_parameter("world_cell_size", Vector2(10.0, 14.0))
		mat.set_shader_parameter("char_glyph_atlas", _char_atlas)
		mat.set_shader_parameter("char_cell_size", Vector2(5.0, 7.0))


func _sync_camera() -> void:
	_env_cam.global_transform = _main_cam.global_transform
	_env_cam.size = _main_cam.size
	_env_cam.near = _main_cam.near
	_env_cam.far = _main_cam.far


func _maybe_capture_previews() -> void:
	var out_dir := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-preview="):
			out_dir = arg.trim_prefix("--capture-preview=")
	if out_dir.is_empty():
		return

	DirAccess.make_dir_recursive_absolute(out_dir)
	var player := get_node_or_null("../Player")

	if _main_cam:
		if player:
			player.set("_target_zoom", 18.0)
		_main_cam.size = 18.0
	for _i in range(6):
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("preview_world.png"))

	if player and player.has_method("toggle_mount"):
		player.call("toggle_mount")
	if _main_cam:
		if player:
			player.set("_target_zoom", 9.5)
		_main_cam.size = 9.5
	for _i in range(5):
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("preview_mount.png"))

	if player and player.has_method("toggle_mount"):
		player.call("toggle_mount")
	if _main_cam:
		if player:
			player.set("_target_zoom", 8.0)
		_main_cam.size = 8.0
	for _i in range(5):
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("preview_close.png"))

	get_tree().quit()
