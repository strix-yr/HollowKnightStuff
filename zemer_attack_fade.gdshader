shader_type canvas_item;

uniform vec2 draw_size = vec2(1.0);
uniform vec2 draw_center = vec2(0.0);
varying vec2 fade_position;

void vertex() {
	fade_position = (VERTEX - draw_center) / max(draw_size * 0.5, vec2(1.0));
}

void fragment() {
	float edge = length(fade_position * vec2(0.9, 0.9));
	COLOR.a *= 1.0 - smoothstep(0.56, 1.18, edge);
}
