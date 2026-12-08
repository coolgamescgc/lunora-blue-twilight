extends Label3D

func setup(amount: float, start_pos: Vector3, is_crit: bool = false) -> void:
	text = str(roundi(amount))
	# Небольшой случайный разброс по X и Z, чтобы цифры при частых ударах не слипались в одну
	var offset := Vector3(randf_range(-0.35, 0.35), 1.1, randf_range(-0.2, 0.2))
	global_position = start_pos + offset
	
	if is_crit:
		modulate = Color("#ffea00") # Ярко-жёлтый для критов
		scale = Vector3.ONE * 1.4
	else:
		modulate = Color("#ffffff") # Белый для обычного урона
		
	# Анимация подлёта вверх и плавного растворения
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "global_position:y", global_position.y + 1.1, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, 0.55).set_delay(0.15)
	tween.tween_property(self, "outline_modulate:a", 0.0, 0.55).set_delay(0.15)
	
	# Удаляем узел после завершения анимации
	tween.chain().tween_callback(queue_free)
