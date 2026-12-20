extends Card

var damage_effect: FixedDamageEffect

func _init():
	damage_effect = FixedDamageEffect.new()
	damage_effect.amount = 3
	damage_effect.ignore_block = true

func apply_effects(_targets: Array[Node], _mates: Array[Node]) -> void:
	if _mates.size() > 0:
		var player = _mates[0]
		
		# Jouer le son
		SFXPlayer.play(sound)
		
		# Infliger les dégâts au joueur
		damage_effect.sound = sound
		damage_effect.set_source(player)
		damage_effect.execute([player])
		
		# Donner l'énergie (mana)
		if player.stats is CharacterStats:
			player.stats.mana += 2 if level == 1 else 3  # 2 énergie au niveau 1, 3 aux niveaux supérieurs
