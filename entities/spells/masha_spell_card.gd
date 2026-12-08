extends Node3D

@export var radius: float = 5.5           # Радиус поражения и притягивания
@export var duration: float = 4.5         # Длительность вращения снежинки
@export var pull_strength: float = 2.8    # Сила мягкого притягивания врагов к центру
@export var tick_interval: float = 0.35   # Как часто наносит урон (сек)
@export var damage_per_tick: float = 12.0 # Урон за один тик
@export var spin_speed: float = 2.2       # Скорость вращения (рад/сек)

@onready var mesh_instance: MeshInstance3D = $SnowflakeMesh

var time_elapsed: float = 0.0
var tick_timer: float = 0.0
var is_fading_out: bool = false

func setup(theme_color: Color) -> void:
	var mat := mesh_instance.material_override as ShaderMaterial
	if mat:
		mat.set_shader_parameter("base_color", theme_color)
		mat.set_shader_parameter("flash_amount", 1.0)
		mat.set_shader_parameter("alpha_fade", 1.0)
		
		# 1. Эффект появления: резкое увеличение масштаба + плавное затухание белой вспышки
		mesh_instance.scale = Vector3(0.2, 1.0, 0.2)
		var intro_tween := create_tween().set_parallel(true)
		intro_tween.tween_property(mesh_instance, "scale", Vector3.ONE, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		intro_tween.tween_method(func(val: float): mat.set_shader_parameter("flash_amount", val), 1.0, 0.0, 0.65)

func _physics_process(delta: float) -> void:
	time_elapsed += delta
	tick_timer -= delta
	
	# Вращаем снежинку вокруг вертикальной оси
	mesh_instance.rotate_y(spin_speed * delta)
	
	# Находим всех врагов на арене и обрабатываем тех, кто в радиусе снежинки
	var enemies := get_tree().get_nodes_in_group("enemies")
	var deal_damage_this_frame := false
	if tick_timer <= 0.0 and not is_fading_out:
		tick_timer = tick_interval
		deal_damage_this_frame = true
	
	for e in enemies:
		var enemy := e as Node3D
		if not is_instance_valid(enemy):
			continue
		if "is_dead" in enemy and enemy.is_dead:
			continue
			
		var to_center := global_position - enemy.global_position
		to_center.y = 0.0
		var dist := to_center.length()
		
		# Если враг внутри радиуса гигантской снежинки (или чуть за краем — 1.15x)
		if dist <= radius * 1.15:
			# Мягко затягиваем к центру снежинки (не давая слипнуться в нуле)
			if dist > 0.6:
				enemy.global_position += to_center.normalized() * pull_strength * delta
			
			# Наносим периодический урон тиками
			if deal_damage_this_frame and dist <= radius and enemy.has_method("take_damage"):
				enemy.take_damage(damage_per_tick)
	
	# Плавное исчезновение в конце действия
	if time_elapsed >= duration and not is_fading_out:
		_finish_spell()

func _finish_spell() -> void:
	is_fading_out = true
	var mat := mesh_instance.material_override as ShaderMaterial
	var outro := create_tween().set_parallel(true)
	if mat:
		outro.tween_method(func(val: float): mat.set_shader_parameter("alpha_fade", val), 1.0, 0.0, 0.5)
	outro.tween_property(mesh_instance, "scale", Vector3(1.15, 1.0, 1.15), 0.5)
	await outro.finished
	queue_free()
