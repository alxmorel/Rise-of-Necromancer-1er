extends Card

var damage_effect: DamageEffect
var vulnerable_effect: DebuffEffect

func _init():
	damage_effect = DamageEffect.new()
	damage_effect.base_amount = 8
	
	vulnerable_effect = DebuffEffect.new()
	vulnerable_effect.duration = 3
	vulnerable_effect.base_amount = 1  
	vulnerable_effect.amount_effect = 1.5# 50% de dégâts en plus
	vulnerable_effect.buff_name = "Vulnérable"
	vulnerable_effect.is_multiplier = false
	vulnerable_effect.active_this_turn = false
	vulnerable_effect.turns_until_active = 1

func apply_effects(targets: Array[Node], mates: Array[Node]) -> void:
	if mates.size() > 0 and mates[0].animated_sprite_2d:
		mates[0].animated_sprite_2d.play("coup_massu")
	
	damage_effect.sound = sound
	damage_effect.scale_with_level(level)
	damage_effect.set_source(mates[0])
	damage_effect.execute(targets)
	
	vulnerable_effect.scale_with_level(level)
	vulnerable_effect.set_source(mates[0])
	vulnerable_effect.execute(targets)
