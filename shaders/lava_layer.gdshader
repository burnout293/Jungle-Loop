// (0.84) The back layer's material (render.gd): everything it draws stays as it is, except the lava floor's
// pieces, drawn with the mark LAVA_MARK (a modulate whose red is 2: no other draw call has one). Those come
// alive as in the kit's bench (shaders/lava_floor.gdshader, his wish of 05/12: « animation lente, lave d'en
// dessous qui donne l'impression de remontée »): blotches of hotter and darker lava rise slowly from below,
// in 5 steps so it stays pixel art. Only the lava's own pixels (orange, yellow) move; the basalt stays still.
// The noise is read at the piece's own row (it rides the floor up and down the slopes) and at the world's
// column (`cam`: the run's camera in art pixels), so the pieces side by side never show a seam.
shader_type canvas_item;

uniform float cam = 0.0;
uniform float rise = 7.0;          // art pixels a second the blotches climb

varying float lava;
varying float wx;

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
	lava = COLOR.r > 1.5 ? 1.0 : 0.0;
	wx = VERTEX.x + cam;
}

void fragment() {
	if (lava > 0.5) {
		vec4 c = texture(TEXTURE, UV);
		vec2 p = vec2(floor(wx), floor(UV.y / TEXTURE_PIXEL_SIZE.y));     // whole art pixels
		float hot_px = smoothstep(0.22, 0.42, c.r - c.b) * smoothstep(0.5, 0.72, c.r);
		float t = TIME;
		float n = vnoise(vec2(p.x / 15.0, (p.y + t * rise) / 10.0)) * 0.7 + vnoise(vec2(p.x / 5.0 + t * 0.4, (p.y + t * rise * 1.8) / 4.0)) * 0.3;
		float q = floor(n * 5.0) / 4.0;
		vec3 col = c.rgb;
		col = mix(col, vec3(0.62, 0.13, 0.04), hot_px * clamp(0.5 - q, 0.0, 1.0) * 1.4);
		col = mix(col, vec3(1.0, 0.95, 0.62), hot_px * clamp(q - 0.5, 0.0, 1.0) * 1.6);
		COLOR = vec4(col, c.a);
	}
}
