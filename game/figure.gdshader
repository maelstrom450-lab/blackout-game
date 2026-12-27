shader_type spatial;
render_mode cull_disabled;
// Bodies and gear. The color comes with each corner; its alpha is how much it glows, UV holds roughness and metal.

instance uniform float flash = 0.0; // lights up when hit

varying vec3 spot;
varying float high;

float rand(vec3 p) {
	p = fract(p * vec3(123.34, 456.21, 87.13));
	p += dot(p, p.yzx + 45.32);
	return fract((p.x + p.y) * p.z);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 low = vec4(rand(i), rand(i + vec3(1, 0, 0)), rand(i + vec3(0, 1, 0)), rand(i + vec3(1, 1, 0)));
	vec4 top = vec4(rand(i + vec3(0, 0, 1)), rand(i + vec3(1, 0, 1)), rand(i + vec3(0, 1, 1)), rand(i + vec3(1, 1, 1)));
	vec4 m = mix(low, top, f.z);
	return mix(mix(m.x, m.y, f.x), mix(m.z, m.w, f.x), f.y);
}

void vertex() {
	spot = VERTEX;
	high = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	float glow = COLOR.a * 6.0;
	vec3 worn = c * (0.78 + 0.4 * noise(spot * 13.0));
	worn *= mix(0.55, 1.0, smoothstep(0.0, 0.9, high)); // street dirt from the knees down
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = worn;
	ROUGHNESS = UV.x;
	METALLIC = UV.y;
	vec3 neon = max(mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 1.45), 0.0); // lamps keep their color instead of washing out
	EMISSION = neon * glow * 0.75 + worn * 0.14 + (worn * 0.7 + 0.025) * rim + (vec3(0.3, 0.26, 0.22) + c * 0.9) * flash;
}