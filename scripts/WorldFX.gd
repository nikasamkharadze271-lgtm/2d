extends Node2D
## World-space juice: spark bursts, shockwave rings, floating text and lingering embers.
## Everything is drawn in one _draw call so hundreds of particles stay cheap on mobile.

const MAX_SPARKS := 700

var _sparks: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _texts: Array[Dictionary] = []


func _ready() -> void:
	add_to_group("world_fx")
	z_index = 9


func burst(pos: Vector2, color: Color, amount: int = 18, speed: float = 260.0, size: float = 4.0, life: float = 0.55) -> void:
	for i in amount:
		if _sparks.size() >= MAX_SPARKS:
			_sparks.pop_front()
		var angle := randf() * TAU
		var velocity := Vector2(cos(angle), sin(angle)) * speed * randf_range(0.3, 1.0)
		_sparks.append({
			"p": pos,
			"v": velocity,
			"c": color,
			"s": size * randf_range(0.6, 1.35),
			"t": 0.0,
			"l": life * randf_range(0.65, 1.25),
			"drag": randf_range(2.6, 4.2)
		})


func embers(pos: Vector2, color: Color, amount: int = 10, spread: float = 40.0) -> void:
	for i in amount:
		if _sparks.size() >= MAX_SPARKS:
			_sparks.pop_front()
		_sparks.append({
			"p": pos + Vector2(randf_range(-spread, spread), randf_range(-spread, spread)),
			"v": Vector2(randf_range(-18.0, 18.0), randf_range(-70.0, -25.0)),
			"c": color,
			"s": randf_range(1.6, 3.4),
			"t": 0.0,
			"l": randf_range(0.6, 1.2),
			"drag": 0.6
		})


func ring(pos: Vector2, color: Color, radius: float = 120.0, life: float = 0.45, width: float = 6.0) -> void:
	_rings.append({"p": pos, "c": color, "r": radius, "t": 0.0, "l": life, "w": width})


func text(pos: Vector2, message: String, color: Color, font_size: int = 22) -> void:
	_texts.append({"p": pos, "m": message, "c": color, "fs": font_size, "t": 0.0, "l": 0.9})


func clear_all() -> void:
	_sparks.clear()
	_rings.clear()
	_texts.clear()
	queue_redraw()


func _process(delta: float) -> void:
	for i in range(_sparks.size() - 1, -1, -1):
		var spark := _sparks[i]
		spark["t"] = float(spark["t"]) + delta
		if float(spark["t"]) >= float(spark["l"]):
			_sparks.remove_at(i)
			continue
		var velocity: Vector2 = spark["v"]
		velocity *= exp(-float(spark["drag"]) * delta)
		spark["v"] = velocity
		spark["p"] = (spark["p"] as Vector2) + velocity * delta
	for i in range(_rings.size() - 1, -1, -1):
		_rings[i]["t"] = float(_rings[i]["t"]) + delta
		if float(_rings[i]["t"]) >= float(_rings[i]["l"]):
			_rings.remove_at(i)
	for i in range(_texts.size() - 1, -1, -1):
		_texts[i]["t"] = float(_texts[i]["t"]) + delta
		if float(_texts[i]["t"]) >= float(_texts[i]["l"]):
			_texts.remove_at(i)
	queue_redraw()


func _draw() -> void:
	for ring_fx in _rings:
		var k := float(ring_fx["t"]) / float(ring_fx["l"])
		var eased := 1.0 - pow(1.0 - k, 3.0)
		var radius := float(ring_fx["r"]) * eased
		var color: Color = ring_fx["c"]
		var alpha := 1.0 - k
		draw_circle(ring_fx["p"], radius, Color(color, 0.10 * alpha))
		draw_arc(ring_fx["p"], radius, 0.0, TAU, 64, Color(color, 0.35 * alpha), float(ring_fx["w"]) * 2.4)
		draw_arc(ring_fx["p"], radius, 0.0, TAU, 64, Color(color.lightened(0.45), 0.95 * alpha), float(ring_fx["w"]) * (1.0 - k * 0.6))

	for spark in _sparks:
		var life := 1.0 - float(spark["t"]) / float(spark["l"])
		var color: Color = spark["c"]
		var pos: Vector2 = spark["p"]
		var velocity: Vector2 = spark["v"]
		var size := float(spark["s"]) * (0.4 + life * 0.6)
		var tail := velocity * 0.035
		draw_line(pos - tail, pos, Color(color, 0.55 * life), size)
		draw_circle(pos, size * 1.9, Color(color, 0.16 * life))
		draw_circle(pos, size * 0.55, Color(color.lightened(0.6), life))

	var font := ThemeDB.fallback_font
	for text_fx in _texts:
		var k := float(text_fx["t"]) / float(text_fx["l"])
		var pop := 1.0 + sin(clampf(k * 5.0, 0.0, PI)) * 0.25
		var font_size := int(float(text_fx["fs"]) * pop)
		var pos: Vector2 = (text_fx["p"] as Vector2) + Vector2(0.0, -46.0 * (1.0 - pow(1.0 - k, 2.0)))
		var color: Color = text_fx["c"]
		var alpha := clampf((1.0 - k) * 2.2, 0.0, 1.0)
		var width := font.get_string_size(text_fx["m"], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var origin := pos - Vector2(width * 0.5, 0.0)
		draw_string_outline(font, origin, text_fx["m"], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 6, Color(0.0, 0.0, 0.0, 0.85 * alpha))
		draw_string(font, origin, text_fx["m"], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(color, alpha))
