extends Node2D

const BLOCK_SCENE_SCRIPT := preload("res://scripts/ColorBlock.gd")
const FREEZE_PICKUP_SCRIPT := preload("res://scripts/FreezePickup.gd")
const KILL_PICKUP_SCRIPT := preload("res://scripts/KillPickup.gd")
const BOSS_SCENE_SCRIPT := preload("res://scripts/BossEnemy.gd")
const SKILL_EFFECTS_SCRIPT := preload("res://scripts/SkillEffects.gd")
const WORLD_FX_SCRIPT := preload("res://scripts/WorldFX.gd")
const POST_FX_SCRIPT := preload("res://scripts/PostFX.gd")
const GAME_SETTINGS_SCRIPT := preload("res://scripts/GameSettings.gd")
const StoreCfg = preload("res://scripts/store/store_config.gd")
const HUD_ACCENT := Color(0.34, 1.0, 0.78)
const HUD_BG := Color(0.02, 0.025, 0.045, 0.78)
const BLOCK_SHAPE_SIZE := Vector2(28, 28)
const WORLD_SIZE := Vector2(1920, 1440)
const SAVE_PATH := "user://run_stats.cfg"
const ABSORBS_TO_ASCEND := 3
const BOSS_SURVIVAL_TIME := 30.0
const FREEZE_DROP_INTERVAL := 7.0
const FREEZE_DURATION := 1.5
const KILL_DROP_INTERVAL := 7.0
const KILL_RADIUS := 260.0
const SKILL_COOLDOWN := 7.0
const SKILL_COLOR_EXTENSION := 2.0
const OBJECT_COLLISION_SCALE := Vector2(0.48, 0.48)
const OBJECT_COLLISION_MIN_SIZE := Vector2(16.0, 16.0)
const BLUE_CYLINDER_DROPS := [
	Vector2(356, 446),
	Vector2(590, 642),
	Vector2(1478, 1040),
	Vector2(1284, 1202)
]
const RED_CYLINDER_DROPS := [
	Vector2(630, 534),
	Vector2(1480, 758),
	Vector2(636, 1060)
]
const PICKUP_SAFE_OFFSETS := [
	Vector2(0, 72),
	Vector2(72, 0),
	Vector2(-72, 0),
	Vector2(0, -72),
	Vector2(54, 54),
	Vector2(-54, 54),
	Vector2(54, -54),
	Vector2(-54, -54),
	Vector2(0, 110)
]
const MAP_OBSTACLES := [
	Rect2(Vector2(0, 0), Vector2(1920, 100)),
	Rect2(Vector2(0, 1290), Vector2(1920, 150)),
	Rect2(Vector2(0, 0), Vector2(95, 1440)),
	Rect2(Vector2(1816, 0), Vector2(104, 1440)),
	Rect2(Vector2(150, 128), Vector2(150, 94)),
	Rect2(Vector2(406, 138), Vector2(76, 90)),
	Rect2(Vector2(512, 112), Vector2(72, 128)),
	Rect2(Vector2(1400, 118), Vector2(174, 96)),
	Rect2(Vector2(82, 264), Vector2(116, 112)),
	Rect2(Vector2(432, 304), Vector2(82, 78)),
	Rect2(Vector2(586, 330), Vector2(90, 104)),
	Rect2(Vector2(652, 458), Vector2(218, 86)),
	Rect2(Vector2(1078, 338), Vector2(88, 156)),
	Rect2(Vector2(1242, 238), Vector2(80, 112)),
	Rect2(Vector2(1384, 338), Vector2(156, 166)),
	Rect2(Vector2(922, 608), Vector2(174, 84)),
	Rect2(Vector2(304, 780), Vector2(96, 192)),
	Rect2(Vector2(636, 770), Vector2(160, 176)),
	Rect2(Vector2(1112, 824), Vector2(166, 98)),
	Rect2(Vector2(1300, 570), Vector2(72, 76)),
	Rect2(Vector2(1482, 580), Vector2(44, 82)),
	Rect2(Vector2(1362, 1008), Vector2(156, 126)),
	Rect2(Vector2(1564, 720), Vector2(88, 78)),
	Rect2(Vector2(1644, 1008), Vector2(92, 156)),
	Rect2(Vector2(220, 1210), Vector2(224, 86)),
	Rect2(Vector2(520, 1200), Vector2(154, 78)),
	Rect2(Vector2(1148, 1252), Vector2(180, 54)),
	Rect2(Vector2(1534, 1240), Vector2(170, 60)),
	Rect2(Vector2(292, 356), Vector2(48, 94)),
	Rect2(Vector2(590, 586), Vector2(54, 96)),
	Rect2(Vector2(1320, 578), Vector2(58, 78)),
	Rect2(Vector2(1480, 738), Vector2(42, 78)),
	Rect2(Vector2(314, 1038), Vector2(52, 86)),
	Rect2(Vector2(1284, 1034), Vector2(46, 80))
]
const LEVEL_TWO_OBSTACLES := [
	Rect2(Vector2(0, 0), Vector2(1920, 86)),
	Rect2(Vector2(0, 1344), Vector2(1920, 96)),
	Rect2(Vector2(0, 0), Vector2(94, 1440)),
	Rect2(Vector2(1826, 0), Vector2(94, 1440)),
	Rect2(Vector2(158, 128), Vector2(210, 92)),
	Rect2(Vector2(450, 178), Vector2(116, 96)),
	Rect2(Vector2(644, 94), Vector2(116, 160)),
	Rect2(Vector2(856, 340), Vector2(260, 86)),
	Rect2(Vector2(1318, 216), Vector2(128, 206)),
	Rect2(Vector2(1566, 360), Vector2(152, 98)),
	Rect2(Vector2(230, 548), Vector2(126, 230)),
	Rect2(Vector2(596, 672), Vector2(168, 188)),
	Rect2(Vector2(858, 764), Vector2(182, 126)),
	Rect2(Vector2(1204, 606), Vector2(140, 108)),
	Rect2(Vector2(1420, 762), Vector2(144, 110)),
	Rect2(Vector2(318, 1040), Vector2(210, 90)),
	Rect2(Vector2(706, 1086), Vector2(150, 92)),
	Rect2(Vector2(1124, 1094), Vector2(220, 86)),
	Rect2(Vector2(1498, 1048), Vector2(220, 94))
]

@onready var player = $Player
@onready var camera = $Player/Camera2D
@onready var environment = $TopDownEnvironment

var spawn_timer := 0.0
var spawn_delay := 1.15
var spawned_blocks := 0
var absorb_xp := 0
var current_level := 1
var survival_time := 0.0
var best_time := 0.0
var game_over := false
var ascension_cutscene_active := false
var boss_active := false
var boss_time_left := 0.0
var active_boss: Area2D
var freeze_drop_timer := 0.0
var kill_drop_timer := 0.0
var enemy_freeze_timer := 0.0
var active_freeze_pickup: Area2D
var active_kill_pickup: Area2D
var hud_layer: CanvasLayer
var hud_label: Label
var stats_card: Control
var world_fx: Node2D
var post_fx: CanvasLayer
var _reduce_motion := false
var _xp_display := 0.0
var _xp_flash := 0.0
var _hud_time := 0.0
var _new_best := false
var _last_timer_second := -1
var exp_bar: Control
var level_banner: Label
var cutscene_layer: CanvasLayer
var cutscene_shade: ColorRect
var cutscene_title: Label
var cutscene_subtitle: Label
var timer_widget: Control
var pause_button: Button
var pause_layer: CanvasLayer
var pause_panel: PanelContainer
var resume_button: Button
var pause_menu_button: Button
var joystick_control: Control
var dash_control: Control
var skill_control: Control
var skill_toast: Label
var skill_fx_layer: Node2D
var end_layer: CanvasLayer
var end_panel: PanelContainer
var end_title: Label
var end_stats: Label
var restart_button: Button
var menu_button: Button
var quit_button: Button
var _joystick_vector := Vector2.ZERO
var _joystick_pointer_id := -1
var _dash_pressed := false
var _skill_cooldown := 0.0
var _skill_effects: Array[Dictionary] = []
# Shop / ads (see scripts/store and MONETIZATION.md).
var run_shards := 0          # shards already paid into the wallet for this run
var bosses_survived := 0
var revived := false         # one revive per run
var shards_doubled := false
var revive_ad_button: Button
var revive_shards_button: Button
var double_button: Button
var _bot := false            # automated test run: never write the real save


func _ready() -> void:
	# The root keeps running while paused so it can drive the pause menu and cutscene,
	# but every gameplay child (player, enemies, boss, hazards, pickups) must stop.
	process_mode = Node.PROCESS_MODE_ALWAYS
	child_entered_tree.connect(_on_child_entered_tree)
	for child in get_children():
		_on_child_entered_tree(child)
	get_tree().paused = false
	randomize()
	_bot = OS.get_cmdline_user_args().has("--bot")
	_load_best_time()
	var settings = GAME_SETTINGS_SCRIPT.new()
	settings.load_settings()
	_reduce_motion = settings.reduce_motion
	world_fx = Node2D.new()
	world_fx.name = "WorldFX"
	world_fx.set_script(WORLD_FX_SCRIPT)
	add_child(world_fx)
	post_fx = CanvasLayer.new()
	post_fx.name = "PostFX"
	post_fx.set_script(POST_FX_SCRIPT)
	post_fx.set("reduce_motion", _reduce_motion)
	add_child(post_fx)
	_create_map_obstacles()
	_create_hud()
	_create_pause_screen()
	_create_end_screen()
	_create_ascension_cutscene()
	_create_skill_fx_layer()
	player.color_changed.connect(_on_player_color_changed)
	player.died.connect(_on_player_died)
	player.absorbed.connect(_on_player_absorbed)
	hud_layer.layer = 10
	pause_layer.layer = 20
	end_layer.layer = 20
	cutscene_layer.layer = 30
	_intro_flourish()


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _intro_flourish() -> void:
	world_fx.ring(player.global_position, HUD_ACCENT, 160.0, 0.7, 6.0)
	world_fx.burst(player.global_position, HUD_ACCENT, 30, 320.0, 3.5, 0.7)
	post_fx.flash(Color(0.6, 1.0, 0.9), 0.4)
	_show_level_banner("SURVIVE\nMATCH YOUR COLOR")


func _shake(amount: float) -> void:
	if _reduce_motion:
		return
	if camera.has_method("add_trauma"):
		camera.add_trauma(amount)
	post_fx.kick_aberration(amount * 9.0)


func _hitstop(duration: float, time_scale: float = 0.05) -> void:
	if _reduce_motion:
		return
	Engine.time_scale = time_scale
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0


func _kill_block(block: Node) -> void:
	if block.has_method("die"):
		block.die(true)
	else:
		block.queue_free()


func _on_child_entered_tree(node: Node) -> void:
	if node is CanvasLayer:
		return
	if node.process_mode == Node.PROCESS_MODE_INHERIT:
		node.process_mode = Node.PROCESS_MODE_PAUSABLE


func _create_skill_fx_layer() -> void:
	skill_fx_layer = Node2D.new()
	skill_fx_layer.name = "SkillEffects"
	skill_fx_layer.z_index = 6
	skill_fx_layer.set_script(SKILL_EFFECTS_SCRIPT)
	add_child(skill_fx_layer)


func _unhandled_input(event: InputEvent) -> void:
	if ascension_cutscene_active:
		return
	if event is InputEventKey and not get_tree().paused:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.keycode == KEY_E:
			_use_color_skill()
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("ui_cancel") and not game_over:
		_toggle_pause()
		get_viewport().set_input_as_handled()


func _create_map_obstacles() -> void:
	for old_body in get_tree().get_nodes_in_group("map_objects"):
		old_body.queue_free()

	for rect in _get_active_obstacles():
		var collision_rect := _get_collision_rect(rect)
		var body := StaticBody2D.new()
		body.name = "MapObject"
		body.add_to_group("map_objects")
		body.position = collision_rect.get_center()

		var shape := CollisionShape2D.new()
		var rect_shape := RectangleShape2D.new()
		rect_shape.size = collision_rect.size
		shape.shape = rect_shape
		body.add_child(shape)
		add_child(body)


func _get_active_obstacles() -> Array:
	if current_level >= 2:
		return _get_wall_obstacles(LEVEL_TWO_OBSTACLES)

	var obstacles := _get_wall_obstacles(MAP_OBSTACLES)
	obstacles.append_array(_get_power_dropper_obstacles())
	return obstacles


func _get_wall_obstacles(rects: Array) -> Array:
	var walls := []
	for rect in rects:
		if _is_wall_rect(rect):
			walls.append(rect)
	return walls


func _get_power_dropper_obstacles() -> Array:
	var obstacles := []
	var dropper_size := Vector2(40.0, 60.0)
	for drop_position in BLUE_CYLINDER_DROPS:
		obstacles.append(Rect2(drop_position - dropper_size * 0.5, dropper_size))
	for drop_position in RED_CYLINDER_DROPS:
		obstacles.append(Rect2(drop_position - dropper_size * 0.5, dropper_size))
	return obstacles


func _process(delta: float) -> void:
	if get_tree().paused:
		return

	if game_over:
		_refresh_end_buttons()
		if StoreUI.blocking():
			pass
		elif Input.is_key_pressed(KEY_R):
			_end_restart()
		elif Input.is_action_just_pressed("ui_cancel"):
			_end_to_menu()
		_update_hud()
		return

	survival_time += delta
	_update_danger()
	_skill_cooldown = max(_skill_cooldown - delta, 0.0)
	_update_skill_effects(delta)
	enemy_freeze_timer = max(enemy_freeze_timer - delta, 0.0)
	if boss_active:
		boss_time_left = max(boss_time_left - delta, 0.0)
		if boss_time_left <= 0.0:
			_on_boss_defeated()
	else:
		if not is_instance_valid(active_freeze_pickup):
			freeze_drop_timer += delta
			if freeze_drop_timer >= FREEZE_DROP_INTERVAL:
				freeze_drop_timer = 0.0
				_spawn_freeze_pickup()
		if not is_instance_valid(active_kill_pickup):
			kill_drop_timer += delta
			if kill_drop_timer >= KILL_DROP_INTERVAL:
				kill_drop_timer = 0.0
				_spawn_kill_pickup()

		spawn_timer += delta
		if spawn_timer >= spawn_delay:
			spawn_timer = 0.0
			_spawn_block()

		spawn_delay = max(0.45, 1.15 - survival_time * 0.01)
	_update_hud()


func _update_danger() -> void:
	var nearest := INF
	for block in get_tree().get_nodes_in_group("color_blocks"):
		if block is Node2D and block.get("block_color") != player.current_color:
			nearest = min(nearest, block.global_position.distance_to(player.global_position))
	for hazard in get_tree().get_nodes_in_group("boss_hazards"):
		if hazard is Node2D:
			nearest = min(nearest, hazard.global_position.distance_to(player.global_position) - 60.0)
	post_fx.danger_target = clampf(1.0 - (nearest - 50.0) / 130.0, 0.0, 1.0)


func _spawn_block() -> void:
	if boss_active:
		return

	var block = Area2D.new()
	block.set_script(BLOCK_SCENE_SCRIPT)
	block.position = _random_edge_position()

	var shape := CollisionShape2D.new()
	var rect_shape := RectangleShape2D.new()
	rect_shape.size = BLOCK_SHAPE_SIZE
	shape.shape = rect_shape
	block.add_child(shape)

	add_child(block)

	var palette = player.PALETTE
	var picked = palette[randi() % palette.size()]
	var spawn_speed_bonus = min(spawned_blocks * 1.5, 110.0)
	var block_speed = 90.0 + spawn_speed_bonus + randf_range(-8.0, 14.0)
	spawned_blocks += 1
	block.call("setup", picked["name"], picked["color"], player, block_speed)
	if enemy_freeze_timer > 0.0:
		block.call("freeze_for", enemy_freeze_timer)


func _spawn_freeze_pickup() -> void:
	var pickup := Area2D.new()
	pickup.name = "FreezePickup"
	pickup.set_script(FREEZE_PICKUP_SCRIPT)
	pickup.position = _get_pickup_drop_position(BLUE_CYLINDER_DROPS)
	pickup.add_to_group("freeze_pickups")

	var shape := CollisionShape2D.new()
	var circle_shape := CircleShape2D.new()
	circle_shape.radius = 26.0
	shape.shape = circle_shape
	pickup.add_child(shape)

	add_child(pickup)
	active_freeze_pickup = pickup


func _spawn_kill_pickup() -> void:
	var pickup := Area2D.new()
	pickup.name = "KillPickup"
	pickup.set_script(KILL_PICKUP_SCRIPT)
	pickup.position = _get_pickup_drop_position(RED_CYLINDER_DROPS)
	pickup.add_to_group("kill_pickups")

	var shape := CollisionShape2D.new()
	var circle_shape := CircleShape2D.new()
	circle_shape.radius = 27.0
	shape.shape = circle_shape
	pickup.add_child(shape)

	add_child(pickup)
	active_kill_pickup = pickup


func _get_pickup_drop_position(cylinders: Array) -> Vector2:
	var cylinder: Vector2 = cylinders[randi() % cylinders.size()]
	for offset_value in PICKUP_SAFE_OFFSETS:
		var offset: Vector2 = offset_value
		var candidate := (cylinder + offset).clamp(Vector2(120.0, 120.0), WORLD_SIZE - Vector2(120.0, 120.0))
		if _is_pickup_position_clear(candidate):
			return candidate
	return cylinder.clamp(Vector2(120.0, 120.0), WORLD_SIZE - Vector2(120.0, 120.0))


func _is_pickup_position_clear(position_to_check: Vector2) -> bool:
	for rect in _get_active_obstacles():
		if _get_collision_rect(rect).grow(34.0).has_point(position_to_check):
			return false
	return true


func _get_collision_rect(rect: Rect2) -> Rect2:
	if _is_wall_rect(rect):
		return rect

	var collision_size := Vector2(
		max(rect.size.x * OBJECT_COLLISION_SCALE.x, min(rect.size.x, OBJECT_COLLISION_MIN_SIZE.x)),
		max(rect.size.y * OBJECT_COLLISION_SCALE.y, min(rect.size.y, OBJECT_COLLISION_MIN_SIZE.y))
	)
	return Rect2(rect.get_center() - collision_size * 0.5, collision_size)


func _is_wall_rect(rect: Rect2) -> bool:
	return rect.position.x <= 0.0 or rect.position.y <= 0.0 or rect.end.x >= WORLD_SIZE.x or rect.end.y >= WORLD_SIZE.y


func activate_freeze_pickup() -> void:
	enemy_freeze_timer = FREEZE_DURATION
	freeze_drop_timer = 0.0
	active_freeze_pickup = null
	for block in get_tree().get_nodes_in_group("color_blocks"):
		if block.has_method("freeze_for"):
			block.call("freeze_for", FREEZE_DURATION)
	_shake(0.18)
	post_fx.flash(Color("#73e8ff"), 0.35)


func activate_kill_pickup(origin: Vector2) -> void:
	kill_drop_timer = 0.0
	active_kill_pickup = null
	for block in get_tree().get_nodes_in_group("color_blocks"):
		if block is Node2D and block.global_position.distance_to(origin) <= KILL_RADIUS:
			_kill_block(block)
	_shake(0.35)
	post_fx.flash(Color("#ff4f70"), 0.3)
	world_fx.ring(origin, Color("#ff4f70"), KILL_RADIUS, 0.5, 8.0)
	_hitstop(0.06, 0.1)


func _random_edge_position() -> Vector2:
	var edge := randi() % 4
	if edge == 0:
		return Vector2(randf_range(0.0, WORLD_SIZE.x), -40.0)
	if edge == 1:
		return Vector2(WORLD_SIZE.x + 40.0, randf_range(0.0, WORLD_SIZE.y))
	if edge == 2:
		return Vector2(randf_range(0.0, WORLD_SIZE.x), WORLD_SIZE.y + 40.0)
	return Vector2(-40.0, randf_range(0.0, WORLD_SIZE.y))


func _create_hud() -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(hud_layer)

	stats_card = Control.new()
	stats_card.position = Vector2(14, 12)
	stats_card.size = Vector2(300, 104)
	stats_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats_card.draw.connect(_draw_stats_card)
	hud_layer.add_child(stats_card)
	hud_label = Label.new()
	hud_label.visible = false
	hud_layer.add_child(hud_label)

	exp_bar = Control.new()
	exp_bar.custom_minimum_size = Vector2(300, 46)
	exp_bar.size = exp_bar.custom_minimum_size
	exp_bar.position = Vector2(14, 122)
	exp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	exp_bar.draw.connect(_draw_exp_bar)
	hud_layer.add_child(exp_bar)

	level_banner = Label.new()
	level_banner.visible = false
	level_banner.text = ""
	level_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	level_banner.anchor_left = 0.5
	level_banner.anchor_right = 0.5
	level_banner.offset_left = -270
	level_banner.offset_top = 130
	level_banner.offset_right = 270
	level_banner.offset_bottom = 210
	level_banner.add_theme_font_size_override("font_size", 34)
	level_banner.add_theme_color_override("font_color", Color.WHITE)
	level_banner.add_theme_color_override("font_shadow_color", Color.BLACK)
	level_banner.add_theme_constant_override("shadow_offset_x", 3)
	level_banner.add_theme_constant_override("shadow_offset_y", 3)
	hud_layer.add_child(level_banner)

	timer_widget = Control.new()
	timer_widget.custom_minimum_size = Vector2(88, 88)
	timer_widget.anchor_left = 1.0
	timer_widget.anchor_right = 1.0
	timer_widget.offset_left = -106
	timer_widget.offset_top = 14
	timer_widget.offset_right = -18
	timer_widget.offset_bottom = 102
	timer_widget.draw.connect(_draw_timer_widget)
	hud_layer.add_child(timer_widget)
	_create_pause_button()
	_create_mobile_controls()
	_create_skill_control()
	_create_skill_toast()
	_update_hud()


func _create_pause_button() -> void:
	pause_button = Button.new()
	pause_button.text = "II"
	pause_button.custom_minimum_size = Vector2(58, 58)
	pause_button.anchor_left = 1.0
	pause_button.anchor_right = 1.0
	pause_button.offset_left = -176
	pause_button.offset_top = 22
	pause_button.offset_right = -118
	pause_button.offset_bottom = 80
	# No keyboard focus: otherwise Space/Enter (also the dash key) would press it and pause the game.
	pause_button.focus_mode = Control.FOCUS_NONE
	pause_button.add_theme_font_size_override("font_size", 22)
	var normal := _button_style(Color(0.02, 0.025, 0.04, 0.7), Color(0.34, 1.0, 0.78, 0.44))
	var hover := _button_style(Color(0.08, 0.15, 0.16, 0.9), Color(0.34, 1.0, 0.78, 0.86))
	pause_button.add_theme_stylebox_override("normal", normal)
	pause_button.add_theme_stylebox_override("hover", hover)
	pause_button.add_theme_stylebox_override("focus", hover)
	pause_button.add_theme_stylebox_override("pressed", _button_style(Color(0.09, 0.22, 0.21, 0.95), Color.WHITE))
	pause_button.add_theme_color_override("font_color", Color.WHITE)
	pause_button.add_theme_color_override("font_hover_color", Color.WHITE)
	pause_button.pressed.connect(_toggle_pause)
	hud_layer.add_child(pause_button)


func _create_mobile_controls() -> void:
	joystick_control = Control.new()
	joystick_control.custom_minimum_size = Vector2(178, 178)
	joystick_control.anchor_top = 1.0
	joystick_control.anchor_bottom = 1.0
	joystick_control.offset_left = 112
	joystick_control.offset_top = -200
	joystick_control.offset_right = 290
	joystick_control.offset_bottom = -22
	joystick_control.mouse_filter = Control.MOUSE_FILTER_STOP
	joystick_control.gui_input.connect(_on_joystick_input)
	joystick_control.draw.connect(_draw_joystick)
	hud_layer.add_child(joystick_control)

	dash_control = Control.new()
	dash_control.custom_minimum_size = Vector2(138, 138)
	dash_control.anchor_left = 1.0
	dash_control.anchor_right = 1.0
	dash_control.anchor_top = 1.0
	dash_control.anchor_bottom = 1.0
	dash_control.offset_left = -224
	dash_control.offset_top = -168
	dash_control.offset_right = -86
	dash_control.offset_bottom = -30
	dash_control.mouse_filter = Control.MOUSE_FILTER_STOP
	dash_control.gui_input.connect(_on_dash_input)
	dash_control.draw.connect(_draw_dash_button)
	hud_layer.add_child(dash_control)


func _create_skill_control() -> void:
	skill_control = Control.new()
	skill_control.custom_minimum_size = Vector2(126, 126)
	skill_control.anchor_left = 1.0
	skill_control.anchor_right = 1.0
	skill_control.anchor_top = 1.0
	skill_control.anchor_bottom = 1.0
	skill_control.offset_left = -374
	skill_control.offset_top = -155
	skill_control.offset_right = -248
	skill_control.offset_bottom = -29
	skill_control.mouse_filter = Control.MOUSE_FILTER_STOP
	skill_control.gui_input.connect(_on_skill_input)
	skill_control.draw.connect(_draw_skill_button)
	hud_layer.add_child(skill_control)


func _create_skill_toast() -> void:
	skill_toast = Label.new()
	skill_toast.visible = false
	skill_toast.anchor_left = 0.5
	skill_toast.anchor_right = 0.5
	skill_toast.offset_left = -210.0
	skill_toast.offset_top = 112.0
	skill_toast.offset_right = 210.0
	skill_toast.offset_bottom = 150.0
	skill_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	skill_toast.add_theme_font_size_override("font_size", 18)
	skill_toast.add_theme_color_override("font_color", Color.WHITE)
	skill_toast.add_theme_color_override("font_shadow_color", Color.BLACK)
	skill_toast.add_theme_constant_override("shadow_offset_x", 2)
	skill_toast.add_theme_constant_override("shadow_offset_y", 3)
	hud_layer.add_child(skill_toast)


func _on_joystick_input(event: InputEvent) -> void:
	if game_over:
		return

	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _joystick_pointer_id == -1:
			_joystick_pointer_id = touch.index
			_set_joystick_from_position(touch.position)
		elif not touch.pressed and touch.index == _joystick_pointer_id:
			_joystick_pointer_id = -1
			_set_joystick_vector(Vector2.ZERO)
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _joystick_pointer_id:
			_set_joystick_from_position(drag.position)
	elif event is InputEventMouseButton:
		var mouse_button := event as InputEventMouseButton
		if mouse_button.button_index == MOUSE_BUTTON_LEFT:
			_set_joystick_from_position(mouse_button.position if mouse_button.pressed else joystick_control.size * 0.5)
			if not mouse_button.pressed:
				_set_joystick_vector(Vector2.ZERO)
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		var motion := event as InputEventMouseMotion
		_set_joystick_from_position(motion.position)


func _set_joystick_from_position(local_position: Vector2) -> void:
	var center := joystick_control.size * 0.5
	var radius := joystick_control.size.x * 0.34
	_set_joystick_vector((local_position - center) / radius)


func _set_joystick_vector(value: Vector2) -> void:
	_joystick_vector = value.limit_length(1.0)
	player.set_virtual_move(_joystick_vector)
	joystick_control.queue_redraw()


func _draw_joystick() -> void:
	var center := joystick_control.size * 0.5
	var outer_radius := joystick_control.size.x * 0.41
	var inner_radius := joystick_control.size.x * 0.16
	var knob := center + _joystick_vector * joystick_control.size.x * 0.27
	var gate := PackedVector2Array()
	var gate_outline := PackedVector2Array()
	for i in 8:
		var angle := -PI * 0.5 + TAU * float(i) / 8.0
		gate.append(center + Vector2(cos(angle), sin(angle)) * outer_radius)
		gate_outline.append(center + Vector2(cos(angle), sin(angle)) * (outer_radius + 8.0))
	gate_outline.append(gate_outline[0])
	gate.append(gate[0])

	# An octagonal movement gate gives the control a crisp arcade-pad look while keeping full analog movement.
	joystick_control.draw_colored_polygon(gate_outline, Color(0.01, 0.018, 0.03, 0.68))
	joystick_control.draw_colored_polygon(gate, Color(0.04, 0.14, 0.15, 0.78))
	joystick_control.draw_polyline(gate, Color(0.34, 1.0, 0.78, 0.72), 2.5, true)
	for i in 8:
		var angle := TAU * float(i) / 8.0
		var direction := Vector2(cos(angle), sin(angle))
		var active := _joystick_vector.dot(direction) > 0.72
		var color := Color(0.95, 0.96, 0.68, 0.85) if active else Color(0.34, 1.0, 0.78, 0.3)
		joystick_control.draw_line(center + direction * 36.0, center + direction * (outer_radius - 12.0), color, 2.0)

	joystick_control.draw_circle(knob, inner_radius + 8.0, Color(0.34, 1.0, 0.78, 0.18))
	joystick_control.draw_circle(knob, inner_radius, Color(0.025, 0.06, 0.075, 0.96))
	joystick_control.draw_arc(knob, inner_radius, 0.0, TAU, 32, Color.WHITE, 1.6)
	joystick_control.draw_line(knob + Vector2(-9, 0), knob + Vector2(9, 0), Color(0.34, 1.0, 0.78, 0.86), 1.5)
	joystick_control.draw_line(knob + Vector2(0, -9), knob + Vector2(0, 9), Color(0.34, 1.0, 0.78, 0.86), 1.5)


func _on_skill_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		_use_color_skill()
	elif event is InputEventMouseButton:
		var mouse_button := event as InputEventMouseButton
		if mouse_button.button_index == MOUSE_BUTTON_LEFT and mouse_button.pressed:
			_use_color_skill()


func _use_color_skill() -> void:
	if game_over or _skill_cooldown > 0.0 or not player.alive:
		return

	_skill_cooldown = SKILL_COOLDOWN
	player.extend_color_time(SKILL_COLOR_EXTENSION)
	var origin = player.global_position
	match player.current_color_name:
		"Red":
			_clear_enemies_in_radius(origin, 180.0)
			_add_skill_effect("explosion", origin, 180.0, 0.45, Color("#ff4f70"))
		"Green":
			_apply_status_in_radius(origin, 205.0, "freeze_for", 3.5)
			_add_skill_effect("vines", origin, 205.0, 3.5, Color("#58df7e"))
		"Yellow":
			_add_skill_effect("sun", origin, 170.0, 4.5, Color("#ffd75a"))
		"Blue":
			_add_skill_effect("flood", origin, 230.0, 3.5, Color("#5ba8ff"))
		"Purple":
			_add_skill_effect("hex", origin, 245.0, 4.0, Color("#c16cff"))
		"White":
			player.boost_speed_for(5.0)
			_add_skill_effect("haste", origin, 86.0, 5.0, Color("#f5f7ff"))
		"Black":
			for i in 3:
				var angle = TAU * float(i) / 3.0 + player.velocity.angle()
				var hole_position = (origin + Vector2(cos(angle), sin(angle)) * 115.0).clamp(Vector2(70.0, 70.0), WORLD_SIZE - Vector2(70.0, 70.0))
				_add_skill_effect("hole", hole_position, 220.0, 4.0, Color("#8b7cff"))
	_shake(0.22)
	var skill_color: Color = player.current_color if player.current_color != Color.BLACK else Color("#b5a8ff")
	world_fx.ring(origin, skill_color, 200.0, 0.5, 7.0)
	world_fx.burst(origin, skill_color, 28, 360.0, 3.6, 0.6)
	post_fx.flash(skill_color, 0.22)
	_show_skill_toast("%s  //  COLOR +%.0fs" % [_get_skill_name(), SKILL_COLOR_EXTENSION], player.current_color)
	_update_hud()


func _show_skill_toast(message: String, color: Color) -> void:
	if skill_toast == null:
		return
	skill_toast.text = message
	skill_toast.add_theme_color_override("font_color", color if color != Color.BLACK else Color("#b5a8ff"))
	skill_toast.visible = true
	skill_toast.modulate.a = 0.0
	skill_toast.scale = Vector2(0.88, 0.88)
	var tween := create_tween()
	tween.tween_property(skill_toast, "modulate:a", 1.0, 0.12)
	tween.parallel().tween_property(skill_toast, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.75)
	tween.tween_property(skill_toast, "modulate:a", 0.0, 0.2)
	tween.tween_callback(func(): skill_toast.visible = false)


func _add_skill_effect(kind: String, origin: Vector2, radius: float, duration: float, color: Color) -> void:
	_skill_effects.append({"kind": kind, "origin": origin, "radius": radius, "duration": duration, "time": 0.0, "tick": 0.0, "color": color})


func _clear_enemies_in_radius(origin: Vector2, radius: float) -> void:
	for block in get_tree().get_nodes_in_group("color_blocks"):
		if block is Node2D and block.global_position.distance_to(origin) <= radius:
			_kill_block(block)


func _apply_status_in_radius(origin: Vector2, radius: float, method_name: String, seconds: float) -> void:
	for block in get_tree().get_nodes_in_group("color_blocks"):
		if block is Node2D and block.global_position.distance_to(origin) <= radius and block.has_method(method_name):
			block.call(method_name, seconds)


func _update_skill_effects(delta: float) -> void:
	for index in range(_skill_effects.size() - 1, -1, -1):
		var effect := _skill_effects[index]
		effect["time"] = float(effect["time"]) + delta
		effect["tick"] = float(effect["tick"]) - delta
		var origin: Vector2 = effect["origin"]
		var radius: float = effect["radius"]
		if effect["kind"] == "sun" and float(effect["tick"]) <= 0.0:
			_clear_enemies_in_radius(origin, radius)
			effect["tick"] = 0.45
		elif effect["kind"] == "flood":
			_apply_status_in_radius(origin, radius, "slow_for", 0.3)
		elif effect["kind"] == "hex":
			_apply_status_in_radius(origin, radius, "hex_for", 0.3)
		elif effect["kind"] == "hole":
			for block in get_tree().get_nodes_in_group("color_blocks"):
				if block is Node2D and block.global_position.distance_to(origin) <= radius:
					if block.global_position.distance_to(origin) < 28.0:
						_kill_block(block)
					elif block.has_method("pull_toward"):
						block.call("pull_toward", origin, 540.0, delta)
		_skill_effects[index] = effect
		if float(effect["time"]) >= float(effect["duration"]):
			_skill_effects.remove_at(index)
	if skill_fx_layer != null:
		# Haste follows the player; other effects remain anchored where they were cast.
		for effect in _skill_effects:
			if effect["kind"] == "haste":
				effect["origin"] = player.global_position
		skill_fx_layer.call("set_effects", _skill_effects)
	if skill_control != null:
		skill_control.queue_redraw()


func _get_skill_name() -> String:
	match player.current_color_name:
		"Red": return "BURST"
		"Green": return "VINES"
		"Yellow": return "SUN"
		"Blue": return "FLOOD"
		"Purple": return "HEX"
		"White": return "HASTE"
		"Black": return "VOID"
	return "SKILL"


func _draw_skill_button() -> void:
	var center := skill_control.size * 0.5
	var radius := skill_control.size.x * 0.4
	var skill_color = player.current_color if player.current_color != Color.BLACK else Color("#b5a8ff")
	var ready := _skill_cooldown <= 0.0
	var fill := 0.22 if ready else 0.08
	skill_control.draw_circle(center, radius + 9.0, Color(0.01, 0.015, 0.03, 0.72))
	skill_control.draw_circle(center, radius, Color(skill_color, fill))
	skill_control.draw_arc(center, radius, 0.0, TAU, 48, Color(skill_color, 0.94 if ready else 0.34), 3.0)
	if not ready:
		var progress := 1.0 - _skill_cooldown / SKILL_COOLDOWN
		skill_control.draw_arc(center, radius + 5.0, -PI * 0.5, -PI * 0.5 + TAU * progress, 48, Color.WHITE, 2.0)
	_draw_skill_icon(center, skill_color, ready)
	var label := _get_skill_name() if ready else "%.1fs" % _skill_cooldown
	skill_control.draw_string(ThemeDB.fallback_font, Vector2(0, skill_control.size.y - 8), label, HORIZONTAL_ALIGNMENT_CENTER, skill_control.size.x, 13, Color.WHITE)


func _draw_skill_icon(center: Vector2, color: Color, ready: bool) -> void:
	var icon_color := Color(color, 0.96 if ready else 0.4)
	match player.current_color_name:
		"Red":
			for i in 8:
				var direction := Vector2(cos(TAU * i / 8.0), sin(TAU * i / 8.0))
				skill_control.draw_line(center + direction * 8.0, center + direction * 25.0, icon_color, 3.0)
			skill_control.draw_circle(center, 9.0, Color(icon_color, 0.4))
		"Green":
			for i in 3:
				var x := -12.0 + i * 12.0
				skill_control.draw_line(center + Vector2(x, 18), center + Vector2(x + sin(i) * 7.0, -17), icon_color, 3.0)
				skill_control.draw_circle(center + Vector2(x + sin(i) * 7.0, -17), 5.0, icon_color)
		"Yellow":
			skill_control.draw_circle(center, 12.0, icon_color)
			for i in 8:
				var direction := Vector2(cos(TAU * i / 8.0), sin(TAU * i / 8.0))
				skill_control.draw_line(center + direction * 17.0, center + direction * 26.0, icon_color, 2.6)
		"Blue":
			for i in 3:
				var y := -12.0 + i * 12.0
				var wave := PackedVector2Array([center + Vector2(-24, y), center + Vector2(-8, y - 5), center + Vector2(8, y + 5), center + Vector2(24, y)])
				skill_control.draw_polyline(wave, icon_color, 2.6, true)
		"Purple":
			var hex := PackedVector2Array()
			for i in 6:
				var angle := TAU * float(i) / 6.0 - PI * 0.5
				hex.append(center + Vector2(cos(angle), sin(angle)) * 23.0)
			hex.append(hex[0])
			skill_control.draw_polyline(hex, icon_color, 3.0)
			skill_control.draw_string(ThemeDB.fallback_font, center + Vector2(-4, 7), "!", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 20, Color.WHITE)
		"White":
			for i in 3:
				var x := -16.0 + i * 12.0
				skill_control.draw_line(center + Vector2(x, 18), center + Vector2(x + 14, 0), icon_color, 3.0)
				skill_control.draw_line(center + Vector2(x + 14, 0), center + Vector2(x, -18), icon_color, 3.0)
		"Black":
			for i in 3:
				var ring_radius := 8.0 + i * 7.0
				skill_control.draw_arc(center, ring_radius, i * 1.5, i * 1.5 + TAU * 0.7, 24, icon_color, 2.4)
			skill_control.draw_circle(center, 7.0, Color(0.0, 0.0, 0.0, 0.96))


func _on_dash_input(event: InputEvent) -> void:
	if game_over:
		return

	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		_dash_pressed = touch.pressed
		if touch.pressed:
			player.trigger_virtual_dash()
		dash_control.queue_redraw()
	elif event is InputEventMouseButton:
		var mouse_button := event as InputEventMouseButton
		if mouse_button.button_index == MOUSE_BUTTON_LEFT:
			_dash_pressed = mouse_button.pressed
			if mouse_button.pressed:
				player.trigger_virtual_dash()
			dash_control.queue_redraw()


func _draw_dash_button() -> void:
	var center := dash_control.size * 0.5
	var radius := dash_control.size.x * 0.42
	var ready = player.get_dash_cooldown_left() <= 0.0
	var color := Color(0.95, 0.96, 0.68) if ready else Color(0.58, 0.64, 0.72)
	var fill_alpha := 0.28 if _dash_pressed else 0.16
	dash_control.draw_circle(center, radius + 8.0, Color(0.02, 0.025, 0.04, 0.62))
	dash_control.draw_circle(center, radius, Color(color, fill_alpha))
	dash_control.draw_arc(center, radius, 0.0, TAU, 48, Color(color, 0.62), 3.0)
	var bolt := PackedVector2Array([
		center + Vector2(-8, -32),
		center + Vector2(20, -8),
		center + Vector2(6, -8),
		center + Vector2(18, 30),
		center + Vector2(-20, 0),
		center + Vector2(-5, 0)
	])
	dash_control.draw_colored_polygon(bolt, Color(color, 0.92))
	dash_control.draw_polyline(PackedVector2Array([bolt[0], bolt[1], bolt[2], bolt[3], bolt[4], bolt[5], bolt[0]]), Color.WHITE, 1.4)


func _create_pause_screen() -> void:
	pause_layer = CanvasLayer.new()
	pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_layer.visible = false
	add_child(pause_layer)

	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.0, 0.0, 0.0, 0.52)
	pause_layer.add_child(shade)

	pause_panel = PanelContainer.new()
	pause_panel.anchor_left = 0.5
	pause_panel.anchor_top = 0.5
	pause_panel.anchor_right = 0.5
	pause_panel.anchor_bottom = 0.5
	pause_panel.offset_left = -180
	pause_panel.offset_top = -150
	pause_panel.offset_right = 180
	pause_panel.offset_bottom = 150
	pause_panel.add_theme_stylebox_override("panel", _button_style(Color(0.045, 0.05, 0.075, 0.97), Color(0.34, 1.0, 0.78, 0.52)))
	pause_layer.add_child(pause_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_bottom", 26)
	pause_panel.add_child(margin)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 18)
	margin.add_child(box)

	var title := Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color.WHITE)
	box.add_child(title)

	var hint := Label.new()
	hint.text = "WASD move  ·  SPACE dash  ·  E color skill"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(0.7, 0.8, 0.9, 0.8))
	box.add_child(hint)

	resume_button = _make_end_button("Resume")
	pause_menu_button = _make_end_button("Main Menu")
	box.add_child(resume_button)
	box.add_child(pause_menu_button)

	resume_button.pressed.connect(_resume_game)
	pause_menu_button.pressed.connect(_go_to_main_menu)


func _create_end_screen() -> void:
	end_layer = CanvasLayer.new()
	end_layer.visible = false
	end_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(end_layer)

	var shade := ColorRect.new()
	shade.name = "Shade"
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.0, 0.0, 0.0, 0.58)
	end_layer.add_child(shade)

	end_panel = PanelContainer.new()
	end_panel.anchor_left = 0.5
	end_panel.anchor_top = 0.5
	end_panel.anchor_right = 0.5
	end_panel.anchor_bottom = 0.5
	end_panel.offset_left = -240
	end_panel.offset_top = -235
	end_panel.offset_right = 240
	end_panel.offset_bottom = 235
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.045, 0.05, 0.075, 0.96)
	panel_style.border_color = Color(0.95, 0.22, 0.36, 0.52)
	panel_style.border_width_left = 1
	panel_style.border_width_top = 1
	panel_style.border_width_right = 1
	panel_style.border_width_bottom = 1
	panel_style.corner_radius_top_left = 8
	panel_style.corner_radius_top_right = 8
	panel_style.corner_radius_bottom_left = 8
	panel_style.corner_radius_bottom_right = 8
	panel_style.shadow_color = Color(0.0, 0.0, 0.0, 0.5)
	panel_style.shadow_size = 18
	end_panel.add_theme_stylebox_override("panel", panel_style)
	end_layer.add_child(end_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_bottom", 26)
	end_panel.add_child(margin)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 12)
	margin.add_child(box)

	end_title = Label.new()
	end_title.text = "RUN ENDED"
	end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_title.add_theme_font_size_override("font_size", 36)
	end_title.add_theme_color_override("font_color", Color(1.0, 0.42, 0.5))
	box.add_child(end_title)

	end_stats = Label.new()
	end_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	end_stats.add_theme_font_size_override("font_size", 18)
	end_stats.add_theme_color_override("font_color", Color(0.86, 0.9, 0.96))
	end_stats.add_theme_constant_override("line_spacing", 7)
	box.add_child(end_stats)

	# Second chance: revive once per run with a rewarded ad or shards.
	var revive_row := HBoxContainer.new()
	revive_row.add_theme_constant_override("separation", 10)
	box.add_child(revive_row)
	revive_ad_button = _make_end_button("Revive  -  Watch Ad")
	revive_shards_button = _make_end_button("Revive  -  %d Shards" % StoreCfg.REVIVE_GEM_COST)
	for b in [revive_ad_button, revive_shards_button]:
		b.custom_minimum_size = Vector2(200, 42)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 15)
		b.add_theme_stylebox_override("normal", _end_accent_style(Color(0.07, 0.24, 0.2), HUD_ACCENT))
		revive_row.add_child(b)
	double_button = _make_end_button("x2 Shards  -  Watch Ad")
	double_button.custom_minimum_size = Vector2(250, 42)
	double_button.add_theme_font_size_override("font_size", 15)
	double_button.add_theme_stylebox_override("normal", _end_accent_style(Color(0.2, 0.19, 0.07), Color(0.95, 0.96, 0.68)))
	box.add_child(double_button)

	restart_button = _make_end_button("Restart")
	box.add_child(restart_button)
	var exit_row := HBoxContainer.new()
	exit_row.add_theme_constant_override("separation", 10)
	box.add_child(exit_row)
	menu_button = _make_end_button("Main Menu")
	quit_button = _make_end_button("Quit")
	for b in [menu_button, quit_button]:
		b.custom_minimum_size = Vector2(150, 42)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		exit_row.add_child(b)

	revive_ad_button.pressed.connect(_on_revive_ad)
	revive_shards_button.pressed.connect(_on_revive_shards)
	double_button.pressed.connect(_on_double_ad)
	restart_button.pressed.connect(_end_restart)
	menu_button.pressed.connect(_end_to_menu)
	quit_button.pressed.connect(func(): get_tree().quit())


func _create_ascension_cutscene() -> void:
	cutscene_layer = CanvasLayer.new()
	cutscene_layer.visible = false
	cutscene_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(cutscene_layer)

	cutscene_shade = ColorRect.new()
	cutscene_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cutscene_shade.color = Color(0.0, 0.0, 0.0, 0.0)
	cutscene_layer.add_child(cutscene_shade)

	var center_box := VBoxContainer.new()
	center_box.anchor_left = 0.5
	center_box.anchor_top = 0.5
	center_box.anchor_right = 0.5
	center_box.anchor_bottom = 0.5
	center_box.offset_left = -340
	center_box.offset_top = -90
	center_box.offset_right = 340
	center_box.offset_bottom = 90
	center_box.alignment = BoxContainer.ALIGNMENT_CENTER
	center_box.add_theme_constant_override("separation", 14)
	cutscene_layer.add_child(center_box)

	cutscene_title = Label.new()
	cutscene_title.text = "ASCENSION"
	cutscene_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cutscene_title.add_theme_font_size_override("font_size", 48)
	cutscene_title.add_theme_color_override("font_color", Color("#f3e7ff"))
	cutscene_title.add_theme_color_override("font_shadow_color", Color.BLACK)
	cutscene_title.add_theme_constant_override("shadow_offset_x", 4)
	cutscene_title.add_theme_constant_override("shadow_offset_y", 4)
	center_box.add_child(cutscene_title)

	cutscene_subtitle = Label.new()
	cutscene_subtitle.text = "A new map opens."
	cutscene_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cutscene_subtitle.add_theme_font_size_override("font_size", 22)
	cutscene_subtitle.add_theme_color_override("font_color", Color("#8cf7ff"))
	cutscene_subtitle.add_theme_color_override("font_shadow_color", Color.BLACK)
	cutscene_subtitle.add_theme_constant_override("shadow_offset_x", 2)
	cutscene_subtitle.add_theme_constant_override("shadow_offset_y", 2)
	center_box.add_child(cutscene_subtitle)


func _make_end_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(250, 46)
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_size_override("font_size", 18)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.1, 0.12, 0.17)
	normal.border_color = Color(0.26, 0.3, 0.38)
	normal.border_width_left = 1
	normal.border_width_top = 1
	normal.border_width_right = 1
	normal.border_width_bottom = 1
	normal.corner_radius_top_left = 8
	normal.corner_radius_top_right = 8
	normal.corner_radius_bottom_left = 8
	normal.corner_radius_bottom_right = 8
	var focus := normal.duplicate() as StyleBoxFlat
	focus.bg_color = Color(0.12, 0.2, 0.2)
	focus.border_color = Color(0.34, 1.0, 0.78)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", focus)
	button.add_theme_stylebox_override("focus", focus)
	return button


func _end_accent_style(fill: Color, stroke: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = Color(stroke, 0.7)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	return style


func _button_style(fill: Color, stroke: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = stroke
	style.border_width_left = 1
	style.border_width_bottom = 1
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style


func _toggle_pause() -> void:
	if get_tree().paused:
		_resume_game()
	else:
		_pause_game()


func _pause_game() -> void:
	if game_over or ascension_cutscene_active:
		return

	get_tree().paused = true
	pause_layer.visible = true
	post_fx.desaturate_target = 0.6
	pause_panel.modulate.a = 0.0
	pause_panel.scale = Vector2(0.96, 0.96)
	var tween := create_tween().set_parallel(true)
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(pause_panel, "modulate:a", 1.0, 0.18)
	tween.tween_property(pause_panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	resume_button.grab_focus()


func _resume_game() -> void:
	get_tree().paused = false
	pause_layer.visible = false
	post_fx.desaturate_target = 0.0
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null:
		focused.release_focus()


func _go_to_main_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")


func _update_hud() -> void:
	var delta := get_process_delta_time()
	_hud_time += delta
	_xp_display = lerpf(_xp_display, float(absorb_xp), 1.0 - exp(-10.0 * delta))
	_xp_flash = max(_xp_flash - delta * 2.5, 0.0)
	var seconds_left := int(ceil(player.get_time_until_change()))
	if seconds_left != _last_timer_second:
		_last_timer_second = seconds_left
		if seconds_left <= 2 and seconds_left > 0 and not game_over:
			_pulse_control(timer_widget, 1.18)
	stats_card.queue_redraw()
	exp_bar.queue_redraw()
	timer_widget.queue_redraw()
	if skill_control != null:
		skill_control.queue_redraw()
	if dash_control != null:
		dash_control.queue_redraw()


func _pulse_control(control: Control, amount: float) -> void:
	if control == null:
		return
	control.pivot_offset = control.size * 0.5
	control.scale = Vector2.ONE * amount
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(control, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _draw_hud_panel(control: Control, rect: Rect2, accent: Color) -> void:
	control.draw_rect(rect.grow(3.0), Color(0.0, 0.0, 0.0, 0.25), true)
	control.draw_rect(rect, HUD_BG, true)
	control.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 2.0)), Color(accent, 0.75), true)
	control.draw_rect(rect, Color(accent, 0.28), false, 1.0)
	# Corner brackets for a sci-fi frame.
	var c := Color(accent, 0.9)
	var l := 10.0
	control.draw_line(rect.position, rect.position + Vector2(l, 0), c, 2.0)
	control.draw_line(rect.position, rect.position + Vector2(0, l), c, 2.0)
	control.draw_line(rect.end, rect.end - Vector2(l, 0), c, 2.0)
	control.draw_line(rect.end, rect.end - Vector2(0, l), c, 2.0)


func _draw_stats_card() -> void:
	var font := ThemeDB.fallback_font
	var rect := Rect2(Vector2.ZERO, stats_card.size)
	var accent := Color("#ff4fb8") if boss_active else HUD_ACCENT
	_draw_hud_panel(stats_card, rect, accent)
	var title := "BOSS  //  SURVIVE" if boss_active else "SURVIVAL TIME"
	stats_card.draw_string(font, Vector2(14, 22), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(accent, 0.9))
	var big := "%.1f" % (boss_time_left if boss_active else survival_time)
	stats_card.draw_string_outline(font, Vector2(14, 62), big, HORIZONTAL_ALIGNMENT_LEFT, -1, 38, 6, Color(0, 0, 0, 0.6))
	stats_card.draw_string(font, Vector2(14, 62), big, HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Color.WHITE)
	var big_w := font.get_string_size(big, HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x
	stats_card.draw_string(font, Vector2(18 + big_w, 62), "s", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.6))
	stats_card.draw_string(font, Vector2(14, 90), "BEST %.1f   SPD %.0f" % [best_time, player.speed], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.78, 0.84, 0.92))
	# Current -> next color chips.
	var now_color: Color = player.current_color
	var next_color: Color = player.get_next_color()
	var chip_y := 50.0
	_draw_color_chip(Vector2(rect.size.x - 96, chip_y), now_color, "NOW", 1.0)
	stats_card.draw_string(font, Vector2(rect.size.x - 71, chip_y + 5), ">", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.5))
	var urgency := 1.0 - clampf(player.get_time_until_change() / 1.5, 0.0, 1.0)
	_draw_color_chip(Vector2(rect.size.x - 36, chip_y), next_color, "NEXT", 0.75 + urgency * 0.25 * (0.5 + 0.5 * sin(_hud_time * 18.0)))


func _draw_color_chip(center: Vector2, color: Color, label: String, emphasis: float) -> void:
	var font := ThemeDB.fallback_font
	var display := color if color != Color.BLACK else Color(0.08, 0.08, 0.1)
	var rim := color if color != Color.BLACK else Color.WHITE
	stats_card.draw_circle(center, 20.0 * emphasis, Color(rim, 0.18))
	stats_card.draw_circle(center, 14.0, display)
	stats_card.draw_arc(center, 14.0, 0.0, TAU, 32, Color(rim, 0.95), 2.0)
	stats_card.draw_circle(center + Vector2(-4, -5), 3.5, Color(1, 1, 1, 0.45))
	var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	stats_card.draw_string(font, center + Vector2(-w * 0.5, 31), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 1, 1, 0.7))


func _draw_timer_widget() -> void:
	var font := ThemeDB.fallback_font
	var center := timer_widget.size * 0.5
	var radius := 31.0
	var time_left: float = player.get_time_until_change()
	var progress := clampf(time_left / player.change_time, 0.0, 1.0)
	var color: Color = player.get_next_color()
	if color == Color.BLACK:
		color = Color.WHITE
	var warn := time_left < 1.5 and not game_over
	var blink := (0.5 + 0.5 * sin(_hud_time * 20.0)) if warn else 0.0

	timer_widget.draw_circle(center, radius + 13.0, Color(0.02, 0.025, 0.04, 0.78))
	timer_widget.draw_circle(center, radius + 13.0 + blink * 4.0, Color(color, 0.08 + blink * 0.2))
	timer_widget.draw_arc(center, radius + 12.0, 0.0, TAU, 48, Color(color, 0.25), 1.0)
	timer_widget.draw_arc(center, radius, 0.0, TAU, 48, Color(1, 1, 1, 0.14), 6.0)
	timer_widget.draw_arc(center, radius, -PI * 0.5, -PI * 0.5 + TAU * progress, 48, Color(color, 0.35), 12.0)
	timer_widget.draw_arc(center, radius, -PI * 0.5, -PI * 0.5 + TAU * progress, 48, Color(color, 0.95), 5.0)
	var tip_angle := -PI * 0.5 + TAU * progress
	timer_widget.draw_circle(center + Vector2(cos(tip_angle), sin(tip_angle)) * radius, 4.5, Color.WHITE)
	var label := ("%.1f" % time_left) if time_left < 3.0 else str(int(ceil(time_left)))
	var font_size := 22 if time_left < 3.0 else 26
	var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var text_color := Color(1.0, 0.45, 0.5) if warn and blink > 0.5 else Color.WHITE
	timer_widget.draw_string(font, center + Vector2(-w * 0.5, 9), label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, text_color)
	var cap := "SWAP"
	var cw := font.get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	timer_widget.draw_string(font, center + Vector2(-cw * 0.5, radius + 24), cap, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(color, 0.85))


func _draw_exp_bar() -> void:
	var font := ThemeDB.fallback_font
	var rect := Rect2(Vector2.ZERO, exp_bar.size)
	var fill_ratio := clampf(_xp_display / float(ABSORBS_TO_ASCEND), 0.0, 1.0)
	var accent := HUD_ACCENT
	if boss_active:
		fill_ratio = clampf(boss_time_left / BOSS_SURVIVAL_TIME, 0.0, 1.0)
		accent = Color("#ff4fb8")
	var fill_color: Color = player.current_color if not boss_active else Color("#ff4fb8")
	if fill_color == Color.BLACK:
		fill_color = Color.WHITE
	_draw_hud_panel(exp_bar, rect, accent)
	var label_text := "LV %d   EXP %d / %d" % [current_level, absorb_xp, ABSORBS_TO_ASCEND]
	if boss_active:
		label_text = "BOSS ONSLAUGHT  %.1fs" % boss_time_left
	exp_bar.draw_string(font, Vector2(12, 17), label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
	var bar_rect := Rect2(Vector2(12, 25), Vector2(rect.size.x - 24, 11))
	exp_bar.draw_rect(bar_rect, Color(0.06, 0.08, 0.12, 0.95), true)
	var fill := Rect2(bar_rect.position, Vector2(bar_rect.size.x * fill_ratio, bar_rect.size.y))
	if fill.size.x > 0.0:
		exp_bar.draw_rect(fill.grow(2.0), Color(fill_color, 0.22 + _xp_flash * 0.4), true)
		exp_bar.draw_rect(fill, Color(fill_color, 0.92), true)
		exp_bar.draw_rect(Rect2(fill.position, Vector2(fill.size.x, 3.0)), Color(1, 1, 1, 0.35), true)
		# Moving sheen across the filled part.
		var sheen_x := fmod(_hud_time * 140.0, bar_rect.size.x + 60.0) - 30.0
		var sheen_start: float = max(sheen_x, 0.0)
		if sheen_start < fill.size.x:
			exp_bar.draw_rect(Rect2(bar_rect.position + Vector2(sheen_start, 0), Vector2(min(14.0, fill.size.x - sheen_start), bar_rect.size.y)), Color(1, 1, 1, 0.25), true)
	if not boss_active:
		for i in range(1, ABSORBS_TO_ASCEND):
			var x := bar_rect.position.x + bar_rect.size.x * float(i) / float(ABSORBS_TO_ASCEND)
			exp_bar.draw_line(Vector2(x, bar_rect.position.y), Vector2(x, bar_rect.end.y), Color(0, 0, 0, 0.7), 2.0)
	exp_bar.draw_rect(bar_rect, Color(1, 1, 1, 0.5), false, 1.0)


func _on_player_color_changed(_color_name: String, color_value: Color) -> void:
	if world_fx == null or post_fx == null:
		return
	var glow := color_value if color_value != Color.BLACK else Color.WHITE
	if survival_time > 0.1 and not game_over:
		world_fx.ring(player.global_position, glow, 110.0, 0.45, 5.0)
		world_fx.burst(player.global_position, glow, 16, 200.0, 3.0, 0.45)
		post_fx.flash(glow, 0.18)
		_pulse_control(stats_card, 1.04)
	_update_hud()


func _on_player_absorbed(_speed: float) -> void:
	if not game_over and not ascension_cutscene_active:
		absorb_xp = min(absorb_xp + 1, ABSORBS_TO_ASCEND)
		_xp_flash = 1.0
		_pulse_control(exp_bar, 1.06)
		_hitstop(0.045, 0.15)
		if absorb_xp >= ABSORBS_TO_ASCEND and current_level == 1:
			_begin_ascension_cutscene()
	_update_hud()


func _begin_ascension_cutscene() -> void:
	ascension_cutscene_active = true
	get_tree().paused = true
	cutscene_layer.visible = true
	cutscene_shade.color = Color(0.0, 0.0, 0.0, 0.0)
	cutscene_title.modulate.a = 0.0
	cutscene_subtitle.modulate.a = 0.0
	cutscene_title.scale = Vector2(0.88, 0.88)
	cutscene_subtitle.text = "Color energy is opening map2."

	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(cutscene_shade, "color", Color(0.0, 0.0, 0.0, 0.86), 0.35)
	tween.parallel().tween_property(cutscene_title, "modulate:a", 1.0, 0.25)
	tween.parallel().tween_property(cutscene_title, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.25)
	tween.tween_property(cutscene_subtitle, "modulate:a", 1.0, 0.25)
	tween.tween_interval(0.75)
	tween.tween_callback(_ascend_to_next_level)
	tween.tween_callback(func(): cutscene_subtitle.text = "Survive for 30 seconds.")
	tween.tween_interval(0.65)
	tween.tween_property(cutscene_title, "modulate:a", 0.0, 0.28)
	tween.parallel().tween_property(cutscene_subtitle, "modulate:a", 0.0, 0.28)
	tween.parallel().tween_property(cutscene_shade, "color", Color(0.0, 0.0, 0.0, 0.0), 0.35)
	tween.tween_callback(_finish_ascension_cutscene)


func _finish_ascension_cutscene() -> void:
	cutscene_layer.visible = false
	ascension_cutscene_active = false
	get_tree().paused = false
	_show_level_banner("LEVEL %d\nSURVIVE 30s" % current_level)


func _ascend_to_next_level() -> void:
	current_level += 1
	absorb_xp = 0
	boss_active = true
	boss_time_left = BOSS_SURVIVAL_TIME
	spawn_delay = 0.78
	player.position = WORLD_SIZE * 0.5
	if environment.has_method("set_map_level"):
		environment.set_map_level(current_level)
	_create_map_obstacles()
	for block in get_tree().get_nodes_in_group("color_blocks"):
		block.queue_free()
	if is_instance_valid(active_freeze_pickup):
		active_freeze_pickup.queue_free()
	if is_instance_valid(active_kill_pickup):
		active_kill_pickup.queue_free()
	active_freeze_pickup = null
	active_kill_pickup = null
	for hazard in get_tree().get_nodes_in_group("boss_hazards"):
		hazard.queue_free()
	_spawn_boss()
	_shake(0.65)
	world_fx.clear_all()
	world_fx.ring(Vector2(WORLD_SIZE.x * 0.5, 180.0), Color("#ff4fb8"), 320.0, 0.9, 10.0)
	world_fx.embers(Vector2(WORLD_SIZE.x * 0.5, 180.0), Color("#b86cff"), 30, 120.0)


func _spawn_boss() -> void:
	if is_instance_valid(active_boss):
		active_boss.queue_free()
	var boss := Area2D.new()
	boss.name = "ColorBoss"
	boss.set_script(BOSS_SCENE_SCRIPT)
	boss.position = Vector2(WORLD_SIZE.x * 0.5, 180.0)
	var shape := CollisionShape2D.new()
	var circle_shape := CircleShape2D.new()
	circle_shape.radius = 74.0
	shape.shape = circle_shape
	boss.add_child(shape)
	add_child(boss)
	boss.call("setup", player, current_level)
	boss.defeated.connect(_on_boss_defeated)
	active_boss = boss


func _on_boss_defeated() -> void:
	if not boss_active:
		return
	boss_active = false
	boss_time_left = 0.0
	if is_instance_valid(active_boss):
		active_boss.queue_free()
	active_boss = null
	for hazard in get_tree().get_nodes_in_group("boss_hazards"):
		hazard.queue_free()
	spawn_delay = 0.66
	bosses_survived += 1
	_show_level_banner("SURVIVED")
	world_fx.burst(player.global_position, Color("#ffd75a"), 60, 520.0, 5.0, 1.0)
	world_fx.ring(player.global_position, Color("#ffd75a"), 400.0, 0.9, 10.0)
	post_fx.flash(Color("#ffd75a"), 0.4)
	_shake(0.8)


func _show_level_banner(text: String) -> void:
	level_banner.text = text
	level_banner.visible = true
	level_banner.modulate.a = 0.0
	level_banner.scale = Vector2(0.92, 0.92)
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(level_banner, "modulate:a", 1.0, 0.18)
	tween.parallel().tween_property(level_banner, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(1.45)
	tween.tween_property(level_banner, "modulate:a", 0.0, 0.22)
	tween.tween_callback(func(): level_banner.visible = false)


func _on_player_died(reason: String) -> void:
	game_over = true
	var glow: Color = player.current_color if player.current_color != Color.BLACK else Color.WHITE
	world_fx.burst(player.global_position, glow, 50, 480.0, 5.0, 0.9)
	world_fx.burst(player.global_position, Color("#ff4f70"), 30, 300.0, 4.0, 0.8)
	world_fx.ring(player.global_position, Color.WHITE, 220.0, 0.7, 8.0)
	post_fx.flash(Color(1.0, 0.2, 0.3), 0.55)
	post_fx.desaturate_target = 0.75
	post_fx.danger_target = 0.0
	_new_best = survival_time > best_time
	_hitstop(0.35, 0.05)
	if survival_time > best_time:
		best_time = survival_time
		_save_best_time()
	for block in get_tree().get_nodes_in_group("color_blocks"):
		block.set_physics_process(false)
	if is_instance_valid(active_boss):
		active_boss.set_physics_process(false)
	for hazard in get_tree().get_nodes_in_group("boss_hazards"):
		hazard.set_process(false)
	_shake(0.85)
	_award_run_shards()
	_show_end_screen(reason)
	_update_hud()


func _show_end_screen(reason: String) -> void:
	end_title.text = "NEW BEST!" if _new_best else "RUN ENDED"
	end_title.add_theme_color_override("font_color", Color("#ffd75a") if _new_best else Color(1.0, 0.42, 0.5))
	_set_end_stats(0.0, reason)
	end_layer.visible = true
	end_panel.pivot_offset = end_panel.size * 0.5
	end_panel.modulate.a = 0.0
	end_panel.scale = Vector2(0.8, 0.8)
	end_title.pivot_offset = end_title.size * 0.5
	var tween := create_tween()
	tween.set_ignore_time_scale(true)
	tween.set_parallel(true)
	tween.tween_property(end_panel, "modulate:a", 1.0, 0.3)
	tween.tween_property(end_panel, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	# Count the survival time up from zero.
	tween.chain().tween_method(_set_end_stats.bind(reason), 0.0, survival_time, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if _new_best:
		var glow := create_tween().set_loops(4)
		glow.set_ignore_time_scale(true)
		glow.tween_property(end_title, "scale", Vector2(1.12, 1.12), 0.18)
		glow.tween_property(end_title, "scale", Vector2.ONE, 0.18)
	_refresh_end_buttons()
	restart_button.grab_focus()


func _set_end_stats(shown_time: float, reason: String) -> void:
	end_stats.text = "Survived  %.1fs\nBest  %.1fs   Level %d\n%s\n+%d shards   (you have %d)" % [
		shown_time, best_time, current_level, reason, run_shards, Shop.gems]


func _load_best_time() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		best_time = float(config.get_value("runs", "best_time", 0.0))


func _save_best_time() -> void:
	if _bot:
		return
	var config := ConfigFile.new()
	config.set_value("runs", "best_time", best_time)
	config.save(SAVE_PATH)


func _restart() -> void:
	get_tree().paused = false
	ascension_cutscene_active = false
	if cutscene_layer != null:
		cutscene_layer.visible = false
	for child in get_children():
		if child is Area2D:
			child.queue_free()
	game_over = false
	end_layer.visible = false
	Engine.time_scale = 1.0
	post_fx.desaturate_target = 0.0
	world_fx.clear_all()
	_xp_display = 0.0
	survival_time = 0.0
	spawn_timer = 0.0
	freeze_drop_timer = 0.0
	kill_drop_timer = 0.0
	enemy_freeze_timer = 0.0
	active_freeze_pickup = null
	active_kill_pickup = null
	spawned_blocks = 0
	_skill_cooldown = 0.0
	_skill_effects.clear()
	absorb_xp = 0
	current_level = 1
	boss_active = false
	boss_time_left = 0.0
	spawn_delay = 1.15
	run_shards = 0
	bosses_survived = 0
	revived = false
	shards_doubled = false
	if is_instance_valid(active_boss):
		active_boss.queue_free()
	active_boss = null
	for hazard in get_tree().get_nodes_in_group("boss_hazards"):
		hazard.queue_free()
	if environment.has_method("set_map_level"):
		environment.set_map_level(current_level)
	_create_map_obstacles()
	player.reset_player()
	_update_hud()
	_intro_flourish()


# ------------------------------------------------------------- shop / ads

## Pays the shards earned so far this run into the wallet (only the new part,
## so a revive followed by a second death doesn't pay twice).
func _award_run_shards() -> void:
	var total: int = Shop.gems_for_run(survival_time, bosses_survived) * (2 if shards_doubled else 1)
	var add := total - run_shards
	if add > 0:
		Shop.add_gems(add)
		run_shards = total


func _refresh_end_buttons() -> void:
	if revive_ad_button == null:
		return
	var ad_ok: bool = Shop.rewarded_ready()
	revive_ad_button.disabled = revived or not ad_ok
	revive_shards_button.disabled = revived or Shop.gems < StoreCfg.REVIVE_GEM_COST
	revive_ad_button.text = "Revive used" if revived else "Revive  -  Watch Ad"
	double_button.disabled = shards_doubled or run_shards <= 0 or not ad_ok
	double_button.text = "Shards doubled!" if shards_doubled else "x2 Shards  -  Watch Ad"


func _on_revive_ad() -> void:
	if revived or not game_over or Shop.busy:
		return
	Shop.show_rewarded(func(earned: bool) -> void:
		if earned and game_over and not revived:
			_revive())


func _on_revive_shards() -> void:
	if revived or not game_over or Shop.busy:
		return
	if Shop.spend_gems(StoreCfg.REVIVE_GEM_COST):
		_revive()


func _on_double_ad() -> void:
	if shards_doubled or run_shards <= 0 or Shop.busy:
		return
	Shop.show_rewarded(func(earned: bool) -> void:
		if earned and not shards_doubled:
			shards_doubled = true
			Shop.add_gems(run_shards)
			Shop.notify("+%d bonus shards" % run_shards, HUD_ACCENT)
			run_shards *= 2
			_set_end_stats(survival_time, "Shards doubled!")
			_refresh_end_buttons())


## Continue the same run: clear the area, unfreeze the arena, short shield.
func _revive() -> void:
	revived = true
	game_over = false
	end_layer.visible = false
	Engine.time_scale = 1.0
	post_fx.desaturate_target = 0.0
	for block in get_tree().get_nodes_in_group("color_blocks"):
		if block is Node2D and block.global_position.distance_to(player.global_position) < 220.0:
			_kill_block(block)
		else:
			block.set_physics_process(true)
	if is_instance_valid(active_boss):
		active_boss.set_physics_process(true)
	for hazard in get_tree().get_nodes_in_group("boss_hazards"):
		hazard.queue_free()
	player.revive(StoreCfg.REVIVE_SHIELD_SEC)
	world_fx.ring(player.global_position, HUD_ACCENT, 220.0, 0.6, 8.0)
	world_fx.burst(player.global_position, HUD_ACCENT, 36, 380.0, 4.0, 0.7)
	post_fx.flash(Color(0.6, 1.0, 0.9), 0.35)
	_show_level_banner("REVIVED")
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null:
		focused.release_focus()


## Leaving the end screen counts as a finished run; a paced interstitial may
## show first (never with Remove Ads), then the action runs.
func _end_restart() -> void:
	_leave_end_screen(_restart)


func _end_to_menu() -> void:
	_leave_end_screen(_go_to_main_menu)


func _leave_end_screen(action: Callable) -> void:
	if not game_over or Shop.busy or StoreUI.blocking():
		return
	Shop.on_run_finished()
	Shop.maybe_interstitial(action)
