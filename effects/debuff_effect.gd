class_name DebuffEffect
extends Effect

var duration: int = 0  # Nombre de tours restants
var active_this_turn: bool = false
var is_multiplier: bool = false
var amount_effect: float = 0.0
var turns_until_active: int = 1
var buff_name: String = "Débuff"

enum TYPE_EFFECT {
	VULNERABLE,
	WEAK,
	POISON
}

func _init():
	base_amount = 0
	amount = base_amount
	
func execute(targets: Array[Node], delay: float = 0.0) -> void:
	effect_value = 0
	for target in targets:
		if not target:
			continue
			
		if target is Player or target is Enemy:
			var has_active_debuff = false
			for debuff in target.active_debuffs:
				if debuff is DebuffEffect and not debuff.is_finished():
					has_active_debuff = true
					break
			
			if not has_active_debuff:
				var new_debuff = DebuffEffect.new()
				new_debuff.duration = duration
				new_debuff.base_amount = base_amount
				new_debuff.amount = base_amount
				new_debuff.amount_effect = amount_effect
				new_debuff.buff_name = buff_name
				new_debuff.turns_until_active = turns_until_active
				new_debuff.source = source
				
				if target.has_method("add_buff"):
					target.add_buff(new_debuff)
					effect_value += amount
			
			if target.has_node("HitMarkerContainer"):
				var hit_marker = preload("res://effects/hit_marker.tscn").instantiate()
				target.get_node("HitMarkerContainer").add_child(hit_marker)
				hit_marker.show_value(int(amount * 100), Color(0.8, 0.2, 0.2))
			
			SFXPlayer.play(sound)
	
	if delay > 0 and targets.size() > 0:
		await targets[0].get_tree().create_timer(delay).timeout

func on_turn_start() -> void:
	if turns_until_active > 0:
		turns_until_active -= 1
		
	if turns_until_active > 0: return
		
	active_this_turn = true
	amount = amount_effect
		
	duration -= 1

func is_finished() -> bool:
	return duration <= 0
