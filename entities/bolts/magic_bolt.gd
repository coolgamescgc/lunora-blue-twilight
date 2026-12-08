extends Area3D

var direction: Vector3 = Vector3.FORWARD
var speed: float = 15.0
var damage: float = 15.0
var lifetime: float = 2.0

func _ready() -> void:
	area_entered.connect(_on_area_entered)

func setup(start_pos: Vector3, dir: Vector3, dmg: float = 15.0, spd: float = 15.0) -> void:
	global_position = start_pos + Vector3(0.0, 0.5, 0.0) # Высота посоха Маши
	direction = dir.normalized()
	damage = dmg
	speed = spd

func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()

func _on_area_entered(area: Area3D) -> void:
	if area.is_in_group("enemies") and area.has_method("take_damage"):
		area.take_damage(damage)
		set_deferred("monitoring", false)
		%MeshInstance3D.visible = false
		%OmniLight3D.visible = false # <-- Сразу выключаем свет
		%GPUParticles3D.emitting = false
		await get_tree().create_timer(0.25).timeout
		queue_free()
