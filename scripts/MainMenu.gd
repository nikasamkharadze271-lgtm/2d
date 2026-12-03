extends Control

const GameSettingsScript := preload("res://scripts/GameSettings.gd")
const MenuMusicScript := preload("res://scripts/MenuMusic.gd")
const StoreView = preload("res://scripts/store/store_view.gd")
const GAME_SCENE := "res://scenes/Main.tscn"
const MAP_PREVIEW_TEXTURE_PATH := "res://assets/blender/environment/arena_level1.png"
const PLAYER_PREVIEW_TEXTURE_PATH := "res://assets/blender/player/blue_idle_0.png"

var settings: GameSettings
var root_margin: MarginContainer
var main_layout: BoxContainer
var menu_panel: PanelContainer
var showcase_panel: PanelContainer
var loadout_panel: PanelContainer
var settings_panel: PanelContainer
var credits_panel: PanelContainer
var modal_blocker: ColorRect
var fade_rect: ColorRect
var opening_layer: Control
var opening_fx: Control
var background_fx: Control
var map_preview_texture: Texture2D
var player_preview_texture: Texture2D
var lobby_character: TextureRect
var lobby_fx: Control
var play_button: Button
var settings_button: Button
var credits_button: Button
var shop_button: Button
var quit_button: Button
var master_slider: HSlider
var music_slider: HSlider
var fullscreen_check: CheckBox
var reduce_motion_check: CheckBox
var settings_back_button: Button
var credits_back_button: Button
var active_panel: Control
var _transitioning := false
var _opening_dismissing := false
var _menu_time := 0.0
const LOBBY_COLORS := ["blue", "red", "yellow", "green", "purple", "white", "black"]
var _lobby_frames: Array = []
var _lobby_color_index := -1
var menu_title: Label


func _ready() -> void:
	_ensure_audio_bus("Music")
	settings = GameSettingsScript.new()
	settings.load_settings()
	set_process(true)
	_build_scene()
	_apply_settings_to_controls()
	_start_music()
	_show_opening()


func _unhandled_input(event: InputEvent) -> void:
	if opening_layer != null and opening_layer.visible:
		if event.is_action_pressed("ui_accept") or event is InputEventMouseButton or event is InputEventScreenTouch:
			_dismiss_opening()
			get_viewport().set_input_as_handled()
			return

	if StoreUI.blocking():
		return
	if event.is_action_pressed("ui_cancel"):
		if active_panel == settings_panel or active_panel == credits_panel:
			_show_main_menu()
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_menu_time += delta
	if background_fx != null and (settings == null or not settings.reduce_motion):
		background_fx.queue_redraw()
	if lobby_fx != null:
		_update_lobby_character_layout()
	if lobby_fx != null and (settings == null or not settings.reduce_motion):
		lobby_fx.queue_redraw()
	if opening_fx != null and opening_layer != null and opening_layer.visible and (settings == null or not settings.reduce_motion):
		opening_fx.queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and main_layout != null:
		_update_layout_for_size()
		_update_lobby_character_layout()
		if settings_panel != null:
			_center_overlay(settings_panel)
		if credits_panel != null:
			_center_overlay(credits_panel)


func _build_scene() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_background()

	root_margin = MarginContainer.new()
	root_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_margin.add_theme_constant_override("margin_left", 56)
	root_margin.add_theme_constant_override("margin_top", 46)
	root_margin.add_theme_constant_override("margin_right", 56)
	root_margin.add_theme_constant_override("margin_bottom", 44)
	add_child(root_margin)

	main_layout = HBoxContainer.new()
	main_layout.alignment = BoxContainer.ALIGNMENT_CENTER
	main_layout.add_theme_constant_override("separation", 34)
	root_margin.add_child(main_layout)

	menu_panel = _make_panel()
	menu_panel.custom_minimum_size = Vector2(390, 470)
	menu_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	menu_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	main_layout.add_child(menu_panel)
	_build_main_panel(menu_panel)

	showcase_panel = _make_panel()
	showcase_panel.custom_minimum_size = Vector2(430, 470)
	showcase_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	showcase_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	showcase_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_layout.add_child(showcase_panel)
	_build_showcase_panel(showcase_panel)

	loadout_panel = _make_panel()
	loadout_panel.custom_minimum_size = Vector2(300, 470)
	loadout_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	loadout_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	loadout_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_layout.add_child(loadout_panel)
	_build_loadout_panel(loadout_panel)

	_update_layout_for_size()

	modal_blocker = ColorRect.new()
	modal_blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_blocker.color = Color(0.0, 0.0, 0.0, 0.0)
	modal_blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	modal_blocker.visible = false
	add_child(modal_blocker)

	settings_panel = _make_panel()
	settings_panel.visible = false
	settings_panel.modulate.a = 0.0
	settings_panel.custom_minimum_size = Vector2(420, 430)
	settings_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	settings_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(settings_panel)
	_center_overlay(settings_panel)
	_build_settings_panel(settings_panel)

	credits_panel = _make_panel()
	credits_panel.visible = false
	credits_panel.modulate.a = 0.0
	credits_panel.custom_minimum_size = Vector2(420, 330)
	credits_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	credits_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(credits_panel)
	_center_overlay(credits_panel)
	_build_credits_panel(credits_panel)
	_update_layout_for_size()
	_center_overlay(settings_panel)
	_center_overlay(credits_panel)

	fade_rect = ColorRect.new()
	fade_rect.color = Color(0.01, 0.01, 0.025, 1.0)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fade_rect)

	_build_opening_layer()


func _build_background() -> void:
	map_preview_texture = _load_texture(MAP_PREVIEW_TEXTURE_PATH)
	var background := TextureRect.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	background.texture = map_preview_texture
	background.modulate = Color(0.5, 0.62, 0.8, 0.46)
	add_child(background)

	background_fx = Control.new()
	background_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background_fx.draw.connect(func():
		var bg_size := background_fx.size
		background_fx.draw_rect(Rect2(Vector2.ZERO, bg_size), Color(0.015, 0.018, 0.032, 0.52))
		background_fx.draw_rect(Rect2(Vector2.ZERO, bg_size), Color(0.0, 0.0, 0.0, 0.24))
		for i in 22:
			var y := fmod(_menu_time * 18.0 + i * 48.0, bg_size.y + 180.0) - 90.0
			var alpha := 0.07 if i % 3 == 0 else 0.035
			background_fx.draw_line(Vector2(-160, y), Vector2(bg_size.x + 160, y + 160), Color(0.20, 0.95, 0.84, alpha), 2.0)
		for i in 12:
			var x := fmod(_menu_time * (18.0 + i) + i * 119.0, bg_size.x + 180.0) - 90.0
			var y = bg_size.y * (0.22 + 0.56 * abs(sin(i * 1.7)))
			var color = [Color("#57ffd2"), Color("#f0546b"), Color("#5ba8ff"), Color("#b86cff")][i % 4]
			background_fx.draw_circle(Vector2(x, y), 3.0 + float(i % 3), Color(color, 0.55))
			background_fx.draw_circle(Vector2(x, y), 18.0, Color(color, 0.08))
		for y in range(0, int(bg_size.y), 5):
			background_fx.draw_line(Vector2(0, y), Vector2(bg_size.x, y), Color(0.52, 0.82, 1.0, 0.018), 1.0)
	)
	add_child(background_fx)


func _build_main_panel(panel: PanelContainer) -> void:
	var box := _panel_box(panel, 12)
	var status := Label.new()
	status.text = "●  SYSTEM ONLINE  //  SECTOR 01"
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_font_size_override("font_size", 12)
	status.add_theme_color_override("font_color", Color(0.34, 1.0, 0.78, 0.86))
	box.add_child(status)

	var title := Label.new()
	menu_title = title
	title.text = "COLOR\nCHASE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 38)
	title.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
	title.add_theme_color_override("font_shadow_color", Color(0.08, 0.8, 0.66, 0.7))
	title.add_theme_constant_override("shadow_offset_x", 3)
	title.add_theme_constant_override("shadow_offset_y", 4)
	title.add_theme_constant_override("line_spacing", -8)
	box.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "A chromatic survival protocol"
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 15)
	subtitle.add_theme_color_override("font_color", Color(0.72, 0.78, 0.86))
	box.add_child(subtitle)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(1, 2)
	box.add_child(spacer)

	play_button = _make_button("START RUN")
	shop_button = _make_button("Shop")
	settings_button = _make_button("Settings")
	credits_button = _make_button("Credits")
	quit_button = _make_button("Quit")

	box.add_child(play_button)
	box.add_child(shop_button)
	box.add_child(settings_button)
	box.add_child(credits_button)
	box.add_child(quit_button)

	play_button.pressed.connect(_play)
	settings_button.pressed.connect(_show_settings)
	shop_button.pressed.connect(func(): StoreUI.open())
	# Shard balance drawn on the right edge of the Shop button.
	shop_button.draw.connect(func():
		var f := shop_button.get_theme_font("font")
		var fs := 17
		var s := str(Shop.gems)
		var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var right := shop_button.size.x - 16.0
		var cy := shop_button.size.y * 0.5
		shop_button.draw_string(f, Vector2(right - w, cy + fs * 0.36), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.34, 1.0, 0.78))
		StoreView.shard_icon(shop_button, Vector2(right - w - 14.0, cy), 9.0)
	)
	Shop.changed.connect(shop_button.queue_redraw)
	credits_button.pressed.connect(_show_credits)
	quit_button.pressed.connect(_quit_game)


func _build_showcase_panel(panel: PanelContainer) -> void:
	player_preview_texture = _load_texture(PLAYER_PREVIEW_TEXTURE_PATH)
	_load_lobby_frames()
	var box := _panel_box(panel, 14)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var title := Label.new()
	title.text = "LOBBY"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(0.34, 1.0, 0.78))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(title)

	lobby_fx = Control.new()
	lobby_fx.custom_minimum_size = Vector2(360, 280)
	lobby_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lobby_fx.draw.connect(func():
		var panel_size := lobby_fx.size
		var center := panel_size * 0.5 + Vector2(0.0, 28.0)
		var pulse := 0.78 + sin(_menu_time * 2.3) * 0.18
		lobby_fx.draw_circle(center + Vector2(0.0, 58.0), 105.0, Color(0.0, 0.0, 0.0, 0.24))
		lobby_fx.draw_circle(center + Vector2(0.0, 58.0), 96.0 + sin(_menu_time * 2.3) * 4.0, Color(0.34, 1.0, 0.78, 0.045 * pulse))
		lobby_fx.draw_arc(center + Vector2(0.0, 58.0), 112.0, 0.0, TAU, 72, Color(0.34, 1.0, 0.78, 0.34 * pulse), 4.0)
		lobby_fx.draw_arc(center + Vector2(0.0, 58.0), 78.0, _menu_time * 1.2, _menu_time * 1.2 + TAU * 0.74, 52, Color(0.95, 0.22, 0.36, 0.45), 3.0)
		for i in 5:
			var y := 34.0 + i * 32.0
			lobby_fx.draw_line(Vector2(24.0, y), Vector2(panel_size.x - 24.0, y + 18.0), Color(0.34, 1.0, 0.78, 0.055), 2.0)
	)
	box.add_child(lobby_fx)

	lobby_character = TextureRect.new()
	lobby_character.texture = player_preview_texture
	lobby_character.custom_minimum_size = Vector2(150, 220)
	lobby_character.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lobby_character.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lobby_character.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lobby_fx.add_child(lobby_character)

	var telemetry := Control.new()
	telemetry.custom_minimum_size = Vector2(340, 86)
	telemetry.mouse_filter = Control.MOUSE_FILTER_IGNORE
	telemetry.draw.connect(func():
		var panel_size := telemetry.size
		var colors := [Color("#57ffd2"), Color("#f0546b"), Color("#f6e86b"), Color("#5ba8ff")]
		for i in 4:
			var y := 12.0 + i * 18.0
			var width := panel_size.x * clampf(0.42 + 0.12 * i + sin(_menu_time * (1.5 + i * 0.4) + i) * 0.045, 0.1, 0.94)
			var color = colors[i]
			telemetry.draw_rect(Rect2(Vector2(0, y), Vector2(panel_size.x, 6)), Color(0.07, 0.09, 0.13, 0.9), true)
			telemetry.draw_rect(Rect2(Vector2(0, y), Vector2(width, 6)), Color(color, 0.76), true)
			telemetry.draw_circle(Vector2(width, y + 3), 7.0, Color(color, 0.24))
			telemetry.draw_circle(Vector2(width, y + 3), 2.4, Color.WHITE)
	)
	box.add_child(telemetry)

	var footer := Label.new()
	footer.text = "CYBER RUNNER  //  READY"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 15)
	footer.add_theme_color_override("font_color", Color(0.74, 0.8, 0.88))
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(footer)


func _build_loadout_panel(panel: PanelContainer) -> void:
	var box := _panel_box(panel, 16)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var title := Label.new()
	title.text = "RUN KIT"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(0.95, 0.96, 0.68))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(title)

	var kit := Control.new()
	kit.custom_minimum_size = Vector2(230, 220)
	kit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kit.draw.connect(func():
		var panel_size := kit.size
		var rows := [
			{"name": "Freeze", "color": Color("#73e8ff"), "value": 0.72},
			{"name": "Pulse", "color": Color("#ff4f70"), "value": 0.58},
			{"name": "Dash", "color": Color("#f6e86b"), "value": 0.86}
		]
		for i in rows.size():
			var row: Dictionary = rows[i]
			var y := 22.0 + i * 62.0
			var color: Color = row["color"]
			kit.draw_circle(Vector2(22.0, y + 10.0), 15.0, Color(color, 0.18))
			kit.draw_circle(Vector2(22.0, y + 10.0), 6.0, color)
			kit.draw_line(Vector2(52.0, y + 4.0), Vector2(panel_size.x - 12.0, y + 4.0), Color(0.08, 0.1, 0.14, 0.95), 7.0)
			kit.draw_line(Vector2(52.0, y + 4.0), Vector2(52.0 + (panel_size.x - 64.0) * float(row["value"]), y + 4.0), Color(color, 0.82), 7.0)
			kit.draw_string(get_theme_default_font(), Vector2(52.0, y + 34.0), str(row["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15, Color(0.82, 0.88, 0.96))
	)
	box.add_child(kit)

	var footer := Label.new()
	footer.text = "BLUE FREEZES\nRED CLEARS"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 16)
	footer.add_theme_color_override("font_color", Color(0.78, 0.84, 0.9))
	footer.add_theme_constant_override("line_spacing", 7)
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(footer)


func _build_settings_panel(panel: PanelContainer) -> void:
	var box := _panel_box(panel, 18)
	box.add_child(_make_panel_title("Settings"))
	master_slider = _add_slider_row(box, "Master Volume")
	music_slider = _add_slider_row(box, "Music Volume")
	fullscreen_check = _add_check_row(box, "Fullscreen")
	reduce_motion_check = _add_check_row(box, "Reduce Motion")

	settings_back_button = _make_button("Back")
	box.add_child(settings_back_button)
	settings_back_button.pressed.connect(_show_main_menu)

	master_slider.value_changed.connect(func(value): settings.master_volume = value; settings.save_settings())
	music_slider.value_changed.connect(func(value): settings.music_volume = value; settings.save_settings())
	fullscreen_check.toggled.connect(func(value): settings.fullscreen = value; settings.save_settings())
	reduce_motion_check.toggled.connect(func(value): settings.reduce_motion = value; settings.save_settings())


func _build_credits_panel(panel: PanelContainer) -> void:
	var box := _panel_box(panel, 18)
	box.add_child(_make_panel_title("Credits"))

	var text := Label.new()
	text.text = "Game and menu by your local project.\nBuilt with Godot.\nMusic generated live in-engine."
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.add_theme_font_size_override("font_size", 18)
	text.add_theme_color_override("font_color", Color(0.82, 0.86, 0.9))
	text.add_theme_constant_override("line_spacing", 8)
	box.add_child(text)

	credits_back_button = _make_button("Back")
	box.add_child(credits_back_button)
	credits_back_button.pressed.connect(_show_main_menu)


func _make_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.065, 0.07, 0.095, 0.92)
	style.border_color = Color(0.23, 0.95, 0.78, 0.36)
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.4)
	style.shadow_size = 18
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _panel_box(panel: PanelContainer, separation: int) -> VBoxContainer:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_bottom", 28)
	panel.add_child(margin)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", separation)
	margin.add_child(box)
	return box


func _make_panel_title(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 34)
	label.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
	return label


func _make_button(text: String) -> Button:
	var button := Button.new()
	button.name = text.replace(" ", "")
	button.text = text
	button.focus_mode = Control.FOCUS_ALL
	button.custom_minimum_size = Vector2(320, 64)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pivot_offset = button.custom_minimum_size * 0.5
	button.add_theme_font_size_override("font_size", 24)
	_style_button(button)
	button.focus_entered.connect(_animate_button.bind(button, true))
	button.focus_exited.connect(_animate_button.bind(button, false))
	button.mouse_entered.connect(func(): button.grab_focus())
	return button


func _style_button(button: Button) -> void:
	if button.text == "START RUN":
		button.add_theme_stylebox_override("normal", _button_style(Color(0.07, 0.24, 0.20), Color(0.34, 1.0, 0.78)))
		button.add_theme_stylebox_override("hover", _button_style(Color(0.10, 0.34, 0.27), Color(0.95, 0.96, 0.68)))
		button.add_theme_stylebox_override("focus", _button_style(Color(0.10, 0.34, 0.27), Color(0.95, 0.96, 0.68)))
		button.add_theme_stylebox_override("pressed", _button_style(Color(0.04, 0.16, 0.14), Color.WHITE))
		button.add_theme_color_override("font_color", Color.WHITE)
		button.add_theme_color_override("font_hover_color", Color.WHITE)
		button.add_theme_color_override("font_focus_color", Color.WHITE)
		return
	button.add_theme_stylebox_override("normal", _button_style(Color(0.11, 0.13, 0.18), Color(0.22, 0.26, 0.34)))
	button.add_theme_stylebox_override("hover", _button_style(Color(0.13, 0.18, 0.22), Color(0.34, 1.0, 0.78)))
	button.add_theme_stylebox_override("focus", _button_style(Color(0.13, 0.18, 0.22), Color(0.34, 1.0, 0.78)))
	button.add_theme_stylebox_override("pressed", _button_style(Color(0.08, 0.21, 0.19), Color(0.95, 0.96, 0.68)))
	button.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_focus_color", Color.WHITE)


func _button_style(fill: Color, stroke: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = stroke
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	return style


func _add_slider_row(parent: VBoxContainer, text: String) -> HSlider:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", Color(0.78, 0.83, 0.9))
	parent.add_child(label)

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.01
	slider.focus_mode = Control.FOCUS_ALL
	parent.add_child(slider)
	return slider


func _add_check_row(parent: VBoxContainer, text: String) -> CheckBox:
	var check := CheckBox.new()
	check.text = text
	check.focus_mode = Control.FOCUS_ALL
	check.add_theme_font_size_override("font_size", 17)
	parent.add_child(check)
	return check


func _center_overlay(panel: Control) -> void:
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -panel.custom_minimum_size.x * 0.5
	panel.offset_top = -panel.custom_minimum_size.y * 0.5
	panel.offset_right = panel.custom_minimum_size.x * 0.5
	panel.offset_bottom = panel.custom_minimum_size.y * 0.5


func _build_opening_layer() -> void:
	opening_layer = Control.new()
	opening_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	opening_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	opening_layer.gui_input.connect(_on_opening_gui_input)
	add_child(opening_layer)

	var photo := TextureRect.new()
	photo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	photo.texture = map_preview_texture
	photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	photo.modulate = Color(0.72, 0.82, 1.0, 0.92)
	photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	opening_layer.add_child(photo)

	var dark := ColorRect.new()
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dark.color = Color(0.006, 0.008, 0.018, 0.48)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	opening_layer.add_child(dark)

	opening_fx = Control.new()
	opening_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	opening_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	opening_fx.draw.connect(func():
		var layer_size := opening_fx.size
		var center := layer_size * 0.5
		opening_fx.draw_rect(Rect2(Vector2.ZERO, layer_size), Color(0.0, 0.0, 0.0, 0.18))
		opening_fx.draw_circle(center + Vector2(0.0, 34.0), min(layer_size.x, layer_size.y) * 0.26, Color(0.34, 1.0, 0.78, 0.08))
		opening_fx.draw_arc(center + Vector2(0.0, 34.0), min(layer_size.x, layer_size.y) * 0.21, _menu_time * 1.0, _menu_time * 1.0 + TAU * 0.72, 72, Color(0.34, 1.0, 0.78, 0.42), 4.0)
		for i in 12:
			var y := fmod(_menu_time * 15.0 + i * 58.0, layer_size.y + 160.0) - 80.0
			opening_fx.draw_line(Vector2(-120.0, y), Vector2(layer_size.x + 120.0, y + 120.0), Color(0.34, 1.0, 0.78, 0.05), 2.0)
	)
	opening_layer.add_child(opening_fx)

	var center_box := VBoxContainer.new()
	center_box.anchor_left = 0.5
	center_box.anchor_top = 0.5
	center_box.anchor_right = 0.5
	center_box.anchor_bottom = 0.5
	center_box.offset_left = -270
	center_box.offset_top = -120
	center_box.offset_right = 270
	center_box.offset_bottom = 100
	center_box.alignment = BoxContainer.ALIGNMENT_CENTER
	center_box.add_theme_constant_override("separation", 12)
	opening_layer.add_child(center_box)

	var kicker := Label.new()
	kicker.text = "ENTERING ARENA"
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kicker.add_theme_font_size_override("font_size", 16)
	kicker.add_theme_color_override("font_color", Color(0.34, 1.0, 0.78))
	center_box.add_child(kicker)

	var title := Label.new()
	title.text = "COLOR CHASE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 58)
	title.add_theme_color_override("font_color", Color.WHITE)
	center_box.add_child(title)

	var bottom_prompt := Label.new()
	bottom_prompt.text = "TAP ANYWHERE TO SKIP"
	bottom_prompt.anchor_left = 0.0
	bottom_prompt.anchor_top = 1.0
	bottom_prompt.anchor_right = 1.0
	bottom_prompt.anchor_bottom = 1.0
	bottom_prompt.offset_left = 0.0
	bottom_prompt.offset_top = -58.0
	bottom_prompt.offset_right = 0.0
	bottom_prompt.offset_bottom = -20.0
	bottom_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bottom_prompt.add_theme_font_size_override("font_size", 16)
	bottom_prompt.add_theme_color_override("font_color", Color(0.9, 0.96, 1.0))
	bottom_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	opening_layer.add_child(bottom_prompt)


func _apply_settings_to_controls() -> void:
	master_slider.value = settings.master_volume
	music_slider.value = settings.music_volume
	fullscreen_check.button_pressed = settings.fullscreen
	reduce_motion_check.button_pressed = settings.reduce_motion


func _load_texture(path: String) -> Texture2D:
	var texture := load(path) as Texture2D
	if texture:
		return texture

	var image := Image.load_from_file(path)
	if image:
		return ImageTexture.create_from_image(image)
	return null


func _update_layout_for_size() -> void:
	if size.x <= 0.0:
		return

	var compact := size.x < 1040.0 or size.y < 620.0
	var stacked := size.x < 720.0
	var side_margin := 18 if compact else 56
	var top_margin := 18 if compact else 46
	var bottom_margin := 18 if compact else 44
	root_margin.add_theme_constant_override("margin_left", side_margin)
	root_margin.add_theme_constant_override("margin_top", top_margin)
	root_margin.add_theme_constant_override("margin_right", side_margin)
	root_margin.add_theme_constant_override("margin_bottom", bottom_margin)
	main_layout.add_theme_constant_override("separation", 18 if compact else 34)

	if menu_panel != null:
		menu_panel.custom_minimum_size = Vector2(270, 420) if compact else Vector2(330, 510)
	if showcase_panel != null:
		showcase_panel.visible = true
		showcase_panel.custom_minimum_size = Vector2(360, 420) if compact else Vector2(430, 510)
	if loadout_panel != null:
		loadout_panel.visible = not stacked
		loadout_panel.custom_minimum_size = Vector2(230, 420) if compact else Vector2(300, 510)
	if lobby_fx != null:
		lobby_fx.custom_minimum_size = Vector2(300, 220) if compact else Vector2(360, 280)
	if settings_panel != null:
		settings_panel.custom_minimum_size = Vector2(330, 420) if compact else Vector2(420, 430)
	if credits_panel != null:
		credits_panel.custom_minimum_size = Vector2(330, 300) if compact else Vector2(420, 330)
	_update_button_sizes(compact)
	_update_lobby_character_layout()

	if stacked and main_layout is HBoxContainer:
		var children := main_layout.get_children()
		var replacement := VBoxContainer.new()
		_replace_main_layout(replacement, children)
	elif not stacked and main_layout is VBoxContainer:
		var children := main_layout.get_children()
		var replacement := HBoxContainer.new()
		_replace_main_layout(replacement, children)


func _replace_main_layout(replacement: BoxContainer, children: Array) -> void:
	replacement.alignment = BoxContainer.ALIGNMENT_CENTER
	replacement.add_theme_constant_override("separation", 18)
	for child in children:
		main_layout.remove_child(child)
		replacement.add_child(child)

	root_margin.remove_child(main_layout)
	main_layout.queue_free()
	main_layout = replacement
	root_margin.add_child(main_layout)


func _update_button_sizes(compact: bool) -> void:
	# Five buttons (Shop included) must fit a 640 px tall screen.
	var button_size := Vector2(230, 44) if compact else Vector2(270, 52)
	var font_size := 20 if compact else 24
	for button in [play_button, shop_button, settings_button, credits_button, quit_button, settings_back_button, credits_back_button]:
		if button == null:
			continue
		button.custom_minimum_size = button_size
		button.pivot_offset = button_size * 0.5
		button.add_theme_font_size_override("font_size", font_size)


func _update_lobby_character_layout() -> void:
	if lobby_character == null or lobby_fx == null:
		return

	var character_size := Vector2(132, 194) if size.x < 1040.0 or size.y < 620.0 else Vector2(150, 220)
	lobby_character.custom_minimum_size = character_size
	lobby_character.size = character_size
	var bob := 0.0
	if settings == null or not settings.reduce_motion:
		bob = -absf(sin(_menu_time * TAU * 1.0)) * 6.0
	lobby_character.position = Vector2(
		(lobby_fx.size.x - character_size.x) * 0.5,
		max(18.0, lobby_fx.size.y - character_size.y - 14.0) + bob
	)
	_animate_lobby_character()


func _load_lobby_frames() -> void:
	_lobby_frames.clear()
	for color_key in LOBBY_COLORS:
		var frames: Array = []
		for i in 6:
			var path := "res://assets/blender/player/%s_run_%d.png" % [color_key, i]
			if ResourceLoader.exists(path):
				frames.append(load(path))
		if not frames.is_empty():
			_lobby_frames.append(frames)


func _animate_lobby_character() -> void:
	if _lobby_frames.is_empty() or lobby_character == null:
		return
	# Swap the runner's color every 2.4s, with a flash, and play the run cycle at 10fps.
	var color_index := int(_menu_time / 2.4) % _lobby_frames.size()
	if color_index != _lobby_color_index:
		_lobby_color_index = color_index
		lobby_character.modulate = Color(2.2, 2.2, 2.2)
		var tween := create_tween()
		tween.tween_property(lobby_character, "modulate", Color.WHITE, 0.3)
	var frames: Array = _lobby_frames[color_index]
	if settings != null and settings.reduce_motion:
		lobby_character.texture = frames[0]
		return
	lobby_character.texture = frames[int(_menu_time * 10.0) % frames.size()]
	if menu_title != null:
		var hue := fmod(_menu_time * 0.08, 1.0)
		menu_title.add_theme_color_override("font_shadow_color", Color.from_hsv(hue, 0.75, 0.95, 0.75))


func _start_music() -> void:
	var music := AudioStreamPlayer.new()
	music.set_script(MenuMusicScript)
	add_child(music)


func _show_opening() -> void:
	_opening_dismissing = false
	root_margin.modulate.a = 0.0
	menu_panel.position.x -= 24.0
	menu_panel.modulate.a = 0.0
	fade_rect.color.a = 1.0
	var duration := 0.01 if settings.reduce_motion else 0.55
	var menu_tween := create_tween().set_parallel(true)
	menu_tween.tween_property(fade_rect, "color:a", 0.0, duration)
	menu_tween.tween_property(root_margin, "modulate:a", 1.0, duration)
	menu_tween.tween_property(menu_panel, "position:x", menu_panel.position.x + 24.0, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	menu_tween.tween_property(menu_panel, "modulate:a", 1.0, duration)

	opening_layer.visible = true
	opening_layer.modulate.a = 1.0
	opening_layer.scale = Vector2(1.04, 1.04)
	opening_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	var opening_tween := create_tween()
	if not settings.reduce_motion:
		opening_tween.tween_property(opening_layer, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _dismiss_opening() -> void:
	if opening_layer == null or not opening_layer.visible or _opening_dismissing:
		return

	_opening_dismissing = true
	var duration := 0.01 if settings.reduce_motion else 0.28
	var tween := create_tween()
	tween.tween_property(opening_layer, "modulate:a", 0.0, duration)
	tween.finished.connect(func():
		opening_layer.visible = false
		opening_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		play_button.grab_focus()
	)


func _on_opening_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_button := event as InputEventMouseButton
		if mouse_button.pressed:
			_dismiss_opening()
			accept_event()
	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_dismiss_opening()
			accept_event()


func _show_settings() -> void:
	_show_overlay(settings_panel)
	master_slider.grab_focus()


func _show_credits() -> void:
	_show_overlay(credits_panel)
	credits_back_button.grab_focus()


func _show_overlay(panel: Control) -> void:
	active_panel = panel
	modal_blocker.visible = true
	modal_blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	modal_blocker.color.a = 0.0
	panel.visible = true
	panel.scale = Vector2(0.97, 0.97)
	var tween := create_tween().set_parallel(true)
	var duration := 0.01 if settings.reduce_motion else 0.22
	tween.tween_property(root_margin, "modulate:a", 0.18, duration)
	tween.tween_property(modal_blocker, "color:a", 0.34, duration)
	tween.tween_property(panel, "modulate:a", 1.0, duration)
	tween.tween_property(panel, "scale", Vector2.ONE, duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _show_main_menu() -> void:
	var previous := active_panel
	active_panel = null
	if previous == null:
		play_button.grab_focus()
		return

	var tween := create_tween().set_parallel(true)
	var duration := 0.01 if settings.reduce_motion else 0.18
	tween.tween_property(root_margin, "modulate:a", 1.0, duration)
	tween.tween_property(modal_blocker, "color:a", 0.0, duration)
	tween.tween_property(previous, "modulate:a", 0.0, duration)
	tween.finished.connect(func():
		previous.visible = false
		modal_blocker.visible = false
		modal_blocker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		play_button.grab_focus()
	)


func _animate_button(button: Button, focused: bool) -> void:
	var target_scale := Vector2(1.04, 1.04) if focused else Vector2.ONE
	var duration := 0.01 if settings != null and settings.reduce_motion else 0.12
	create_tween().tween_property(button, "scale", target_scale, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _play() -> void:
	if _transitioning or StoreUI.blocking():
		return

	_transitioning = true
	fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var duration := 0.01 if settings.reduce_motion else 0.35
	var tween := create_tween()
	tween.tween_property(fade_rect, "color:a", 1.0, duration)
	tween.finished.connect(func(): get_tree().change_scene_to_file(GAME_SCENE))


func _quit_game() -> void:
	settings.save_settings()
	get_tree().quit()


func _ensure_audio_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.get_bus_count() - 1, bus_name)
