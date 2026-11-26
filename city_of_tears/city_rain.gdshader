shader_type canvas_item;
render_mode unshaded;

uniform float spacing = 28.0;
uniform float period = 790.0;
uniform float speed = 850.0;
uniform vec2 lengths = vec2(83.0, 202.0);
uniform float width_px = 1.05;
uniform float opacity = 0.2;
uniform float lean = 0.006;
varying vec2 plane_position;

float hash(vec2 key) {
	vec3 p = fract(vec3(key.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}
void vertex() {
	plane_position = VERTEX;
}
void fragment() {
	float slanted_x = plane_position.x + plane_position.y * lean;
	float lane = floor(slanted_x / spacing);
	float lane_seed = hash(vec2(lane, 7.0));
	float phase = (plane_position.y - TIME * speed * mix(0.86, 1.15, lane_seed)) / period + lane_seed;
	vec2 drop = vec2(lane, floor(phase));
	float center = mix(0.12, 0.88, hash(drop)) * spacing;
	float distance_x = abs(mod(slanted_x, spacing) - center);
	float width = width_px * mix(0.6, 1.25, hash(drop + 14.0));
	float aa = max(0.45, fwidth(slanted_x) * 0.55);
	float line = 1.0 - smoothstep(max(0.0, width-aa), width+aa, distance_x);
	float along = fract(phase) * period / mix(lengths.x, lengths.y, hash(drop + 5.0));
	float tail = smoothstep(0.0, 0.54, along) * (1.0 - smoothstep(0.68, 1.0, along));
	float glow = (1.0 - smoothstep(width, width + aa * 2.8, distance_x)) * 0.24;
	COLOR = vec4(0.62, 0.80, 1.0, opacity * max(line, glow) * tail * mix(0.28, 1.0, hash(drop + 26.0)));
}
