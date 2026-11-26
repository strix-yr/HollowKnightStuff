shader_type canvas_item;
render_mode unshaded;

uniform sampler2D arena_view : hint_screen_texture, repeat_disable, filter_linear;
uniform float strength : hint_range(0.0, 1.6) = 0.0;
varying vec2 arena_position;

void vertex() {
	arena_position = VERTEX;
}

void fragment() {
	vec2 p = arena_position;
	float edges = smoothstep(0.0, 120.0, p.x) * (1.0 - smoothstep(1580.0, 1700.0, p.x));
	edges *= smoothstep(-970.0, -730.0, p.y) * (1.0 - smoothstep(70.0, 180.0, p.y));
	float drift = sin(p.x * 0.010 - TIME * 0.55) * 26.0
		+ sin(p.x * 0.021 + TIME * 0.32) * 12.0;
	float low_fog = 1.0 - smoothstep(15.0, 165.0, abs(p.y + 36.0 + drift));
	float high_fog = 1.0 - smoothstep(22.0, 185.0, abs(p.y + 240.0 - drift * 1.5));
	float density = clamp(low_fog + high_fog * 0.36, 0.0, 1.0);
	vec2 spread = SCREEN_PIXEL_SIZE * strength * vec2(2.6 + density * 2.0, 2.0 + density * 1.6);
	vec3 softened = texture(arena_view, SCREEN_UV).rgb * 0.28;
	softened += texture(arena_view, SCREEN_UV + vec2(spread.x, 0.0)).rgb * 0.18;
	softened += texture(arena_view, SCREEN_UV - vec2(spread.x, 0.0)).rgb * 0.18;
	softened += texture(arena_view, SCREEN_UV + vec2(0.0, spread.y)).rgb * 0.18;
	softened += texture(arena_view, SCREEN_UV - vec2(0.0, spread.y)).rgb * 0.18;
	float rematch = max(strength - 1.0, 0.0);
	vec3 cold = softened * vec3(0.72 - rematch * 0.16, 0.89, 1.10 + rematch * 0.10);
	vec3 fog = mix(vec3(0.078, 0.148, 0.285), vec3(0.20, 0.34, 0.54), low_fog);
	fog += rematch * vec3(0.015, 0.07, 0.18);
	COLOR = vec4(mix(cold, fog, 0.13 + density * 0.46 + rematch * 0.26), min(strength, 1.0) * edges);
}
