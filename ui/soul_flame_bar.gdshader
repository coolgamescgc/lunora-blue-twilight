shader_type canvas_item;

uniform float ratio : hint_range(0.0, 1.0) = 0.0;
uniform vec4 base_color : source_color = vec4(0.48, 0.30, 1.0, 1.0);
uniform bool is_ready = false;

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
	float y = 1.0 - uv.y;

	float base_heat = pow(clamp(1.0 - y * 0.95, 0.0, 1.0), 1.4);

	vec2 turb_up = vec2(uv.x * 12.0 - TIME * 1.6, y * 4.5 + TIME * 3.1);
	vec2 turb_wind = vec2(uv.x * 7.0 - TIME * 2.6, y * 3.0 + TIME * 1.7);
	float n = mix(fbm(turb_up), fbm(turb_wind), 0.45);

	float tip_flicker = (n - 0.45) * 0.14 * step(0.005, ratio);
	float x_mask = 1.0 - smoothstep(ratio - 0.04 + tip_flicker, ratio + 0.045 + tip_flicker, uv.x);
	x_mask *= smoothstep(0.0, 0.03, uv.x);

	float heat = (base_heat * 0.65 + n * 0.75 * base_heat) * x_mask;
	float flame_alpha = smoothstep(0.24, 0.62, heat);

	// Строим палитру пламени от theme_color героини
	vec4 flame_tip = vec4(base_color.rgb * 0.75, 0.0);
	vec4 flame_mid = vec4(base_color.rgb * 1.15, 0.95);
	vec4 flame_core = vec4(mix(base_color.rgb, vec3(1.0), 0.78), 1.0);

	// Если спелл-карта готова — добавляем лёгкую пульсацию яркости
	if (is_ready) {
		float pulse = 0.85 + 0.25 * sin(TIME * 7.0);
		flame_core.rgb *= pulse;
		flame_mid.rgb *= pulse;
	}

	vec4 fire_color = mix(flame_tip, flame_mid, smoothstep(0.22, 0.52, heat));
	fire_color = mix(fire_color, flame_core, smoothstep(0.52, 0.85, heat));

	// Тонкая направляющая дорожка пустой шкалы в тон героини
	float empty_guide = smoothstep(0.85, 1.0, uv.y) * smoothstep(0.0, 0.04, uv.x) * smoothstep(1.0, 0.96, uv.x) * 0.18;

	vec4 final_col = vec4(base_color.rgb, empty_guide);
	final_col = mix(final_col, fire_color, flame_alpha);
	final_col.a = max(empty_guide, flame_alpha * fire_color.a);

	COLOR = final_col;
}
