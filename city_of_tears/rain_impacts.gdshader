shader_type canvas_item;
render_mode unshaded;

varying float world_x;
varying float height;

float seed(float value) {
	return fract(sin(value * 127.1 + 32.2) * 43758.5453);
}

void vertex() {
	world_x = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).x;
	height = -VERTEX.y;
}

void fragment() {
	float cell = floor(world_x / 28.0);
	float clock = TIME * mix(0.85, 1.65, seed(cell)) + seed(cell + 110.0);
	float age = fract(clock) * 5.6;
	float cycle = floor(clock);
	float center = cell * 28.0 + mix(8.0, 20.0, seed(cell + cycle * 71.0));
	float radius = age * 6.0;
	float dx = world_x - center;
	float lift = 4.0 * age * (1.0 - age);
	float left = 1.0 - smoothstep(0.35, 1.25, length(vec2(dx + radius, height - lift * 7.0)));
	float right = 1.0 - smoothstep(0.35, 1.3, length(vec2(dx - radius * 1.13, height - lift * 4.8)));
	float ripple = 1.0 - smoothstep(0.5, 1.25, length(vec2(abs(dx) - radius * 1.25, height * 2.0)));
	float fade = smoothstep(0.0, 0.09, age) * (1.0 - smoothstep(0.45, 1.0, age));
	COLOR = vec4(0.56, 0.73, 0.96, (left * 0.48 + right * 0.38 + ripple * 0.18) * fade);
}
