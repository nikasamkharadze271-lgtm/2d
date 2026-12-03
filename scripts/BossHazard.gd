extends Area2D

@export var active_after: float = 0.55
@export var lifetime: float = 1.45

const BOSS_FRAME_ROOT := "res://assets/blender/fx/"

var hazard_name := "boss power"
var hazard_color := Color("#ff4fb8")
var _age := 0.0
var _shape_size := Vector2(96, 96)
var _is_circle := true
var _visual_style := ""
var _visual_frames := []
var _went_live := false
static var _frame_cache := {}


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	add_to_group("boss_hazards")
	queue_redraw()


func setup_circle(radius: float, color: Color, label: String, warning_time: float, duration: float, visual_style: String = "") -> void:
	_is_circle = true
	_shape_size = Vector2(radius * 2.0, radius * 2.0)
	hazard_color = color
	hazard_name = label
	active_after = warning_time
	lifetime = duration
	_visual_style = visual_style
	_load_visual_frames()
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	shape.shape = circle
	add_child(shape)


func setup_rect(size: Vector2, color: Color, label: String, warning_time: float, duration: float, visual_style: String = "") -> void:
	_is_circle = false
	_shape_size = size
	hazard_color = color
	hazard_name = label
	active_after = warning_time
	lifetime = duration
	_visual_style = visual_style
	_load_visual_frames()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	add_child(shape)


func _load_visual_frames() -> void:
	_visual_frames = []
	if _visual_style.is_empty():
		return
	if _frame_cache.has(_visual_style):
		_visual_frames = _frame_cache[_visual_style]
		return
	var frames := []
	for i in 8:
		var frame_path := BOSS_FRAME_ROOT + "boss_%s_%d.png" % [_visual_style, i]
		if not ResourceLoader.exists(frame_path):
			if i == 0:
				continue
			break
		var texture := load(frame_path) as Texture2D
		if texture != null:
			frames.append(texture)
	_frame_cache[_visual_style] = frames
	_visual_frames = frames


func _process(delta: float) -> void:
	_age += delta
	if _age >= lifetime:
		queue_free()
		return
	if _age >= active_after and not _went_live:
		_went_live = true
		var fx := get_tree().get_first_node_in_group("world_fx")
		if fx != null:
			fx.burst(global_position, hazard_color, 10 if _is_circle else 16, 240.0, 3.0, 0.4)
	if _age >= active_after:
		for body in get_overlapping_bodies():
			_damage_body(body)
	queue_redraw()


func _on_body_entered(body: Node) -> void:
	if _age >= active_after:
		_damage_body(body)


func _damage_body(body: Node) -> void:
	if body.has_method("hit_by_block"):
		body.hit_by_block(hazard_name, Color("#ff00aa"))


func _draw() -> void:
	var active := _age >= active_after
	var alpha := 0.18 if active else 0.09
	var stroke_alpha := 0.88 if active else 0.48
	var pulse := 0.5 + sin(_age * 14.0) * 0.5
	var draw_color := hazard_color
	var visual_drawn := _draw_visual_frame(active)
	var charge := clampf(_age / max(active_after, 0.01), 0.0, 1.0)
	var fade_out := clampf((lifetime - _age) / 0.25, 0.0, 1.0)
	if _is_circle:
		var radius := _shape_size.x * 0.5
		if not active:
			# Telegraph: fill grows until the hazard goes live.
			draw_circle(Vector2.ZERO, radius * charge, Color(draw_color, 0.22 + 0.1 * pulse))
			draw_arc(Vector2.ZERO, radius * charge, 0.0, TAU, 48, Color(Color.WHITE, 0.55), 2.0)
		else:
			var flash := clampf(1.0 - (_age - active_after) / 0.15, 0.0, 1.0)
			draw_circle(Vector2.ZERO, radius, Color(Color.WHITE, 0.45 * flash))
			draw_circle(Vector2.ZERO, radius, Color(draw_color, 0.14 * fade_out))
		if not visual_drawn:
			draw_circle(Vector2.ZERO, radius, Color(draw_color, alpha + pulse * 0.06))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, Color(draw_color, stroke_alpha), 4.0)
		draw_arc(Vector2.ZERO, radius * 0.62, -_age * 4.0, -_age * 4.0 + TAU * 0.7, 48, Color.WHITE, 2.0)
	else:
		var rect := Rect2(-_shape_size * 0.5, _shape_size)
		if not active:
			var fill := Rect2(rect.position, Vector2(rect.size.x * charge, rect.size.y))
			draw_rect(fill, Color(draw_color, 0.22 + 0.1 * pulse), true)
			for i in 6:
				var x := rect.position.x + fmod(_age * 420.0 + i * rect.size.x / 6.0, rect.size.x)
				draw_line(Vector2(x, rect.position.y), Vector2(x + 18.0, 0.0), Color(Color.WHITE, 0.35), 2.0)
				draw_line(Vector2(x + 18.0, 0.0), Vector2(x, rect.end.y), Color(Color.WHITE, 0.35), 2.0)
		else:
			var flash := clampf(1.0 - (_age - active_after) / 0.15, 0.0, 1.0)
			draw_rect(rect, Color(Color.WHITE, 0.5 * flash), true)
		if not visual_drawn:
			draw_rect(rect, Color(draw_color, alpha), true)
		draw_rect(rect, Color(draw_color, stroke_alpha), false, 4.0)
		draw_line(Vector2(rect.position.x, 0), Vector2(rect.end.x, 0), Color.WHITE, 2.0)


func _draw_visual_frame(active: bool) -> bool:
	if _visual_frames.is_empty():
		return false
	var frame_index := int(_age * 10.0) % _visual_frames.size()
	var texture := _visual_frames[frame_index] as Texture2D
	if texture == null:
		return false

	var texture_size := texture.get_size()
	if texture_size.x <= 0.0 or texture_size.y <= 0.0:
		return false

	var target_size := _shape_size
	if _is_circle:
		var diameter := _shape_size.x
		target_size = Vector2(diameter, diameter)
	elif _visual_style == "fx_laser":
		target_size = Vector2(_shape_size.x, max(_shape_size.y * 1.45, 90.0))
	var rect := Rect2(-target_size * 0.5, target_size)
	var modulate_color := Color.WHITE if active else Color(1.0, 1.0, 1.0, 0.42)
	draw_texture_rect(texture, rect, false, modulate_color)
	return true
