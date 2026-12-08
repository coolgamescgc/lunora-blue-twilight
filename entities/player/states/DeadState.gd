extends PlayerState

func enter(_msg: Dictionary = {}) -> void:
	player.velocity = Vector3.ZERO
	player.frost_trail.emitting = false
	if player.anim_sprite.sprite_frames and player.anim_sprite.sprite_frames.has_animation("death"):
		player.anim_sprite.sprite_frames.set_animation_loop("death", false)
		player.anim_sprite.play("death")

func handle_input(event: InputEvent) -> void:
	# Даже если текущая героиня повержена, можно переключиться на живую напарницу!
	if event.is_action_pressed("select_hero_1"):
		player.switch_to_hero(0)
	elif event.is_action_pressed("select_hero_2"):
		player.switch_to_hero(1)
	elif event.is_action_pressed("select_hero_3"):
		player.switch_to_hero(2)
