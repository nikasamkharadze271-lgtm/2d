extends RefCounted
## Cosmetic movement trails. pts: Array of [local_pos: Vector2, age: float],
## oldest first. Purely visual - no gameplay effect.

const LIFE := 0.5
const RAINBOW := ["e84855", "f7a43a", "f4ce55", "4fc06a", "4b9bff", "a56cf0"]


static func draw(ci: CanvasItem, style: String, pts: Array, body: Color, t: float) -> void:
	if pts.size() < 2 or style == "none":
		return
	match style:
		"sparkle":
			for i in pts.size():
				var k: float = 1.0 - pts[i][1] / LIFE
				if i % 2 == 0 and k > 0.0:
					var tw := 0.6 + 0.4 * sin(t * 18.0 + i * 1.7)
					_star(ci, pts[i][0] + Vector2(sin(i * 2.3) * 6.0, cos(i * 1.9) * 6.0), 5.0 * k * tw,
						Color(1.0, 0.93, 0.6, k))
		"comet":
			for i in range(1, pts.size()):
				var k: float = 1.0 - pts[i][1] / LIFE
				var c := body.lightened(0.25)
				c.a = 0.75 * k
				ci.draw_line(pts[i - 1][0], pts[i][0], c, 14.0 * k + 1.0, true)
				var core := Color(1, 1, 1, 0.8 * k)
				ci.draw_line(pts[i - 1][0], pts[i][0], core, 4.0 * k + 0.5, true)
		"hearts":
			for i in pts.size():
				var k: float = 1.0 - pts[i][1] / LIFE
				if i % 3 == 0 and k > 0.0:
					var rise := Vector2(0, -pts[i][1] * 30.0)
					_heart(ci, pts[i][0] + rise, 6.0 * (0.5 + 0.5 * k), Color(1.0, 0.42, 0.62, k))
		"rainbow":
			_ribbon(ci, pts, 0.0, t)
		"prism":
			_ribbon(ci, pts, t * 2.0, t)
			for i in pts.size():
				var k: float = 1.0 - pts[i][1] / LIFE
				if i % 3 == 1 and k > 0.0:
					_star(ci, pts[i][0] + Vector2(0, -10), 4.5 * k, Color(1, 1, 1, k))


static func _ribbon(ci: CanvasItem, pts: Array, shift: float, _t: float) -> void:
	var bands := RAINBOW.size()
	for b in bands:
		var off := (b - (bands - 1) * 0.5) * 3.0
		var col := Color(RAINBOW[(b + int(shift)) % bands])
		for i in range(1, pts.size()):
			var k: float = 1.0 - pts[i][1] / LIFE
			var c := col
			c.a = 0.85 * k
			ci.draw_line(pts[i - 1][0] + Vector2(0, off), pts[i][0] + Vector2(0, off), c, 3.2, true)


static func _star(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	if r <= 0.3:
		return
	var p := PackedVector2Array()
	for i in 8:
		var rr := r if i % 2 == 0 else r * 0.38
		p.append(c + Vector2.from_angle(i * PI / 4.0 - PI / 2.0) * rr)
	ci.draw_colored_polygon(p, col)


static func _heart(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	ci.draw_circle(c + Vector2(-s * 0.45, -s * 0.2), s * 0.5, col)
	ci.draw_circle(c + Vector2(s * 0.45, -s * 0.2), s * 0.5, col)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.93, 0), c + Vector2(s * 0.93, 0),
		c + Vector2(0, s * 0.95)]), col)


## Fake trail points for shop previews: a wavy line ending at `head`.
static func preview_points(head: Vector2, t: float, length: float = 70.0) -> Array:
	var pts: Array = []
	var n := 16
	for i in n:
		var f := float(i) / float(n - 1)          # 0 = oldest
		var x := head.x - length * (1.0 - f)
		var y := head.y + sin(t * 4.0 + f * 5.0) * 6.0 * (1.0 - f)
		pts.append([Vector2(x, y), LIFE * 0.95 * (1.0 - f)])
	return pts
