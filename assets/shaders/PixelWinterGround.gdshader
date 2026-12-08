shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform float pixel_density : hint_range(4.0, 64.0) = 16.0; // Пикселей на 1 метр
uniform float macro_scale : hint_range(0.05, 5.0) = 0.45;   // Размер больших пятен (сугробы, проталины)
uniform float wind_stretch : hint_range(1.0, 5.0) = 2.2;    // Вытянутость сугробов от ветра
uniform float micro_scale : hint_range(1.0, 20.0) = 6.0;    // Мелкая зернистость

// Богатая палитра для реалистичного пиксель-арта
uniform vec3 dirt_dark : source_color = vec3(0.06, 0.06, 0.08);
uniform vec3 dirt_light : source_color = vec3(0.14, 0.13, 0.16);
uniform vec3 snow_deep : source_color = vec3(0.22, 0.29, 0.44); // Глубокие тени в низинах
uniform vec3 snow_mid : source_color = vec3(0.42, 0.51, 0.68);  // Основной снег
uniform vec3 snow_bright : source_color = vec3(0.72, 0.80, 0.92); // Верхушки сугробов
uniform vec3 ice_deep : source_color = vec3(0.28, 0.50, 0.72);
uniform vec3 ice_bright : source_color = vec3(0.58, 0.82, 0.98);

uniform float bump_strength : hint_range(0.0, 4.0) = 1.6;
uniform float sparkle_density : hint_range(0.0, 1.0) = 0.35; // Искры снежинок

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Хэш для градиентного шума
vec2 hash22(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return -1.0 + 2.0 * fract(sin(p) * 43758.5453123);
}

// Быстрый попиксельный белый шум (для зерна и искр)
float hash12(vec2 p) {
	vec3 p3  = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float gradient_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);

	float a = dot(hash22(i + vec2(0.0, 0.0)), f - vec2(0.0, 0.0));
	float b = dot(hash22(i + vec2(1.0, 0.0)), f - vec2(1.0, 0.0));
	float c = dot(hash22(i + vec2(0.0, 1.0)), f - vec2(0.0, 1.0));
	float d = dot(hash22(i + vec2(1.0, 1.0)), f - vec2(1.0, 1.0));

	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y) * 0.5 + 0.5;
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 4; i++) {
		v += amp * gradient_noise(p);
		p *= 2.03;
		amp *= 0.5;
	}
	return v;
}

// Матрица дизеринга Байера 4x4 (классика пиксель-арта для плавных переходов)
float bayer4x4(vec2 pixel_coord) {
	int x = int(mod(pixel_coord.x, 4.0));
	int y = int(mod(pixel_coord.y, 4.0));
	int index = y * 4 + x;
	
	const float matrix[16] = float[16](
		0.0/16.0,  8.0/16.0,  2.0/16.0, 10.0/16.0,
		12.0/16.0, 4.0/16.0, 14.0/16.0,  6.0/16.0,
		3.0/16.0, 11.0/16.0,  1.0/16.0,  9.0/16.0,
		15.0/16.0, 7.0/16.0, 13.0/16.0,  5.0/16.0
	);
	return matrix[index] - 0.5;
}

float get_height(vec2 snapped_xz) {
	// Вытягиваем координаты по одной оси, чтобы получить естественные ветровые заструги
	vec2 wind_uv = vec2(snapped_xz.x, snapped_xz.y * wind_stretch);
	float macro = fbm(wind_uv * macro_scale);
	
	// Добавляем волнистую рябь на поверхности снега
	float ripples = gradient_noise(vec2(snapped_xz.x * 1.5, snapped_xz.y * 4.5) * micro_scale * 0.3);
	float grain = gradient_noise(snapped_xz * micro_scale);
	
	return macro * 0.72 + ripples * 0.18 + grain * 0.10;
}

void fragment() {
	float step_size = 1.0 / pixel_density;
	// Целочисленные координаты текселя в мире (нужны для матрицы дизеринга и искр)
	vec2 texel_coord = floor(world_pos.xz * pixel_density);
	vec2 snapped_xz = texel_coord * step_size;
	
	float h = get_height(snapped_xz);
	float grain_pixel = hash12(texel_coord); // Уникальное зерно для каждого пикселя
	float dither = bayer4x4(texel_coord) * 0.08; // Сила дизеринга на границах
	
	// Добавляем дизеринг к высоте при выборе материала, чтобы границы были пиксельно-рваными
	float h_dithered = h + dither;
	
	vec3 col = snow_mid;
	float rough = 0.90;
	float spec = 0.20;
	bool is_ice = false;
	
	if (h_dithered < 0.26) {
		// Грязь / промёрзшая земля с кочками
		float dirt_mix = step(0.5, grain_pixel + (h - 0.18) * 2.0);
		col = mix(dirt_dark, dirt_light, dirt_mix);
		rough = 0.85; // Слегка влажная земля
		spec = 0.15;
	} else if (h_dithered < 0.44) {
		// Низины снега (холодные тени)
		col = snow_deep;
	} else if (h_dithered < 0.64) {
		// Основной слой снега
		col = snow_mid;
	} else if (h_dithered < 0.77) {
		// Верхушки сугробов, освещённые солнцем/луной
		col = snow_bright;
	} else {
		// Гладкий лёд с трещинами/неоднородностью
		is_ice = true;
		float ice_var = step(0.45, grain_pixel * 0.5 + (h - 0.77) * 4.0);
		col = mix(ice_deep, ice_bright, ice_var);
		rough = 0.12;
		spec = 0.95;
	}
	
	// Лёгкая попиксельная зернистость (чтобы пиксели не сливались в сплошное пятно)
	col *= mix(0.93, 1.07, grain_pixel);
	
	// --- ПИКСЕЛЬНЫЕ ИСКРЫ НА СНЕГУ ---
	if (!is_ice && h_dithered >= 0.26) {
		vec3 view_dir = normalize(CAMERA_POSITION_WORLD - world_pos);
		// Случайный угол отражения для каждой снежинки
		float crystal_angle = hash12(texel_coord + vec2(42.0, 17.0)) * 6.2831;
		vec3 crystal_norm = normalize(vec3(cos(crystal_angle) * 0.6, 1.0, sin(crystal_angle) * 0.6));
		
		float glint = pow(max(0.0, dot(crystal_norm, view_dir)), 24.0);
		// Жёсткий порог step() делает искру ровно в 1 пиксель
		if (glint > (1.0 - sparkle_density * 0.15) && grain_pixel > 0.75) {
			col += vec3(0.45, 0.50, 0.60); // Вспышка снежинки
			rough = 0.15;
			spec = 0.9;
		}
	}
	
	// Расчёт нормалей по соседним пикселям (сохраняет чёткую пиксельную огранку рельефа)
	float h_right = get_height(snapped_xz + vec2(step_size, 0.0));
	float h_down  = get_height(snapped_xz + vec2(0.0, step_size));
	
	// На льду делаем мелкие сколы вместо крупных сугробов
	float current_bump = is_ice ? 0.25 : bump_strength;
	vec3 world_normal = normalize(vec3(
		(h - h_right) * current_bump,
		1.0,
		(h - h_down) * current_bump
	));
	
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = spec;
	NORMAL = (VIEW_MATRIX * vec4(world_normal, 0.0)).xyz;
}
