extends Card

var damage_effect: DamageEffect

func _init():
	damage_effect = DamageEffect.new()
	damage_effect.base_amount = 20

func apply_effects(targets: Array[Node], mates: Array[Node]) -> void:
	if mates.size() > 0 and mates[0].animated_sprite_2d:
		mates[0].animated_sprite_2d.play("marteau_damne")
	
	damage_effect.sound = sound
	damage_effect.scale_with_level(level)
	damage_effect.set_source(mates[0])
	damage_effect.execute(targets)
