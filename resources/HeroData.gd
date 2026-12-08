class_name HeroData
extends Resource

@export_group("Основное")
@export var hero_name: String = "Маша"
@export var sprite_frames: SpriteFrames # Сюда перетащите анимации из вашего ассета
@export var theme_color: Color = Color("#7c4dff")

@export_group("Характеристики")
@export var max_hp: float = 150.0
@export var move_speed: float = 5.5
@export var acceleration: float = 18.0 # Для Вали поставим 6.0 (скольжение по льду)
@export var damage_reduction: float = 0.0 # Для Маши поставим 0.4 (Вес Апатии)

@export_group("Автоатака и Спелл-карта")
@export var attack_damage: float = 15.0     # Базовый урон автоатаки
@export var projectile_speed: float = 15.0  # Скорость полёта снаряда
@export var attack_cooldown: float = 0.6
@export var attack_range: float = 7.5       # Радиус обнаружения и атаки врагов в метрах
@export var spell_card_name: String = "Сон Серебряной Ивы"
@export var spell_card_scene: PackedScene   # Сцена уникальной спелл-карты героини
@export var souls_required: int = 30
