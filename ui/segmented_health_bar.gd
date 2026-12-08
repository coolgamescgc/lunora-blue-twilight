class_name SegmentedHealthBar
extends Control

const FLAME_SHADER := preload("res://ui/blue_flame_bar.gdshader")

var display_ratio: float = 1.0
var trail_ratio: float = 1.0
var current_hp_val: float = 150.0
var max_hp_val: float = 150.0

var health_tween: Tween
var trail_tween: Tween
var shader_mat: ShaderMaterial
var flame_rect: ColorRect
var hp_label: Label


func _ready() -> void:
	# Отдельный слой только для шейдера пламени (чтобы не ломать шрифт)
	flame_rect = ColorRect.new()
	flame_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flame_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shader_mat = ShaderMaterial.new()
	shader_mat.shader = FLAME_SHADER
	flame_rect.material = shader_mat
	add_child(flame_rect)

	# Отдельный чистый Label для цифр HP без воздействия шейдера
	var hp_font := SystemFont.new()
	hp_font.font_names = PackedStringArray(["Times New Roman", "Liberation Serif", "serif"])
	hp_font.font_italic = true

	hp_label = Label.new()
	hp_label.add_theme_font_override("font", hp_font)
	hp_label.add_theme_font_size_override("font_size", 14)
	hp_label.add_theme_color_override("font_color", Color(0.88, 0.95, 1.0, 0.92))
	hp_label.add_theme_color_override("font_shadow_color", Color(0.02, 0.04, 0.12, 0.75))
	hp_label.add_theme_constant_override("shadow_offset_x", 1)
	hp_label.add_theme_constant_override("shadow_offset_y", 1)
	hp_label.position = Vector2(2.0, -4.0)
	hp_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hp_label)

	_update_label()
	_update_shader()


func set_health(current_hp: float, max_hp: float) -> void:
	current_hp_val = current_hp
	max_hp_val = max_hp
	_update_label()

	var target_ratio := 0.0 if max_hp <= 0.0 else clampf(current_hp / max_hp, 0.0, 1.0)

	if health_tween and health_tween.is_valid():
		health_tween.kill()
	health_tween = create_tween()
	health_tween.tween_method(_set_display_ratio, display_ratio, target_ratio, 0.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	if trail_tween and trail_tween.is_valid():
		trail_tween.kill()
	if target_ratio < trail_ratio:
		trail_tween = create_tween()
		trail_tween.tween_interval(0.25)
		trail_tween.tween_method(_set_trail_ratio, trail_ratio, target_ratio, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		trail_ratio = target_ratio
		_update_shader()


func _set_display_ratio(value: float) -> void:
	display_ratio = value
	_update_shader()


func _set_trail_ratio(value: float) -> void:
	trail_ratio = value
	_update_shader()


func _update_label() -> void:
	if hp_label:
		hp_label.text = "%d / %d" % [ceili(current_hp_val), ceili(max_hp_val)]


func _update_shader() -> void:
	if shader_mat:
		shader_mat.set_shader_parameter("ratio", display_ratio)
		shader_mat.set_shader_parameter("trail_ratio", trail_ratio)
