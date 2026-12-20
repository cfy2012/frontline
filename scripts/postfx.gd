extends ColorRect

const CODE := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform float grain_amount = 0.020;
uniform float vignette_strength = 0.42;
uniform float aberration = 0.0011;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 d = uv - vec2(0.5);
	float r2 = dot(d, d);
	vec2 off = d * aberration * 2.0;
	vec3 col;
	col.r = texture(screen_tex, uv + off).r;
	col.g = texture(screen_tex, uv).g;
	col.b = texture(screen_tex, uv - off).b;
	float vig = 1.0 - smoothstep(0.16, 0.72, r2 * 1.7);
	col *= mix(1.0, vig, vignette_strength);
	float g = hash(uv * vec2(1720.0, 980.0) + vec2(TIME * 53.0, TIME * 31.0));
	col += (g - 0.5) * grain_amount;
	col = mix(col, col * vec3(1.04, 1.0, 0.95), 0.65);
	COLOR = vec4(col, 1.0);
}
"""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = Color(1, 1, 1, 1)
	var sh := Shader.new()
	sh.code = CODE
	var mat := ShaderMaterial.new()
	mat.shader = sh
	material = mat
