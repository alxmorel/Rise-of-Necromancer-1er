extends Label

const FLOAT_SPEED := 50.0
const FADE_DURATION := 0.5
const BASE_SCALE := Vector2(1.0, 1.0)
const MAX_SCALE := Vector2(2.0, 2.0)

func _ready() -> void:
	# Configuration initiale du label
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	
func show_value(value: int, color: Color = Color.RED, multiplier: float = 1.0) -> void:
	text = str(value)
	modulate = color
	
	# Calculer l'échelle en fonction du multiplicateur (limité à MAX_SCALE)
	var target_scale = BASE_SCALE * min(multiplier, 2.0)
	
	var tween = create_tween()
	tween.set_parallel(true)
	
	# Animation de flottement vers le haut
	tween.tween_property(self, "position:y", position.y - FLOAT_SPEED, FADE_DURATION)
	
	# Animation d'échelle
	scale = BASE_SCALE
	tween.tween_property(self, "scale", target_scale, FADE_DURATION * 0.3)
	tween.chain().tween_property(self, "scale", BASE_SCALE, FADE_DURATION * 0.7)
	
	# Animation de fondu
	tween.tween_property(self, "modulate:a", 0.0, FADE_DURATION)
	
	# Suppression après l'animation
	tween.chain().tween_callback(queue_free)
