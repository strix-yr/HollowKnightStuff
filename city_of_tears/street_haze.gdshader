shader_type canvas_item;
render_mode unshaded;

uniform sampler2D street_view : hint_screen_texture, repeat_disable, filter_linear;
varying vec2 street_position;

float hash(vec2 cell) {
	vec3 p = fract(vec3(cell.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 f = fract(point);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0)), f.x), f.y);
}

void vertex() {
	street_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 p = street_position;
	float drifting = noise(vec2((p.x - TIME * 14.0) / 460.0, p.y / 148.0));
	float wisps = noise(vec2((p.x + TIME * 8.0) / 290.0, p.y / 56.0) + 37.0);
	float street = exp(-pow((p.y - 313.0 + (drifting - 0.5) * 60.0) / 116.0, 2.0));
	float air = exp(-pow((p.y - 174.0) / 210.0, 2.0)) * (0.24 + 0.76 * drifting);
	float lower = exp(-pow((p.y - 429.0) / 86.0, 2.0)) * (0.36 + 0.64 * wisps);
	float density = street * (0.63 + wisps * 0.37);
	vec2 tap = SCREEN_PIXEL_SIZE * (1.5 + density * 4.8);
	vec3 scene = texture(street_view, SCREEN_UV).rgb;
	vec3 softened = texture(street_view, SCREEN_UV + vec2(tap.x, 0.0)).rgb;
	softened += texture(street_view, SCREEN_UV - vec2(tap.x, 0.0)).rgb;
	softened += texture(street_view, SCREEN_UV + vec2(0.0, tap.y)).rgb;
	softened += texture(street_view, SCREEN_UV - vec2(0.0, tap.y)).rgb;
	softened *= 0.14;
	softened += texture(street_view, SCREEN_UV + tap * vec2(0.7, 0.7)).rgb * 0.08;
	softened += texture(street_view, SCREEN_UV + tap * vec2(-0.7, 0.7)).rgb * 0.08;
	softened += texture(street_view, SCREEN_UV + tap * vec2(0.7, -0.7)).rgb * 0.08;
	softened += texture(street_view, SCREEN_UV + tap * vec2(-0.7, -0.7)).rgb * 0.08;
	softened += scene * 0.12;
	// Keep atmospheric tint over the skyline and concentrate blur near the paving.
	float near_paving = smoothstep(235.0, 300.0, p.y);
	scene = mix(scene, softened, density * 0.87 * near_paving);
	scene *= mix(vec3(1.0), vec3(0.56, 0.79, 1.06), density * 0.82 + air * 0.15);
	vec3 haze = mix(vec3(0.044, 0.102, 0.220), vec3(0.102, 0.221, 0.362), drifting);
	scene = mix(scene, haze, density * 0.53 + air * 0.26);
	float waterline = exp(-pow((p.y - 444.0 - (wisps - 0.5) * 8.0) / 13.0, 2.0));
	scene = mix(scene, vec3(0.068, 0.152, 0.279), lower * 0.33 + waterline * lower * 0.22);
	COLOR = vec4(scene, 1.0);
}
