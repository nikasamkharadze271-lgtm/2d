extends Camera2D

@export var world_size := Vector2(1920, 1440)
@export var lookahead_strength := 58.0
@export var lookahead_smoothing := 5.5
@export var base_zoom := Vector2(1.18, 1.18)
@export var speed_zoom_out := 0.08

var _trauma := 0.0
var _noise_time := 0.0


func _ready() -> void:
	zoom = base_zoom
	position_smoothing_enabled = true
	position_smoothing_speed = 8.0
	limit_left = 0
	limit_top = 0
	limit_right = int(world_size.x)
	limit_bottom = int(world_size.y)
	limit_smoothed = true


func _process(delta: float) -> void:
	var parent_body := get_parent()
	var velocity := Vector2.ZERO
	if parent_body is CharacterBody2D:
		var body := parent_body as CharacterBody2D
		velocity = body.velocity

	var target_offset := Vector2.ZERO
	if velocity.length() > 8.0:
		target_offset = velocity.normalized() * lookahead_strength

	position = position.lerp(target_offset, 1.0 - exp(-lookahead_smoothing * delta))
	var speed_factor := clampf(velocity.length() / 720.0, 0.0, 1.0)
	zoom = zoom.lerp(base_zoom - Vector2.ONE * speed_zoom_out * speed_factor, 1.0 - exp(-3.0 * delta))
	_update_shake(delta)


func add_trauma(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


func _update_shake(delta: float) -> void:
	_noise_time += delta * 34.0
	_trauma = max(_trauma - delta * 1.8, 0.0)
	var shake := _trauma * _trauma
	offset = Vector2(
		sin(_noise_time * 1.7) * 12.0 * shake,
		cos(_noise_time * 2.1) * 10.0 * shake
	)
