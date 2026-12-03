extends CharacterBody2D

signal color_changed(color_name: String, color_value: Color)
signal died(reason: String)
signal absorbed(speed: float)

@export var speed: float = 230.0
@export var change_time: float = 5.0
@export var dash_speed: float = 720.0
@export var dash_time: float = 0.14
@export var dash_cooldown: float = 2.0
@export var absorb_speed_gain: float = 8.0
@export var color_change_shield_time: float = 0.5

const SIZE := Vector2(34, 34)
const START_SIZE_MULTIPLIER := 0.8
const WORLD_SIZE := Vector2(1920, 1440)
const START_POSITION := WORLD_SIZE * 0.5
const START_COLOR := Color.BLACK
const Trails = preload("res://scripts/store/trails.gd")
const PLAYER_FRAME_ROOT := "res://assets/blender/player/"
const PLAYER_COLOR_KEYS := {
	"Black": "black",
	"Red": "red",
	"Blue": "blue",
	"Yellow": "yellow",
	"Green": "green",
	"Purple": "purple",
	"White": "white"
}
const PALETTE := [
	{"name": "Black", "color": Color.BLACK},
	{"name": "Red", "color": Color("#e84855")},
	{"name": "Blue", "color": Color("#2f80ed")},
	{"name": "Yellow", "color": Color("#f2c94c")},
	{"name": "Green", "color": Color("#27ae60")},
	{"name": "Purple", "color": Color("#9b51e0")},
	{"name": "White", "color": Color("#f5f7ff")}
]

var current_color := START_COLOR
var current_color_name := "Black"
var size_multiplier := START_SIZE_MULTIPLIER
var alive := true
var _change_timer := 0.0
var _last_palette_index := 0
var _next_palette_index := 1
var _dash_timer := 0.0
var _dash_cooldown_timer := 0.0
var _shield_timer := 0.0
var _animation_time := 0.0
var _sprite_animation := "idle"
var _sprite_animation_time := 0.0
var _visual_facing := 1.0
var _dash_direction := Vector2.RIGHT
var _last_move_direction := Vector2.RIGHT
var _trail_points: Array[Vector2] = []
var _virtual_move := Vector2.ZERO
var _virtual_dash_requested := false
var _frames := {}
var _ability_speed_timer := 0.0
var _squash := Vector2.ONE
var _run_clock := 0.0
var _color_pulse := 0.0
var _ghosts: Array[Dictionary] = []
var _ghost_timer := 0.0
var _last_texture: Texture2D
var _last_draw_rect := Rect2()
# Cosmetic trail bought in the shop (purely visual): [world_pos, age] oldest first.
var _cosmetic_pts: Array = []
var _cosmetic_timer := 0.0


func _ready() -> void:
	_load_frames()
	_update_collision_size()
	_pick_color(0)


func _physics_process(delta: float) -> void:
	_animation_time += delta
	_sprite_animation_time += delta
	_squash = _squash.lerp(Vector2.ONE, 1.0 - exp(-14.0 * delta))
	_color_pulse = max(_color_pulse - delta * 1.8, 0.0)
	_update_ghosts(delta)
	_age_cosmetic_trail(delta)
	if not alive:
		velocity = Vector2.ZERO
		queue_redraw()
		return

	_dash_cooldown_timer = max(_dash_cooldown_timer - delta, 0.0)
	_shield_timer = max(_shield_timer - delta, 0.0)
	_ability_speed_timer = max(_ability_speed_timer - delta, 0.0)
	_change_timer += delta
	if _change_timer >= change_time:
		_change_timer = 0.0
		_pick_new_color()

	var input_vector := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or Input.is_action_pressed("ui_left"):
		input_vector.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or Input.is_action_pressed("ui_right"):
		input_vector.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or Input.is_action_pressed("ui_up"):
		input_vector.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or Input.is_action_pressed("ui_down"):
		input_vector.y += 1.0
	input_vector += _virtual_move

	var move_direction := input_vector.normalized()
	if move_direction != Vector2.ZERO:
		_last_move_direction = move_direction
		if abs(move_direction.x) > 0.15:
			_visual_facing = sign(move_direction.x)

	# ui_accept already covers Space/Enter; just-pressed so holding the key doesn't auto-repeat dashes.
	if (Input.is_action_just_pressed("ui_accept") or _virtual_dash_requested) and _dash_cooldown_timer <= 0.0 and _dash_timer <= 0.0:
		_dash_direction = _last_move_direction
		_dash_timer = dash_time
		_dash_cooldown_timer = dash_cooldown
		_squash = Vector2(1.14, 0.9)
		var fx := get_tree().get_first_node_in_group("world_fx")
		if fx != null:
			fx.burst(global_position - _dash_direction * 18.0, _get_glow_color(), 14, 220.0, 3.2, 0.35)
			fx.ring(global_position, _get_glow_color(), 54.0, 0.28, 3.0)
	_virtual_dash_requested = false

	if _dash_timer > 0.0:
		_dash_timer = max(_dash_timer - delta, 0.0)
		velocity = _dash_direction * dash_speed
		if abs(_dash_direction.x) > 0.15:
			_visual_facing = sign(_dash_direction.x)
	else:
		var ability_speed_multiplier := 1.65 if _ability_speed_timer > 0.0 else 1.0
		velocity = move_direction * speed * ability_speed_multiplier

	move_and_slide()
	# Run cycle advances with actual ground speed so feet don't slide at low/high speeds.
	_run_clock += delta * clampf(velocity.length() / 230.0, 0.55, 1.8)
	position.x = clamp(position.x, 28.0, WORLD_SIZE.x - 28.0)
	position.y = clamp(position.y, 30.0, WORLD_SIZE.y - 30.0)
	_update_trail()
	_emit_cosmetic_trail()
	queue_redraw()


func hit_by_block(block_color_name: String, block_color: Color) -> void:
	if not alive:
		return

	if block_color != current_color:
		if _shield_timer > 0.0:
			return
		alive = false
		queue_redraw()
		died.emit("Touched " + block_color_name + " while you were " + current_color_name + ".")
	else:
		absorb_enemy()


func absorb_enemy() -> void:
	speed = min(speed + absorb_speed_gain, 380.0)
	absorbed.emit(speed)


func get_time_until_change() -> float:
	return max(change_time - _change_timer, 0.0)


func get_dash_cooldown_left() -> float:
	return max(_dash_cooldown_timer, 0.0)


func extend_color_time(seconds: float) -> void:
	# Moving the elapsed timer backward keeps the active color instead of forcing a new roll.
	_change_timer = max(_change_timer - seconds, -change_time)
	queue_redraw()


func boost_speed_for(seconds: float) -> void:
	_ability_speed_timer = max(_ability_speed_timer, seconds)
	queue_redraw()


func get_next_color_name() -> String:
	return PALETTE[_next_palette_index]["name"]


func get_next_color() -> Color:
	return PALETTE[_next_palette_index]["color"]


func set_virtual_move(direction: Vector2) -> void:
	_virtual_move = direction.limit_length(1.0)


func trigger_virtual_dash() -> void:
	_virtual_dash_requested = true


func is_shielded() -> bool:
	return _shield_timer > 0.0


func reset_player() -> void:
	alive = true
	speed = 230.0
	size_multiplier = START_SIZE_MULTIPLIER
	_change_timer = 0.0
	_dash_timer = 0.0
	_dash_cooldown_timer = 0.0
	_shield_timer = 0.0
	_animation_time = 0.0
	_sprite_animation = "idle"
	_sprite_animation_time = 0.0
	_visual_facing = 1.0
	_dash_direction = Vector2.RIGHT
	_last_move_direction = Vector2.RIGHT
	_virtual_move = Vector2.ZERO
	_virtual_dash_requested = false
	_ability_speed_timer = 0.0
	_trail_points.clear()
	_cosmetic_pts.clear()
	_ghosts.clear()
	_squash = Vector2.ONE
	position = START_POSITION
	_update_collision_size()
	_pick_color(0)


func _pick_new_color() -> void:
	_pick_color(_next_palette_index)


func _pick_color(index: int) -> void:
	_last_palette_index = index
	current_color_name = PALETTE[index]["name"]
	current_color = PALETTE[index]["color"]
	_queue_next_color()
	_shield_timer = color_change_shield_time
	_color_pulse = 1.0
	_squash = Vector2(0.92, 1.08)
	color_changed.emit(current_color_name, current_color)
	queue_redraw()


func _queue_next_color() -> void:
	_next_palette_index = randi() % PALETTE.size()
	if PALETTE.size() > 1:
		while _next_palette_index == _last_palette_index:
			_next_palette_index = randi() % PALETTE.size()


func _update_collision_size() -> void:
	var collision_shape := $CollisionShape2D
	if collision_shape.shape is RectangleShape2D:
		collision_shape.shape.size = SIZE * size_multiplier
	queue_redraw()


func _draw() -> void:
	var current_size := SIZE * size_multiplier
	var glow_color := _get_glow_color()
	_draw_ghosts(glow_color)
	_draw_motion_trail(glow_color)
	_draw_cosmetic_trail(glow_color)
	if _color_pulse > 0.0:
		var k := 1.0 - _color_pulse
		draw_circle(Vector2.ZERO, lerpf(18.0, 64.0, k), Color(glow_color, 0.18 * _color_pulse))
		draw_arc(Vector2.ZERO, lerpf(20.0, 78.0, k), 0.0, TAU, 48, Color(glow_color, 0.9 * _color_pulse), 4.0 * _color_pulse + 1.0)
	if _shield_timer > 0.0:
		# Brief invulnerability after a color swap: thin fading ring, light tint.
		var shield_k := clampf(_shield_timer / color_change_shield_time, 0.0, 1.0)
		var shield_r := current_size.length() * 0.95
		draw_circle(Vector2(0, -6), shield_r, Color(glow_color, 0.08 * shield_k))
		draw_arc(Vector2(0, -6), shield_r, _animation_time * 4.0, _animation_time * 4.0 + TAU * 0.8, 40, Color(glow_color, 0.85 * shield_k), 2.0)
	if _ability_speed_timer > 0.0:
		draw_circle(Vector2.ZERO, current_size.length() * 0.9, Color(0.95, 0.97, 1.0, 0.12))
		draw_arc(Vector2.ZERO, current_size.length() * 0.92, -_animation_time * 5.0, -_animation_time * 5.0 + TAU * 0.72, 40, Color.WHITE, 2.4)
	if not _draw_sprite_runner(glow_color):
		_draw_neon_runner(glow_color)


func _load_frames() -> void:
	for color_name in PLAYER_COLOR_KEYS.keys():
		var key: String = PLAYER_COLOR_KEYS[color_name]
		_frames[color_name] = {
			"idle": _load_sequence(key, "idle"),
			"run": _load_sequence(key, "run"),
			"dash": _load_sequence(key, "dash"),
			"death": _load_sequence(key, "death")
		}


func _load_sequence(color_key: String, animation: String) -> Array:
	# Loads <color>_<anim>_0.png, _1.png, ... until a frame is missing.
	var sequence := []
	for index in 16:
		var frame_path := PLAYER_FRAME_ROOT + "%s_%s_%d.png" % [color_key, animation, index]
		if not ResourceLoader.exists(frame_path):
			break
		var texture := load(frame_path) as Texture2D
		if texture != null:
			sequence.append(texture)
	return sequence


func _draw_sprite_runner(glow_color: Color) -> bool:
	if not _frames.has(current_color_name):
		return false

	var animation := "idle"
	if not alive:
		animation = "death"
	elif _dash_timer > 0.0:
		animation = "dash"
	elif velocity.length() > 15.0:
		animation = "run"

	if _sprite_animation != animation:
		_sprite_animation = animation
		_sprite_animation_time = 0.0

	var animation_frames: Array = _frames[current_color_name].get(animation, [])
	if animation_frames.is_empty():
		return false

	var fps := _get_sprite_animation_fps(animation)
	var frame_index := int(_sprite_animation_time * fps) % animation_frames.size()
	if animation == "run":
		frame_index = int(_run_clock * RUN_FRAMES_PER_SECOND) % animation_frames.size()
	if animation == "death":
		frame_index = min(int(_sprite_animation_time * fps), animation_frames.size() - 1)
	var texture := animation_frames[frame_index] as Texture2D
	if texture == null:
		return false

	var texture_size := texture.get_size()
	if texture_size.x <= 0.0 or texture_size.y <= 0.0:
		return false

	var target_height := _get_sprite_animation_height(animation) * size_multiplier
	var target_size := Vector2(texture_size.x / texture_size.y * target_height, target_height)
	var anchor := _get_sprite_animation_anchor(animation)
	var draw_offset := Vector2(-target_size.x * anchor.x, -target_size.y * anchor.y)
	draw_offset += _get_sprite_animation_offset(animation) * size_multiplier
	# The rendered frames already contain the body bob; only the ground shadow reacts.
	var airborne := animation == "run" and frame_index % 4 == 3
	var shadow_alpha := 0.18 if airborne else 0.26
	var shadow_radius := 17.0 if airborne else 20.0
	draw_circle(Vector2(0.0, 24.0), shadow_radius * size_multiplier, Color(0.0, 0.0, 0.0, shadow_alpha))
	draw_circle(Vector2(0.0, -4.0), 28.0 * size_multiplier, Color(glow_color, 0.12))
	var vis_scale := _squash
	var feet := 24.0 * size_multiplier
	draw_set_transform(Vector2(0.0, feet * (1.0 - vis_scale.y)), 0.0, Vector2(vis_scale.x * (-1.0 if _visual_facing < 0.0 else 1.0), vis_scale.y))
	var sprite_rect := Rect2(draw_offset, target_size)
	draw_texture_rect(texture, sprite_rect, false)
	if _color_pulse > 0.0:
		# Brief glow-tinted overdraw sells the color swap.
		draw_texture_rect(texture, sprite_rect, false, Color(glow_color.lightened(0.3), _color_pulse * 0.55))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_last_texture = texture
	_last_draw_rect = sprite_rect
	return true


func _get_sprite_animation_fps(animation: String) -> float:
	match animation:
		"idle":
			return 5.0
		"run":
			return 12.0
		"dash":
			return 10.0
		"death":
			return 7.0
	return 8.0


# All Blender frames share one 192px canvas and camera, so size and anchor are uniform:
# the character is ~68% of the canvas tall and the hips sit at 56% down.
const SPRITE_CANVAS_HEIGHT := 150.0
const SPRITE_ANCHOR := Vector2(0.5, 0.56)
const RUN_FRAMES_PER_SECOND := 15.0


func _get_sprite_animation_height(_animation: String) -> float:
	return SPRITE_CANVAS_HEIGHT


func _get_sprite_animation_anchor(_animation: String) -> Vector2:
	return SPRITE_ANCHOR


func _get_sprite_animation_offset(_animation: String) -> Vector2:
	return Vector2.ZERO


func _update_trail() -> void:
	if velocity.length() < 18.0:
		if _trail_points.size() > 0:
			_trail_points.pop_back()
		return

	_trail_points.push_front(Vector2.ZERO)
	if _trail_points.size() > 8:
		_trail_points.pop_back()
	for i in range(1, _trail_points.size()):
		_trail_points[i] -= velocity.normalized() * (4.0 + i * 1.5)


func _draw_motion_trail(glow_color: Color) -> void:
	# Small speed streaks at foot level (big blobs smeared over the sprite's legs).
	for i in range(1, _trail_points.size()):
		var alpha: float = 0.18 * (1.0 - float(i) / maxf(float(_trail_points.size()), 1.0))
		var foot := Vector2(0.0, 22.0)
		draw_line(_trail_points[i - 1] + foot, _trail_points[i] + foot, Color(glow_color, alpha), 3.0 - i * 0.25)


func _get_glow_color() -> Color:
	if current_color == Color.BLACK:
		return Color.WHITE
	return current_color


func _draw_neon_runner(glow_color: Color) -> void:
	var running := velocity.length() > 15.0
	var dashing := _dash_timer > 0.0
	var phase := _animation_time * (13.0 if running else 4.0)
	var bob := sin(phase) * (2.4 if running else 0.8)
	var lean := 12.0 if dashing else (5.0 if running else 0.0)
	var stride := sin(phase) * (17.0 if dashing else (12.0 if running else 2.0))
	var arm_stride := -stride * 0.78
	var facing := _visual_facing

	if dashing:
		for i in 4:
			var offset := Vector2((-16.0 - i * 12.0) * facing, 4.0 + i * 1.1)
			_draw_neon_line(offset + Vector2(-16.0 * facing, -16.0), offset + Vector2(12.0 * facing, -12.0), Color(glow_color, 0.7 - i * 0.12), 2.0)
			_draw_neon_line(offset + Vector2(-18.0 * facing, 11.0), offset + Vector2(10.0 * facing, 9.0), Color(glow_color, 0.55 - i * 0.1), 2.0)

	var hip := Vector2(-2.0 * facing, 9.0 + bob)
	var waist := Vector2(lean * 0.45 * facing, 0.0 + bob)
	var chest := Vector2(lean * facing, -15.0 + bob)
	var head := Vector2((lean + 5.0) * facing, -39.0 + bob)
	var shoulder_left := chest + Vector2(-12.0 * facing, 1.0)
	var shoulder_right := chest + Vector2(13.0 * facing, 2.0)
	var hip_left := hip + Vector2(-9.0 * facing, 2.0)
	var hip_right := hip + Vector2(10.0 * facing, 2.0)

	var front_foot := Vector2((14.0 + stride) * facing, 29.0)
	var back_foot := Vector2((-13.0 - stride * 0.62) * facing, 29.0)
	var front_knee := Vector2((6.0 + stride * 0.48) * facing, 16.0 + abs(stride) * 0.08)
	var back_knee := Vector2((-7.0 - stride * 0.28) * facing, 17.0)

	var front_hand := Vector2((22.0 + arm_stride) * facing, 5.0 + bob)
	var back_hand := Vector2((-16.0 - arm_stride * 0.55) * facing, 7.0 + bob)
	var front_elbow := Vector2((15.0 + arm_stride * 0.44) * facing, -6.0 + bob)
	var back_elbow := Vector2((-12.0 - arm_stride * 0.32) * facing, -4.0 + bob)

	draw_circle(Vector2(0.0, 28.0), 18.0, Color(0.0, 0.0, 0.0, 0.28))
	_draw_human_limb(hip_right, front_knee, front_foot, glow_color, true)
	_draw_human_limb(hip_left, back_knee, back_foot, Color(glow_color, 0.72), false)
	_draw_human_arm(shoulder_right, front_elbow, front_hand, glow_color, true)
	_draw_human_arm(shoulder_left, back_elbow, back_hand, Color(glow_color, 0.72), false)
	_draw_human_torso(shoulder_left, shoulder_right, hip_right, hip_left, chest, waist, glow_color)
	_draw_neon_head(head, glow_color, facing)


func _draw_human_torso(
	shoulder_left: Vector2,
	shoulder_right: Vector2,
	hip_right: Vector2,
	hip_left: Vector2,
	chest: Vector2,
	waist: Vector2,
	glow_color: Color
) -> void:
	var suit_dark := Color(0.018, 0.022, 0.035, 0.95)
	var torso := PackedVector2Array([
		shoulder_left,
		shoulder_right,
		hip_right + Vector2(1.0, 5.0),
		hip_left + Vector2(-1.0, 5.0)
	])
	for i in 3:
		draw_colored_polygon(torso, Color(glow_color, 0.07 - i * 0.015))
	draw_colored_polygon(torso, suit_dark)
	_draw_neon_line(shoulder_left, shoulder_right, Color(glow_color, 0.85), 2.4)
	_draw_neon_line(shoulder_left, hip_left, Color(glow_color, 0.58), 2.0)
	_draw_neon_line(shoulder_right, hip_right, Color(glow_color, 0.75), 2.0)
	_draw_neon_line(chest, waist, Color.WHITE, 1.4)
	draw_circle(chest, 16.0, Color(glow_color, 0.11))
	draw_circle(chest, 5.2, Color(glow_color, 0.9))
	draw_circle(chest, 2.0, Color.WHITE)


func _draw_human_limb(hip: Vector2, knee: Vector2, foot: Vector2, glow_color: Color, front: bool) -> void:
	var width := 6.2 if front else 5.2
	_draw_neon_line(hip, knee, glow_color, width)
	_draw_neon_line(knee, foot, glow_color, width)
	draw_circle(knee, width * 0.85, Color(0.02, 0.025, 0.04, 0.92))
	draw_circle(knee, width * 0.45, Color(glow_color, 0.8))
	var foot_tip := foot + Vector2(10.0 * _visual_facing, 0.0)
	draw_line(foot - Vector2(7.0 * _visual_facing, 0.0), foot_tip, Color(glow_color, 0.92), 5.0)
	draw_line(foot - Vector2(7.0 * _visual_facing, 0.0), foot_tip, Color.WHITE, 1.3)


func _draw_human_arm(shoulder: Vector2, elbow: Vector2, hand: Vector2, glow_color: Color, front: bool) -> void:
	var width := 4.8 if front else 4.0
	_draw_neon_line(shoulder, elbow, glow_color, width)
	_draw_neon_line(elbow, hand, glow_color, width)
	draw_circle(hand, 4.6, Color(0.02, 0.025, 0.04, 0.95))
	draw_circle(hand, 2.2, Color(glow_color, 0.95))


func _draw_neon_head(center: Vector2, glow_color: Color, facing: float) -> void:
	for i in 4:
		draw_circle(center, 14.0 + i * 3.5, Color(glow_color, 0.13 - i * 0.025))
	draw_circle(center, 13.5, Color(0.018, 0.022, 0.035, 0.96))
	draw_arc(center, 13.5, 0.0, TAU, 36, glow_color, 3.0)
	var face_center := center + Vector2(4.0 * facing, 0.0)
	var visor := PackedVector2Array([
		face_center + Vector2(-8.0 * facing, -4.5),
		face_center + Vector2(8.5 * facing, -2.0),
		face_center + Vector2(8.0 * facing, 4.0),
		face_center + Vector2(-7.0 * facing, 3.0)
	])
	draw_colored_polygon(visor, Color(glow_color, 0.22))
	draw_polyline(PackedVector2Array([visor[0], visor[1], visor[2], visor[3], visor[0]]), Color.WHITE, 1.5)
	draw_circle(center + Vector2(-4.0 * facing, -12.0), 3.0, Color(glow_color, 0.85))


func _draw_neon_line(start: Vector2, finish: Vector2, color: Color, width: float) -> void:
	draw_line(start, finish, Color(color, 0.16), width + 8.0)
	draw_line(start, finish, Color(color, 0.28), width + 4.0)
	draw_line(start, finish, color, width)
	draw_line(start, finish, Color.WHITE, max(width * 0.35, 1.0))


func _update_ghosts(delta: float) -> void:
	for i in range(_ghosts.size() - 1, -1, -1):
		_ghosts[i]["t"] = float(_ghosts[i]["t"]) - delta
		if float(_ghosts[i]["t"]) <= 0.0:
			_ghosts.remove_at(i)
	var fast := _dash_timer > 0.0 or _ability_speed_timer > 0.0
	if not alive or not fast:
		return
	_ghost_timer -= delta
	if _ghost_timer > 0.0:
		return
	_ghost_timer = 0.022 if _dash_timer > 0.0 else 0.07
	_ghosts.append({
		"p": global_position,
		"t": 0.26,
		"facing": _visual_facing,
		"tex": _last_texture,
		"rect": _last_draw_rect
	})


func _draw_ghosts(glow_color: Color) -> void:
	for ghost in _ghosts:
		var alpha := float(ghost["t"]) / 0.26
		var local: Vector2 = (ghost["p"] as Vector2) - global_position
		var texture: Texture2D = ghost["tex"]
		if texture == null:
			draw_circle(local, 16.0 * alpha + 4.0, Color(glow_color, 0.3 * alpha))
			continue
		draw_set_transform(local, 0.0, Vector2(float(ghost["facing"]), 1.0))
		draw_texture_rect(texture, ghost["rect"], false, Color(glow_color, 0.45 * alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Brought back after a rewarded-ad / shard revive: alive again with a shield.
func revive(shield_seconds: float) -> void:
	alive = true
	_shield_timer = shield_seconds
	_dash_timer = 0.0
	_color_pulse = 1.0
	queue_redraw()


func _age_cosmetic_trail(delta: float) -> void:
	for tp in _cosmetic_pts:
		tp[1] += delta
	while _cosmetic_pts.size() > 0 and _cosmetic_pts[0][1] > Trails.LIFE:
		_cosmetic_pts.pop_front()


func _emit_cosmetic_trail() -> void:
	_cosmetic_timer -= get_physics_process_delta_time()
	if Shop.equipped_trail != "none" and velocity.length() > 40.0 and _cosmetic_timer <= 0.0:
		_cosmetic_timer = 0.025
		_cosmetic_pts.append([global_position + Vector2(0, 18), 0.0])


func _draw_cosmetic_trail(glow_color: Color) -> void:
	if _cosmetic_pts.size() < 2 or Shop.equipped_trail == "none":
		return
	var local: Array = []
	for tp in _cosmetic_pts:
		local.append([to_local(tp[0]), tp[1]])
	local.append([Vector2(0, 18), 0.0])
	Trails.draw(self, Shop.equipped_trail, local, glow_color, _animation_time)
