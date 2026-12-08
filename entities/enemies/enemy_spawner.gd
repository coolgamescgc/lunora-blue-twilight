class_name EnemySpawner
extends Node3D

signal enemy_spawned(enemy: Enemy)

@export var enemy_scene: PackedScene = preload("res://entities/enemies/Enemy.tscn")
@export var enemy_pool: Array[EnemyData] = []
@export var spawn_radius: float = 17.5
@export var debug_mode: bool = true

@onready var spawn_timer: Timer = %SpawnTimer
var barrier: Node3D = null
var debug_label: Label = null

func _ready() -> void:
	barrier = get_tree().get_first_node_in_group("barrier")
	spawn_timer.timeout.connect(_on_spawn_timer_timeout)
	
	if debug_mode:

		print("=== [DEBUG SPAWNER] Инициализация ===")
		print(" -> Барьер найден: ", barrier != null, " | Координаты: ", barrier.global_position if barrier else Vector3.ZERO)
		print(" -> Пул врагов (кол-во): ", enemy_pool.size())
		print(" -> Таймер Autostart: ", spawn_timer.autostart, " | Wait Time: ", spawn_timer.wait_time)

func _process(_delta: float) -> void:
	if not debug_mode or not debug_label:
		return
		
	var enemies := get_tree().get_nodes_in_group("enemies")
	var player := get_tree().get_first_node_in_group("player") as Node3D
	
	var text := "--- DEBUG TRACKER ---\n"
	text += "Таймер до спавна: %.2f сек | В пуле типов: %d\n" % [spawn_timer.time_left, enemy_pool.size()]
	if player:
		text += "Игрок: X=%.1f, Y=%.1f, Z=%.1f\n" % [player.global_position.x, player.global_position.y, player.global_position.z]
	text += "Живых врагов на сцене: %d\n" % enemies.size()
	
	for i in range(enemies.size()):
		var e := enemies[i] as Node3D
		var dist := e.global_position.distance_to(player.global_position) if player else 0.0
		text += "  #%d [%s] Pos: (%.1f, %.1f, %.1f) | Дист: %.1f м\n" % [
			i + 1, e.name, e.global_position.x, e.global_position.y, e.global_position.z, dist
		]
	debug_label.text = text

func _on_spawn_timer_timeout() -> void:
	if enemy_pool.is_empty():
		push_warning("[DEBUG SPAWNER] ОШИБКА: Enemy Pool пустой! Перетащите CultistData.tres в инспектор EnemySpawner.")
		return
	if not enemy_scene:
		push_warning("[DEBUG SPAWNER] ОШИБКА: Не назначена сцена Enemy.tscn!")
		return
		
	var chosen_data := _pick_weighted_enemy()
	if not chosen_data:
		push_warning("[DEBUG SPAWNER] ОШИБКА: В списке enemy_pool есть пустой слот (<empty>)!")
		return
		
	var enemy: Enemy = enemy_scene.instantiate() as Enemy
	if not enemy:
		push_error("EnemySpawner: enemy_scene не создаёт узел Enemy.")
		return
	get_parent().add_child(enemy)
	
	var angle := randf() * TAU
	var center := barrier.global_position if is_instance_valid(barrier) else Vector3.ZERO
	var spawn_pos := center + Vector3(cos(angle) * spawn_radius, 0.0, sin(angle) * spawn_radius)
	enemy.global_position = spawn_pos
	enemy.setup(chosen_data)
	enemy_spawned.emit(enemy)
	
	if debug_mode:
		print("[SPAWN] Создан '%s' в точке %s | SpriteFrames назначен: %s" % [
			chosen_data.enemy_name, spawn_pos, chosen_data.sprite_frames != null
		])

func _pick_weighted_enemy() -> EnemyData:
	var total_weight := 0
	for e in enemy_pool:
		if e:
			total_weight += e.spawn_weight
	if total_weight <= 0:
		return null
		
	var roll := randi_range(1, total_weight)
	var cumulative := 0
	for e in enemy_pool:
		if e:
			cumulative += e.spawn_weight
			if roll <= cumulative:
				return e
	return enemy_pool[0]
