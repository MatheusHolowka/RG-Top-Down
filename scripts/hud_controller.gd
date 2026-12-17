extends CanvasLayer

var _name_label: Label
var _hp_bar: ProgressBar
var _stam_bar: ProgressBar
var _xp_bar: ProgressBar
var _mount_badge: Label

var _story_title: Label
var _story_obj: Label
var _side_title: Label
var _side_obj: Label

var _prompt_label: Label
var _banner_label: Label
var _banner_timer: float = 0.0

var _dialogue_panel: PanelContainer
var _dialogue_speaker: Label
var _dialogue_text: Label
var _dialogue_lines: Array[String] = []
var _dialogue_idx: int = 0

var _quest_manager: QuestManager


func _ready() -> void:
	layer = 2
	_build_hud()
	call_deferred("_connect_sources")


func _connect_sources() -> void:
	_quest_manager = get_tree().get_first_node_in_group("quest_manager") as QuestManager
	if _quest_manager:
		_quest_manager.quests_changed.connect(_refresh_quests)
		_quest_manager.stats_changed.connect(_refresh_stats)
		_quest_manager.banner_message.connect(show_banner)
		_refresh_quests()
		_refresh_stats(_quest_manager.level, _quest_manager.xp, _quest_manager.xp_to_next)


func _process(delta: float) -> void:
	if _banner_timer > 0.0:
		_banner_timer = maxf(_banner_timer - delta, 0.0)
		_banner_label.modulate.a = clampf(_banner_timer / 0.8, 0.0, 1.0)
		if _banner_timer <= 0.0:
			_banner_label.visible = false


func _make_box_style(bg: Color, border: Color, corner: int = 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(corner)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


func _make_bar_fill(col: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(3)
	return sb


func _build_hud() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# --- Top-Left: Character Status Panel ---
	var status_panel := PanelContainer.new()
	status_panel.position = Vector2(16, 14)
	status_panel.custom_minimum_size = Vector2(248, 0)
	status_panel.add_theme_stylebox_override("panel", _make_box_style(Color(0.04, 0.04, 0.06, 0.82), Color(0.55, 0.55, 0.62, 0.65)))
	root.add_child(status_panel)

	var status_vbox := VBoxContainer.new()
	status_vbox.add_theme_constant_override("separation", 5)
	status_panel.add_child(status_vbox)

	_name_label = Label.new()
	_name_label.text = "RONIN  Nv. 1"
	_name_label.add_theme_font_size_override("font_size", 14)
	_name_label.add_theme_color_override("font_color", Color(0.96, 0.96, 0.98))
	status_vbox.add_child(_name_label)

	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.10, 0.10, 0.12, 0.9)
	bar_bg.set_corner_radius_all(3)

	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(224, 13)
	_hp_bar.show_percentage = false
	_hp_bar.value = 100.0
	_hp_bar.add_theme_stylebox_override("background", bar_bg)
	_hp_bar.add_theme_stylebox_override("fill", _make_bar_fill(Color(0.86, 0.18, 0.22)))
	status_vbox.add_child(_hp_bar)

	_stam_bar = ProgressBar.new()
	_stam_bar.custom_minimum_size = Vector2(224, 9)
	_stam_bar.show_percentage = false
	_stam_bar.value = 100.0
	_stam_bar.add_theme_stylebox_override("background", bar_bg)
	_stam_bar.add_theme_stylebox_override("fill", _make_bar_fill(Color(0.94, 0.70, 0.18)))
	status_vbox.add_child(_stam_bar)

	_xp_bar = ProgressBar.new()
	_xp_bar.custom_minimum_size = Vector2(224, 7)
	_xp_bar.show_percentage = false
	_xp_bar.value = 0.0
	_xp_bar.add_theme_stylebox_override("background", bar_bg)
	_xp_bar.add_theme_stylebox_override("fill", _make_bar_fill(Color(0.22, 0.80, 0.96)))
	status_vbox.add_child(_xp_bar)

	_mount_badge = Label.new()
	_mount_badge.text = "[M] A Pé"
	_mount_badge.add_theme_font_size_override("font_size", 12)
	_mount_badge.add_theme_color_override("font_color", Color(0.75, 0.78, 0.85))
	status_vbox.add_child(_mount_badge)

	# --- Top-Right: Quest Tracker ---
	var quest_panel := PanelContainer.new()
	quest_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	quest_panel.offset_left = -330
	quest_panel.offset_top = 14
	quest_panel.offset_right = -16
	quest_panel.offset_bottom = 140
	quest_panel.add_theme_stylebox_override("panel", _make_box_style(Color(0.04, 0.04, 0.06, 0.82), Color(0.55, 0.55, 0.62, 0.65)))
	root.add_child(quest_panel)

	var q_vbox := VBoxContainer.new()
	q_vbox.add_theme_constant_override("separation", 4)
	quest_panel.add_child(q_vbox)

	_story_title = Label.new()
	_story_title.text = "[HISTÓRIA] O Templo das Cinzas"
	_story_title.add_theme_font_size_override("font_size", 13)
	_story_title.add_theme_color_override("font_color", Color(1.0, 0.82, 0.28))
	q_vbox.add_child(_story_title)

	_story_obj = Label.new()
	_story_obj.text = "• Fale com o Monge Kenji [F]"
	_story_obj.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_story_obj.add_theme_font_size_override("font_size", 12)
	_story_obj.add_theme_color_override("font_color", Color(0.92, 0.92, 0.95))
	q_vbox.add_child(_story_obj)

	var sep := HSeparator.new()
	q_vbox.add_child(sep)

	_side_title = Label.new()
	_side_title.text = "[SIDE QUEST] Relíquias Perdidas"
	_side_title.add_theme_font_size_override("font_size", 13)
	_side_title.add_theme_color_override("font_color", Color(0.40, 0.88, 1.0))
	q_vbox.add_child(_side_title)

	_side_obj = Label.new()
	_side_obj.text = "• Colete Relíquias Ancestrais (0/3) [F]"
	_side_obj.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_side_obj.add_theme_font_size_override("font_size", 12)
	_side_obj.add_theme_color_override("font_color", Color(0.86, 0.90, 0.94))
	q_vbox.add_child(_side_obj)

	# --- Top-Center: Banner Toast ---
	_banner_label = Label.new()
	_banner_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_banner_label.offset_top = 18
	_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_label.add_theme_font_size_override("font_size", 18)
	_banner_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.35))
	_banner_label.visible = false
	root.add_child(_banner_label)

	# --- Bottom-Center: Contextual Prompt ---
	_prompt_label = Label.new()
	_prompt_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_prompt_label.offset_top = -92
	_prompt_label.offset_bottom = -64
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_size_override("font_size", 14)
	_prompt_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45))
	_prompt_label.visible = false
	root.add_child(_prompt_label)

	# --- Bottom-Center: Compact MMORPG Hotbar ---
	var hotbar := PanelContainer.new()
	hotbar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hotbar.offset_left = -290
	hotbar.offset_top = -54
	hotbar.offset_right = 290
	hotbar.offset_bottom = -12
	hotbar.add_theme_stylebox_override("panel", _make_box_style(Color(0.04, 0.04, 0.06, 0.84), Color(0.55, 0.55, 0.62, 0.65)))
	root.add_child(hotbar)

	var hb_label := Label.new()
	hb_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hb_label.text = "[LMB/E] Katana   |   [Espaço] Dash/Investida   |   [M] Montaria   |   [F] Interagir   |   [Tab] ASCII"
	hb_label.add_theme_font_size_override("font_size", 12)
	hb_label.add_theme_color_override("font_color", Color(0.90, 0.92, 0.96))
	hotbar.add_child(hb_label)

	# --- Center-Bottom: NPC Dialogue Box ---
	_dialogue_panel = PanelContainer.new()
	_dialogue_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_dialogue_panel.offset_left = -310
	_dialogue_panel.offset_top = -195
	_dialogue_panel.offset_right = 310
	_dialogue_panel.offset_bottom = -70
	_dialogue_panel.add_theme_stylebox_override("panel", _make_box_style(Color(0.03, 0.03, 0.05, 0.92), Color(1.0, 0.82, 0.30, 0.85), 8))
	_dialogue_panel.visible = false
	root.add_child(_dialogue_panel)

	var d_vbox := VBoxContainer.new()
	d_vbox.add_theme_constant_override("separation", 6)
	_dialogue_panel.add_child(d_vbox)

	_dialogue_speaker = Label.new()
	_dialogue_speaker.add_theme_font_size_override("font_size", 15)
	_dialogue_speaker.add_theme_color_override("font_color", Color(1.0, 0.82, 0.30))
	d_vbox.add_child(_dialogue_speaker)

	_dialogue_text = Label.new()
	_dialogue_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialogue_text.add_theme_font_size_override("font_size", 14)
	_dialogue_text.add_theme_color_override("font_color", Color(0.95, 0.95, 0.97))
	d_vbox.add_child(_dialogue_text)

	var d_hint := Label.new()
	d_hint.text = "Pressione [F] ou [Espaço] para continuar..."
	d_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	d_hint.add_theme_font_size_override("font_size", 11)
	d_hint.add_theme_color_override("font_color", Color(0.70, 0.72, 0.78))
	d_vbox.add_child(d_hint)


func update_player_bars(hp: float, max_hp: float, stamina: float, max_stamina: float, mounted: bool) -> void:
	if _hp_bar:
		_hp_bar.max_value = max_hp
		_hp_bar.value = hp
	if _stam_bar:
		_stam_bar.max_value = max_stamina
		_stam_bar.value = stamina
	if _mount_badge:
		_mount_badge.text = "[M] Montado: Kurogane" if mounted else "[M] A Pé"
		_mount_badge.add_theme_color_override("font_color", Color(0.45, 0.78, 1.0) if mounted else Color(0.75, 0.78, 0.85))


func set_interact_prompt(text: String) -> void:
	if not _prompt_label:
		return
	if text.is_empty():
		_prompt_label.visible = false
	else:
		_prompt_label.text = text
		_prompt_label.visible = true


func show_banner(text: String) -> void:
	if not _banner_label:
		return
	_banner_label.text = text
	_banner_label.modulate.a = 1.0
	_banner_label.visible = true
	_banner_timer = 3.2


func open_dialogue(speaker: String, lines: Array) -> void:
	_dialogue_lines.clear()
	for l in lines:
		_dialogue_lines.append(str(l))
	_dialogue_idx = 0
	_dialogue_speaker.text = speaker
	_dialogue_text.text = _dialogue_lines[0] if _dialogue_lines.size() > 0 else ""
	_dialogue_panel.visible = true


func is_dialogue_open() -> bool:
	return _dialogue_panel and _dialogue_panel.visible


func advance_dialogue() -> void:
	_dialogue_idx += 1
	if _dialogue_idx >= _dialogue_lines.size():
		_dialogue_panel.visible = false
	else:
		_dialogue_text.text = _dialogue_lines[_dialogue_idx]


func _refresh_quests() -> void:
	if not _quest_manager:
		return
	_story_title.text = "[HISTÓRIA] " + _quest_manager.get_story_title()
	_story_obj.text = "• " + _quest_manager.get_story_objective()
	_side_title.text = "[SIDE QUEST] " + _quest_manager.get_side_title()
	_side_obj.text = "• " + _quest_manager.get_side_objective()


func _refresh_stats(lvl: int, xp_val: int, xp_next: int) -> void:
	if _name_label:
		_name_label.text = "RONIN  Nv. %d" % lvl
	if _xp_bar:
		_xp_bar.max_value = float(xp_next)
		_xp_bar.value = float(xp_val)
