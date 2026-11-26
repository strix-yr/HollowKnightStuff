shader_type canvas_item;
render_mode unshaded;

void fragment() {
	vec4 stone = COLOR;
	// The low-contrast source uses blue highlights for the mortar and trim.
	float detail = smoothstep(0.34, 0.50, stone.b);
	stone.rgb = mix(vec3(0.024, 0.040, 0.070), vec3(0.19, 0.27, 0.41), detail);
	stone.a = smoothstep(0.06, 0.64, stone.a);
	COLOR = stone;
}
