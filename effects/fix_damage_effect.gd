class_name FixedDamageEffect
extends DamageEffect

func execute(targets: Array[Node], delay: float = 0.0) -> void:
	effect_value = 0
	
	for target in targets:
		if not target:
			continue
		if target is Enemy or target is Player:
			var final_damage = amount  # Pas de multiplicateur
			target.take_damage(final_damage, ignore_block)
			effect_value += final_damage
			
			if target.has_node("HitMarkerContainer"):
				var hit_marker = preload("res://effects/hit_marker.tscn").instantiate()
				target.get_node("HitMarkerContainer").add_child(hit_marker)
				hit_marker.show_value(final_damage, Color.RED)
			
			SFXPlayer.play(sound)
			
		if delay > 0 and targets.size() > 0:
			await targets[0].get_tree().create_timer(delay).timeout
