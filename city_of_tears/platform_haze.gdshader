shader_type canvas_item;
render_mode unshaded;

varying vec2 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 stone = COLOR;
	float breath = 0.5 + 0.5 * sin(world_position.x * 0.006 - TIME * 0.30);
	float drift = 0.5 + 0.5 * sin(world_position.x * 0.017 + world_position.y * 0.035 + TIME * 0.20);
	float under_ledge = smoothstep(0.05, 0.80, UV.y);
	float mist = 0.08 + under_ledge * (0.16 + 0.12 * breath + 0.07 * drift);
	vec3 blue = mix(vec3(0.065, 0.120, 0.220), vec3(0.120, 0.206, 0.340), breath);
	COLOR = vec4(mix(stone.rgb, blue, mist), stone.a);
}
