shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// A Barrier: clear in the middle, bright at the edge, with faint bands drifting up, so you still see who is inside.

uniform vec3 color : source_color = vec3(0.6, 0.45, 1.0);

varying float high;

void vertex() {
	high = VERTEX.y;
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	float band = smoothstep(0.86, 1.0, sin(high * 16.0 - TIME * 2.5));
	ALBEDO = color * (1.0 + rim * 0.8);
	ALPHA = 0.04 + rim * 0.6 + band * 0.07;
}