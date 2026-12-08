extends Node3D

@onready var player: Player = %Player
@onready var enemy_spawner: EnemySpawner = %EnemySpawner
@onready var hud: ArenaHUD = %ArenaHUD

var score: int = 0


func _ready() -> void:
	player.hp_changed.connect(_on_player_hp_changed)
	enemy_spawner.enemy_spawned.connect(_on_enemy_spawned)
	# Player emits its initial HP before ArenaWorld._ready() runs, so initialize HUD here.
	if player.current_hero:
		hud.update_health(player.current_hp, player.current_hero.max_hp)
	hud.update_score(score, false)
	if player.current_hero:
		hud.set_active_hero(player.current_hero.hero_name, player.current_hero.theme_color, false)


func _on_enemy_spawned(enemy: Enemy) -> void:
	# ArenaWorld connects the enemy's signals and decides how to handle them.
	enemy.contact_damage_requested.connect(_on_enemy_contact_damage_requested)
	enemy.defeated.connect(_on_enemy_defeated)


func _on_enemy_contact_damage_requested(target: Node3D, amount: float) -> void:
	if target != player:
		return
	player.take_damage(amount)


func _on_enemy_defeated(score_reward: int) -> void:
	score += score_reward
	hud.update_score(score)


func _on_player_hp_changed(current_hp: float, max_hp: float) -> void:
	hud.update_health(current_hp, max_hp)
