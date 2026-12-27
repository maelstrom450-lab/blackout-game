shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, blend_mix;
// Thin mist that drifts over the floor.

uniform vec3 tint : source_color = vec3(0.6, 0.8, 0.9);
uniform float strength = 0.12;
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
varying vec3 world;
float cloud(vec2 p) {
	mat2 turn = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	return texture(clouds, p * 0.13).r * 0.65 + texture(clouds, turn * p * 0.31).r * 0.35;
}


void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz * 0.16;
	float a = cloud(p + vec2(TIME * 0.035, TIME * 0.02));
	float b = cloud(p * 1.7 - vec2(TIME * 0.03, TIME * 0.045) + 11.0);
	ALBEDO = tint;
	ALPHA = smoothstep(0.42, 0.95, a * 0.6 + b * 0.5) * strength;
}
