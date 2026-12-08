extends CanvasLayer

@onready var ready_border: TextureRect = $ReadyBorder
@onready var flash_overlay: ColorRect = $FlashOverlay

var border_tween: Tween = null
var is_ready_active: bool = false

func _ready() -> void:
	ready_border.modulate.a = 0.0
	flash_overlay.modulate.a = 0.0
	
	var player := get_tree().get_first_node_in_group("player")
	if player:
		player.souls_changed.connect(_on_souls_changed)
		player.spell_cast_started.connect(_on_spell_cast_started)

func _on_souls_changed(current_souls: int, required_souls: int) -> void:
	var player := get_tree().get_first_node_in_group("player")
	var theme_col: Color = player.current_hero.theme_color if (player and player.current_hero) else Color.WHITE
	
	if current_souls >= required_souls and not is_ready_active:
		_start_border_pulse(theme_col)
	elif current_souls < required_souls and is_ready_active:
		_stop_border_pulse()

func _start_border_pulse(color: Color) -> void:
	is_ready_active = true
	ready_border.modulate = Color(color.r, color.g, color.b, 0.0)
	if border_tween and border_tween.is_valid():
		border_tween.kill()
	border_tween = create_tween().set_loops()
	border_tween.tween_property(ready_border, "modulate:a", 0.55, 0.7).set_trans(Tween.TRANS_SINE)
	border_tween.tween_property(ready_border, "modulate:a", 0.15, 0.7).set_trans(Tween.TRANS_SINE)

func _stop_border_pulse() -> void:
	is_ready_active = false
	if border_tween and border_tween.is_valid():
		border_tween.kill()
	var t := create_tween()
	t.tween_property(ready_border, "modulate:a", 0.0, 0.2)

func _on_spell_cast_started(_hero_data: HeroData) -> void:
	_stop_border_pulse()
	# Эффект ослепляющей вспышки (Add) с плавным затуханием
	flash_overlay.modulate = Color(1.0, 1.0, 1.0, 0.95)
	var flash_tween := create_tween()
	flash_tween.tween_property(flash_overlay, "modulate:a", 0.0, 1.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
