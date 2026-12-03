extends Node2D

const TILE := 48
const MAP_WIDTH := 40
const MAP_HEIGHT := 30
const MAP_TEXTURE_PATH := "res://assets/blender/environment/arena_level1.png"
const MAP_TEXTURE_REGION := Rect2(Vector2.ZERO, Vector2(1920, 1440))
const LEVEL_TWO_TEXTURE_PATH := "res://assets/blender/environment/arena_level2.png"
const LEVEL_TWO_MAP_REGION := Rect2(Vector2.ZERO, Vector2(1920, 1440))

const GRASS := Color("#5f9f58")
const GRASS_DARK := Color("#4f884f")
const GRASS_LIGHT := Color("#75b864")
const DIRT := Color("#b88754")
const DIRT_DARK := Color("#8f623e")
const WATER := Color("#377fa4")
const WATER_DEEP := Color("#245d7c")
const STONE := Color("#8b9187")
const WOOD := Color("#8a5b35")
const ROOF := Color("#8e3c3c")
const WALL := Color("#d7b47a")
const SHADOW := Color(0.08, 0.12, 0.08, 0.22)
const EDGE_SHADOW := Color(0.02, 0.035, 0.03, 0.38)
const ARENA_BG := Color("#090b15")
const ARENA_TILE_A := Color("#101522")
const ARENA_TILE_B := Color("#0d111c")
const NEON_TEAL := Color("#57ffd2")
const NEON_RED := Color("#f0546b")
const NEON_YELLOW := Color("#f6e86b")
const NEON_BLUE := Color("#5ba8ff")
const NEON_PURPLE := Color("#b86cff")

var map_texture: Texture2D
var level_two_texture: Texture2D
var map_level := 1

var trees := [
	Vector2i(2, 3), Vector2i(3, 4), Vector2i(5, 3), Vector2i(8, 2),
	Vector2i(24, 3), Vector2i(25, 5), Vector2i(28, 4), Vector2i(29, 8),
	Vector2i(4, 17), Vector2i(7, 19), Vector2i(22, 18), Vector2i(26, 17),
	Vector2i(29, 19), Vector2i(13, 21), Vector2i(15, 20),
	Vector2i(34, 5), Vector2i(38, 7), Vector2i(43, 4), Vector2i(45, 12),
	Vector2i(35, 24), Vector2i(40, 28), Vector2i(44, 31), Vector2i(30, 32)
]

var rocks := [
	Vector2i(10, 4), Vector2i(11, 5), Vector2i(18, 6), Vector2i(21, 14),
	Vector2i(9, 18), Vector2i(27, 13), Vector2i(5, 11),
	Vector2i(33, 16), Vector2i(39, 20), Vector2i(42, 25), Vector2i(31, 30)
]

var flowers := [
	Vector2i(6, 6), Vector2i(7, 7), Vector2i(18, 3), Vector2i(19, 4),
	Vector2i(23, 11), Vector2i(24, 12), Vector2i(12, 15), Vector2i(14, 16),
	Vector2i(3, 14), Vector2i(17, 18), Vector2i(30, 15),
	Vector2i(35, 10), Vector2i(37, 11), Vector2i(41, 15), Vector2i(44, 21),
	Vector2i(32, 26), Vector2i(38, 32)
]

func _ready() -> void:
	map_texture = _load_map_texture()
	level_two_texture = _load_texture(LEVEL_TWO_TEXTURE_PATH)
	queue_redraw()


func _draw() -> void:
	if map_level >= 2 and level_two_texture:
		_draw_level_two_asset_map()
	elif map_texture:
		_draw_asset_map()
	else:
		_draw_neon_arena()


func set_map_level(level: int) -> void:
	map_level = max(level, 1)
	queue_redraw()


func _draw_asset_map() -> void:
	var world := Vector2(MAP_WIDTH, MAP_HEIGHT) * TILE
	draw_rect(Rect2(Vector2.ZERO, world), ARENA_BG, true)
	draw_texture_rect_region(map_texture, Rect2(Vector2.ZERO, world), MAP_TEXTURE_REGION)
	_draw_spawn_markers()


func _draw_level_two_asset_map() -> void:
	var world := Vector2(MAP_WIDTH, MAP_HEIGHT) * TILE
	draw_rect(Rect2(Vector2.ZERO, world), Color("#080b12"), true)
	draw_texture_rect_region(level_two_texture, Rect2(Vector2.ZERO, world), LEVEL_TWO_MAP_REGION)
	draw_rect(Rect2(Vector2.ZERO, world), Color(Color("#60d8ff"), 0.12), false, 8.0)


func _draw_level_two_energy_grid(world: Vector2) -> void:
	for x in range(0, int(world.x), TILE * 4):
		draw_line(Vector2(x, 0), Vector2(x, world.y), Color(Color("#35cfff"), 0.06), 2.0)
	for y in range(0, int(world.y), TILE * 4):
		draw_line(Vector2(0, y), Vector2(world.x, y), Color(Color("#ff4fb8"), 0.045), 2.0)
	var center := world * 0.5
	draw_arc(center, 230.0, 0.0, TAU, 96, Color(Color("#ff4fb8"), 0.22), 5.0)
	draw_arc(center, 165.0, 0.0, TAU, 96, Color(Color("#35cfff"), 0.18), 4.0)


func _load_map_texture() -> Texture2D:
	return _load_texture(MAP_TEXTURE_PATH)


func _load_texture(texture_path: String) -> Texture2D:
	var texture := load(texture_path) as Texture2D
	if texture:
		return texture

	var image := Image.load_from_file(texture_path)
	if image:
		return ImageTexture.create_from_image(image)
	return null


func _draw_neon_arena() -> void:
	var world := Vector2(MAP_WIDTH, MAP_HEIGHT) * TILE
	draw_rect(Rect2(Vector2.ZERO, world), ARENA_BG, true)
	_draw_arena_tiles()
	_draw_circuit_paths()
	_draw_energy_pools()
	_draw_center_platform()
	_draw_neon_barriers()
	_draw_spawn_markers()
	_draw_arena_props()
	_draw_foreground_scanlines()


func _draw_arena_tiles() -> void:
	for y in MAP_HEIGHT:
		for x in MAP_WIDTH:
			var tile_pos := Vector2(x, y) * TILE
			var color := ARENA_TILE_A if (x + y) % 2 == 0 else ARENA_TILE_B
			if (x * 13 + y * 19) % 11 == 0:
				color = color.lightened(0.055)
			draw_rect(Rect2(tile_pos, Vector2(TILE, TILE)), color, true)
			draw_rect(Rect2(tile_pos, Vector2(TILE, TILE)), Color(NEON_TEAL, 0.035), false, 1.0)

	for x in range(0, MAP_WIDTH + 1, 4):
		draw_line(Vector2(x * TILE, 0), Vector2(x * TILE, MAP_HEIGHT * TILE), Color(NEON_BLUE, 0.08), 2.0)
	for y in range(0, MAP_HEIGHT + 1, 4):
		draw_line(Vector2(0, y * TILE), Vector2(MAP_WIDTH * TILE, y * TILE), Color(NEON_PURPLE, 0.065), 2.0)


func _draw_circuit_paths() -> void:
	_draw_circuit_segment(Vector2(2 * TILE, 10 * TILE), Vector2(15 * TILE, 10 * TILE), NEON_TEAL)
	_draw_circuit_segment(Vector2(15 * TILE, 10 * TILE), Vector2(23 * TILE, 6 * TILE), NEON_BLUE)
	_draw_circuit_segment(Vector2(15 * TILE, 10 * TILE), Vector2(16 * TILE, 22 * TILE), NEON_TEAL)
	_draw_circuit_segment(Vector2(16 * TILE, 22 * TILE), Vector2(32 * TILE, 28 * TILE), NEON_PURPLE)
	_draw_circuit_segment(Vector2(32 * TILE, 28 * TILE), Vector2(45 * TILE, 28 * TILE), NEON_TEAL)
	_draw_circuit_segment(Vector2(34 * TILE, 5 * TILE), Vector2(42 * TILE, 14 * TILE), NEON_RED)


func _draw_circuit_segment(a: Vector2, b: Vector2, color: Color) -> void:
	draw_line(a, b, Color(color, 0.11), 42.0)
	draw_line(a, b, Color(color, 0.28), 14.0)
	draw_line(a, b, Color.WHITE, 2.0)
	for i in 6:
		var t := float(i) / 5.0
		var pos := a.lerp(b, t)
		draw_circle(pos, 8.0, Color(color, 0.45))
		draw_circle(pos, 3.0, Color(Color.WHITE, 0.85))


func _draw_energy_pools() -> void:
	_draw_energy_pool(Rect2(Vector2(20 * TILE, 7 * TILE), Vector2(8 * TILE, 6 * TILE)), NEON_BLUE)
	_draw_energy_pool(Rect2(Vector2(35 * TILE, 21 * TILE), Vector2(9 * TILE, 7 * TILE)), NEON_PURPLE)
	_draw_energy_pool(Rect2(Vector2(6 * TILE, 23 * TILE), Vector2(6 * TILE, 5 * TILE)), NEON_TEAL)


func _draw_energy_pool(rect: Rect2, color: Color) -> void:
	_draw_ellipse(rect.grow(26.0), Color(color, 0.10))
	_draw_ellipse(rect.grow(12.0), Color(color, 0.20))
	_draw_ellipse(rect, Color(color, 0.32))
	for i in 5:
		var y := rect.position.y + rect.size.y * (0.2 + i * 0.14)
		draw_arc(Vector2(rect.get_center().x, y), rect.size.x * 0.28, 0.15, 2.95, 24, Color.WHITE, 1.5)


func _draw_center_platform() -> void:
	var center := Vector2(MAP_WIDTH, MAP_HEIGHT) * TILE * 0.5
	var radius := 190.0
	for i in 5:
		draw_arc(center, radius + i * 18.0, 0.0, TAU, 96, Color(NEON_TEAL, 0.13 - i * 0.018), 4.0)
	draw_circle(center, radius, Color(0.02, 0.03, 0.05, 0.72))
	draw_arc(center, radius, 0.0, TAU, 96, Color(NEON_TEAL, 0.62), 4.0)
	draw_arc(center, radius * 0.62, 0.0, TAU, 96, Color(NEON_RED, 0.42), 3.0)
	for i in 8:
		var angle := TAU * float(i) / 8.0
		var start := center + Vector2(cos(angle), sin(angle)) * 64.0
		var finish := center + Vector2(cos(angle), sin(angle)) * radius
		draw_line(start, finish, Color(NEON_TEAL, 0.2), 3.0)


func _draw_neon_barriers() -> void:
	var world := Vector2(MAP_WIDTH, MAP_HEIGHT) * TILE
	draw_rect(Rect2(Vector2.ZERO, world), Color(NEON_TEAL, 0.22), false, 10.0)
	draw_rect(Rect2(Vector2(18, 18), world - Vector2(36, 36)), Color(NEON_RED, 0.18), false, 3.0)
	for x in range(0, MAP_WIDTH, 2):
		_draw_energy_pylon(Vector2(x * TILE + 24, 18), NEON_TEAL)
		_draw_energy_pylon(Vector2(x * TILE + 24, world.y - 18), NEON_PURPLE)
	for y in range(2, MAP_HEIGHT - 2, 2):
		_draw_energy_pylon(Vector2(18, y * TILE + 24), NEON_BLUE)
		_draw_energy_pylon(Vector2(world.x - 18, y * TILE + 24), NEON_RED)


func _draw_energy_pylon(pos: Vector2, color: Color) -> void:
	draw_circle(pos, 14.0, Color(color, 0.12))
	draw_circle(pos, 6.0, Color(color, 0.52))
	draw_circle(pos, 2.5, Color.WHITE)


func _draw_arena_props() -> void:
	var nodes := [
		Vector2(8, 5), Vector2(12, 15), Vector2(25, 14), Vector2(30, 8),
		Vector2(39, 18), Vector2(43, 25), Vector2(22, 30), Vector2(9, 29)
	]
	for i in nodes.size():
		var color = [NEON_TEAL, NEON_BLUE, NEON_PURPLE, NEON_RED][i % 4]
		_draw_console_node(nodes[i] * TILE, color)


func _draw_console_node(pos: Vector2, color: Color) -> void:
	var rect := Rect2(pos - Vector2(32, 20), Vector2(64, 40))
	draw_rect(rect.grow(10), Color(color, 0.08), true)
	draw_rect(rect, Color(0.03, 0.04, 0.065), true)
	draw_rect(rect, Color(color, 0.6), false, 2.0)
	draw_line(rect.position + Vector2(12, 12), rect.position + Vector2(52, 12), Color(color, 0.78), 3.0)
	draw_line(rect.position + Vector2(12, 25), rect.position + Vector2(38, 25), Color.WHITE, 2.0)


func _draw_foreground_scanlines() -> void:
	var world := Vector2(MAP_WIDTH, MAP_HEIGHT) * TILE
	for y in range(0, int(world.y), 96):
		draw_line(Vector2(0, y), Vector2(world.x, y + 42), Color(Color.WHITE, 0.025), 1.0)
	for i in 20:
		var pos := Vector2((3 + i * 2.2) * TILE, (4 + sin(i * 1.4) * 7 + i * 1.35) * TILE)
		draw_circle(pos, 5.0, Color(NEON_YELLOW, 0.18))
		draw_circle(pos, 2.0, Color(NEON_YELLOW, 0.72))


func _draw_ground() -> void:
	for y in MAP_HEIGHT:
		for x in MAP_WIDTH:
			var tile_color := GRASS
			if (x * 17 + y * 31) % 7 == 0:
				tile_color = GRASS_LIGHT
			elif (x * 11 + y * 19) % 5 == 0:
				tile_color = GRASS_DARK
			draw_rect(Rect2(Vector2(x, y) * TILE, Vector2(TILE, TILE)), tile_color, true)
			if (x + y) % 2 == 0:
				draw_rect(Rect2(Vector2(x, y) * TILE, Vector2(TILE, TILE)), Color(1.0, 1.0, 1.0, 0.018), false, 1.0)


func _draw_map_edges() -> void:
	var world := Vector2(MAP_WIDTH, MAP_HEIGHT) * TILE
	draw_rect(Rect2(Vector2.ZERO, world), Color(0.0, 0.0, 0.0, 0.12), false, 10.0)
	for x in range(0, MAP_WIDTH, 2):
		_draw_boundary_post(Vector2(x * TILE + 24, 8))
		_draw_boundary_post(Vector2(x * TILE + 24, world.y - 8))
	for y in range(2, MAP_HEIGHT - 2, 2):
		_draw_boundary_post(Vector2(8, y * TILE + 24))
		_draw_boundary_post(Vector2(world.x - 8, y * TILE + 24))


func _draw_boundary_post(pos: Vector2) -> void:
	_draw_ellipse(Rect2(pos + Vector2(-12, 6), Vector2(24, 7)), EDGE_SHADOW)
	draw_rect(Rect2(pos + Vector2(-5, -15), Vector2(10, 30)), Color("#513923"), true)
	draw_circle(pos + Vector2(0, -15), 7.0, Color("#7b5634"))


func _draw_water() -> void:
	var pond := Rect2(Vector2(20 * TILE, 7 * TILE), Vector2(8 * TILE, 6 * TILE))
	_draw_ellipse(pond.grow(18.0), WATER_DEEP)
	_draw_ellipse(pond, WATER)

	for i in 7:
		var y := (8 + i * 0.65) * TILE
		draw_arc(Vector2(24 * TILE, y), 110.0, 0.1, 2.9, 24, Color(0.78, 0.94, 0.96, 0.28), 3.0)

	var second_pond := Rect2(Vector2(35 * TILE, 21 * TILE), Vector2(9 * TILE, 7 * TILE))
	_draw_ellipse(second_pond.grow(20.0), WATER_DEEP)
	_draw_ellipse(second_pond, WATER)


func _draw_paths() -> void:
	_draw_path_segment(Vector2(1 * TILE, 10 * TILE), Vector2(14 * TILE, 10 * TILE), 44.0)
	_draw_path_segment(Vector2(14 * TILE, 10 * TILE), Vector2(19 * TILE, 8 * TILE), 44.0)
	_draw_path_segment(Vector2(14 * TILE, 10 * TILE), Vector2(14 * TILE, 21 * TILE), 42.0)
	_draw_path_segment(Vector2(9 * TILE, 10 * TILE), Vector2(9 * TILE, 5 * TILE), 38.0)
	_draw_path_segment(Vector2(14 * TILE, 21 * TILE), Vector2(31 * TILE, 28 * TILE), 42.0)
	_draw_path_segment(Vector2(31 * TILE, 28 * TILE), Vector2(43 * TILE, 28 * TILE), 40.0)


func _draw_path_segment(a: Vector2, b: Vector2, width: float) -> void:
	draw_line(a, b, DIRT_DARK, width + 8.0)
	draw_line(a, b, DIRT, width)


func _draw_bridge() -> void:
	var bridge_rect := Rect2(Vector2(18.4 * TILE, 8.6 * TILE), Vector2(3.9 * TILE, 1.15 * TILE))
	draw_rect(bridge_rect, WOOD, true)
	for i in 5:
		var x := bridge_rect.position.x + i * 38.0
		draw_line(Vector2(x, bridge_rect.position.y + 3), Vector2(x, bridge_rect.end.y - 3), Color("#614125"), 3.0)
	draw_line(bridge_rect.position + Vector2(0, 7), Vector2(bridge_rect.end.x, bridge_rect.position.y + 7), Color("#4f3520"), 4.0)
	draw_line(Vector2(bridge_rect.position.x, bridge_rect.end.y - 7), bridge_rect.end - Vector2(0, 7), Color("#4f3520"), 4.0)


func _draw_clearing() -> void:
	_draw_ellipse(Rect2(Vector2(7.4 * TILE, 5.2 * TILE), Vector2(8.2 * TILE, 7.8 * TILE)), Color("#82b96a"))
	_draw_ellipse(Rect2(Vector2(10.7 * TILE, 12.4 * TILE), Vector2(7.1 * TILE, 5.8 * TILE)), Color("#78ae61"))
	_draw_ellipse(Rect2(Vector2(30.0 * TILE, 23.0 * TILE), Vector2(10.0 * TILE, 8.0 * TILE)), Color("#7fba66"))


func _draw_buildings() -> void:
	_draw_cabin(Vector2(10 * TILE, 6 * TILE), 1.0)
	_draw_cabin(Vector2(16 * TILE, 14 * TILE), 0.85)
	_draw_cabin(Vector2(33 * TILE, 25 * TILE), 1.05)


func _draw_cabin(origin: Vector2, scale_factor: float) -> void:
	var size := Vector2(120, 82) * scale_factor
	var roof_size := Vector2(146, 48) * scale_factor
	_draw_ellipse(Rect2(origin + Vector2(4, size.y - 2), Vector2(size.x, 18) * scale_factor), SHADOW)
	draw_rect(Rect2(origin, size), WALL, true)
	draw_rect(Rect2(origin + Vector2(10, 38) * scale_factor, Vector2(25, 44) * scale_factor), Color("#6c472c"), true)
	draw_rect(Rect2(origin + Vector2(72, 30) * scale_factor, Vector2(28, 24) * scale_factor), Color("#5a8ca7"), true)
	draw_colored_polygon(PackedVector2Array([
		origin + Vector2(-13, 18) * scale_factor,
		origin + Vector2(size.x * 0.5, -35) * scale_factor,
		origin + Vector2(roof_size.x - 13, 18) * scale_factor,
		origin + Vector2(size.x + 5, 42) * scale_factor,
		origin + Vector2(-19, 42) * scale_factor
	]), ROOF)


func _draw_fences() -> void:
	for x in range(4, 9):
		_draw_fence(Vector2(x * TILE, 14 * TILE))
	for y in range(14, 18):
		_draw_fence(Vector2(4 * TILE, y * TILE))
	for y in range(14, 18):
		_draw_fence(Vector2(9 * TILE, y * TILE))


func _draw_fence(pos: Vector2) -> void:
	draw_rect(Rect2(pos + Vector2(-3, -18), Vector2(6, 36)), Color("#6f4b2d"), true)
	draw_line(pos + Vector2(-24, -6), pos + Vector2(24, -6), Color("#8d633b"), 5.0)
	draw_line(pos + Vector2(-24, 8), pos + Vector2(24, 8), Color("#8d633b"), 5.0)


func _draw_props() -> void:
	for rock in rocks:
		_draw_rock(Vector2(rock) * TILE + Vector2(24, 28))
	for flower in flowers:
		_draw_flower_patch(Vector2(flower) * TILE + Vector2(24, 24))
	_draw_well(Vector2(6.5 * TILE, 8.0 * TILE))
	_draw_crates(Vector2(13.2 * TILE, 7.8 * TILE))


func _draw_tree_line() -> void:
	for tree in trees:
		_draw_tree(Vector2(tree) * TILE + Vector2(24, 34))


func _draw_tree(pos: Vector2) -> void:
	_draw_ellipse(Rect2(pos + Vector2(-16, 16), Vector2(42, 14)), SHADOW)
	draw_rect(Rect2(pos + Vector2(-6, -4), Vector2(12, 28)), Color("#6b4428"), true)
	draw_circle(pos + Vector2(0, -22), 28.0, Color("#2f7b4a"))
	draw_circle(pos + Vector2(-18, -9), 22.0, Color("#3f9655"))
	draw_circle(pos + Vector2(19, -8), 22.0, Color("#2f7547"))
	draw_circle(pos + Vector2(0, 2), 24.0, Color("#3e8d51"))


func _draw_rock(pos: Vector2) -> void:
	_draw_ellipse(Rect2(pos + Vector2(-14, 5), Vector2(32, 11)), SHADOW)
	draw_colored_polygon(PackedVector2Array([
		pos + Vector2(-17, 5), pos + Vector2(-7, -12), pos + Vector2(13, -10),
		pos + Vector2(22, 5), pos + Vector2(6, 15), pos + Vector2(-12, 13)
	]), STONE)
	draw_line(pos + Vector2(-7, -8), pos + Vector2(7, 10), Color("#6d746d"), 2.0)


func _draw_flower_patch(pos: Vector2) -> void:
	var colors := [Color("#e35f6b"), Color("#f0d16a"), Color("#ffffff")]
	for i in 5:
		var offset := Vector2((i % 3) * 8 - 8, (i / 3) * 8 - 2)
		draw_circle(pos + offset, 3.0, colors[i % colors.size()])
		draw_line(pos + offset + Vector2(0, 3), pos + offset + Vector2(0, 8), Color("#28683f"), 1.5)


func _draw_well(pos: Vector2) -> void:
	_draw_ellipse(Rect2(pos + Vector2(-25, 18), Vector2(50, 14)), SHADOW)
	_draw_ellipse(Rect2(pos + Vector2(-22, -14), Vector2(44, 28)), Color("#727a74"))
	_draw_ellipse(Rect2(pos + Vector2(-16, -9), Vector2(32, 18)), Color("#263b48"))
	draw_line(pos + Vector2(-24, -12), pos + Vector2(-24, -42), WOOD, 5.0)
	draw_line(pos + Vector2(24, -12), pos + Vector2(24, -42), WOOD, 5.0)
	draw_line(pos + Vector2(-31, -42), pos + Vector2(31, -42), WOOD, 5.0)


func _draw_crates(pos: Vector2) -> void:
	for i in 3:
		var crate_pos := pos + Vector2(i * 28, (i % 2) * 12)
		draw_rect(Rect2(crate_pos, Vector2(24, 24)), Color("#9a6738"), true)
		draw_line(crate_pos, crate_pos + Vector2(24, 24), Color("#6c4729"), 2.0)
		draw_line(crate_pos + Vector2(24, 0), crate_pos + Vector2(0, 24), Color("#6c4729"), 2.0)


func _draw_foreground_details() -> void:
	for x in MAP_WIDTH:
		for y in MAP_HEIGHT:
			if (x * 9 + y * 13) % 11 == 0:
				var base := Vector2(x * TILE + 12, y * TILE + 30)
				draw_line(base, base + Vector2(3, -8), Color("#367342"), 1.5)
				draw_line(base + Vector2(7, 0), base + Vector2(10, -7), Color("#367342"), 1.5)
	for i in 12:
		var pos := Vector2((4 + i * 3.4) * TILE, (6 + sin(i * 1.7) * 8 + i * 1.8) * TILE)
		draw_circle(pos, 5.0, Color(1.0, 0.92, 0.54, 0.22))
		draw_circle(pos, 2.0, Color(1.0, 0.95, 0.7, 0.7))


func _draw_spawn_markers() -> void:
	var world := Vector2(MAP_WIDTH, MAP_HEIGHT) * TILE
	var markers := [
		Vector2(world.x * 0.25, 28),
		Vector2(world.x * 0.75, 28),
		Vector2(world.x - 28, world.y * 0.35),
		Vector2(world.x - 28, world.y * 0.72),
		Vector2(world.x * 0.2, world.y - 28),
		Vector2(world.x * 0.72, world.y - 28),
		Vector2(28, world.y * 0.42),
		Vector2(28, world.y * 0.76)
	]
	for marker in markers:
		draw_circle(marker, 22.0, Color(NEON_RED, 0.16))
		draw_circle(marker, 9.0, Color(NEON_RED, 0.22))
		draw_arc(marker, 22.0, 0.0, TAU, 28, Color(NEON_RED, 0.52), 2.0)
		draw_line(marker + Vector2(-13, 0), marker + Vector2(13, 0), Color.WHITE, 1.5)
		draw_line(marker + Vector2(0, -13), marker + Vector2(0, 13), Color.WHITE, 1.5)


func _draw_ellipse(rect: Rect2, color: Color) -> void:
	var points := PackedVector2Array()
	var center := rect.get_center()
	var radius := rect.size * 0.5
	for i in 36:
		var angle := TAU * float(i) / 36.0
		points.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	draw_colored_polygon(points, color)
