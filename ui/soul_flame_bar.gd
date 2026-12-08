class_name SoulFlameBar
extends Control

const SOUL_FLAME_SHADER := preload("res://ui/soul_flame_bar.gdshader")

var display_ratio: float = 0.0
var is_active_spell: bool = false
var is_ready: bool = false

var fill_tween: Tween
var active_tween: Tween
var shader_mat: ShaderMaterial
var flame_rect: ColorRect
var info_label: Label


func _ready() -> void:
	flame_rect = ColorRect.new()
	flame_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flame_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shader_mat = ShaderMaterial.new()
	shader_mat.shader = SOUL_FLAME_SHADER
	flame_rect.material = shader_mat
	add_child(flame_rect)

	var soul_font := SystemFont.new()
	soul_font.font_names = PackedStringArray(["Times New Roman", "Liberation Serif", "serif"])
	soul_font.font_italic = true

	info_label = Label.new()
	info_label.add_theme_font_override("font", soul_font)
	info_label.add_theme_font_size_override("font_size", 11)
	info_label.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0, 0.88))
	info_label.add_theme_color_override("font_shadow_color", Color(0.02, 0.04, 0.12, 0.75))
	info_label.add_theme_constant_override("shadow_offset_x", 1)
	info_label.add_theme_constant_override("shadow_offset_y", 1)
	info_label.position = Vector2(2.0, -3.0)
	info_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(info_label)

	_update_shader()

var color_tween: Tween
var current_theme_color: Color = Color(0.48, 0.30, 1.0, 1.0)

func set_theme_color(target_color: Color, animate: bool = true) -> void:
	if not shader_mat:
		return
	if not animate:
		current_theme_color = target_color
		shader_mat.set_shader_parameter("base_color", target_color)
		return
	if color_tween and color_tween.is_valid():
		color_tween.kill()
	var start_col := current_theme_color
	current_theme_color = target_color
	color_tween = create_tween()
	color_tween.tween_method(func(c: Color): shader_mat.set_shader_parameter("base_color", c), start_col, target_color, 0.35).set_trans(Tween.TRANS_SINE)




func set_souls(current_souls: int, required_souls: int) -> void:
	# Пока спелл-карта активно работает и шкала тает, игнорируем сброс в 0
	if is_active_spell:
		return

	var target_ratio := 0.0 if required_souls <= 0 else clampf(float(current_souls) / float(required_souls), 0.0, 1.0)
	is_ready = current_souls >= required_souls and required_souls > 0

	if info_label:
		info_label.text = "SPELL READY [SPACE]" if is_ready else "%d / %d" % [current_souls, required_souls]

	if fill_tween and fill_tween.is_valid():
		fill_tween.kill()
	fill_tween = create_tween()
	fill_tween.tween_method(_set_display_ratio, display_ratio, target_ratio, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_update_shader()


func start_active_countdown(duration: float, spell_name: String = "") -> void:
	is_active_spell = true
	is_ready = false
	if fill_tween and fill_tween.is_valid():
		fill_tween.kill()
	if active_tween and active_tween.is_valid():
		active_tween.kill()

	display_ratio = 1.0
	_update_shader()
	if info_label:
		info_label.text = spell_name.to_upper() if spell_name != "" else "SPELL ACTIVE"

	active_tween = create_tween()
	active_tween.tween_method(_set_display_ratio, 1.0, 0.0, duration).set_trans(Tween.TRANS_LINEAR)
	active_tween.tween_callback(func() -> void:
		is_active_spell = false
		if info_label:
			info_label.text = "0 / 30"
	)


func _set_display_ratio(value: float) -> void:
	display_ratio = value
	_update_shader()


func _update_shader() -> void:
	if shader_mat:
		shader_mat.set_shader_parameter("ratio", display_ratio)
		shader_mat.set_shader_parameter("is_ready", is_ready)
