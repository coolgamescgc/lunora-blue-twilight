shader_type canvas_item;

uniform float ratio : hint_range(0.0, 1.0) = 1.0;
uniform float trail_ratio : hint_range(0.0, 1.0) = 1.0;

uniform vec4 flame_core : source_color = vec4(0.82, 0.96, 1.0, 1.0);   // Белое ледяное ядро
uniform vec4 flame_mid : source_color = vec4(0.22, 0.62, 1.0, 0.95);    // Насыщенное синее пламя
uniform vec4 flame_tip : source_color = vec4(0.48, 0.24, 0.95, 0.0);    // Сумеречный фиолетовый шлейф

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(i + vec2(0.0, 0.0)), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p *= 2.1;
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 uv = UV;
	// y = 0 внизу, y = 1 вверху (чтобы языки тянулись вверх)
	float y = 1.0 - uv.y;

	// Делаем плотную горящую «основу» вдоль нижней части и плавный спад вверх
	float base_heat = pow(clamp(1.0 - y * 0.95, 0.0, 1.0), 1.45);

	// Два слоя турбулентности: один поднимается вверх, второй уходит вправо по ветру
	vec2 turb_up = vec2(uv.x * 11.0 - TIME * 1.4, y * 4.5 + TIME * 2.8);
	vec2 turb_wind = vec2(uv.x * 6.5 - TIME * 2.4, y * 3.0 + TIME * 1.5);
	float n = mix(fbm(turb_up), fbm(turb_wind), 0.45);

	// Искажаем горизонтальную границу (ratio) острыми языками пламени
	float tip_flicker = (n - 0.45) * 0.14 * step(0.005, ratio);
	float x_mask = 1.0 - smoothstep(ratio - 0.04 + tip_flicker, ratio + 0.045 + tip_flicker, uv.x);
	// Мягкий старт слева
	x_mask *= smoothstep(0.0, 0.03, uv.x);

	// След от потерянного здоровья (призрачный дымок справа от огня)
	float trail_mask = (1.0 - smoothstep(trail_ratio - 0.02, trail_ratio + 0.02, uv.x)) * (1.0 - x_mask);
	float trail_alpha = trail_mask * base_heat * n * 0.45;

	// Итоговая температура в каждой точке: ядро снизу + вихри языков сверху
	float heat = (base_heat * 0.65 + n * 0.75 * base_heat) * x_mask;

	// Формируем четкие, но мягкие языки пламени (отсекаем слабый шум сверху)
	float flame_alpha = smoothstep(0.24, 0.62, heat);

	// Окрашиваем по температуре: от прозрачно-фиолетового кончика до ярко-белого ядра
	vec4 fire_color = mix(flame_tip, flame_mid, smoothstep(0.22, 0.52, heat));
	fire_color = mix(fire_color, flame_core, smoothstep(0.52, 0.85, heat));

	// Еле заметная призрачная «дорожка» для пустой части шкалы (чтобы игрок видел макс. длину HP)
	float empty_guide = smoothstep(0.88, 1.0, uv.y) * smoothstep(0.0, 0.04, uv.x) * smoothstep(1.0, 0.96, uv.x) * 0.16;

	vec4 final_col = vec4(0.35, 0.55, 0.95, empty_guide);
	final_col = mix(final_col, vec4(0.75, 0.90, 1.0, 1.0), trail_alpha);
	final_col = mix(final_col, fire_color, flame_alpha);
	final_col.a = max(max(empty_guide, trail_alpha), flame_alpha * fire_color.a);

	COLOR = final_col;
}
