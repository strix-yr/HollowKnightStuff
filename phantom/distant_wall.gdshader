shader_type canvas_item;

uniform float shadow_depth = 0.0;
uniform float shadow_pockets = 0.0;
uniform float light_response = 1.0;
uniform float bank_shadow_strength = 0.0;
uniform float pipe_rim_strength = 0.0;
// 0 grades the artwork, 1 scatters light in the air, 2 shades the near frame.
uniform int layer = 0;

varying vec2 room_point;
varying vec2 local_point;

void vertex() {
	local_point = VERTEX;
	room_point = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float grain(vec2 point) {
	vec2 cell = floor(point);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(point));
	vec2 k = vec2(127.1, 311.7);
	vec4 values = fract(sin(vec4(dot(cell, k), dot(cell + vec2(1.0, 0.0), k),
		dot(cell + vec2(0.0, 1.0), k), dot(cell + vec2(1.0), k))) * 43758.5453);
	return mix(mix(values.x, values.y, f.x), mix(values.z, values.w, f.x), f.y);
}

float pool(vec2 point) {
	return exp(-dot(point, point));
}

void fragment() {
	vec2 p = room_point;
	float breakup = grain(p / vec2(205.0, 168.0));
	float console_light = pool((p - vec2(28.0, -320.0)) / vec2(252.0, 235.0));
	float side_light = pool((p - vec2(-570.0, -156.0)) / vec2(275.0, 310.0));
	float high_light = pool((p - vec2(450.0, -520.0)) / vec2(235.0, 270.0));
	if (layer == 2) {
		vec2 edge = local_point;
		float side_seed = edge.x < 0.0 ? 4.23 : 12.91;
		float y = edge.y + (edge.x < 0.0 ? 42.0 : -31.0);
		float broad_edge = 487.0 + 420.0 * smoothstep(-697.0, -114.0, y);
		float scallops = grain(vec2(side_seed, y / 86.0)) * 66.0;
		float ribs = grain(vec2(side_seed + y / 32.0, edge.x / 37.0));
		float distance_to_edge = abs(edge.x) - broad_edge + scallops + ribs * 12.0;
		float solid = smoothstep(1.0, 9.0, distance_to_edge);
		float shoulder = smoothstep(-53.0, 14.0, distance_to_edge) * 0.30;
		float rim = pool(vec2(distance_to_edge / 30.0, (y + 577.0) / 229.0));
		vec3 frame_color = mix(vec3(0.012, 0.020, 0.025), vec3(0.054, 0.093, 0.099),
			rim * mix(0.31, 0.82, ribs));
		COLOR = vec4(frame_color, max(solid, shoulder) * (1.0 - smoothstep(-138.0, 42.0, y)));
	} else if (layer == 1) {
		float across = p.x + (p.y + 350.0) * 0.43 - 295.0;
		float shaft = pool(vec2(across / 155.0, (p.y + 365.0) / 365.0));
		float wisps = grain(vec2(p.x * 0.008 - TIME * 0.065, p.y * 0.004 + TIME * 0.04));
		float wash = (shaft * mix(0.36, 0.84, wisps) * 0.23 + console_light * 0.15)
			* (1.0 - smoothstep(-70.0, 60.0, p.y));
		float edge_air = max(side_light * 0.068, high_light * 0.063) * (0.4 + breakup * 0.6);
		vec3 air_tint = mix(vec3(0.16, 0.28, 0.29), vec3(0.70, 0.47, 0.29),
			smoothstep(0.04, 0.60, max(console_light, shaft)));
		COLOR = vec4(air_tint, wash + edge_air);
	} else {
		float crown = 1.0 - smoothstep(-680.0, -110.0, p.y);
		float recess = smoothstep(160.0, 770.0, abs(p.x));
		float shadow = clamp((0.29 + crown * 0.40 + recess * 0.32) * mix(0.62, 1.25, breakup)
			- (console_light * 0.38 + high_light * 0.22 + side_light * 0.16), 0.0, 1.0);
		float pockets = smoothstep(0.52, 0.84, breakup * 0.7 + grain(p / vec2(100.0, 142.0)) * 0.3);
		// The left bank recedes in irregular patches. The keyboard stays in its light pool.
		float left_bank = pool((p - vec2(-524.0, -346.0)) / vec2(315.0, 374.0));
		float shade_break = smoothstep(0.23, 0.76, grain(p / vec2(133.0, 201.0) + vec2(5.1, 2.6)));
		float bank_shadow = left_bank * mix(0.52, 1.0, shade_break) * (1.0 - console_light * 0.88);
		float darkness = clamp(shadow * shadow_depth + pockets * shadow_pockets
			* (0.54 + 0.46 * max(crown, recess)) * (1.0 - console_light * 0.92)
			+ bank_shadow * bank_shadow_strength, 0.0, 1.0);
		vec3 cold_shadow = mix(vec3(1.0), vec3(0.045, 0.085, 0.10), darkness);
		vec3 brass_light = vec3(1.31, 1.09, 0.82) - vec3(1.0);
		float across_pipes = p.x + (p.y + 235.0) * 0.27 - 449.0;
		float right_pool = pool(vec2(across_pipes / 117.0, (p.y + 239.0) / 282.0));
		float lamp = console_light + high_light * 0.42 + side_light * 0.22
			+ right_pool * bank_shadow_strength * 0.42;
		float artwork_light = dot(COLOR.rgb, vec3(0.3333));
		COLOR.rgb *= cold_shadow * (vec3(1.0) + brass_light * lamp * light_response);
		if (pipe_rim_strength > 0.0) {
			// Catch the illuminated edge of the pipe wherever the light reaches it.
			float face = local_point.x * TEXTURE_PIXEL_SIZE.x + 0.5;
			float rim = pool(vec2((face - 0.74) / 0.115, 0.0));
			float left_reflection = pool((p - vec2(-315.0, -93.0)) / vec2(98.0, 210.0)) * 0.25;
			float finish = smoothstep(0.045, 0.47, artwork_light);
			float light_break = mix(0.32, 1.0, smoothstep(0.27, 0.73, breakup));
			COLOR.rgb += vec3(0.50, 0.30, 0.13) * rim * max(right_pool, left_reflection)
				* finish * light_break * pipe_rim_strength;
		}
	}
}
