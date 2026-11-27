shader_type canvas_item;
render_mode unshaded, blend_add;

uniform float age = 0.0;
uniform float duration = 1.65;

void fragment() {
	vec2 point = (UV - 0.5) * 2.0;
	float radius = length(point);
	float angle = atan(point.y, point.x);
	float interval = 0.235;
	float fade = smoothstep(0.0, 0.045, age) * (1.0 - smoothstep(duration - 0.21, duration, age));
	float strength = 0.0;
	for (int i = 0; i < 3; i++) {
		float born = floor(age / interval) * interval - float(i) * interval;
		float life = (age - born) / 0.67;
		float active = step(0.0, born) * (1.0 - smoothstep(0.76, 1.0, life));
		float cycle = floor(born / interval + 0.5);
		float ripple = sin(angle * 9.0 + cycle * 1.4) * 0.008;
		float grain = 0.5 + 0.5 * sin(angle * 43.0 + cycle * 2.1 + sin(angle * 13.0) * 2.7);
		float shards = pow(grain, 7.0) * (0.33 + 0.67 * pow(0.5 + 0.5 * sin(angle * 17.0 + cycle), 2.0));
		float front = abs(radius - (0.026 + 0.98 * life) + ripple);
		float edge = (1.0 - smoothstep(0.004, 0.041, front)) * (0.20 + 0.42 * shards);
		float streak = (1.0 - smoothstep(0.008, 0.093, front)) * shards;
		strength += (edge + streak) * active;
	}
	float source = (1.0 - smoothstep(0.003, 0.032, abs(radius - 0.059)))
		* (0.19 + 0.19 * sin(age * 47.0 + angle * 8.0));
	COLOR = vec4(vec3(0.82, 0.91, 1.0), min(1.0, (strength + source) * fade));
}
