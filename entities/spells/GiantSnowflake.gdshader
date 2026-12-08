shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

uniform float pixel_grid : hint_range(16.0, 128.0) = 64.0; // Высокая детализация для гигантской снежинки
uniform vec4 base_color : source_color = vec4(0.65, 0.55, 1.0, 1.0);
uniform float flash_amount : hint_range(0.0, 1.0) = 1.0; // Вспышка при появлении
uniform float alpha_fade : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 snapped_uv = (floor(UV * pixel_grid) + 0.5) / pixel_grid;
	vec2 p = (snapped_uv - 0.5) * 2.0;
	
	float dist = length(p);
	float angle = atan(p.y, p.x);
	
	// 6-лучевая симметрия
	float hex_angle = mod(angle + 3.14159 / 6.0, 3.14159 / 3.0) - 3.14159 / 6.0;
	vec2 hex_p = vec2(cos(hex_angle), abs(sin(hex_angle))) * dist;
	
	// Основные лучи, двойные ответвления и внешнее магическое кольцо
	float main_ray = smoothstep(0.08, 0.02, hex_p.y) * step(dist, 0.94);
	float branch_1 = smoothstep(0.06, 0.015, abs(hex_p.y - (hex_p.x - 0.30) * 0.7)) * step(0.30, hex_p.x) * step(hex_p.x, 0.72);
	float branch_2 = smoothstep(0.05, 0.015, abs(hex_p.y - (hex_p.x - 0.58) * 0.7)) * step(0.58, hex_p.x) * step(hex_p.x, 0.88);
	float inner_ring = smoothstep(0.04, 0.01, abs(dist - 0.25));
	float outer_ring = smoothstep(0.03, 0.008, abs(dist - 0.92));
	
	float pattern = clamp(main_ray + branch_1 + branch_2 + inner_ring + outer_ring, 0.0, 1.0);
	if (pattern < 0.05) {
		discard;
	}
	
	// Смешиваем цвет героини с ярко-белой вспышкой (vec3(3.0) даёт мощный Glow)
	vec3 final_col = mix(base_color.rgb * 1.5, vec3(3.0), flash_amount);
	ALBEDO = final_col;
	ALPHA = pattern * alpha_fade;
}
