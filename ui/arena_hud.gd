class_name ArenaHUD
extends CanvasLayer

const char_color = preload("uid://bhrlrof4ra04a")

@onready var health_bar: SegmentedHealthBar = %HealthBar
@onready var score_label: Label = %ScoreLabel
@onready var hero_panel: ColorRect = %HeroPanel
@onready var hero_name_label: Label = %HeroNameLabel
@onready var soul_bar: SoulFlameBar = %SoulBar


var score_tween: Tween
var hero_tween: Tween
var current_hero_name: String = ""
var current_hero_color: Color = char_color.theme_color
var score_font: SystemFont


func _ready() -> void:
	score_font = SystemFont.new()
	score_font.font_names = PackedStringArray(["Times New Roman", "Liberation Serif", "serif"])
	score_font.font_italic = true
	score_label.add_theme_font_override("font", score_font)
	score_label.pivot_offset = score_label.size * 0.5

	var player := get_tree().get_first_node_in_group("player")
	if player:
		player.hp_changed.connect(update_health)
		player.souls_changed.connect(update_souls)
		player.spell_card_casted.connect(_on_player_spell_card_casted)
		player.hero_switched.connect(_on_hero_switched)

		if player.current_hero:
			set_active_hero(player.current_hero.hero_name, player.current_hero.theme_color, false)
			update_health(player.current_hp, player.current_hero.max_hp)
			update_souls(player.current_souls, player.current_hero.souls_required)

func _on_hero_switched(hero_data: HeroData, _slot_index: int) -> void:
	set_active_hero(hero_data.hero_name, hero_data.theme_color, true)

func set_active_hero(hero_name: String, hero_color: Color, animate: bool = true) -> void:
	if hero_name == current_hero_name and hero_color == current_hero_color:
		return
	current_hero_name = hero_name
	current_hero_color = hero_color

	if soul_bar:
		soul_bar.set_theme_color(hero_color, animate)

	var material := hero_panel.material as ShaderMaterial
	if not material:
		return

	if hero_tween and hero_tween.is_valid():
		hero_tween.kill()

	var base_label_x := 8.0 # Исходный offset_left у HeroNameLabel

	if not animate:
		hero_name_label.text = hero_name.to_upper()
		hero_name_label.position.x = base_label_x
		hero_name_label.modulate = Color(1, 1, 1, 1)
		material.set_shader_parameter("hero_color", hero_color)
		return

	var old_panel_color: Color = material.get_shader_parameter("hero_color")
	hero_tween = create_tween()

	# 1. Прошлое имя плавно уходит влево и растворяется + панель плавно меняет цвет
	hero_tween.set_parallel(true)
	hero_tween.tween_property(hero_name_label, "position:x", base_label_x - 36.0, 0.14).set_ease(Tween.EASE_IN)
	hero_tween.tween_property(hero_name_label, "modulate:a", 0.0, 0.14)
	hero_tween.tween_method(func(c: Color): material.set_shader_parameter("hero_color", c), old_panel_color, hero_color, 0.28)

	# 2. Подменяем текст и возвращаем позицию с яркой белой вспышкой (HDR пересвет для Glow)
	hero_tween.chain().tween_callback(func() -> void:
		hero_name_label.text = hero_name.to_upper()
		hero_name_label.position.x = base_label_x + 12.0
		hero_name_label.modulate = Color(2.4, 2.4, 2.4, 1.0) # Яркая вспышка нового имени
	)

	# 3. Новое имя встаёт на место и вспышка плавно затухает в обычный цвет текста
	hero_tween.chain().set_parallel(true)
	hero_tween.tween_property(hero_name_label, "position:x", base_label_x, 0.20).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	hero_tween.tween_property(hero_name_label, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.28).set_ease(Tween.EASE_OUT)



func _on_player_spell_card_casted(hero_data: HeroData, duration: float) -> void:
	start_spell_timer(duration, hero_data.spell_card_name)



func update_health(current_hp: float, max_hp: float) -> void:
	health_bar.set_health(current_hp, max_hp)


func update_score(score: int, animate: bool = true) -> void:
	score_label.text = str(score)
	score_label.pivot_offset = score_label.size * 0.5	
	if not animate:
		score_label.scale = Vector2.ONE
		score_label.modulate = Color("#c9c7e8")
		return
	if score_tween and score_tween.is_valid():
		score_tween.kill()
	score_label.scale = Vector2(1.0, 1.0)
	score_label.modulate = Color("#eeeaff")
	score_tween = create_tween()
	score_tween.set_parallel(true)
	score_tween.tween_property(score_label, "scale", Vector2(1.13, 1.13), 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	score_tween.tween_property(score_label, "modulate", Color("#ffffff"), 0.09)
	score_tween.chain().tween_property(score_label, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	score_tween.parallel().tween_property(score_label, "modulate", Color("#c9c7e8"), 0.16)


func update_souls(current_souls: int, required_souls: int) -> void:
	if soul_bar:
		soul_bar.set_souls(current_souls, required_souls)

func start_spell_timer(duration: float, spell_name: String = "") -> void:
	if soul_bar:
		soul_bar.start_active_countdown(duration, spell_name)
