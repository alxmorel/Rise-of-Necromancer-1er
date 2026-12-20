extends Card

var block_effect: BlockEffect

func _init():
	block_effect = BlockEffect.new()
	block_effect.base_amount = 8

func apply_effects(_targets: Array[Node], _mates: Array[Node]) -> void:
	if _mates.size() > 0:
		var player = _mates[0]
		
		# Jouer le son
		SFXPlayer.play(sound)
		
		# Appliquer le bloc
		block_effect.sound = sound
		block_effect.scale_with_level(level)
		block_effect.set_source(player)
		block_effect.execute([player])
		
		# Piocher une carte
		var player_handler = player.get_tree().get_first_node_in_group("player_handler")
		if player_handler:
			await player_handler.draw_cards(1)
