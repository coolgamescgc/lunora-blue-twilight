shader_type canvas_item;

uniform vec4 hero_color : source_color = vec4(0.35, 0.55, 0.88, 1.0);
uniform float strength : hint_range(0.0, 1.0) = 0.78;

void fragment() {
	float gradient = smoothstep(0.0, 1.0, UV.x);
	float soft_edge = smoothstep(0.0, 0.18, UV.x);
	float subtle_mist = sin(UV.y * 13.0 + TIME * 0.7) * 0.018;
	float alpha = clamp((gradient * 0.82 + subtle_mist) * soft_edge * strength, 0.0, 1.0);
	COLOR = vec4(hero_color.rgb, alpha);
}
