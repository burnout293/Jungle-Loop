// (0.84) The lava floor's slow life (his wish of 05/12: « animation lente, lave d'en dessous qui donne
// l'impression de remontée »). Only the lava's own pixels (orange, yellow) move; the basalt stays still.
// - Blotches of hotter and darker lava rise slowly from below (value noise scrolled upward, in 4 steps so
//   it stays pixel art), plus a finer, quicker shimmer near the surface.
// - In a hole piece, the lavafalls (x ranges `fall_a`, `fall_b`, in the piece's 0-1 width) stream down fast.
// The noise is read in world pixels (the piece's place), so two pieces side by side never show a seam.
shader_type canvas_item;

uniform vec2 fall_a = vec2(-1.0, -1.0);
uniform vec2 fall_b = vec2(-1.0, -1.0);
uniform float rise = 7.0;          // art pixels a second the blotches climb
uniform float fall = 46.0;         // art pixels a second the lavafalls stream down

varying vec2 world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 p = floor(world);                                        // whole art pixels
	float lava = smoothstep(0.22, 0.42, c.r - c.b) * smoothstep(0.5, 0.72, c.r);
	bool falls = (UV.x > fall_a.x && UV.x < fall_a.y) || (UV.x > fall_b.x && UV.x < fall_b.y);
	float t = TIME;
	float n;
	if (falls) {
		n = vnoise(vec2(p.x / 2.5, (p.y - t * fall) / 9.0)) * 0.7 + vnoise(vec2(p.x / 6.0, (p.y - t * fall * 0.6) / 4.0)) * 0.3;
	} else {
		n = vnoise(vec2(p.x / 15.0, (p.y + t * rise) / 10.0)) * 0.7 + vnoise(vec2(p.x / 5.0 + t * 0.4, (p.y + t * rise * 1.8) / 4.0)) * 0.3;
	}
	float q = floor(n * 5.0) / 4.0;                                 // 5 steps: pixel art, not a smooth gradient
	vec3 hot = vec3(1.0, 0.95, 0.62);
	vec3 deep = vec3(0.62, 0.13, 0.04);
	vec3 col = c.rgb;
	col = mix(col, deep, lava * clamp(0.5 - q, 0.0, 1.0) * 1.4);
	col = mix(col, hot, lava * clamp(q - 0.5, 0.0, 1.0) * 1.6);
	COLOR = vec4(col, c.a);
}
