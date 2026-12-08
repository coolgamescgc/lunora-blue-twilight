shader_type spatial;
render_mode blend_add, depth_draw_never, cull_back, unshaded;

uniform float pixel_grid : hint_range(8.0, 32.0) = 16.0; // Плотность пикселей узора

void fragment() {
	// Квантуем UV в пиксельную сетку и центрируем (-1.0 .. 1.0)
	vec2 snapped_uv = (floor(UV * pixel_grid) + 0.5) / pixel_grid;
	vec2 p = (snapped_uv - 0.5) * 2.0;
	
	float dist = length(p);
	float angle = atan(p.y, p.x);
	
	// 6-лучевая симметрия снежинки / морозного цветка
	float hex_angle = mod(angle + 3.14159 / 6.0, 3.14159 / 3.0) - 3.14159 / 6.0;
	vec2 hex_p = vec2(cos(hex_angle), abs(sin(hex_angle))) * dist;
	
	// Главные лучи и боковые ответвления инея
	float main_ray = smoothstep(0.14, 0.04, hex_p.y) * step(dist, 0.92);
	float branch_1 = smoothstep(0.10, 0.03, abs(hex_p.y - (hex_p.x - 0.35) * 0.7)) * step(0.35, hex_p.x) * step(hex_p.x, 0.75);
	float branch_2 = smoothstep(0.08, 0.02, abs(hex_p.y - (hex_p.x - 0.60) * 0.7)) * step(0.60, hex_p.x) * step(hex_p.x, 0.85);
	float core_ring = smoothstep(0.07, 0.01, abs(dist - 0.25));
	
	float pattern = clamp(main_ray + branch_1 + branch_2 + core_ring, 0.0, 1.0);
	
	// Применяем цвет и прозрачность из ParticleProcessMaterial
	ALBEDO = COLOR.rgb * 1.4; // Лёгкое свечение для Glow
	ALPHA = pattern * COLOR.a;
}
