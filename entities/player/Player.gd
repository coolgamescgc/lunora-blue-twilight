class_name Player
extends CharacterBody3D

const MAGIC_BOLT_SCENE = preload("res://entities/bolts/MagicBolt.tscn")
const SPELL_VFX_SCENE = preload("res://entities/vfx/SpellVFX.tscn")

signal spell_cast_started(hero_data: HeroData) # Сигнал начала каста (для вспышки экрана)

var is_casting_spell: bool = false
var sparkle_timer: float = 0.0

signal hero_switched(hero_data: HeroData, slot_index: int)
signal hero_cooldown_updated(slot_index: int, time_left: float)
@export var party_heroes: Array[HeroData] = [] # [0] Маша, [1] Алиса, [2] Валя
@export var switch_cooldown_duration: float = 10.0
var active_slot: int = 0
# Хранит для каждого слота (0, 1, 2): { "hp": float, "souls": int, "cooldown": float }
var hero_states: Dictionary = {}
var switch_tween: Tween = null

signal hp_changed(current_hp: float, max_hp: float)
signal damage_received(amount: float, current_hp: float, max_hp: float)
signal souls_changed(current_souls: int, required_souls: int)
signal spell_card_casted(hero_data: HeroData, duration: float)

@export var current_hero: HeroData
@export var soul_magnet_radius: float = 1.5 # Базовый радиус притяжения Душ Духов
@export var can_manual_aim: bool = true # Задел под будущий бонус / талант

@onready var camera: Camera3D = $CameraRig/Camera3D
@onready var anim_sprite: AnimatedSprite3D = %AnimatedSprite3D
@onready var staff_light: OmniLight3D = %OmniLight3D
@onready var camera_rig: Node3D = %CameraRig
@onready var attack_timer: Timer = %AttackTimer
@onready var frost_trail: GPUParticles3D = %FrostTrail

var current_hp: float = 100.0
var current_souls: int = 0
var arena_radius: float = 13.5
const MAX_SOUL_LIGHT_ENERGY: float = 6.5
var light_tween: Tween = null
var flash_tween: Tween = null
var damage_flash_tween: Tween = null

func _ready() -> void:
	camera_rig.top_level = true
	camera_rig.global_position = global_position
	attack_timer.timeout.connect(_on_attack_timer_timeout)

	# Если массив party_heroes пуст, но задан current_hero — кладем его в 1-й слот
	if party_heroes.is_empty() and current_hero:
		party_heroes.append(current_hero)

	# Инициализируем индивидуальные HP и Души для каждой героини в отряде
	for i in range(party_heroes.size()):
		var h := party_heroes[i]
		if h:
			hero_states[i] = {
				"hp": h.max_hp,
				"souls": 0,
				"cooldown": 0.0
			}

	if party_heroes.size() > 0 and party_heroes[0]:
		switch_to_hero(0, true)

		
func apply_hero_shell(data: HeroData) -> void:
		current_hero = data
		current_hp = data.max_hp
		staff_light.light_color = data.theme_color
		attack_timer.wait_time = data.attack_cooldown
		if frost_trail.process_material is ParticleProcessMaterial:
			frost_trail.process_material.color = data.theme_color

		
		if data.sprite_frames:
			anim_sprite.sprite_frames = data.sprite_frames
			if anim_sprite.sprite_frames.has_animation("idle"):
				anim_sprite.play("idle")
				
		hp_changed.emit(current_hp, data.max_hp)
		souls_changed.emit(current_souls, data.souls_required)
		
		_update_soul_light()
		

	
func _unhandled_input(event: InputEvent) -> void:
	if is_casting_spell:
		return

	if event.is_action_pressed("spell_card") and current_hero:
		if current_souls >= current_hero.souls_required:
			activate_spell_card()
	elif event.is_action_pressed("select_hero_1"):
		switch_to_hero(0)
	elif event.is_action_pressed("select_hero_2"):
		switch_to_hero(1)
	elif event.is_action_pressed("select_hero_3"):
		switch_to_hero(2)
			
	
			
func _physics_process(delta: float) -> void:
	# Уменьшаем таймер отката у ушедших в запас героинь
	for slot in hero_states.keys():
		if hero_states[slot]["cooldown"] > 0.0:
			hero_states[slot]["cooldown"] = maxf(0.0, hero_states[slot]["cooldown"] - delta)
			hero_cooldown_updated.emit(slot, hero_states[slot]["cooldown"])

	if not current_hero:
		return

	# Во время каста спелл-карты игрок стоит на месте
	if is_casting_spell:
		velocity = Vector3.ZERO
		frost_trail.emitting = false
		_sync_sprite_shader() # <-- Первый вызов (во время каста)
		camera_rig.global_position = camera_rig.global_position.lerp(global_position, 8.0 * delta)
		return

	# Спавн искр при полной шкале душ
	if current_souls >= current_hero.souls_required:
		sparkle_timer -= delta
		if sparkle_timer <= 0.0:
			sparkle_timer = randf_range(0.12, 0.24)
			_spawn_sparkle_around_player()

	# Обычное движение
	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var target_vel := Vector3(input_dir.x, 0.0, input_dir.y) * current_hero.move_speed
	
	velocity = velocity.lerp(target_vel, current_hero.acceleration * delta)
	move_and_slide()
	frost_trail.emitting = velocity.length() > 0.5
	
	var flat_pos := Vector2(global_position.x, global_position.z)
	if flat_pos.length() > arena_radius:
		flat_pos = flat_pos.normalized() * arena_radius
		global_position.x = flat_pos.x
		global_position.z = flat_pos.y
		
	_update_animation(input_dir)
	_sync_sprite_shader() # <-- Второй вызов (при обычном движении)
	
	camera_rig.global_position = camera_rig.global_position.lerp(global_position, 8.0 * delta)

func _sync_sprite_shader() -> void:
	var mat := anim_sprite.material_override as ShaderMaterial
	if mat and anim_sprite.sprite_frames:
		var tex := anim_sprite.sprite_frames.get_frame_texture(anim_sprite.animation, anim_sprite.frame)
		mat.set_shader_parameter("sprite_texture", tex)
		mat.set_shader_parameter("flip_h", anim_sprite.flip_h)

	
func _update_animation(input_dir: Vector2) -> void:
	if input_dir.x != 0:
		anim_sprite.flip_h = input_dir.x < 0
		
	if not anim_sprite.sprite_frames:
		return
		
	var target_anim := "run" if input_dir.length() > 0.1 else "idle"
	if anim_sprite.sprite_frames.has_animation(target_anim) and anim_sprite.animation != target_anim:
		anim_sprite.play(target_anim)
		

func take_damage(raw_amount: float) -> void:
	# Единственная точка изменения HP: любой источник урона вызывает этот метод.
	if not current_hero or current_hp <= 0.0 or raw_amount <= 0.0:
		return

	var reduction := clampf(current_hero.damage_reduction, 0.0, 1.0)
	var actual_damage := raw_amount * (1.0 - reduction)
	if actual_damage <= 0.0:
		return

	current_hp = maxf(0.0, current_hp - actual_damage)
	hp_changed.emit(current_hp, current_hero.max_hp)
	damage_received.emit(actual_damage, current_hp, current_hero.max_hp)
	_flash_on_damage()


func _flash_on_damage() -> void:
	var mat := anim_sprite.material_override as ShaderMaterial
	if not mat:
		return

	if damage_flash_tween and damage_flash_tween.is_valid():
		damage_flash_tween.kill()

	mat.set_shader_parameter("damage_flash_amount", 0.85)
	damage_flash_tween = create_tween()
	damage_flash_tween.tween_method(_set_damage_flash_amount, 0.85, 0.0, 0.2)


func _set_damage_flash_amount(value: float) -> void:
	var mat := anim_sprite.material_override as ShaderMaterial
	if mat:
		mat.set_shader_parameter("damage_flash_amount", value)

func add_winter_soul(amount: int = 1) -> void:
	if not current_hero:
		return
	current_souls = min(current_hero.souls_required, current_souls + amount)
	souls_changed.emit(current_souls, current_hero.souls_required)
	_update_soul_light()
	# Яркая белая вспышка спрайта при поглощении Души Духа
	# В add_winter_soul(amount: int = 1):
	if flash_tween and flash_tween.is_valid():
		flash_tween.kill()
	var mat := anim_sprite.material_override as ShaderMaterial
	if mat:
		mat.set_shader_parameter("flash_amount", 1.0)
		flash_tween = create_tween()
		flash_tween.tween_method(func(val: float): mat.set_shader_parameter("flash_amount", val), 1.0, 0.0, 0.18)
		
	


	
func _spawn_sparkle_around_player() -> void:
	if not SPELL_VFX_SCENE:
		return
	var vfx := SPELL_VFX_SCENE.instantiate()
	get_parent().add_child(vfx)
	# Случайная позиция вокруг спрайта (по ширине, высоте и чуть спереди/сзади по Z)
	var offset := Vector3(
		randf_range(-0.55, 0.55),
		randf_range(-0.35, 0.65),
		randf_range(-0.25, 0.25)
	)
	vfx.global_position = global_position + offset
	vfx.play_effect("fx_sparkle", current_hero.theme_color.lightened(0.4))


func activate_spell_card() -> void:
	if is_casting_spell or not current_hero:
		return
	is_casting_spell = true
	
	# 1. Запускаем экранную вспышку
	spell_cast_started.emit(current_hero)
	
	# 2. Спавним главный магический эффект fx_spell поверх/вокруг игрока
	if SPELL_VFX_SCENE:
		var spell_vfx := SPELL_VFX_SCENE.instantiate()
		get_parent().add_child(spell_vfx)
		spell_vfx.global_position = global_position + Vector3(0.0, 0.2, 0.05)
		spell_vfx.play_effect("fx_spell", Color.WHITE)
	
	# 3. Проигрываем анимацию activate_spell у героини
	if anim_sprite.sprite_frames and anim_sprite.sprite_frames.has_animation("activate_spell"):
		anim_sprite.sprite_frames.set_animation_loop("activate_spell", false)
		anim_sprite.play("activate_spell")
		await anim_sprite.animation_finished
	else:
		await get_tree().create_timer(1.8).timeout
	
	# 4. Сбрасываем души, гасим свет и возвращаем управление
	current_souls = 0
	souls_changed.emit(current_souls, current_hero.souls_required)
	_update_soul_light()
	is_casting_spell = false
	
	# 5. Вызываем сам эффект спелл-карты героини (один раз!)
	var spell_duration := 3.0
	if current_hero.spell_card_scene:
		var spell_instance := current_hero.spell_card_scene.instantiate()
		get_parent().add_child(spell_instance)
		spell_instance.global_position = global_position
		if "duration" in spell_instance:
			spell_duration = spell_instance.duration
		if spell_instance.has_method("setup"):
			spell_instance.setup(current_hero.theme_color)

	spell_card_casted.emit(current_hero, spell_duration)


	

func _on_attack_timer_timeout() -> void:
	if not current_hero or is_casting_spell:
		return
		
	if not current_hero:
		return

	var shoot_dir := Vector3.ZERO

	# 1. Если открыт бонус ручного прицеливания и зажата ЛКМ — стреляем строго по курсору
	if can_manual_aim and Input.is_action_pressed("manual_fire"):
		shoot_dir = _get_mouse_aim_direction()
		anim_sprite.flip_h = shoot_dir.x < 0 # Поворачиваем спрайт Маши в сторону выстрела
	else:
		# 2. Иначе работает классическая автоатака по ближайшему врагу в attack_range
		var enemies := get_tree().get_nodes_in_group("enemies")
		if enemies.is_empty():
			return

		var nearest_enemy: Node3D = null
		var min_dist := current_hero.attack_range
		for e in enemies:
			var enemy_node := e as Node3D
			if is_instance_valid(enemy_node):
				var dist := global_position.distance_to(enemy_node.global_position)
				if dist <= min_dist:
					min_dist = dist
					nearest_enemy = enemy_node

		if not nearest_enemy:
			return

		shoot_dir = nearest_enemy.global_position - global_position
		shoot_dir.y = 0.0

	if shoot_dir.length() < 0.01:
		shoot_dir = Vector3.FORWARD

	var bolt := MAGIC_BOLT_SCENE.instantiate()
	get_parent().add_child(bolt)
	bolt.setup(global_position, shoot_dir, 15.0, 15.0)



func _get_mouse_aim_direction() -> Vector3:
	if not camera:
		return Vector3.FORWARD

	var mouse_pos := get_viewport().get_mouse_position()
	var ray_origin := camera.project_ray_origin(mouse_pos)
	var ray_dir := camera.project_ray_normal(mouse_pos)

	# Горизонтальная плоскость на уровне высоты игрока
	var ground_plane := Plane(Vector3.UP, global_position.y)
	var hit_point = ground_plane.intersects_ray(ray_origin, ray_dir)

	if hit_point != null:
		var aim_dir: Vector3 = hit_point - global_position
		aim_dir.y = 0.0
		if aim_dir.length() > 0.05:
			return aim_dir.normalized()

	return Vector3.FORWARD


# ДУШИ ДУХОВ

func increase_magnet_radius(bonus_amount: float) -> void:
	soul_magnet_radius += bonus_amount

# Бонус «Тотальный сбор»: притягивает ВСЕ души на арене независимо от расстояния
func magnetize_all_souls() -> void:
	get_tree().call_group("souls", "force_magnetize")

func _update_soul_light() -> void:
	if not staff_light or not current_hero:
		return
	var ratio := clampf(float(current_souls) / float(max(1, current_hero.souls_required)), 0.0, 1.0)
	var target_energy := lerpf(0.0, MAX_SOUL_LIGHT_ENERGY, ratio)
	
	if light_tween and light_tween.is_valid():
		light_tween.kill()
	light_tween = create_tween()
	light_tween.tween_property(staff_light, "light_energy", target_energy, 0.25)
	
	
func switch_to_hero(slot_index: int, is_initial: bool = false) -> void:
	if slot_index < 0 or slot_index >= party_heroes.size():
		return
	var target_hero := party_heroes[slot_index]
	if not target_hero:
		return

	if not is_initial:
		# Нельзя переключиться на ту же героиню или если у неё ещё идёт 10-сек откат
		if slot_index == active_slot:
			return
		if hero_states.has(slot_index) and hero_states[slot_index]["cooldown"] > 0.0:
			return
		# Нельзя переключаться на героиню с 0 HP
		if hero_states.has(slot_index) and hero_states[slot_index]["hp"] <= 0.0:
			return

		# Сохраняем текущие HP и Души уходящей героини и вешаем на неё 10-сек таймер
		if hero_states.has(active_slot):
			hero_states[active_slot]["hp"] = current_hp
			hero_states[active_slot]["souls"] = current_souls
			hero_states[active_slot]["cooldown"] = switch_cooldown_duration
			hero_cooldown_updated.emit(active_slot, switch_cooldown_duration)

	active_slot = slot_index
	current_hero = target_hero

	# Восстанавливаем сохранённые статы выбранной героини
	var state: Dictionary = hero_states.get(slot_index, { "hp": target_hero.max_hp, "souls": 0 })
	current_hp = state["hp"]
	current_souls = state["souls"]

	# Применяем визуал и характеристики (НЕ сбрасывая current_hp в max_hp!)
	staff_light.light_color = target_hero.theme_color
	attack_timer.wait_time = target_hero.attack_cooldown
	if frost_trail.process_material is ParticleProcessMaterial:
		frost_trail.process_material.color = target_hero.theme_color

	if target_hero.sprite_frames:
		anim_sprite.sprite_frames = target_hero.sprite_frames
		if anim_sprite.sprite_frames.has_animation("idle"):
			anim_sprite.play("idle")

	hp_changed.emit(current_hp, target_hero.max_hp)
	souls_changed.emit(current_souls, target_hero.souls_required)
	_update_soul_light()
	hero_switched.emit(target_hero, slot_index)

	if not is_initial:
		_play_materialize_effect()

func _play_materialize_effect() -> void:
	var mat := anim_sprite.material_override as ShaderMaterial
	if not mat:
		return
	if switch_tween and switch_tween.is_valid():
		switch_tween.kill()

	# Быстрое проявление сверху вниз (0 -> 1) + белая вспышка, уходящая в ноль
	mat.set_shader_parameter("materialize_progress", 0.0)
	mat.set_shader_parameter("flash_amount", 1.0)
	switch_tween = create_tween().set_parallel(true)
	switch_tween.tween_method(func(v: float): mat.set_shader_parameter("materialize_progress", v), 0.0, 1.0, 0.22).set_ease(Tween.EASE_OUT)
	switch_tween.tween_method(func(v: float): mat.set_shader_parameter("flash_amount", v), 1.0, 0.0, 0.28).set_ease(Tween.EASE_OUT)
