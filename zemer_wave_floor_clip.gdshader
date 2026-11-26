shader_type canvas_item;

uniform float floor_y;
uniform bool clip_floor = true;
uniform float mist_amount = 0.0;
varying float world_y;
varying vec4 sprite_tint;

void vertex() {
	world_y = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).y;
	sprite_tint = COLOR;
}

vec4 premultiply(vec4 sample_color) {
	return vec4(sample_color.rgb * sample_color.a, sample_color.a);
}

void fragment() {
	if (clip_floor && world_y >= floor_y) {
		discard;
	}
	if (mist_amount > 0.0) {
		vec2 dx = dFdx(UV) * 3.2 * mist_amount;
		vec2 dy = dFdy(UV) * 3.2 * mist_amount;
		vec4 softened = premultiply(texture(TEXTURE, UV)) * 0.36;
		softened += (premultiply(texture(TEXTURE, UV - dx)) + premultiply(texture(TEXTURE, UV + dx)) +
			premultiply(texture(TEXTURE, UV - dy)) + premultiply(texture(TEXTURE, UV + dy))) * 0.16;
		vec3 sprite_rgb = softened.rgb / max(softened.a, 0.001);
		vec3 stone_blue = vec3(0.15, 0.30, 0.53) + sprite_rgb * vec3(0.30, 0.46, 0.57);
		COLOR = mix(COLOR, vec4(mix(sprite_rgb, stone_blue, 0.57), softened.a) * sprite_tint, mist_amount);
	}
}
