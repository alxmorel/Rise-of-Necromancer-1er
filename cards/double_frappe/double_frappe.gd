extends Card

func apply_effects(_targets: Array[Node], _mates: Array[Node]) -> void:
	if _mates.size() > 0:
		var player = _mates[0]
		if player.has_method("set_double_next_attack"):
			player.set_double_next_attack(true)
			SFXPlayer.play(sound)
