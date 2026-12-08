extends AnimatedSprite3D

@export var glow_strength: float = 1.8 # Чем выше (1.5 - 2.5), тем сильнее мягкий ореол Glow

func play_effect(anim_name: String, tint: Color = Color.WHITE) -> void:
	# Умножаем RGB на glow_strength, чтобы пробить порог свечения WorldEnvironment, но сохраняем alpha = 1.0
	modulate = Color(tint.r * glow_strength, tint.g * glow_strength, tint.b * glow_strength, tint.a)
	
	if sprite_frames and sprite_frames.has_animation(anim_name):
		sprite_frames.set_animation_loop(anim_name, false)
		play(anim_name)
		await animation_finished
	queue_free()
