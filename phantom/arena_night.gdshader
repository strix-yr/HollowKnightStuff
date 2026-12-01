shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_color : hint_screen_texture, filter_linear, repeat_disable;
uniform float night_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 world_view;
uniform vec2 player_position;
uniform vec2 phantom_position;
uniform float stage_y = 100.0;

float light_pool(vec2 p) {
	return exp(-dot(p, p));
}

vec3 daylight(vec3 scene_color, vec2 world) {
	// The high opening is fixed to the room. Its shafts widen as they cross the hall.
	vec2 from_opening = world - vec2(550.0, stage_y - 835.0);
	vec2 direction = normalize(vec2(-0.61, 0.79));
	float distance_down = dot(from_opening, direction);
	float across = dot(from_opening, vec2(direction.y, -direction.x));
	float spread = clamp(distance_down / 1080.0, 0.0, 1.0);
	float room_mask = 1.0 - smoothstep(0.0, 100.0, world.y - stage_y);
	float beam_reach = smoothstep(-140.0, 105.0, distance_down)
		* (1.0 - 0.62 * smoothstep(480.0, 1200.0, distance_down)) * room_mask;

	float wide_shaft = light_pool(vec2(across / mix(130.0, 232.0, spread), 0.0));
	float ray_width = mix(20.0, 49.0, spread);
	float rays = light_pool(vec2((across + 68.0) / ray_width, 0.0)) * 0.64
		+ light_pool(vec2((across - 20.0) / (ray_width * 1.4), 0.0))
		+ light_pool(vec2((across - 119.0) / (ray_width * 0.85), 0.0)) * 0.47;
	float sunlight = beam_reach * (wide_shaft * 0.58 + rays * 0.30);
	float opening_glow = light_pool((world - vec2(510.0, stage_y - 728.0)) / vec2(330.0, 255.0));
	float floor_bounce = light_pool(vec2((world.x + 55.0) / 338.0, (world.y - stage_y + 28.0) / 87.0)) * room_mask;

	// Lift the lit surfaces, then scatter a softer wash through the intervening air.
	float brightness = dot(scene_color, vec3(0.2126, 0.7152, 0.0722));
	float headroom = 1.0 - smoothstep(0.37, 0.88, brightness);
	vec3 sun_color = vec3(1.0, 0.77, 0.47);
	vec3 surface_light = scene_color * (vec3(0.94, 0.98, 1.02) + sun_color * sunlight * 1.08 * headroom);
	float haze_breakup = 0.89 + sin(distance_down * 0.017 + across * 0.009 + TIME * 0.34) * 0.07
		+ sin(across * 0.069 - distance_down * 0.011 - TIME * 0.21) * 0.04;
	float scattering = sunlight * haze_breakup * 0.105 + opening_glow * 0.036 + floor_bounce * 0.043;
	return surface_light + sun_color * scattering * headroom;
}
void fragment() {
	vec3 day = texture(screen_color, SCREEN_UV).rgb;
	vec2 world = world_view.xy + SCREEN_UV * world_view.zw;
	float above_stage = stage_y - world.y;
	float moon_x = world.x - 326.0 + (world.y + 500.0) * 0.31;
	float moon = light_pool(vec2(moon_x / 148.0, (world.y + 360.0) / 475.0));
	float footlights = light_pool(vec2(world.x / 1020.0, (above_stage - 76.0) / 210.0));
	float console = light_pool((world - vec2(5.0, -266.0)) / vec2(170.0, 175.0));
	float flicker = 0.92 + sin(TIME * 3.7) * 0.036 + sin(TIME * 8.1 + 2.3) * 0.024;
	float actor_light = max(light_pool((world - player_position + vec2(0.0, 10.0)) / vec2(160.0, 115.0)),
		light_pool((world - phantom_position + vec2(0.0, 12.0)) / vec2(118.0, 118.0)) * 0.8);
	float visibility = clamp(footlights * 0.56 + moon * 0.66 + actor_light * 0.32, 0.0, 1.0);
	vec3 cool = day * mix(vec3(0.18, 0.25, 0.42), vec3(0.69, 0.81, 0.99), visibility);
	vec3 lamplight = day * vec3(1.02, 0.74, 0.49);
	vec3 night = mix(cool, lamplight, console * 0.66 * flicker);
	float brightness = dot(day, vec3(0.2126, 0.7152, 0.0722));
	float flash = smoothstep(0.47, 0.94, brightness);
	float vignette = 1.0 - 0.31 * smoothstep(0.28, 0.72, length(SCREEN_UV - vec2(0.5, 0.57)));
	night = mix(night * vignette, day * vec3(0.78, 0.87, 1.0), flash * 0.89);
	vec3 sunlit = day;
	if (night_amount < 1.0) {
		sunlit = daylight(day, world);
	}
	COLOR = vec4(mix(sunlit, night, night_amount), 1.0);
}
