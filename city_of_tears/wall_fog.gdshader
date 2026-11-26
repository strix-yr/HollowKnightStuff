shader_type canvas_item;
render_mode unshaded;
uniform float haze = 0.0;

void fragment() {
 vec2 pixel_size = TEXTURE_PIXEL_SIZE;
 vec2 grid = UV / pixel_size - 0.5;
 vec2 base = floor(grid);
 vec2 f = fract(grid);
 vec2 remaining = 1.0 - f;
 vec2 weight0 = remaining * remaining * remaining / 6.0;
 vec2 weight1 = (4.0 - 6.0 * f * f + 3.0 * f * f * f) / 6.0;
 vec2 weight2 = (4.0 - 6.0 * remaining * remaining + 3.0 * remaining * remaining * remaining) / 6.0;
 vec2 weight3 = f * f * f / 6.0;
 vec2 left_weight = weight0 + weight1;
 vec2 right_weight = weight2 + weight3;
 vec2 left = (base - 0.5 + weight1 / left_weight) * pixel_size;
 vec2 right = (base + 1.5 + weight3 / right_weight) * pixel_size;
 vec4 top = texture(TEXTURE, left) * left_weight.x;
 top += texture(TEXTURE, vec2(right.x, left.y)) * right_weight.x;
 vec4 bottom = texture(TEXTURE, vec2(left.x, right.y)) * left_weight.x;
 bottom += texture(TEXTURE, right) * right_weight.x;
 vec4 wall = top * left_weight.y + bottom * right_weight.y;
 vec3 stone = mix(wall.rgb, texture(TEXTURE, UV).rgb, 0.25);
 float light = dot(stone,vec3(0.29,0.52,0.19));
 vec3 air = mix(vec3(0.053,0.125,0.237),vec3(0.122,0.252,0.434),smoothstep(0.0,1.0,UV.y));
 vec3 fogged = mix(air + vec3(0.18,0.27,0.33)*light, vec3(0.096,0.202,0.366), max(haze,0.0));
 vec3 lit_stone = vec3(0.018,0.040,0.079) + stone*vec3(0.55,0.78,1.05);
 float side_fade = smoothstep(0.0, 0.065, min(UV.x, 1.0 - UV.x));
 COLOR = vec4(mix(fogged,lit_stone,clamp(-haze*2.7,0.0,1.0)),wall.a * side_fade);
}
