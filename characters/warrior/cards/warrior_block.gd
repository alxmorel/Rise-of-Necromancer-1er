extends Card

var block_effect: BlockEffect

func _init():
	block_effect = BlockEffect.new()
	block_effect.base_amount = 5


func apply_effects(targets: Array[Node], mates: Array[Node]) -> void:
	if mates.size() > 0 and mates[0].animated_sprite_2d:
		mates[0].animated_sprite_2d.play("block")
		
	var timer = mates[0].get_tree().create_timer(0.3)
	await timer.timeout
	block_effect.sound = sound
	block_effect.scale_with_level(level)
	block_effect.set_source(mates[0])
	block_effect.execute(targets)
