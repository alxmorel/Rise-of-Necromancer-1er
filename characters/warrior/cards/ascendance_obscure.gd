extends Card

var buff_effect: BuffEffect

func _init():
	buff_effect = BuffEffect.new()
	buff_effect.duration = 3
	buff_effect.is_multiplier = true
	buff_effect.base_amount = 1.0
	buff_effect.amount_effect = 2.0 #multiplie par 2 a chaque tour

@export var optional_sound: AudioStream

func apply_effects(targets: Array[Node], mates: Array[Node]):
	if mates.size() > 0 and mates[0].animated_sprite_2d:
		mates[0].animated_sprite_2d.play("sort2")
	
	var timer = mates[0].get_tree().create_timer(0.3)
	await timer.timeout
	buff_effect.sound = sound
	buff_effect.scale_with_level(level)
	buff_effect.set_source(mates[0])
	buff_effect.execute(targets)
