extends Card

var damage_effect: DamageEffect
var vulnerable_effect: DebuffEffect

func _init():
	damage_effect = DamageEffect.new()
	damage_effect.base_amount = 4
	
	vulnerable_effect = DebuffEffect.new()
	vulnerable_effect.duration = 3
	vulnerable_effect.base_amount = 1
	vulnerable_effect.amount_effect = 1.5  # 50% de dégâts en plus
	vulnerable_effect.buff_name = "Vulnérable"
	vulnerable_effect.is_multiplier = false
	vulnerable_effect.active_this_turn = false
	vulnerable_effect.turns_until_active = 1

func apply_effects(_targets: Array[Node], _mates: Array[Node]) -> void:
	if _mates.size() > 0 and _mates[0].animated_sprite_2d:
		_mates[0].animated_sprite_2d.play("raz_de_nuit")
	
	# Appliquer les dégâts
	damage_effect.sound = sound
	damage_effect.scale_with_level(level)
	damage_effect.set_source(_mates[0])
	damage_effect.execute(_targets)
	
	# Appliquer la vulnérabilité
	vulnerable_effect.scale_with_level(level)
	vulnerable_effect.set_source(_mates[0])
	vulnerable_effect.execute(_targets)
