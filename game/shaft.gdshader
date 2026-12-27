shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, blend_add, cull_back;
// Light you can see on its way down from a ceiling lamp.

uniform vec3 tint : source_color = vec3(1.0);
uniform float strength = 0.1;

void fragment() {
	float edge = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 2.2);
	ALBEDO = tint * edge * (1.0 - smoothstep(0.0, 0.52, UV.y)) * strength;
}
