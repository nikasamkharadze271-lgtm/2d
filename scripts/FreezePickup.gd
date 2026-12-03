extends Area2D

var _age := 0.0
static var _frames: Array = []


static func _ensure_frames() -> void:
	if not _frames.is_empty():
		return
	for i in 8:
		var path := "res://assets/blender/fx/freeze_pickup_%d.png" % i
		if ResourceLoader.exists(path):
			_frames.append(load(path))


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	queue_redraw()


func _process(delta: float) -> void:
	_age += delta
	queue_redraw()


func _draw() -> void:
	# Drop out of the cylinder with a bounce, then hover.
	var k := clampf(_age / 0.5, 0.0, 1.0)
	var bounce := absf(sin(k * PI * 2.0)) * (1.0 - k) * 26.0
	var hover := sin(_age * 3.0) * 3.0 if k >= 1.0 else 0.0
	var lift := -90.0 * pow(1.0 - k, 2.0) - bounce + hover
	draw_circle(Vector2(0.0, 22.0), 18.0 * lerpf(0.5, 1.0, k), Color(0.0, 0.0, 0.0, 0.3))
	draw_set_transform(Vector2(0.0, lift), 0.0, Vector2.ONE * lerpf(0.55, 1.0, k))
	_ensure_frames()
	if not _frames.is_empty():
		var pulse_glow := 0.5 + sin(_age * 8.0) * 0.5
		draw_circle(Vector2.ZERO, 34.0 + pulse_glow * 5.0, Color(Color("#73e8ff"), 0.14))
		draw_circle(Vector2.ZERO, 22.0 + pulse_glow * 3.0, Color(Color("#73e8ff"), 0.22))
		var texture: Texture2D = _frames[int(_age * 12.0) % _frames.size()]
		draw_texture_rect(texture, Rect2(Vector2(-42, -48), Vector2(84, 84)), false)
		return
	var pulse := 0.5 + sin(_age * 8.0) * 0.5
	var core := Color("#73e8ff")
	draw_circle(Vector2.ZERO, 32.0 + pulse * 5.0, Color(core, 0.12))
	draw_circle(Vector2.ZERO, 20.0 + pulse * 3.0, Color(core, 0.24))
	draw_circle(Vector2.ZERO, 12.0, Color(0.03, 0.07, 0.11, 0.92))
	draw_arc(Vector2.ZERO, 18.0, _age * 2.6, _age * 2.6 + TAU * 0.72, 40, Color(core, 0.95), 3.0)
	draw_arc(Vector2.ZERO, 10.0, -_age * 3.1, -_age * 3.1 + TAU * 0.65, 32, Color.WHITE, 2.0)
	draw_line(Vector2(-7.0, 0.0), Vector2(7.0, 0.0), Color.WHITE, 2.0)
	draw_line(Vector2(0.0, -7.0), Vector2(0.0, 7.0), Color.WHITE, 2.0)


func _on_body_entered(body: Node) -> void:
	if body.has_method("hit_by_block"):
		var parent_node := get_parent()
		if parent_node != null and parent_node.has_method("activate_freeze_pickup"):
			parent_node.activate_freeze_pickup()
		var fx := get_tree().get_first_node_in_group("world_fx")
		if fx != null:
			fx.burst(global_position, Color("#73e8ff"), 26, 340.0, 4.0, 0.6)
			fx.ring(global_position, Color("#73e8ff"), 140.0, 0.5, 6.0)
		queue_free()
