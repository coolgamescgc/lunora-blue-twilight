extends PlayerState

func enter(_msg: Dictionary = {}) -> void:
	if player.anim_sprite.sprite_frames and player.anim_sprite.sprite_frames.has_animation("run"):
		player.anim_sprite.play("run")

func exit() -> void:
	player.frost_trail.emitting = false

func handle_input(event: InputEvent) -> void:
	player.handle_common_combat_input(event)

func physics_update(delta: float) -> void:
	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input_dir.length() <= 0.1 and player.velocity.length() < 0.25:
		state_machine.transition_to("IdleState")
		return

	if input_dir.x != 0:
		player.anim_sprite.flip_h = input_dir.x < 0

	var target_vel := Vector3(input_dir.x, 0.0, input_dir.y) * player.current_hero.move_speed
	player.velocity = player.velocity.lerp(target_vel, player.current_hero.acceleration * delta)
	player.move_and_slide()
	player.frost_trail.emitting = player.velocity.length() > 0.5
	player.clamp_to_arena()
	player.update_soul_sparkles(delta)
	player.sync_sprite_shader()
