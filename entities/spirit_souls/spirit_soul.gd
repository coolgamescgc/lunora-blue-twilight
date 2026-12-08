extends Area3D

@export var soul_value: int = 1
@export var fly_speed: float = 12.0

@export_group("Pulse Settings")
@export var pulse_speed: float = 4.0
@export var base_light_energy: float = 1.2
@export var light_pulse_amplitude: float = 0.6
@export var glow_color: Color = Color(0.55, 0.92, 1.0) # Цвет свечения

@onready var mesh: MeshInstance3D = $MeshInstance3D
@onready var light: OmniLight3D = $OmniLight3D

var player: Node3D = null
var anchor_pos: Vector3 = Vector3.ZERO
var is_magnetized: bool = false
var current_speed: float = 0.0
var time_offset: float = 0.0
var drift_dir: Vector2 = Vector2.ZERO
var mesh_mat: StandardMaterial3D

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	body_entered.connect(_on_body_entered)
	time_offset = randf() * TAU
	drift_dir = Vector2.from_angle(randf() * TAU)
	anchor_pos = global_position + Vector3(0.0, 0.45, 0.0)
	
	# Делаем материал уникальным для каждой души, чтобы они пульсировали вразнобой
	if mesh.mesh and mesh.mesh.surface_get_material(0):
		mesh_mat = mesh.mesh.surface_get_material(0).duplicate()
		mesh.set_surface_override_material(0, mesh_mat)
		
	if light:
		light.light_color = glow_color

func setup(spawn_pos: Vector3) -> void:
	anchor_pos = spawn_pos + Vector3(0.0, 0.45, 0.0)
	global_position = anchor_pos

func force_magnetize() -> void:
	is_magnetized = true

func _physics_process(delta: float) -> void:
	if not is_instance_valid(player):
		return
		
	var t := Time.get_ticks_msec() * 0.001 + time_offset
	
	# --- ПУЛЬСАЦИЯ СВЕТА И РАЗМЕРА ---
	# Плавно меняется от 0.0 до 1.0
	var pulse := (sin(t * pulse_speed) + 1.0) * 0.5
	
	# 1. Пульсация реального источника света (освещает снег и лёд вокруг)
	if light:
		light.light_energy = base_light_energy + (pulse - 0.5) * 2.0 * light_pulse_amplitude
	
	# 2. Пульсация размера самой сферы
	var scale_factor := lerpf(0.88, 1.15, pulse)
	mesh.scale = Vector3.ONE * scale_factor
	
	# 3. Пульсация яркости (HDR-множитель > 1.0 заставляет работать Glow в WorldEnvironment)
	if mesh_mat:
		var hdr_boost := lerpf(1.2, 2.4, pulse)
		mesh_mat.albedo_color = Color(
			glow_color.r * hdr_boost,
			glow_color.g * hdr_boost,
			glow_color.b * hdr_boost,
			1.0
		)
	# ---------------------------------
	
	var magnet_range: float = player.soul_magnet_radius if "soul_magnet_radius" in player else 3.5
	var dist := global_position.distance_to(player.global_position + Vector3(0.0, 0.5, 0.0))
	
	if dist <= magnet_range:
		is_magnetized = true
		
	if is_magnetized:
		current_speed = move_toward(current_speed, fly_speed, 28.0 * delta)
		var target := player.global_position + Vector3(0.0, 0.5, 0.0)
		var dir := (target - global_position).normalized()
		global_position += dir * current_speed * delta
	else:
		anchor_pos.x += drift_dir.x * 0.25 * delta
		anchor_pos.z += drift_dir.y * 0.25 * delta
		drift_dir = drift_dir.rotated(sin(t * 1.3) * 1.5 * delta)
		
		var hover_x := sin(t * 2.3) * 0.18
		var hover_y := sin(t * 3.1) * 0.12
		var hover_z := cos(t * 1.9) * 0.18
		global_position = anchor_pos + Vector3(hover_x, hover_y, hover_z)

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player") and body.has_method("add_winter_soul"):
		body.add_winter_soul(soul_value)
		queue_free()
