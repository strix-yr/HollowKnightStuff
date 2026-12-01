shader_type canvas_item;

uniform bool local_plume = false;
uniform bool drifting_pipe_mist = false;
uniform bool upper_haze = false;
uniform bool intro_column = false;
uniform bool jet_descending = false;
uniform float plume_grey_scale = 1.0;
uniform float jet_settle = 0.0;
uniform float jet_floor_glow = 1.0;
uniform float jet_core_opacity = 0.0;
uniform float jet_surge = 1.2;
uniform float jet_fill = 0.0;
uniform float jet_roof_fade = 0.0;
uniform float jet_roof_offset = 0.0;
uniform float jet_scroll = 0.0;
uniform bool pipe_exhaust = false;
uniform sampler2D pipe_density_profile : filter_linear, repeat_disable;
uniform float pipe_mouth_span = 0.12;
uniform float layer_seed = 0.0;
uniform float fall_speed = 1.0;
uniform bool interactive_mist = false;
uniform bool ground_flow = false;
uniform float arena_light_mix = 0.0;
uniform float phase_breakup = 0.0;
uniform sampler2D flow_map : filter_linear, repeat_disable;
uniform vec4 flow_bounds;

varying vec2 layer_uv;
varying vec4 layer_tint;
varying vec2 world_point;

void vertex() {
	layer_tint = COLOR;
	world_point = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	layer_uv = vec2((VERTEX.x + 370.0) / 740.0, (VERTEX.y + 112.5) / 225.0);
}

float fog_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 weight = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	vec4 corner = fract(sin(vec4(
		dot(cell, vec2(127.1, 311.7)),
		dot(cell + vec2(1.0, 0.0), vec2(127.1, 311.7)),
		dot(cell + vec2(0.0, 1.0), vec2(127.1, 311.7)),
		dot(cell + vec2(1.0, 1.0), vec2(127.1, 311.7))
	)) * 43758.5453);
	return mix(mix(corner.x, corner.y, weight.x), mix(corner.z, corner.w, weight.x), weight.y);
}

void fragment() {
	float x = layer_uv.x + layer_seed;
	float y = layer_uv.y;
	float density_change = 0.0;
	float ground_influence = 0.0;
	float flow_feather = smoothstep(0.0, 0.23, layer_uv.y) * (1.0 - smoothstep(0.76, 1.0, layer_uv.y));
	if (interactive_mist) {
		vec2 field = (world_point - flow_bounds.xy) / flow_bounds.zw;
		float edge = smoothstep(0.0, 0.04, min(field.x, 1.0 - field.x));
		edge *= step(0.0, field.y) * (1.0 - smoothstep(1.0, 1.03, field.y));
		vec3 flow = (texture(flow_map, field).rgb * 255.0 - 128.0) / 127.0 * edge;
		float height_above_floor = flow_bounds.y + flow_bounds.w - world_point.y;
		ground_influence = ground_flow ? 1.0 - smoothstep(60.0, 235.0, height_above_floor) : 0.0;
		x -= flow.x * mix(0.13, 0.35, ground_influence);
		y -= flow.y * mix(flow_feather * (upper_haze ? 0.13 : 0.23), upper_haze ? 0.13 : 0.50, ground_influence);
		density_change = flow.z;
	}
	float t = TIME;
	float roll = fog_noise(vec2(x * 1.65 - t * 0.18, t * 0.07));
	float detail = texture(TEXTURE, UV + vec2(-t * 0.013, t * 0.004)).a;
	float grey;
	float density;
	if (intro_column) {
		float direction = jet_descending ? -1.0 : 1.0;
		float scroll = jet_scroll * direction;
		float speed = mix(0.81, 1.18, fog_noise(vec2(x * 4.1, 5.2)));
		float shear = (fog_noise(vec2(x * 6.4, y * 4.1 + scroll * 0.44)) - 0.5) * 0.074;
		float eddy = (speed - 1.0) * 0.22 * sin(scroll * 3.7 + x * 2.4);
		float jet_y = y + scroll + eddy + shear;
		float current = fog_noise(vec2(x * 4.3, jet_y * 8.0));
		float spray = texture(TEXTURE, vec2(x * 0.86 + shear, jet_y * 1.25)).a;
		float pockets = fog_noise(vec2(x * 3.2, jet_y * 4.9));
		float crest = 1.02 - jet_fill + (current - 0.5) * 0.11;
		float visible_height = smoothstep(crest - 0.045, crest + 0.075, jet_descending ? 1.0 - y : y);
		float mouth_flow = 0.0;
		if (pipe_exhaust) {
			float profile_y = y + (pockets - 0.5) * 0.042;
			vec2 carried_fog = texture(pipe_density_profile, vec2(0.5, profile_y)).rg;
			mouth_flow = smoothstep(1.0 - pipe_mouth_span, 1.0 - pipe_mouth_span * 0.18, y) * jet_floor_glow;
			visible_height = max(carried_fog.r * 0.67, mouth_flow);
			x = (x - 0.5) / mix(0.70, 1.0, carried_fog.g * (1.0 - mouth_flow)) + 0.5;
		}
		// Keep the body steady and let short wisps peel off its edges.
		float edge_y = y + scroll * 0.68;
		float left_roll = fog_noise(vec2(2.37, edge_y * 10.0));
		float right_roll = fog_noise(vec2(16.81, edge_y * 10.9));
		float left_detail = fog_noise(vec2(7.25, edge_y * 42.0));
		float right_detail = fog_noise(vec2(23.3, edge_y * 46.0));
		float left_edge = 0.088 + (left_roll - 0.5) * 0.046 + (left_detail - 0.5) * 0.035;
		float right_edge = 0.912 + (right_roll - 0.5) * 0.046 + (right_detail - 0.5) * 0.035;
		float left_falloff = mix(0.060, 0.104, left_detail);
		float right_falloff = mix(0.060, 0.104, right_detail);
		float core = smoothstep(left_edge, left_edge + left_falloff, x)
			* (1.0 - smoothstep(right_edge - right_falloff, right_edge, x));
		float fringe = smoothstep(left_edge - 0.065, left_edge + 0.095, x)
			* (1.0 - smoothstep(right_edge - 0.095, right_edge + 0.065, x));
		float strands = fog_noise(vec2(x * 21.0, edge_y * 35.0));
		float fine_strands = fog_noise(vec2(x * 35.0 + 4.4, edge_y * 73.0));
		float wisp = smoothstep(0.23, 0.78, strands * 0.72 + fine_strands * 0.28);
		float bounds = smoothstep(0.0, 0.042, x) * (1.0 - smoothstep(0.958, 1.0, x));
		float floor_feather = 1.0 - smoothstep(0.968, 1.0, y);
		float broad_cloud = fog_noise(vec2(x * 2.4 + shear, y * 4.0 + scroll * 2.8));
		float broken_core = smoothstep(0.23, 0.84, pockets * 0.52 + current * 0.29 + spray * 0.19);
		float underlayer = fringe * smoothstep(0.27, 0.81, broad_cloud) * (0.18 + wisp * 0.25);
		float main_fog = core * mix(0.12, 0.87, broken_core);
		float column = main_fog + underlayer * (1.0 - main_fog);
		column = max(column, core * jet_core_opacity);
		// Break up the retreating top so the fog thins in patches as it falls.
		float clearing_edge = mix(-0.27, 1.16, pow(jet_settle, 1.25));
		float remaining = smoothstep(clearing_edge - 0.24, clearing_edge + 0.22,
			y + (broad_cloud - 0.5) * 0.29);
		density = column * bounds * visible_height * floor_feather * remaining;
		grey = 0.31 + 0.19 * current + 0.11 * spray;

		float lower_glow = smoothstep(0.80, 0.97, y) * (0.4 + 0.6 * broad_cloud);
		if (!jet_descending) {
			lower_glow = pipe_exhaust ? mouth_flow * (0.58 + 0.42 * broad_cloud) : lower_glow * jet_floor_glow;
			grey = mix(grey, 0.92, lower_glow);
			density = max(density, lower_glow * core * floor_feather * visible_height * remaining * 0.84);
		}
		float surge_front = 1.06 - jet_surge;
		density *= mix(0.47, 1.0, smoothstep(surge_front - 0.062, surge_front + 0.07, y));
		if (jet_roof_fade > 0.0) {
			float feather = jet_roof_fade * mix(0.88, 1.13, broad_cloud);
			density *= smoothstep(0.0, feather, y - jet_roof_offset);
		}
	} else if (local_plume) {
		vec2 flow = vec2(x * 5.0 - t * 0.22, y * 3.7 + t * 0.39);
		float billow = 0.74 * fog_noise(flow) + 0.26 * fog_noise(flow * 2.3);
		vec2 center = vec2(0.47 + (roll - 0.5) * 0.12, 0.61);
		float edge = length((layer_uv - center) * vec2(2.06, 1.73));
		edge += (0.48 - billow) * 0.44;
		float silhouette = 1.0 - smoothstep(0.37, 0.96, edge);
		float texture_breakup = mix(0.62, 1.0, detail);
		float vertical_feather = smoothstep(0.0, 0.16, y) * (1.0 - smoothstep(0.75, 1.0, y));
		density = silhouette * vertical_feather * mix(0.48, 1.0, billow) * texture_breakup;
		grey = min(1.0, mix(0.50, 0.79, billow) * plume_grey_scale);
		if (drifting_pipe_mist) {
			vec2 curl = vec2(fog_noise(flow + 13.0), fog_noise(flow * 1.17 - 9.0)) - 0.5;
			vec2 p = layer_uv + curl * 0.18;
			float body = length((p - vec2(0.42, 0.52)) * vec2(2.55, 2.68));
			float wisp_edge = length((p - vec2(0.68, 0.43)) * vec2(3.8, 3.3));
			float soft_edge = 1.0 - smoothstep(0.25, 1.0, min(body, wisp_edge) + (0.47 - billow) * 0.30);
			vec2 sides = min(layer_uv, 1.0 - layer_uv);
			float feather = smoothstep(0.0, 0.16, min(sides.x, sides.y));
			density = soft_edge * feather * mix(0.33, 0.88, billow) * texture_breakup;
			grey = mix(0.44, 0.72, billow);
		}
	} else if (upper_haze) {
		// The broad layer falls toward the stage. A slower second layer adds depth.
		vec2 flow = vec2(x * 1.60 + t * 0.043, y * 3.0 - t * 0.53 * fall_speed);
		vec2 soft_flow = vec2(x * 0.94 - t * 0.032, y * 2.0 - t * 0.27 * fall_speed);
		float billow = 0.65 * fog_noise(flow) + 0.35 * fog_noise(soft_flow);
		float veil = smoothstep(0.02, 0.33, y) * (1.0 - smoothstep(0.91, 1.04, y));
		density = veil * mix(0.47, 0.87, billow * 0.88 + detail * 0.12);
		if (phase_breakup > 0.0) {
			vec2 pocket_flow = world_point / vec2(275.0, 205.0)
				+ vec2(layer_seed * 3.7 + t * 0.11, -t * 0.81 * fall_speed);
			float pocket = mix(fog_noise(pocket_flow), billow, 0.28);
			float bank = smoothstep(0.27, 0.67, pocket);
			density *= mix(1.0, mix(0.27, 1.47, bank), phase_breakup);
		}
		grey = mix(0.18, 0.36, billow);
	} else {
		// Keep a continuous floor blanket with an uneven, slowly rolling crest.
		float crest = 0.56 - roll * 0.31;
		float blanket = smoothstep(crest - 0.15, crest + 0.27, y);
		// Wind rolls the crest. The underside stays at the floor instead of clipping as the fog rises.
		float still_blanket = smoothstep(crest - 0.15, crest + 0.27, layer_uv.y);
		blanket = max(blanket, still_blanket * ground_influence * 0.82);
		float lower_edge = 1.0 - smoothstep(0.91, 1.0, layer_uv.y);
		float thread = fog_noise(vec2(x * 4.0 - t * 0.28, y * 2.0 + t * 0.08));
		density = blanket * lower_edge * (0.49 + detail * 0.22 + thread * 0.15);
		grey = mix(0.47, 0.74, thread);
	}
	if (interactive_mist) {
		float texture_breakup = mix(0.59, 1.0, detail) * mix(0.78, 1.0, roll);
		float displaced_mist = max(density_change, 0.0) * texture_breakup * max(flow_feather, ground_influence);
		float baseline_visibility = mix(0.12, 0.74, ground_influence);
		density *= clamp(1.0 + density_change * mix(1.95, 3.65, ground_influence), baseline_visibility, 1.55);
		density += (1.0 - density) * displaced_mist * (upper_haze ? 1.65 : 1.20);
		grey = mix(grey, 0.62, clamp(displaced_mist * 1.6, 0.0, 0.75));
	}
	vec3 fog_color = vec3(grey);
	if (arena_light_mix > 0.0) {
		vec2 from_organ = (world_point - vec2(40.0, -170.0)) / vec2(345.0, 302.0);
		float lamp = exp(-dot(from_organ, from_organ));
		vec3 tinted = grey * mix(vec3(0.63, 0.88, 0.94), vec3(1.28, 0.99, 0.74), lamp);
		fog_color = mix(fog_color, tinted, arena_light_mix);
	}
	COLOR = vec4(fog_color, clamp(density, 0.0, 1.0) * layer_tint.a);
}
