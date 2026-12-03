shader_type canvas_item;
// Full-screen post pass for the game world: chromatic aberration, color grading,
// vignette, proximity-danger edge glow, a color-change flash and soft scanlines.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float aberration = 0.0;          // in pixels at the screen edge
uniform float vignette = 0.42;
uniform float danger = 0.0;              // 0..1, red pulse on the edges
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float scanlines = 0.035;
uniform float saturation = 1.12;
uniform float contrast = 1.06;
uniform float desaturate = 0.0;          // used on death / pause
uniform float time_s = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 d = uv - 0.5;
	vec2 shift = d * aberration * SCREEN_PIXEL_SIZE * 2.0;
	vec3 col;
	col.r = texture(screen_tex, uv + shift).r;
	col.g = texture(screen_tex, uv).g;
	col.b = texture(screen_tex, uv - shift).b;

	// Grade: contrast + saturation, then optional desaturation.
	col = (col - 0.5) * contrast + 0.5;
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(luma), col, saturation * (1.0 - desaturate));

	// Flash tint (color swap, hits).
	col = mix(col, flash_color.rgb, flash_color.a);

	// Vignette.
	float dist = length(d * vec2(1.0, 0.85));
	float vig = smoothstep(0.78, 0.18, dist);
	col *= mix(1.0 - vignette, 1.0, vig);

	// Danger edge glow.
	float edge = smoothstep(0.32, 0.78, dist);
	float pulse = 0.65 + 0.35 * sin(time_s * 9.0);
	col = mix(col, vec3(1.0, 0.12, 0.25), edge * danger * pulse * 0.55);

	// Subtle scanlines.
	col -= scanlines * (0.5 + 0.5 * sin(FRAGCOORD.y * 3.14159));

	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
