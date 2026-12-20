class_name HealEffect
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
			target.stats.health += amount
			effect_value += amount 
			
			if target.has_node("HitMarkerContainer"):
				var hit_marker = preload("res://effects/hit_marker.tscn").instantiate()
				target.get_node("HitMarkerContainer").add_child(hit_marker)
				hit_marker.show_value(amount, Color.GREEN)
			
			SFXPlayer.play(sound)
			
		if delay > 0 and targets.size() > 0:
			await targets[0].get_tree().create_timer(delay).timeout
