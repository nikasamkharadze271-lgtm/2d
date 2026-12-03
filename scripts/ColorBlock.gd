extends Area2D

@export var speed: float = 95.0
@export var size: Vector2 = Vector2(28, 28)
@export var lifetime: float = 10.0

const ENEMY_FRAME_ROOT := "res://assets/extracted/enemy/"
const ENEMY_COLOR_KEYS := {
	"Black": "black",
	"Red": "red",
	"Blue": "blue",
	"Yellow": "yellow",
	"Green": "green",
	"Purple": "purple"
}

var color_name := "Red"
var block_color := Color.RED
var target: Node2D
var _age := 0.0
var _animation_name := "walk"
var _animation_time := 0.0
var _freeze_timer := 0.0
var _slow_timer := 0.0
var _hex_timer := 0.0
var _last_direction := Vector2.RIGHT
var _frames := {}
var _spawn_time := 0.0
var _dying := false


func _ready() -> void:
	add_to_group("color_blocks")
	body_entered.connect(_on_body_entered)
	_load_frames()
	queue_redraw()


func _physics_process(delta: float) -> void:
	_spawn_time += delta
	self_modulate.a = 1.0 - smoothstep(lifetime - 0.6, lifetime, _age)
	_slow_timer = max(_slow_timer - delta, 0.0)
	_hex_timer = max(_hex_timer - delta, 0.0)
	if _freeze_timer > 0.0:
		_freeze_timer = max(_freeze_timer - delta, 0.0)
		queue_redraw()
		return

	_age += delta
	_animation_time += delta
	if _age >= lifetime:
		die(false)
		return

	if target == null:
		return

	var direction := global_position.direction_to(target.global_position)
	if _hex_timer > 0.0:
		direction = direction.rotated(sin(_age * 8.0) * 0.9)
	_last_direction = direction
	var speed_multiplier := 0.38 if _slow_timer > 0.0 else 1.0
	global_position += direction * speed * speed_multiplier * delta
	queue_redraw()


func setup(new_color_name: String, new_color: Color, new_target: Node2D, new_speed: float) -> void:
	color_name = new_color_name
	block_color = new_color
	target = new_target
	speed = new_speed
	_age = 0.0
	_animation_name = "walk"
	_animation_time = 0.0
	queue_redraw()


func freeze_for(seconds: float) -> void:
	_freeze_timer = max(_freeze_timer, seconds)
	queue_redraw()


func slow_for(seconds: float) -> void:
	_slow_timer = max(_slow_timer, seconds)
	queue_redraw()


func hex_for(seconds: float) -> void:
	_hex_timer = max(_hex_timer, seconds)
	queue_redraw()


func pull_toward(origin: Vector2, strength: float, delta: float) -> void:
	var distance := global_position.distance_to(origin)
	if distance <= 1.0:
		return
	global_position += global_position.direction_to(origin) * strength * delta * clampf(1.0 - distance / 420.0, 0.18, 1.0)
	queue_redraw()


func _on_body_entered(body: Node) -> void:
	if _dying:
		return
	if body.has_method("hit_by_block"):
		var absorbed: bool = body.get("current_color") == block_color
		body.hit_by_block(color_name, block_color)
		if absorbed:
			var fx := _get_fx()
			if fx != null:
				fx.ring(global_position, _display_color(), 70.0, 0.35, 4.0)
				fx.text(global_position + Vector2(0, -26), "+1 EXP", _display_color().lightened(0.25), 20)
			die(true)
		else:
			queue_free()


## Removes the enemy with a burst. `big` is used for kills/absorbs, small poof for expiry.
func die(big: bool = true) -> void:
	if _dying:
		return
	_dying = true
	var fx := _get_fx()
	if fx != null:
		if big:
			fx.burst(global_position, _display_color(), 22, 300.0, 4.0, 0.55)
			fx.burst(global_position, Color.WHITE, 6, 180.0, 2.5, 0.3)
		else:
			fx.burst(global_position, _display_color(), 8, 110.0, 2.6, 0.4)
	queue_free()


func _get_fx() -> Node:
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group("world_fx")


func _display_color() -> Color:
	return Color.WHITE if block_color == Color.BLACK else block_color


func _is_friendly() -> bool:
	return target != null and target.get("current_color") == block_color


func _draw() -> void:
	var pulse := 0.5 + sin(_age * 7.0) * 0.5
	var end_warning := smoothstep(lifetime - 1.4, lifetime, _age)
	var warning_scale := 1.0 + end_warning * 0.18
	var radius = max(size.x, size.y) * 0.68
	var danger_color := block_color
	if block_color == Color.BLACK:
		danger_color = Color.WHITE

	var pop := _spawn_pop()
	var fade := 1.0 - smoothstep(lifetime - 0.6, lifetime, _age)
	if pop < 1.0 or fade < 1.0:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * pop)
	for i in 4:
		draw_circle(Vector2.ZERO, (radius + i * 8.0) * warning_scale, Color(danger_color, 0.16 - i * 0.03))
	_draw_allegiance(danger_color)

	if _draw_enemy_sprite(danger_color, pulse, end_warning):
		_draw_freeze_overlay()
		_draw_status_overlays()
		return

	var core = max(size.x, size.y) * 0.42
	var points := PackedVector2Array([
		Vector2(0, -radius),
		Vector2(radius * 0.82, 0),
		Vector2(0, radius),
		Vector2(-radius * 0.82, 0)
	])
	var closed_points := PackedVector2Array(points)
	closed_points.append(points[0])
	draw_colored_polygon(points, Color(0.02, 0.025, 0.04, 0.92))
	draw_polyline(closed_points, Color(danger_color, 0.95), 3.0)
	draw_polyline(closed_points, Color.WHITE, 1.0)

	draw_circle(Vector2.ZERO, core + pulse * 3.0 + end_warning * 4.0, Color(danger_color, 0.34))
	draw_circle(Vector2.ZERO, core * 0.42, danger_color)
	draw_circle(Vector2.ZERO, core * 0.18, Color.WHITE)

	var arrow_start = -_last_direction * radius * 0.28
	var arrow_end = _last_direction * radius * 0.74
	draw_line(arrow_start, arrow_end, Color.WHITE, 2.0)
	draw_circle(arrow_end, 3.5, Color.WHITE)
	_draw_freeze_overlay()
	_draw_status_overlays()


func _draw_freeze_overlay() -> void:
	if _freeze_timer <= 0.0:
		return

	var ice_color := Color("#73e8ff")
	draw_circle(Vector2.ZERO, 31.0, Color(ice_color, 0.15))
	draw_arc(Vector2.ZERO, 34.0, 0.0, TAU, 48, Color(ice_color, 0.82), 3.0)
	draw_line(Vector2(-18.0, -18.0), Vector2(18.0, 18.0), Color.WHITE, 1.6)
	draw_line(Vector2(-18.0, 18.0), Vector2(18.0, -18.0), Color.WHITE, 1.6)


func _draw_status_overlays() -> void:
	if _slow_timer > 0.0:
		var water := Color("#4ba8ff")
		draw_circle(Vector2.ZERO, 28.0, Color(water, 0.12))
		draw_arc(Vector2.ZERO, 28.0, -_age * 3.0, -_age * 3.0 + TAU * 0.68, 32, Color(water, 0.9), 2.4)
	if _hex_timer > 0.0:
		var curse := Color("#c16cff")
		var points := PackedVector2Array()
		for i in 6:
			var angle := TAU * float(i) / 6.0 + _age * 0.7
			points.append(Vector2(cos(angle), sin(angle)) * 25.0)
		points.append(points[0])
		draw_polyline(points, Color(curse, 0.92), 2.4)
		draw_string(ThemeDB.fallback_font, Vector2(-5, 6), "!", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, Color.WHITE)


func _load_frames() -> void:
	for color_key_name in ENEMY_COLOR_KEYS.keys():
		var key = ENEMY_COLOR_KEYS[color_key_name]
		_frames[color_key_name] = {
			"walk": [
				_load_frame(key, "walk", 0),
				_load_frame(key, "walk", 1),
				_load_frame(key, "walk", 2)
			],
			"dash": [_load_frame(key, "dash", 0)],
			"bite": [_load_frame(key, "bite", 0)]
		}


func _load_frame(color_key: String, animation: String, index: int) -> Texture2D:
	var frame_path := ENEMY_FRAME_ROOT + "%s_%s_%d.png" % [color_key, animation, index]
	var texture := load(frame_path) as Texture2D
	if texture:
		return texture

	var image := Image.load_from_file(frame_path)
	if image:
		return ImageTexture.create_from_image(image)
	return null


func _draw_enemy_sprite(danger_color: Color, pulse: float, end_warning: float) -> bool:
	if not _frames.has(color_name):
		return false

	var animation := "walk"
	var distance_to_target := INF
	if target != null:
		distance_to_target = global_position.distance_to(target.global_position)
	if distance_to_target < 70.0:
		animation = "bite"
	elif speed > 175.0:
		animation = "dash"
	if _animation_name != animation:
		_animation_name = animation
		_animation_time = 0.0

	var animation_frames: Array = _frames[color_name].get(animation, [])
	if animation_frames.is_empty():
		return false

	var frame_index := int(_animation_time * _get_enemy_animation_fps(animation)) % animation_frames.size()
	var texture := animation_frames[frame_index] as Texture2D
	if texture == null:
		return false

	var texture_size := texture.get_size()
	if texture_size.x <= 0.0 or texture_size.y <= 0.0:
		return false

	var target_height := _get_enemy_animation_height(animation)
	var target_size := Vector2(texture_size.x / texture_size.y * target_height, target_height)
	target_size *= 1.0 + end_warning * 0.16
	var bob := sin(_animation_time * TAU * 2.0) * _get_enemy_animation_bob(animation)
	var anchor := _get_enemy_animation_anchor(animation)
	var draw_offset := Vector2(-target_size.x * anchor.x, -target_size.y * anchor.y + bob)

	draw_circle(Vector2(0.0, 12.0), 16.0 + pulse * 3.0, Color(danger_color, 0.18))
	draw_circle(Vector2.ZERO, 8.0 + pulse * 2.5, Color(danger_color, 0.22))
	var pop := _spawn_pop()
	var squash := Vector2(1.0 + sin(_animation_time * TAU * 2.0) * 0.04, 1.0 - sin(_animation_time * TAU * 2.0) * 0.04)
	var flip := -1.0 if _last_direction.x < -0.1 else 1.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(flip * squash.x, squash.y) * pop)
	draw_texture_rect(texture, Rect2(draw_offset, target_size), false)
	if _spawn_time < 0.18:
		draw_texture_rect(texture, Rect2(draw_offset, target_size), false, Color(1.0, 1.0, 1.0, 1.0 - _spawn_time / 0.18))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * pop)
	return true


func _get_enemy_animation_fps(animation: String) -> float:
	match animation:
		"walk":
			return 9.0
		"dash":
			return 12.0
		"bite":
			return 10.0
	return 9.0


func _get_enemy_animation_height(animation: String) -> float:
	match animation:
		"walk":
			return 44.0
		"dash":
			return 38.0
		"bite":
			return 40.0
	return 44.0


func _get_enemy_animation_anchor(animation: String) -> Vector2:
	match animation:
		"walk":
			return Vector2(0.5, 0.60)
		"dash":
			return Vector2(0.5, 0.56)
		"bite":
			return Vector2(0.5, 0.58)
	return Vector2(0.5, 0.58)


func _get_enemy_animation_bob(animation: String) -> float:
	if animation == "walk":
		return 1.4
	return 0.4


func _spawn_pop() -> float:
	# Back-out ease from 0 to 1 over 0.32s.
	var k := clampf(_spawn_time / 0.32, 0.0, 1.0)
	var c := 1.70158
	return 1.0 + (c + 1.0) * pow(k - 1.0, 3.0) + c * pow(k - 1.0, 2.0)


func _draw_allegiance(color: Color) -> void:
	# Same color as the player = safe to absorb (rotating dashed ring); otherwise a red danger notch.
	if _is_friendly():
		for i in 6:
			var start := _age * 2.4 + TAU * float(i) / 6.0
			draw_arc(Vector2.ZERO, 30.0, start, start + 0.6, 8, Color(color.lightened(0.35), 0.9), 2.4)
	else:
		var pulse := 0.5 + 0.5 * sin(_age * 10.0)
		draw_arc(Vector2.ZERO, 27.0, 0.0, TAU, 32, Color(1.0, 0.2, 0.3, 0.18 + 0.22 * pulse), 2.0)
