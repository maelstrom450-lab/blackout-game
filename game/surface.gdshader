shader_type spatial;
// Floors and walls with joints, wear, stains and damp patches, worked out from where they are in the world. No pictures needed.

uniform vec3 base : source_color = vec3(0.4);
uniform int kind = 0; // 0 paving, 1 planks, 2 tiles, 3 wall panels, 4 bricks, 5 grass, 6 roof, 7 metal plate, 8 concrete, 9 water, 10 molten
uniform float size = 1.0;
uniform float wet = 0.0;
uniform float grime = 0.5;

varying vec3 spot;
varying vec3 up;

float rand(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(rand(i), rand(i + vec2(1, 0)), f.x), mix(rand(i + vec2(0, 1)), rand(i + vec2(1, 1)), f.x), f.y);
}

float cloud(vec2 p) {
	return noise(p) * 0.55 + noise(p * 2.7) * 0.3 + noise(p * 6.1) * 0.15;
}

// How close a point is to the edge of its cell: 0 in the joint, 1 inside.
float joint(vec2 cell, vec2 span, float width) {
	vec2 d = min(cell, 1.0 - cell) * span;
	float at = min(d.x, d.y);
	float soft = fwidth(at) + 0.004;
	return smoothstep(width - soft, width + soft, at);
}

// Light on the near edge of a slab and shade on the far one, so joints look cut in.
float bevel(vec2 cell, vec2 span) {
	vec2 low = cell * span;
	vec2 high = (1.0 - cell) * span;
	float soft = 0.05 + fwidth(low.x);
	return 1.0 + 0.2 * (1.0 - smoothstep(0.02, soft + 0.02, min(high.x, high.y))) - 0.16 * (1.0 - smoothstep(0.02, soft + 0.02, min(low.x, low.y)));
}

// A crack across some slabs, and a corner gone from a few.
float broken(vec2 cell, vec2 id) {
	float pick = rand(id + 31.0);
	float bend = (noise(cell * 5.0 + id) - 0.5) * 0.5;
	float line = pick > 0.93 ? abs(cell.x - cell.y + bend) : abs(cell.x + cell.y - 1.0 + bend);
	float crack = pick > 0.86 ? 1.0 - 0.5 * (1.0 - smoothstep(0.0, 0.035, line)) : 1.0;
	float chip = rand(id + 57.0) > 0.93 ? mix(0.5, 1.0, smoothstep(0.24, 0.28, cell.x + cell.y + noise(cell * 9.0) * 0.12)) : 1.0;
	return crack * chip;
}

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	bool flat_top = abs(up.y) > 0.5;
	vec2 at = flat_top ? spot.xz : (abs(up.x) > 0.5 ? vec2(spot.z, spot.y) : vec2(spot.x, spot.y));
	vec3 c = base;
	float rough = 0.88;
	float metal = 0.0;
	float dirt = cloud(at * 0.45 + 3.0);
	if (kind == 0) {
		vec2 span = vec2(1.6, 0.8) * size;
		vec2 g = at / span;
		g.x += 0.5 * mod(floor(g.y), 2.0);
		float tone = rand(floor(g));
		c *= 0.86 + tone * 0.22;
		c *= mix(0.5, 1.0, joint(fract(g), span, 0.022));
		c *= tone > 0.965 ? 0.72 : 1.0;
		c *= bevel(fract(g), span) * broken(fract(g), floor(g));
	} else if (kind == 1) {
		vec2 span = vec2(4.0, 0.42) * size;
		vec2 g = at / span;
		g.x += rand(vec2(floor(g.y), 7.0));
		c *= 0.8 + rand(floor(g)) * 0.32;
		c *= 0.92 + 0.12 * noise(vec2(at.x * 1.4, at.y * 26.0));
		c *= mix(0.42, 1.0, joint(fract(g), span, 0.014));
		c *= bevel(fract(g), span);
		vec2 nail = vec2(min(fract(g).x, 1.0 - fract(g).x) * span.x - 0.09, (fract(g).y - 0.5) * span.y);
		c *= length(nail) < 0.022 ? 0.4 : 1.0;
		rough = 0.62;
	} else if (kind == 2) {
		vec2 span = vec2(1.0) * size;
		vec2 g = at / span;
		vec2 id = floor(g);
		c *= mod(id.x + id.y, 2.0) < 1.0 ? 1.0 : 0.82;
		c *= 0.94 + rand(id) * 0.1;
		c *= bevel(fract(g), span) * broken(fract(g), id);
		c *= mix(0.6, 1.0, joint(fract(g), span, 0.014));
		rough = 0.34 + dirt * 0.3;
	} else if (kind == 3) {
		if (flat_top) {
			c *= 1.22;
		} else {
			vec2 span = vec2(2.0, 0.75) * size;
			vec2 g = at / span;
			float tone = rand(floor(g) + 11.0);
			c *= 0.88 + tone * 0.2;
			c *= mix(0.45, 1.0, joint(fract(g), span, 0.02));
			vec2 b = abs(fract(g) - 0.5) * span;
			float bolt = length(b - (span * 0.5 - 0.11));
			c *= bolt < 0.03 ? 0.5 : 1.0;
			c *= bevel(fract(g), span);
			c *= tone > 0.8 && b.y < span.y * 0.3 && b.x < span.x * 0.36 ? 0.72 + 0.4 * step(0.5, fract(at.y * 11.0)) : 1.0; // a grille
			c *= mix(0.55, 1.0, smoothstep(0.0, 0.5, spot.y)); // dirt splashed up from the street
			c *= 1.0 - 0.3 * smoothstep(0.55, 0.8, noise(vec2(at.x * 3.0, at.y * 0.35))); // streaks
			rough = 0.6;
			metal = 0.25;
		}
	} else if (kind == 4) {
		if (flat_top) {
			c *= 1.15;
		} else {
			vec2 span = vec2(0.62, 0.21) * size;
			vec2 g = at / span;
			g.x += 0.5 * mod(floor(g.y), 2.0);
			c *= 0.76 + rand(floor(g)) * 0.42;
			c = mix(base * 0.45, c, joint(fract(g), span, 0.013));
			c *= mix(0.6, 1.0, smoothstep(0.0, 0.45, spot.y));
		}
	} else if (kind == 5) {
		float blades = noise(at * 9.0) * 0.6 + noise(at * 23.0) * 0.4;
		c *= 0.6 + blades * 0.7;
		c = mix(c, c * vec3(1.25, 1.1, 0.7), smoothstep(0.5, 0.75, cloud(at * 0.3)));
	} else if (kind == 6) {
		vec2 span = vec2(3.0, 3.0) * size;
		c *= 0.86 + cloud(at * 1.3) * 0.3;
		c *= mix(0.7, 1.0, joint(fract(at / span), span, 0.04));
	} else if (kind == 7) {
		vec2 span = vec2(2.0) * size;
		vec2 g = at / span;
		c *= 0.88 + rand(floor(g)) * 0.2;
		c *= mix(0.4, 1.0, joint(fract(g), span, 0.02));
		vec2 t = fract(at * 3.2);
		bool turned = mod(floor(at.x * 3.2) + floor(at.y * 3.2), 2.0) < 1.0;
		vec2 q = abs(t - 0.5);
		float tread = turned ? step(q.x, 0.08) * step(q.y, 0.3) : step(q.y, 0.08) * step(q.x, 0.3);
		c *= 1.0 + tread * 0.2;
		rough = 0.42 + dirt * 0.3;
		metal = 0.45;
	} else if (kind == 9) {
		vec2 drift = vec2(TIME * 0.12, TIME * 0.05);
		float wave = noise(at * 1.1 + drift) * 0.6 + noise(at * 2.9 - drift * 1.7) * 0.4;
		c *= 0.55 + wave * 0.7;
		float line = 1.0 - smoothstep(0.0, 0.035, abs(noise(at * 0.9 + drift * 1.4) - 0.5));
		c += base * line * 0.5;
		EMISSION = base * (0.12 + line * 0.25);
		rough = 0.18;
	} else if (kind == 10) {
		// A dark skin that keeps tearing open over something bright.
		vec2 drift = vec2(TIME * 0.05, -TIME * 0.035);
		float skin = cloud(at * 0.8 + drift + noise(at * 1.3 - drift) * 0.6);
		float tear = 1.0 - smoothstep(0.0, 0.09, abs(skin - 0.5));
		float hot = smoothstep(0.56, 0.75, skin);
		c = base * 0.12;
		EMISSION = base * (0.18 + tear * 1.9 + hot * 1.1) * (0.9 + 0.1 * sin(TIME * 1.7 + at.x));
		rough = 0.5;
	} else {
		vec2 span = vec2(4.0) * size;
		c *= 0.82 + cloud(at * 1.1) * 0.34;
		c *= mix(0.62, 1.0, joint(fract(at / span), span, 0.02));
		float crack = abs(noise(at * 1.7) - 0.5);
		c *= mix(1.0, 0.72, (1.0 - smoothstep(0.0, 0.012, crack)) * step(0.55, noise(at * 0.4)));
	}
	if (flat_top && kind != 5 && kind < 9) { // scuffs
		float scuff = smoothstep(0.78, 0.9, noise(vec2(at.x * 0.8 + at.y * 0.25, (at.y - at.x * 0.3) * 5.0))) * step(0.5, noise(at * 0.6 + 9.0));
		c *= 1.0 + scuff * 0.1;
	}
	c *= 1.0 - grime * 0.55 * smoothstep(0.42, 0.8, dirt);
	if (flat_top && wet > 0.0) {
		float pool = smoothstep(0.72 - wet * 0.2, 0.8 - wet * 0.2, cloud(at * 0.42 + 20.0));
		c = mix(c, c * 0.58, pool);
		rough = mix(rough, 0.2, pool);
		metal = mix(metal, 0.15, pool);
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = 0.5;
}