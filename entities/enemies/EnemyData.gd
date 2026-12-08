class_name EnemyData
extends Resource

enum ScoreTier {
	NORMAL,
	MEDIUM,
	MINI_BOSS,
	BOSS
}

enum MovementType {
	CHASE,      # Просто идёт навстречу к игроку
	ZIGZAG,     # Идёт к игроку, виляя по синусоиде (для быстрых духов)
	STATIONARY  # Стоит на месте (для тотемов/магов Культа)
}

@export_group("Визуал и Спавн")
@export var enemy_name: String = "Адепт Культа"
@export var sprite_frames: SpriteFrames
@export var pixel_size: float = 0.05
@export var tint_color: Color = Color.WHITE
@export_range(1, 100) var spawn_weight: int = 50 # Шанс спавна (чем больше число, тем чаще появляется)

@export_group("Боевые характеристики")
@export var max_hp: float = 30.0
@export var move_speed: float = 3.2
@export var damage: float = 10.0
@export var attack_cooldown: float = 1.0 # Скорость атаки (как часто бьёт при касании или стреляет)
@export var souls_drop: int = 1 # Сколько Квинтессенций Души Зимнего Духа даёт при смерти
@export var score_tier: ScoreTier = ScoreTier.NORMAL # Категория очков за победу над врагом

@export_group("Поведение")
@export var movement_type: MovementType = MovementType.CHASE


func get_score_reward() -> int:
	match score_tier:
		ScoreTier.NORMAL:
			return 5
		ScoreTier.MEDIUM:
			return 15
		ScoreTier.MINI_BOSS:
			return 50
		ScoreTier.BOSS:
			return 100
	return 5
