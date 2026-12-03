extends Node2D

var effects: Array[Dictionary] = []


func set_effects(new_effects: Array[Dictionary]) -> void:
	effects = new_effects.duplicate(true)
	queue_redraw()


func _draw() -> void:
	for effect in effects:
		var origin: Vector2 = effect["origin"]
		var radius: float = effect["radius"]
		var age: float = effect["time"]
		var duration: float = effect["duration"]
		var color: Color = effect["color"]
		var life := clampf(1.0 - age / duration, 0.0, 1.0)
		match effect["kind"]:
			"explosion":
				var blast_radius := radius * clampf(age / 0.22, 0.0, 1.0)
				draw_circle(origin, blast_radius, Color(color, 0.18 * life))
				draw_arc(origin, blast_radius, 0.0, TAU, 48, Color(color, life), 5.0)
				for i in 10:
					var angle := TAU * float(i) / 10.0
					draw_line(origin + Vector2(cos(angle), sin(angle)) * blast_radius * 0.35, origin + Vector2(cos(angle), sin(angle)) * blast_radius, Color.WHITE, 2.4)
			"vines":
				draw_circle(origin, radius, Color(color, 0.07 * life))
				for i in 9:
					var angle := TAU * float(i) / 9.0 + age * 0.8
					var end := origin + Vector2(cos(angle), sin(angle)) * radius * (0.56 + sin(age * 3.0 + i) * 0.08)
					draw_line(origin, end, Color(color, 0.82 * life), 5.0)
					draw_circle(end, 8.0, Color(color, 0.92 * life))
			"sun":
				draw_circle(origin, radius, Color(color, 0.10 * life))
				draw_circle(origin, 34.0 + sin(age * 7.0) * 4.0, Color(color, 0.94))
				for i in 12:
					var angle := TAU * float(i) / 12.0 + age * 1.4
					draw_line(origin + Vector2(cos(angle), sin(angle)) * 42.0, origin + Vector2(cos(angle), sin(angle)) * radius, Color(color, 0.78 * life), 3.5)
			"flood":
				draw_circle(origin, radius, Color(color, 0.12 * life))
				for i in 4:
					var wave_radius := fmod(age * 100.0 + i * 48.0, radius)
					draw_arc(origin, wave_radius, 0.0, TAU, 48, Color(color, 0.78 * life), 2.5)
			"hex":
				draw_circle(origin, radius, Color(color, 0.08 * life))
				for ring in 3:
					var points := PackedVector2Array()
					var ring_radius := radius * (0.34 + ring * 0.24)
					for i in 6:
						var angle := TAU * float(i) / 6.0 + age * (0.6 if ring % 2 == 0 else -0.6)
						points.append(origin + Vector2(cos(angle), sin(angle)) * ring_radius)
					points.append(points[0])
					draw_polyline(points, Color(color, 0.9 * life), 2.5)
			"haste":
				draw_arc(origin, radius, -age * 6.0, -age * 6.0 + TAU * 0.78, 56, Color(color, 0.95 * life), 3.5)
			"hole":
				draw_circle(origin, radius, Color(color, 0.07 * life))
				for ring in 3:
					var hole_radius := 28.0 + ring * 27.0 + sin(age * 5.0 + ring) * 5.0
					draw_arc(origin, hole_radius, age * (2.8 + ring), age * (2.8 + ring) + TAU * 0.78, 48, Color(color, 0.98 * life), 3.5)
				draw_circle(origin, 24.0, Color(0.005, 0.005, 0.014, 0.96))
				draw_circle(origin, 10.0, Color.WHITE)
