class_name DamageEffect
extends Effect

func _init():
	pass
	
func execute(targets: Array[Node], delay: float = 0.0) -> void:
	effect_value = 0
	
	for target in targets:
		if not target:
			continue
		if target is Enemy or target is Player:
			# Récupérer la source et affecter son multiplicateur
			var damage_multiplier = 1.0
			
			# Appliquer le multiplicateur de dégâts de la source
			if source and source.has_method("get_damage_multiplier"):
				damage_multiplier *= source.get_damage_multiplier()
			
			# Ensuite appliquer la vulnérabilité
			if target.has_method("get_vulnerability_multiplier"):
				damage_multiplier *= target.get_vulnerability_multiplier()
			
			var final_damage = int(amount * damage_multiplier)
			
			target.take_damage(final_damage, ignore_block)
				
			effect_value += final_damage
			
			if target.has_node("HitMarkerContainer"):
				var hit_marker = preload("res://effects/hit_marker.tscn").instantiate()
				target.get_node("HitMarkerContainer").add_child(hit_marker)
				hit_marker.show_value(final_damage, Color.RED, damage_multiplier)
			
			SFXPlayer.play(sound)
			
		if delay > 0 and targets.size() > 0:
			await targets[0].get_tree().create_timer(delay).timeout
