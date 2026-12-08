extends PlayerState

func enter(_msg: Dictionary = {}) -> void:
	player.frost_trail.emitting = false
	if player.anim_sprite.sprite_frames and player.anim_sprite.sprite_frames.has_animation("idle"):
		player.anim_sprite.play("idle")

func handle_input(event: InputEvent) -> void:
	player.handle_common_combat_input(event)

func physics_update(delta: float) -> void:
	# Плавное торможение до полной остановки (сохраняет ледяное скольжение Вали-баки!)
	player.velocity = player.velocity.lerp(Vector3.ZERO, player.current_hero.acceleration * delta)
	player.move_and_slide()
	player.clamp_to_arena()
	player.update_soul_sparkles(delta)
	player.sync_sprite_shader()

	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input_dir.length() > 0.1:
		state_machine.transition_to("MoveState")
