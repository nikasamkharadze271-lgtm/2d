extends CanvasLayer
## Drives the post_fx shader. Sits above the world and below the HUD.

const SHADER := preload("res://shaders/post_fx.gdshader")

var reduce_motion := false
var danger_target := 0.0
var desaturate_target := 0.0

var _rect: ColorRect
var _material: ShaderMaterial
var _aberration := 0.0
var _danger := 0.0
var _desaturate := 0.0
var _flash := Color(1.0, 1.0, 1.0, 0.0)
var _time := 0.0


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_rect = ColorRect.new()
	_rect.material = _material
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_rect)


func kick_aberration(pixels: float) -> void:
	if reduce_motion:
		return
	_aberration = max(_aberration, pixels)


func flash(color: Color, strength: float = 0.35) -> void:
	_flash = Color(color, max(_flash.a, strength * (0.5 if reduce_motion else 1.0)))


func _process(delta: float) -> void:
	_time += delta
	_aberration = move_toward(_aberration, 0.0, delta * 22.0)
	_flash.a = move_toward(_flash.a, 0.0, delta * 1.8)
	_danger = lerpf(_danger, danger_target, 1.0 - exp(-8.0 * delta))
	_desaturate = lerpf(_desaturate, desaturate_target, 1.0 - exp(-5.0 * delta))
	_material.set_shader_parameter("aberration", 1.2 + _aberration)
	_material.set_shader_parameter("danger", _danger)
	_material.set_shader_parameter("flash_color", _flash)
	_material.set_shader_parameter("desaturate", _desaturate)
	_material.set_shader_parameter("time_s", _time)
