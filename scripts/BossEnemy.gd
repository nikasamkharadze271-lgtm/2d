extends Area2D

signal defeated

const HAZARD_SCRIPT := preload("res://scripts/BossHazard.gd")
const WORLD_SIZE := Vector2(1920, 1440)

@export var speed: float = 72.0
@export var contact_cooldown: float = 0.9

const SIZE := Vector2(150, 210)
const COLLISION_RADIUS := 74.0
const BOSS_FRAME_ROOT := "res://assets/blender/boss/"
const PALETTE := [
	{"name": "Black", "color": Color.BLACK},
	{"name": "Red", "color": Color("#e84855")},
	{"name": "Blue", "color": Color("#2f80ed")},
	{"name": "Yellow", "color": Color("#f2c94c")},
	{"name": "Green", "color": Color("#27ae60")},
	{"name": "Purple", "color": Color("#9b51e0")}
]

var target: Node2D
var color_name := "Purple"
var boss_color := Color("#9b51e0")
var _age := 0.0
var _color_timer := 0.0
var _hit_cooldown_timer := 0.0
var _power_timer := 0.0
var _power_index := 0
var _palette_index := 5
var _animation_name := "idle"
var _animation_timer := 0.0
var _animation_hold_timer := 0.0
var _shield_timer := 0.0
var _is_moving := false
var _frames := {}


func _ready() -> void:
	add_to_group("bosses")
	body_entered.connect(_on_body_entered)
	_load_frames()
	_pick_color(_palette_index)
	queue_redraw()


func setup(new_target: Node2D, level: int) -> void:
	target = new_target
	speed = 74.0 + level * 8.0
	queue_redraw()


func _physics_process(delta: float) -> void:
	_age += delta
	_animation_timer += delta
	_animation_hold_timer = max(_animation_hold_timer - delta, 0.0)
	_shield_timer = max(_shield_timer - delta, 0.0)
	_color_timer += delta
	_hit_cooldown_timer = max(_hit_cooldown_timer - delta, 0.0)
	_power_timer += delta
	if _animation_hold_timer <= 0.0 and _animation_name != "idle":
		_animation_name = "idle"
		_animation_timer = 0.0
	if _color_timer >= 2.8:
		_color_timer = 0.0
		_pick_color((_palette_index + 1 + randi() % (PALETTE.size() - 1)) % PALETTE.size())

	if target != null:
		_is_moving = false
		var desired_distance := 260.0
		var distance := global_position.distance_to(target.global_position)
		if distance > desired_distance:
			global_position += global_position.direction_to(target.global_position) * speed * delta
			_is_moving = true
		elif distance < desired_distance * 0.55:
			global_position -= global_position.direction_to(target.global_position) * speed * 0.75 * delta
			_is_moving = true
		if _power_timer >= 1.35:
			_power_timer = 0.0
			_cast_next_power()
	else:
		_is_moving = false
	if _hit_cooldown_timer <= 0.0:
		for body in get_overlapping_bodies():
			if _try_contact_body(body):
				break
	queue_redraw()


func _load_frames() -> void:
	_frames = {
		"idle": _load_sequence("idle", 0, 4),
		"move": _load_sequence("move", 0, 4),
		"laser": _load_sequence("laser", 0, 4),
		"projectiles": _load_sequence("projectiles", 0, 4),
		"damaged": _load_sequence("damaged", 0, 3),
		"shield": _load_sequence("shield", 0, 4),
		"death": _load_sequence("death", 0, 3)
	}


func _load_sequence(animation: String, start_index: int, count: int) -> Array:
	var sequence := []
	for i in count:
		var index := start_index + i
		var texture := _load_frame(animation, index)
		if texture != null:
			sequence.append(texture)
	return sequence


func _load_frame(animation: String, index: int) -> Texture2D:
	var frame_path := BOSS_FRAME_ROOT + "boss_%s_%d.png" % [animation, index]
	if not ResourceLoader.exists(frame_path):
		return null
	return load(frame_path) as Texture2D


func _play_animation(animation: String, seconds: float) -> void:
	_animation_name = animation
	_animation_timer = 0.0
	_animation_hold_timer = seconds


func _on_body_entered(body: Node) -> void:
	_try_contact_body(body)


func _try_contact_body(body: Node) -> bool:
	if _hit_cooldown_timer > 0.0:
		return false
	if not body.has_method("hit_by_block"):
		return false

	_hit_cooldown_timer = contact_cooldown
	if _shield_timer > 0.0:
		body.hit_by_block("the boss shield", Color("#57ffd2"))
		return true
	body.hit_by_block("the survival boss", Color("#ff00aa"))
	return true


func _cast_next_power() -> void:
	var fx := get_tree().get_first_node_in_group("world_fx")
	if fx != null:
		fx.ring(global_position, Color("#b86cff"), 150.0, 0.4, 5.0)
		fx.embers(global_position, Color("#ff4fb8"), 8, 60.0)
	if _power_index % 5 == 0:
		_cast_ring_burst()
	elif _power_index % 5 == 1:
		_cast_void_beam()
	elif _power_index % 5 == 2:
		_cast_mines()
	elif _power_index % 5 == 3:
		_cast_shield_dash()
	else:
		_cast_teleport_ambush()
	_power_index += 1


func _cast_ring_burst() -> void:
	_play_animation("projectiles", 0.75)
	for i in 10:
		var angle := TAU * float(i) / 10.0
		var offset := Vector2(cos(angle), sin(angle)) * 190.0
		_spawn_circle_hazard(global_position + offset, 54.0, Color("#ff2b2b"), "spread laser", 0.5, 1.3, "fx_burst")


func _cast_void_beam() -> void:
	if target == null:
		return
	_play_animation("laser", 0.9)
	var direction := global_position.direction_to(target.global_position)
	var center := global_position + direction * 360.0
	var hazard := _spawn_rect_hazard(center, Vector2(760.0, 70.0), Color("#ff2b2b"), "boss laser", 0.65, 1.35, "fx_laser")
	hazard.rotation = direction.angle()


func _cast_mines() -> void:
	if target == null:
		return
	_play_animation("projectiles", 0.95)
	for i in 7:
		var offset := Vector2(randf_range(-320.0, 320.0), randf_range(-250.0, 250.0))
		var mine_position := (target.global_position + offset).clamp(Vector2(130.0, 130.0), WORLD_SIZE - Vector2(130.0, 130.0))
		_spawn_circle_hazard(mine_position, randf_range(42.0, 62.0), Color("#ff3535"), "boss projectile", 0.75, 2.0, "fx_core")


func _cast_shield_dash() -> void:
	if target == null:
		return
	_play_animation("shield", 1.0)
	_shield_timer = 1.25
	var direction := global_position.direction_to(target.global_position)
	global_position = (global_position + direction * 155.0).clamp(Vector2(130.0, 130.0), WORLD_SIZE - Vector2(130.0, 130.0))
	_spawn_circle_hazard(global_position, 92.0, Color("#2ea8ff"), "shield crash", 0.35, 1.0, "fx_shield")


func _cast_teleport_ambush() -> void:
	if target == null:
		return
	_play_animation("damaged", 0.7)
	var angle := randf_range(0.0, TAU)
	var ambush_offset := Vector2(cos(angle), sin(angle)) * 235.0
	global_position = (target.global_position + ambush_offset).clamp(Vector2(150.0, 150.0), WORLD_SIZE - Vector2(150.0, 150.0))
	_spawn_circle_hazard(global_position, 86.0, Color("#ff4d26"), "ambush explosion", 0.45, 1.1, "fx_smoke")


func _spawn_circle_hazard(position_value: Vector2, radius: float, color: Color, label: String, warning_time: float, duration: float, visual_style: String = "") -> Area2D:
	var hazard := Area2D.new()
	hazard.set_script(HAZARD_SCRIPT)
	hazard.global_position = position_value
	get_parent().add_child(hazard)
	hazard.call("setup_circle", radius, color, label, warning_time, duration, visual_style)
	return hazard


func _spawn_rect_hazard(position_value: Vector2, size: Vector2, color: Color, label: String, warning_time: float, duration: float, visual_style: String = "") -> Area2D:
	var hazard := Area2D.new()
	hazard.set_script(HAZARD_SCRIPT)
	hazard.global_position = position_value
	get_parent().add_child(hazard)
	hazard.call("setup_rect", size, color, label, warning_time, duration, visual_style)
	return hazard


func _pick_color(index: int) -> void:
	_palette_index = index
	color_name = PALETTE[index]["name"]
	boss_color = PALETTE[index]["color"]
	queue_redraw()


func _draw() -> void:
	var show_color := boss_color
	if show_color == Color.BLACK:
		show_color = Color.WHITE
	var pulse := 0.5 + sin(_age * 5.0) * 0.5
	var radius := COLLISION_RADIUS
	# Entrance: drop in from above with an elastic settle.
	var intro := clampf(_age / 0.9, 0.0, 1.0)
	var intro_scale := 1.0 + sin(intro * PI * 3.0) * (1.0 - intro) * 0.35
	var intro_lift := -220.0 * pow(1.0 - intro, 3.0)
	draw_set_transform(Vector2(0.0, intro_lift), 0.0, Vector2.ONE * intro_scale * clampf(intro * 3.0, 0.0, 1.0))

	# Soft hover shadow + tinted floor glow under the sprite (no busy rings over the art).
	_draw_ellipse_filled(Vector2(0.0, 118.0), Vector2(92.0, 22.0), Color(0.0, 0.0, 0.0, 0.35))
	_draw_ellipse_filled(Vector2(0.0, 118.0), Vector2(120.0 + pulse * 8.0, 30.0), Color(show_color, 0.10))
	if not _draw_boss_sprite(show_color):
		for i in 6:
			draw_circle(Vector2.ZERO, radius + i * 16.0 + pulse * 5.0, Color(show_color, 0.14 - i * 0.018))
		draw_circle(Vector2.ZERO, radius, Color(0.025, 0.02, 0.04, 0.96))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 80, Color(show_color, 0.92), 5.0)
	if _shield_timer > 0.0 and _animation_name != "shield":
		draw_arc(Vector2.ZERO, radius + 30.0, 0.0, TAU, 72, Color("#57ffd2", 0.8), 3.0)

	var charge := clampf(_power_timer / 1.35, 0.0, 1.0)
	var bar_rect := Rect2(Vector2(-60.0, -150.0), Vector2(120.0, 7.0))
	draw_rect(bar_rect.grow(3.0), Color(0.0, 0.0, 0.0, 0.58), true)
	draw_rect(bar_rect, Color(0.08, 0.04, 0.14, 0.95), true)
	draw_rect(Rect2(bar_rect.position, Vector2(bar_rect.size.x * charge, bar_rect.size.y)), Color("#b86cff"), true)
	draw_rect(bar_rect, Color.WHITE, false, 1.0)


func _draw_boss_sprite(tint_color: Color) -> bool:
	var draw_animation := _animation_name
	if draw_animation == "idle" and _is_moving and _frames.has("move"):
		draw_animation = "move"

	if not _frames.has(draw_animation):
		return false

	var animation_frames: Array = _frames[draw_animation]
	if animation_frames.is_empty():
		return false

	var fps := _get_animation_fps(draw_animation)

	var raw_frame_index := int(_animation_timer * fps)
	var frame_index := raw_frame_index % animation_frames.size()
	if not _animation_loops(draw_animation):
		frame_index = min(raw_frame_index, animation_frames.size() - 1)
	var texture := animation_frames[frame_index] as Texture2D
	if texture == null:
		return false

	var texture_size := texture.get_size()
	if texture_size.x <= 0.0 or texture_size.y <= 0.0:
		return false

	var target_height := _get_animation_height(draw_animation)
	var target_size := Vector2(texture_size.x / texture_size.y * target_height, target_height)
	var draw_scale := target_height / texture_size.y
	var anchor := _get_animation_anchor(draw_animation)
	var animation_offset := _get_animation_offset(draw_animation)
	var bob := sin(_age * 3.0) * 3.0
	var draw_offset := Vector2(-anchor.x * texture_size.x * draw_scale, -anchor.y * texture_size.y * draw_scale) + animation_offset
	if draw_animation == "idle" or draw_animation == "move":
		draw_offset.y += bob

	draw_texture_rect(texture, Rect2(draw_offset, target_size), false, Color.WHITE.lerp(tint_color, 0.08))
	return true


func _get_animation_fps(animation: String) -> float:
	match animation:
		"idle":
			return 5.0
		"move":
			return 10.0
		"laser", "projectiles":
			return 8.0
		"shield", "damaged":
			return 7.0
		"death":
			return 6.0
	return 7.0


func _animation_loops(animation: String) -> bool:
	return animation == "idle" or animation == "move"


# Blender frames: every animation shares one 256px canvas centred on the boss body.
const SPRITE_CANVAS_HEIGHT := 290.0


func _get_animation_height(_animation: String) -> float:
	return SPRITE_CANVAS_HEIGHT


func _get_animation_anchor(_animation: String) -> Vector2:
	return Vector2(0.5, 0.52)


func _get_animation_offset(_animation: String) -> Vector2:
	return Vector2.ZERO


func _draw_ellipse_filled(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 24:
		var angle := TAU * float(i) / 24.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)
