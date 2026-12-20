class_name BlockEffect
extends Effect

func _init():
	base_amount = 0 
	amount = base_amount
	
	
func execute(targets: Array[Node], delay: float = 0.0) -> void:
	effect_value = 0
	for target in targets:
		if not target:
			continue
		if target is Enemy or target is Player:
			target.stats.block += amount
			effect_value += amount 
			SFXPlayer.play(sound)
		
		if delay > 0 and targets.size() > 0:
			await targets[0].get_tree().create_timer(delay).timeout
