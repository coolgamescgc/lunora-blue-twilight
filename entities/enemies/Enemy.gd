class_name Enemy
extends Area3D

const DAMAGE_NUMBER_SCENE = preload("res://entities/enemies/DamageNumber.tscn")
const SPIRIT_SOUL_SCENE = preload("res://entities/spirit_souls/SpiritSoul.tscn")

@export var data: EnemyData

signal contact_damage_requested(target: Node3D, amount: float)
signal defeated(score_value: int)

@onready var anim_sprite: AnimatedSprite3D = $AnimatedSprite3D
@onready var attack_timer: Timer = $AttackCooldownTimer

var current_hp: float = 30.0
var player: Node3D = null
var overlapping_player: Node3D = null
var time_alive: float = 0.0
var is_dead: bool = false


func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	if data:
		setup(data)

func setup(enemy_data: EnemyData) -> void:
	data = enemy_data
	current_hp = data.max_hp
	attack_timer.wait_time = data.attack_cooldown
	
	if anim_sprite:
		anim_sprite.pixel_size = data.pixel_size
		anim_sprite.modulate = data.tint_color
		if data.sprite_frames:
			anim_sprite.sprite_frames = data.sprite_frames
			var anims := anim_sprite.sprite_frames.get_animation_names()
			if "run" in anims:
				anim_sprite.play("run")
			elif anims.size() > 0:
				anim_sprite.play(anims[0])


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	if not is_instance_valid(player) or not data:
		return
		
	time_alive += delta
	_handle_movement(delta)
	_handle_contact_attack()

func _handle_movement(delta: float) -> void:
	if data.movement_type == EnemyData.MovementType.STATIONARY:
		return
		
	var to_player := player.global_position - global_position
	to_player.y = 0.0
	if to_player.length() < 0.2:
		return
		
	var dir := to_player.normalized()
	
	# Если тип движения ZIGZAG — добавляем перпендикулярное покачивание
	if data.movement_type == EnemyData.MovementType.ZIGZAG:
		var side := Vector3(-dir.z, 0.0, dir.x)
		dir = (dir + side * sin(time_alive * 6.0) * 0.7).normalized()
		
	# Мягкое отталкивание от соседних крипов, чтобы они не слипались в один пиксель
	var separation := Vector3.ZERO
	for other in get_overlapping_areas():
		if other.is_in_group("enemies"):
			var push := global_position - other.global_position
			push.y = 0.0
			if push.length() > 0.01:
				separation += push.normalized() * 1.5
				
	global_position += (dir * data.move_speed + separation) * delta
	anim_sprite.flip_h = dir.x < 0

func _handle_contact_attack() -> void:
	# Бьём игрока только если кулдаун атаки прошёл
	if is_instance_valid(overlapping_player) and attack_timer.is_stopped():
		attack_timer.start()		
		# Враг сообщает о контакте, но не решает, как именно игрок получает урон.
		contact_damage_requested.emit(overlapping_player, data.damage)


func take_damage(amount: float) -> void:
	if is_dead:
		return

	current_hp -= amount
	
	# 1. Спавним всплывающую цифру урона рядом с врагом
	var dmg_num := DAMAGE_NUMBER_SCENE.instantiate()
	get_parent().add_child(dmg_num)
	dmg_num.setup(amount, global_position)
	
	# 2. Красная вспышка при получении урона (возвращаем исходный tint_color)
	var base_color := data.tint_color if data else Color.WHITE
	anim_sprite.modulate = Color("#ff2a2a") * 1.8 # Ярко-красный с лёгким усилением
	var tween := create_tween()
	tween.tween_property(anim_sprite, "modulate", base_color, 0.14)
	
	if current_hp <= 0.0:
		die()


func die() -> void:
	if is_dead:
		return
	is_dead = true

	# Награда отправляется сигналом до удаления врага из дерева сцены.
	var score_reward := data.get_score_reward() if data else 5
	defeated.emit(score_reward)
	remove_from_group("enemies")

	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	if has_node("CollisionShape3D"):
		$CollisionShape3D.set_deferred("disabled", true)

	# Запоминаем точку смерти врага
	var death_pos := global_position
	var drop_count := data.souls_drop if data else 1

	# Спавним Души Духов на месте смерти врага
	if SPIRIT_SOUL_SCENE:
		for i in range(drop_count):
			var soul := SPIRIT_SOUL_SCENE.instantiate()
			get_parent().add_child(soul)
			var offset := Vector3(randf_range(-0.3, 0.3), 0.0, randf_range(-0.3, 0.3))
			if soul.has_method("setup"):
				soul.setup(global_position + offset)
			else:
				soul.global_position = global_position + offset


	# Проигрываем анимацию смерти
	if anim_sprite and anim_sprite.sprite_frames and anim_sprite.sprite_frames.has_animation("death"):
		anim_sprite.sprite_frames.set_animation_loop("death", false)
		anim_sprite.play("death")
		await anim_sprite.animation_finished

	queue_free()

func _spawn_soul_deferred(soul: Node3D, target_pos: Vector3) -> void:
	if is_instance_valid(get_parent()):
		get_parent().add_child(soul)
		soul.global_position = target_pos





func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		overlapping_player = body

func _on_body_exited(body: Node3D) -> void:
	if body == overlapping_player:
		overlapping_player = null
