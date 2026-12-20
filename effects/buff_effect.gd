class_name BuffEffect
extends Effect

var duration: int = 0  # Nombre de tours restants
var active_this_turn: bool = false  # Le buff sera actif au prochain tour
var is_multiplier: bool = false
var amount_effect: float = 0.0
var turns_until_active: int = 1

enum TYPE_EFFECT{
	HEALTH,
	DAMAGE,
	BLOCK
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
			var has_active_buff = false
			for buff in target.active_buffs:
				if buff is BuffEffect and not buff.is_finished():
					has_active_buff = true
					break
			
			if not has_active_buff:
				var new_buff = BuffEffect.new()
				new_buff.duration = duration
				new_buff.is_multiplier = is_multiplier
				new_buff.base_amount = base_amount
				new_buff.amount = base_amount
				new_buff.amount_effect = amount_effect
				new_buff.turns_until_active = turns_until_active
				new_buff.source = source
				
				target.add_buff(new_buff)
				effect_value += amount
			
			SFXPlayer.play(sound)
	
		if delay > 0 and targets.size() > 0:
			await targets[0].get_tree().create_timer(delay).timeout
			


func on_turn_start() -> void:
	if turns_until_active > 0:
		turns_until_active -= 1
	
	if turns_until_active > 0: return
		
	active_this_turn = true
	if is_multiplier:
		amount *= amount_effect
	else:
		amount += amount_effect
		
	duration -= 1
	

func is_finished() -> bool:
	return duration <= 0 
