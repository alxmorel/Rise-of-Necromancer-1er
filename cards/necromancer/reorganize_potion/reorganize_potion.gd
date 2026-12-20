extends Card

func apply_effects(_targets: Array[Node], _mates: Array[Node]) -> void:
	if _mates.size() > 0:
		var player = _mates[0]
		if player.stats is CharacterStats:
			# Obtenir le PlayerHandler
			var player_handler = player.get_tree().get_first_node_in_group("player_handler")
			if player_handler:
				# Compter les cartes en main
				var hand_size = player_handler.hand.get_child_count()
				
					   # Jouer le son
				SFXPlayer.play(sound)
				
				# Créer un tween pour l'animation
				var tween = player_handler.create_tween()
				tween.set_parallel(true)
				
				# Position du deck (ajuster selon votre UI)
				var deck_position = player_handler.hand.global_position
				
				# Animer chaque carte
				for card_ui in player_handler.hand.get_children():
					# Position initiale de la carte
					var start_pos = card_ui.global_position
					var start_rotation = card_ui.rotation
					
					# Animation de vol
					tween.tween_property(card_ui, "global_position", deck_position, 0.5)\
						.set_trans(Tween.TRANS_BACK)\
						.set_ease(Tween.EASE_IN)
					
					# Rotation aléatoire pendant le vol
					tween.tween_property(card_ui, "rotation", randf_range(-PI, PI), 0.5)
					
					# Réduire la taille pendant le vol
					tween.tween_property(card_ui, "scale", Vector2(0.1, 0.1), 0.5)
				
				# Attendre la fin de l'animation
				await tween.finished
				
				# Remettre les cartes dans le deck
				for card_ui in player_handler.hand.get_children():
					player.stats.draw_pile.add_card(card_ui.card)
					player_handler.hand.discard_card(card_ui)
				
				# Mélanger le deck avec une petite pause
				player.stats.draw_pile.shuffle()
				await player_handler.get_tree().create_timer(0.2).timeout
				
				# Piocher les nouvelles cartes
				await player_handler.draw_cards(hand_size)
