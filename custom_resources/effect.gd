class_name Effect
extends Resource

@export var base_amount := 0
var amount := 0
var effect_value := 0
var sound: AudioStream
var source: Node 
var ignore_block: bool = false

func execute(_targets: Array[Node], delay: float = 0.0) -> void:
	pass
	
func _init():
	amount = base_amount

func scale_with_level(level: int) -> void:
	# Formule basique : +20% par niveau
	amount = int(base_amount * (1 + (0.2 * (level - 1))))

func get_effect_value() -> int:
	return effect_value

func set_source(node: Node) -> void:
	source = node
