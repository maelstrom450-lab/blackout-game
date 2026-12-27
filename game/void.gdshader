shader_type spatial;
render_mode unshaded, shadows_disabled;
// What lies between and around the rooms: slow haze, and over the city its lights far below.

uniform vec3 tint : source_color = vec3(0.5, 0.7, 0.9);
uniform float city = 0.0;
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
varying vec3 world;
float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float cloud(vec2 p) {
	mat2 turn = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	return texture(clouds, p * 0.13).r * 0.65 + texture(clouds, turn * p * 0.31).r * 0.35;
}


void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz - vec2(world.y);  // the same picture at every height, seen from this camera
	float haze = cloud(p * 0.07 + vec2(TIME * 0.012, TIME * 0.007));
	vec3 color = vec3(0.004, 0.006, 0.010) + tint * smoothstep(0.35, 0.95, haze) * 0.035;
	if (city > 0.0) {
		for (int i = 0; i < 2; i++) {
			float size = i == 0 ? 1.7 : 4.1;
			vec2 q = p / size + float(i) * 13.7;
			vec2 cell = floor(q);
			float pick = hash(cell);
			vec2 at = vec2(0.3) + 0.4 * vec2(hash(cell + 3.1), hash(cell + 8.7));
			float spot = (1.0 - smoothstep(0.0, i == 0 ? 0.13 : 0.24, length(fract(q) - at)));
			vec3 lamp = pick < 0.2 ? vec3(1.0, 0.62, 0.28) : pick < 0.3 ? vec3(0.2, 0.75, 1.0) : pick < 0.37 ? vec3(1.0, 0.25, 0.6) : vec3(0.0);
			float blink = 0.75 + 0.25 * sin(TIME * (0.4 + pick * 5.0) + pick * 90.0);
			color += lamp * spot * blink * (i == 0 ? 0.55 : 0.16) * city * (1.15 - haze);
		}
	}
	ALBEDO = color;
}
