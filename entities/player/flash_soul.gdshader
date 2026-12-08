shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D sprite_texture : source_color, filter_nearest;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform float damage_flash_amount : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	// Возвращаем Billboard (поворот спрайта лицом к камере)
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		INV_VIEW_MATRIX[0],
		INV_VIEW_MATRIX[1],
		INV_VIEW_MATRIX[2],
		MODEL_MATRIX[3]
	);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	vec4 tex = texture(sprite_texture, UV);
	if (tex.a < 0.1) {
		discard;
	}
		// Меняем vec3(2.5) на vec3(1.0) — чистый белый без ослепляющего свечения
	vec3 soul_flash = mix(tex.rgb, vec3(1.0), flash_amount);
	ALBEDO = mix(soul_flash, vec3(1.0, 0.08, 0.10), damage_flash_amount);

	ALPHA = tex.a;
}
