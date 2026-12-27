shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// A tear in the air: light falls into it in slow turns, and its edge never holds still.

uniform float awake = 1.0;
uniform vec3 deep : source_color = vec3(0.03, 0.01, 0.10);
uniform vec3 glow : source_color = vec3(0.55, 0.35, 1.0);
uniform vec3 pale : source_color = vec3(0.45, 0.95, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float cloud(vec2 p) {
	return noise(p) * 0.55 + noise(p * 2.1 + 7.0) * 0.3 + noise(p * 4.3 + 3.0) * 0.15;
}

void fragment() {
	vec2 at = (UV - 0.5) * 2.0;
	float angle = atan(at.y, at.x);
	float far = length(at);
	float t = TIME * mix(0.12, 0.6, awake);
	vec2 around = vec2(cos(angle), sin(angle));
	float edge = 0.86 + 0.09 * (cloud(around * 2.2 + t * 0.7) - 0.5) * 2.0;
	float depth = 1.0 / (far + 0.18);
	float turn = angle + depth * 0.9 - t * 1.4;
	float arms = cloud(vec2(cos(turn), sin(turn)) * 1.6 + depth * 0.8 + t * 0.8);
	float streaks = pow(arms, 2.2) * 2.6;
	vec3 color = mix(deep, glow, streaks);
	color = mix(color, pale, smoothstep(0.55, 0.95, arms) * 0.9);
	color += glow * exp(-far * 5.0) * 1.6 * awake;
	float rim = smoothstep(0.16, 0.0, abs(far - edge));
	color += mix(glow, pale, 0.6) * rim * 2.4;
	float light = mix(0.28, 1.35, awake);
	ALBEDO = mix(vec3(dot(color, vec3(0.3, 0.5, 0.2))) * vec3(0.7, 0.75, 1.0), color, 0.25 + 0.75 * awake) * light;
	ALPHA = smoothstep(edge + 0.03, edge - 0.03, far);
}