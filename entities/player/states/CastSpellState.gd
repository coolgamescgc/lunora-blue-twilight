extends PlayerState

func enter(_msg: Dictionary = {}) -> void:
	player.is_casting_spell = true
	player.velocity = Vector3.ZERO
	player.frost_trail.emitting = false
	_execute_cast()

func exit() -> void:
	player.is_casting_spell = false

func physics_update(_delta: float) -> void:
	player.sync_sprite_shader()

func _execute_cast() -> void:
	var hero := player.current_hero
	if not hero:
		state_machine.transition_to("IdleState")
		return

	player.spell_cast_started.emit(hero)
	player.spawn_spell_cast_vfx()

	if player.anim_sprite.sprite_frames and player.anim_sprite.sprite_frames.has_animation("activate_spell"):
		player.anim_sprite.sprite_frames.set_animation_loop("activate_spell", false)
		player.anim_sprite.play("activate_spell")
		await player.anim_sprite.animation_finished
	else:
		await get_tree().create_timer(1.8).timeout

	# Защита на случай, если сцену перезагрузили во время ожидания
	if not is_instance_valid(player) or state_machine.current_state != self:
		return

	player.consume_souls_and_release_spell()
	state_machine.transition_to("IdleState")
