shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, unshaded;

uniform sampler2D sprite_texture : source_color, filter_nearest;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform float damage_flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform float materialize_progress : hint_range(0.0, 1.0) = 1.0; // 0 = пусто, 1 = полностью проявлен сверху вниз
uniform bool flip_h = false;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		INV_VIEW_MATRIX[0],
		INV_VIEW_MATRIX[1],
		INV_VIEW_MATRIX[2],
		MODEL_MATRIX[3]
	);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	vec2 uv = UV;
	if (flip_h) {
		uv.x = 1.0 - uv.x;
	}
	
	// Отсекаем всё, что ниже текущей линии проявления сверху вниз (UV.y = 0 наверху, 1 внизу)
	if (uv.y > materialize_progress) {
		discard;
	}
	
	vec4 tex = texture(sprite_texture, uv);
	if (tex.a < 0.1) {
		discard;
	}
	
	// Яркая полоса на границе проявления + общая вспышка при смене
	float scanline = smoothstep(materialize_progress - 0.18, materialize_progress, uv.y) * step(materialize_progress, 0.99);
	vec3 col = mix(tex.rgb, vec3(2.2), clamp(flash_amount + scanline * 1.4, 0.0, 1.0));
	col = mix(col, vec3(1.0, 0.15, 0.15) * 1.6, damage_flash_amount);
	
	ALBEDO = col;
	ALPHA = tex.a;
}
