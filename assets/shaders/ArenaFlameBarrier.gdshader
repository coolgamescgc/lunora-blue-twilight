shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

uniform vec4 flame_core : source_color = vec4(0.45, 0.90, 1.0, 1.0);    // Яркое ледяное основание
uniform vec4 flame_mid : source_color = vec4(0.62, 0.22, 0.98, 1.0);     // Сочный фиолетовый огонь
uniform vec4 flame_dark : source_color = vec4(0.18, 0.05, 0.42, 0.95);   // Темный контур языков
uniform float pixel_steps : hint_range(32.0, 512.0) = 160.0;
uniform float radial_wobble : hint_range(0.0, 2.0) = 0.65;               // Насколько сильно гуляет круг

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
		p *= 2.08;
		a *= 0.5;
	}
	return v;
}

// Смещаем вершины цилиндра по радиусу, чтобы сломать идеальную окружность
void vertex() {
	float angle = atan(VERTEX.z, VERTEX.x);
	vec2 ring_p = vec2(cos(angle), sin(angle)) * 6.0;
	float wave = fbm(ring_p + vec2(TIME * 0.4, -TIME * 0.3)) - 0.5;
	float height_factor = 1.0 - UV.y; // Вверху пламя колышется сильнее, чем у земли
	vec3 radial_dir = normalize(vec3(VERTEX.x, 0.0, VERTEX.z));
	VERTEX += radial_dir * wave * radial_wobble * (0.45 + height_factor * 0.9);
}

void fragment() {
	vec2 grid = vec2(pixel_steps * 14.0, pixel_steps);
	vec2 uv = floor(UV * grid) / grid;

	float y = 1.0 - uv.y;
	float angle = uv.x * TAU;

	vec2 ring_coord = vec2(cos(angle), sin(angle)) * 22.0;

	float n1 = fbm(vec2(ring_coord.x + ring_coord.y * 0.7, y * 4.2 - TIME * 2.6));
	float n2 = fbm(vec2(ring_coord.x * 1.4 - ring_coord.y, y * 7.5 - TIME * 4.1));
	float n = mix(n1, n2, 0.5);

	float base_heat = pow(clamp(1.0 - y * 0.88, 0.0, 1.0), 0.95);
	float heat = base_heat * 0.65 + n * base_heat * 1.05;

	float flame_alpha = smoothstep(0.26, 0.48, heat);
	flame_alpha *= smoothstep(1.0, 0.78, y);

	// Отлетающие частички пламени
	vec2 spark_uv = vec2(uv.x * 180.0, y * 14.0 - TIME * 3.8);
	vec2 spark_cell = floor(spark_uv);
	vec2 spark_local = fract(spark_uv) - 0.5;
	spark_local.x += sin(TIME * 5.0 + spark_cell.y * 2.0) * 0.25;
	float rnd = hash(spark_cell);
	float spark_mask = 0.0;
	if (rnd > 0.86) {
		float dist = length(spark_local * vec2(1.0, 0.65));
		spark_mask = smoothstep(0.32, 0.08, dist);
		spark_mask *= smoothstep(0.15, 0.45, y) * smoothstep(0.98, 0.55, y);
	}

	vec3 col = mix(flame_dark.rgb, flame_mid.rgb, smoothstep(0.24, 0.44, heat));
	col = mix(col, flame_core.rgb, smoothstep(0.45, 0.72, heat));

	col = mix(col, flame_core.rgb * 1.4, spark_mask);
	float final_alpha = clamp(max(flame_alpha * 0.96, spark_mask * 0.95), 0.0, 1.0);

	ALBEDO = col * 1.35;
	ALPHA = final_alpha;
}
